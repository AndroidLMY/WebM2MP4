import Foundation
import Darwin

func tr(_ key: String) -> String {
    NSLocalizedString(key, comment: "")
}

enum CanvasMode: Int, CaseIterable {
    case original, landscape, portrait, square

    var title: String {
        switch self {
        case .original:  return tr("自动（首帧尺寸）")
        case .landscape: return tr("横屏  1920 × 1080")
        case .portrait:  return tr("竖屏  1080 × 1920")
        case .square:    return tr("方形  1920 × 1920")
        }
    }
}

struct MediaInfo {
    let width: Int
    let height: Int
    let duration: Double?

    init(_ json: Data, mode: CanvasMode) throws {
        guard let obj = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
              let stream = (obj["streams"] as? [[String: Any]])?.first else {
            throw ConversionError(tr("未找到视频轨道，请检查文件是否完整。"))
        }
        let first = (obj["frames"] as? [[String: Any]])?.first ?? stream
        guard let w = first["width"] as? Int, let h = first["height"] as? Int, w > 0, h > 0 else {
            throw ConversionError(tr("无法读取视频尺寸。"))
        }
        let format = obj["format"] as? [String: Any]
        duration = Double(format?["duration"] as? String ?? "")
        switch mode {
        case .original:
            // 让画布与第一帧的显示比例一致，后续方向变化时只改变画面内部的缩放和补边。
            let ratio = (first["sample_aspect_ratio"] as? String ?? "1:1").split(separator: ":").compactMap { Double($0) }
            let sar = ratio.count == 2 && ratio[0] > 0 && ratio[1] > 0 ? ratio[0] / ratio[1] : 1
            let sideData = stream["side_data_list"] as? [[String: Any]] ?? []
            let rotation = sideData.compactMap { $0["rotation"] as? Int }.first ?? 0
            let rotated = rotation % 180 != 0
            let displayWidth = Double(w) * sar
            guard displayWidth.isFinite, displayWidth <= 16384, h <= 16384 else {
                throw ConversionError(tr("原始画面过大，请选择固定画布后重试。"))
            }
            let evenW = max(2, Int((displayWidth / 2).rounded()) * 2)
            let evenH = (h + 1) / 2 * 2
            width = rotated ? evenH : evenW
            height = rotated ? evenW : evenH
        case .landscape: width = 1920; height = 1080
        case .portrait:  width = 1080; height = 1920
        case .square:    width = 1920; height = 1920
        }
    }

    var filter: String {
        "scale=\(width):\(height):force_original_aspect_ratio=decrease:force_divisible_by=2:reset_sar=1," +
        "pad=\(width):\(height):(ow-iw)/2:(oh-ih)/2:black"
    }
}

struct ConversionError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

final class Converter {
    private let lock = NSLock()
    private var running: Process?
    private var cancelled = false

    func cancel() {
        lock.lock()
        defer { lock.unlock() }
        cancelled = true
        if let running, running.isRunning { running.terminate() }
    }

    private func checkCancellation() throws {
        lock.lock()
        defer { lock.unlock() }
        if cancelled { throw CancellationError() }
    }

    private func run(_ tool: URL, _ args: [String], receive: (String) -> Void = { _ in }) throws -> Data {
        let task = Process()
        task.executableURL = tool
        task.arguments = args
        // 不从用户的 shell 加载外部程序、库或 FFmpeg 日志设置。
        task.environment = ["PATH": "/usr/bin:/bin", "LC_ALL": "C"]
        task.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        task.standardOutput = pipe
        if tool.lastPathComponent == "ffprobe" {
            task.standardError = FileHandle.nullDevice
        } else {
            task.standardError = pipe
        }
        // 在同一把锁内启动和登记子进程，避免取消刚好落在两个步骤之间。
        try lock.withLock {
            if cancelled { throw CancellationError() }
            try task.run()
            running = task
        }
        defer { lock.withLock { running = nil } }
        var tail = Data()
        var remainder = Data()
        let reader = pipe.fileHandleForReading
        while true {
            let chunk = reader.availableData
            if chunk.isEmpty { break }
            tail.append(chunk)
            if tail.count > 65536 { tail = Data(tail.suffix(32768)) }
            remainder.append(chunk)
            while let end = remainder.firstIndex(of: 10) {
                receive(String(decoding: remainder[..<end], as: UTF8.self))
                remainder.removeSubrange(...end)
            }
            if remainder.count > 65536 { remainder = Data() }
        }
        task.waitUntilExit()
        try checkCancellation()
        guard task.terminationStatus == 0 else {
            let log = String(decoding: tail, as: UTF8.self)
            let details = log.split(separator: "\n").filter { line in
                !line.hasPrefix("    ") && !line.hasPrefix("{") && !line.hasPrefix("}") &&
                    (line.hasPrefix("[") || !line.contains("="))
            }.suffix(5).joined(separator: "\n")
            let hint = tool.lastPathComponent == "ffprobe" ? tr("无法读取 WebM，请检查文件是否完整。") : tr("转换失败，请检查视频和剩余磁盘空间。")
            throw ConversionError(details.isEmpty ? hint : hint + "\n" + String(details.prefix(1200)))
        }
        return tail
    }

