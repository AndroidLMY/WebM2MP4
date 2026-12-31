import Foundation

struct TestFailure: LocalizedError {
    let errorDescription: String?
    init(_ detail: String) { errorDescription = detail }
}

func check(_ ok: Bool, _ message: String) throws {
    if !ok { throw TestFailure(message) }
}

// 验收输出也只用待发布应用里的工具，避免系统安装的其他版本掩盖缺失的解码器。
func runHelper(_ name: String, _ args: [String]) throws -> Data {
    let process = Process()
    process.executableURL = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/\(name)")
    process.arguments = ["-v", "error"] + args
    let output = Pipe()
    process.standardOutput = output
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    try check(process.terminationStatus == 0, "\(name) 无法检查转码结果")
    return data
}

func checkMP4(_ url: URL, width: Int, height: Int, audio: Bool) throws {
    let json = try runHelper("ffprobe", [
        "-count_packets", "-show_entries",
        "stream=codec_type,codec_name,width,height,sample_aspect_ratio,pix_fmt,nb_read_packets",
        "-of", "json", url.path
    ])
    let object = try JSONSerialization.jsonObject(with: json) as? [String: Any]
    let streams = object?["streams"] as? [[String: Any]] ?? []
    let video = streams.first { $0["codec_type"] as? String == "video" }
    let sound = streams.filter { $0["codec_type"] as? String == "audio" }
    try check(video?["codec_name"] as? String == "h264" &&
              video?["pix_fmt"] as? String == "yuv420p" &&
              video?["sample_aspect_ratio"] as? String == "1:1" &&
              video?["width"] as? Int == width && video?["height"] as? Int == height,
              "\(url.lastPathComponent) 的画布、像素比例或编码不符合预期")
    if audio {
        let packets = Int(sound.first?["nb_read_packets"] as? String ?? "") ?? 0
        try check(sound.count == 1 && sound.first?["codec_name"] as? String == "aac" && packets > 0,
                  "音轨未实际写入 AAC 数据")
    } else {
        try check(sound.isEmpty, "无声源文件不应新增音轨")
    }
}

func checkDirectionChanges(_ url: URL) throws {
    // 样片为横、竖、横各四帧。直接检查每帧亮度平面的中心行，避免只测容器分辨率。
    let pixels = try runHelper("ffmpeg", [
        "-nostdin", "-i", url.path, "-map", "0:v:0", "-fps_mode", "passthrough",
        "-c:v", "rawvideo", "-pix_fmt", "yuv420p", "-f", "rawvideo", "pipe:1"
    ])
    let stride = 320 * 180 * 3 / 2
    try check(pixels.count == 12 * stride, "方向切换出现丢帧、重复帧或解码失败")
    for frame in 0..<12 {
        let row = frame * stride + 90 * 320
        let visible = (0..<320).filter { pixels[row + $0] > 55 }
        let portrait = (4..<8).contains(frame)
        guard let left = visible.first, let right = visible.last else {
            throw TestFailure("第 \(frame + 1) 帧中部没有画面")
        }
        // 色度采样对齐可能使两边相差两个像素。白框也必须保留，防止误裁切。
        try check(abs(left - (portrait ? 109 : 0)) <= 2 &&
                  abs(right - (portrait ? 210 : 319)) <= 2 &&
                  pixels[row + left + 2] > 210 && pixels[row + right - 2] > 210 &&
                  pixels[row - 88 * 320 + 160] > 210 && pixels[row + 87 * 320 + 160] > 210 &&
                  pixels[row + 160] > 90, "第 \(frame + 1) 帧画面范围异常，横向范围为 \(left)…\(right)")
    }
}