    private func publish(_ temp: URL, beside source: URL, in folder: URL) throws -> URL {
        var stem = source.deletingPathExtension().lastPathComponent
        // 给扩展名和同名文件的编号留出空间。
        while stem.utf8.count > 238 { stem.removeLast() }
        if stem.isEmpty { stem = "WebM" }
        for n in 1...99999 {
            try checkCancellation()
            let name = stem + (n == 1 ? "" : " (\(n))") + ".mp4"
            let dest = folder.appendingPathComponent(name)
            // 以独占重命名发布完整文件，其他应用同时创建同名文件也不会被覆盖。
            if renamex_np(temp.path, dest.path, UInt32(RENAME_EXCL)) == 0 { return dest }
            let code = errno
            if code == EEXIST { continue }
            if code == ENOTSUP || code == EINVAL {
                do {
                    try FileManager.default.moveItem(at: temp, to: dest)
                    return dest
                } catch let error as CocoaError where error.code == .fileWriteFileExists {
                    continue
                }
            }
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code), userInfo: [NSFilePathErrorKey: dest.path])
        }
        throw ConversionError(tr("同名文件过多，请更换输出目录。"))
    }

    func convert(source: URL, mode: CanvasMode, folder: URL?, update: (MediaInfo, Double?) -> Void) throws -> URL {
        let fm = FileManager.default
        let helpers = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers", isDirectory: true)
        let ffmpeg = helpers.appendingPathComponent("ffmpeg")
        let ffprobe = helpers.appendingPathComponent("ffprobe")
        guard fm.isExecutableFile(atPath: ffmpeg.path), fm.isExecutableFile(atPath: ffprobe.path) else {
            throw ConversionError(tr("应用内的转码工具缺失或无法运行，请重新安装 WebM 转 MP4。"))
        }
        guard source.isFileURL, source.pathExtension.lowercased() == "webm", fm.isReadableFile(atPath: source.path) else {
            throw ConversionError(tr("无法读取源文件，请检查文件位置和访问权限。"))
        }
        let dest = folder ?? source.deletingLastPathComponent()
        guard fm.isWritableFile(atPath: dest.path) else {
            throw ConversionError(tr("无法写入目标文件夹，请在下方选择其他保存位置。"))
        }
        let data = try run(ffprobe, [
            "-v", "error", "-protocol_whitelist", "file", "-f", "matroska", "-select_streams", "v:0",
            "-read_intervals", "%+#1", "-show_frames", "-show_entries",
            "frame=width,height,sample_aspect_ratio:stream=width,height,sample_aspect_ratio:stream_side_data=rotation:format=duration",
            "-of", "json", source.path
        ])
        let info = try MediaInfo(data, mode: mode)
        update(info, nil)
        // 临时输出与目标文件放在同一目录，出错或取消时只清理本次创建的临时文件。
        let temp = dest.appendingPathComponent(".webm-\(UUID().uuidString).mp4")
        defer { try? fm.removeItem(at: temp) }
        let args = [
            "-nostdin", "-n", "-hide_banner", "-v", "error", "-xerror", "-abort_on", "empty_output",
            "-nostats", "-stats_period", "0.35", "-progress", "pipe:1",
            "-protocol_whitelist", "file", "-f", "matroska", "-i", source.path, "-map", "0:v:0", "-map", "0:a?",
            "-vf", info.filter, "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", temp.path
        ]
        _ = try run(ffmpeg, args) { line in
            guard line.hasPrefix("out_time_us="), let micros = Double(line.dropFirst(12)),
                  let duration = info.duration, duration > 0 else { return }
            update(info, min(0.999, max(0, micros / 1_000_000 / duration)))
        }
        try checkCancellation()
        return try publish(temp, beside: source, in: dest)
    }
}