func checkCanvasModes() throws {
    // 第一帧覆盖流头的尺寸，非方形像素和 90 度旋转都应在自动画布中生效。
    let probe = Data("""
    {
      "streams": [{"width": 640, "height": 360, "side_data_list": [{"rotation": -90}]}],
      "frames": [{"width": 720, "height": 576, "sample_aspect_ratio": "16:15"}]
    }
    """.utf8)
    let cases: [(CanvasMode, Int, Int)] = [
        (.original, 576, 768), (.landscape, 1920, 1080),
        (.portrait, 1080, 1920), (.square, 1920, 1920)
    ]
    for (mode, width, height) in cases {
        let info = try MediaInfo(probe, mode: mode)
        try check(info.width == width && info.height == height, "画布计算错误：\(mode)")
    }
    print("✓ 自动与固定画布、像素宽高比和旋转元数据")
}

func checkFinderJobs(in directory: URL) throws {
    let videos = ["changes.webm", "portrait.webm"].map { directory.appendingPathComponent($0) }
    let queue: [String: Any] = ["paths": videos.map(\.path), "issued": 100.0]
    try check(FinderJob(host: "queue", payload: queue, now: 101) == .convert(videos), "转换任务丢失或顺序改变")
    var text: [String: Any] = ["paths": [videos[0].path], "issued": 100.0, "isItem": true]
    try check(FinderJob(host: "new-txt", payload: text, now: 189) == .newText(target: videos[0], isItem: true),
              "无法识别文件上的新建 TXT 请求")
    text["paths"] = [directory.path]
    text["isItem"] = false
    try check(FinderJob(host: "new-txt", payload: text, now: 101) == .newText(target: directory, isItem: false),
              "无法识别空白处的新建 TXT 请求")
    try check(FinderJob(host: "new-txt", payload: text, now: 190) == nil &&
              FinderJob(host: "queue", payload: text, now: 101) == nil &&
              FinderJob(host: "unknown", payload: text, now: 101) == nil, "接受了过期或类型错误的任务")
    for paths in [[], ["relative"], videos.map(\.path)] {
        text["paths"] = paths
        try check(FinderJob(host: "new-txt", payload: text, now: 101) == nil, "接受了无效的 TXT 目标路径")
    }
    text["paths"] = [directory.path]
    text["isItem"] = nil
    try check(FinderJob(host: "new-txt", payload: text, now: 101) == nil, "缺少右键位置时仍接受了任务")
    print("✓ 访达任务分流、过期和路径校验")
}

func checkTextCreation(in directory: URL) throws {
    let files = FileManager.default
    let folder = directory.appendingPathComponent("新建 TXT", isDirectory: true)
    let package = folder.appendingPathComponent("示例.app", isDirectory: true)
    try files.createDirectory(at: package, withIntermediateDirectories: true)
    let base = tr("未命名")
    let first = try createTextFile(at: folder, isItem: false)
    try check(first.path == folder.appendingPathComponent("\(base).txt").path &&
              (try Data(contentsOf: first)).isEmpty, "空白处没有生成空 TXT")
    let original = Data("保留原文".utf8)
    try original.write(to: first)
    let targets = [(folder, 2), (first, 3), (package, 4)]
    for (target, number) in targets {
        let url = try createTextFile(at: target, isItem: true)
        try check(url.path == folder.appendingPathComponent("\(base) (\(number)).txt").path &&
                  (try Data(contentsOf: url)).isEmpty, "在 \(target.lastPathComponent) 上新建 TXT 的位置或编号错误")
    }
    // 悬空链接也占用名称，不能沿链接在其他位置创建文件。
    let missing = directory.appendingPathComponent("链接目标.txt")
    try files.createSymbolicLink(at: folder.appendingPathComponent("\(base) (5).txt"), withDestinationURL: missing)
    let next = try createTextFile(at: folder, isItem: false)
    try check(next.lastPathComponent == "\(base) (6).txt" && !files.fileExists(atPath: missing.path), "未跳过悬空链接")
    try check(try Data(contentsOf: first) == original, "覆盖了同名 TXT")
    print("✓ 空白处、文件夹、文件和应用包上的新建 TXT 及同名保护")
}

func runTests(in directory: URL) throws {
    let files = FileManager.default
    func file(_ name: String) -> URL { directory.appendingPathComponent(name) }
    let fixture = file("changes.webm")
    let original = try Data(contentsOf: fixture)
    let destination = file("输出 目录")
    try files.createDirectory(at: destination, withIntermediateDirectories: false)

    // 在得到第一个进度回调时取消，避免依靠固定延时猜测编码进度。
    let worker = Converter()
    do {
        _ = try worker.convert(source: fixture, mode: .original, folder: destination) { _, value in
            if value != nil { worker.cancel() }
        }
        throw TestFailure("取消后仍发布了 MP4，或缺少进度回调")
    } catch is CancellationError {}
    try check(try files.contentsOfDirectory(atPath: destination.path).isEmpty, "取消后有残留文件")
    print("✓ 转码进度、取消和临时文件清理")

    let portrait = file("竖屏 O'Brien.WEBM")
    try files.moveItem(at: file("portrait.webm"), to: portrait)
    let existing = file("竖屏 O'Brien.mp4")
    let placeholder = Data("不可覆盖".utf8)
    try placeholder.write(to: existing)
    let broken = file("损坏.webm")
    try Data("损坏的文件".utf8).write(to: broken)

    // 所有输入均为临时目录中的副本。失败后继续处理后续文件。
    let batch = [portrait, broken, file("audio.webm"), fixture, file("av1.webm")]
    var completed: [URL: URL] = [:]
    for input in batch {
        do {
            let folder = input == fixture ? destination : nil
            completed[input] = try Converter().convert(source: input, mode: .original, folder: folder) { _, _ in }
        } catch is ConversionError where input == broken {
            continue
        }
    }
    try check(completed.count == 4 && completed[broken] == nil &&
              !files.fileExists(atPath: file("损坏.mp4").path), "损坏文件处理异常")
    try check(completed[portrait]?.lastPathComponent == "竖屏 O'Brien (2).mp4" &&
              completed[fixture]?.deletingLastPathComponent().path == destination.path, "输出路径或编号错误")
    try check(try Data(contentsOf: existing) == placeholder, "覆盖了同名 MP4")
    try check(try Data(contentsOf: fixture) == original, "修改了输入文件")
    let outputs = try files.contentsOfDirectory(atPath: directory.path)
    try check(!outputs.contains { $0.hasPrefix(".webm-") }, "异常处理后残留临时文件")
    print("✓ 批量处理、失败隔离、特殊文件名、指定目录、同名保护和源文件保留")

    try checkMP4(file("竖屏 O'Brien (2).mp4"), width: 180, height: 320, audio: false)
    try checkMP4(file("audio.mp4"), width: 320, height: 180, audio: true)
    try checkMP4(file("av1.mp4"), width: 160, height: 90, audio: false)
    print("✓ VP8、VP9、AV1、静音和 Opus 转 AAC")
    let changes = destination.appendingPathComponent("changes.mp4")
    try checkMP4(changes, width: 320, height: 180, audio: false)
    try checkDirectionChanges(changes)
    print("✓ 横屏 → 竖屏 → 横屏的 12 帧画面范围、补边和白框")
}

do {
    let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    if CommandLine.arguments.contains("--missing-helpers") {
        // 第二轮测试只移走临时应用的链接，检查是否会意外调用本机上的 FFmpeg。
        do {
            _ = try Converter().convert(source: directory.appendingPathComponent("changes.webm"),
                                        mode: .original, folder: nil) { _, _ in }
            throw TestFailure("工具缺失时不应继续转换")
        } catch let error as ConversionError {
            try check(error.errorDescription == tr("应用内的转码工具缺失或无法运行，请重新安装 WebM 转 MP4。"),
                      "工具缺失时应提示重新安装")
        }
        print("✓ 缺少内置转码工具时停止，不回退到本机 FFmpeg")
    } else {
        try checkFinderJobs(in: directory)
        try checkTextCreation(in: directory)
        try checkCanvasModes()
        try runTests(in: directory)
    }
} catch {
    FileHandle.standardError.write(Data("测试失败：\(error.localizedDescription)\n".utf8))
    exit(1)
}
