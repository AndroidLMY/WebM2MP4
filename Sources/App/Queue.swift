import AppKit
import Combine
import UniformTypeIdentifiers

struct Entry: Identifiable {
    enum Phase { case waiting, active, stopping, cancelled, failed, done }
    let id = UUID()
    let source: URL
    let mode: CanvasMode
    let folder: URL?
    var phase = Phase.waiting
    var progress: Double?
    var dimensions = ""
    var output: URL?
    var error = ""

    var busy: Bool { phase == .waiting || phase == .active || phase == .stopping }
}

final class BatchQueue: ObservableObject {
    @Published var entries: [Entry] = []
    @Published var mode: CanvasMode = CanvasMode(rawValue: UserDefaults.standard.integer(forKey: "canvas")) ?? .original {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "canvas") }
    }
    @Published var folder: URL?
    @Published var message = ""
    @Published var dragging = false
    private var converter: Converter?
    private var currentID: UUID?
    private var activity: NSObjectProtocol?
    var onIdle: (() -> Void)?

    var busy: Bool { converter != nil || entries.contains { $0.busy } }
    var done: Int { entries.filter { $0.phase == .done }.count }
    var failed: Int { entries.filter { $0.phase == .failed }.count }
    var pending: Int { entries.filter { $0.busy }.count }
    var cancelled: Int { entries.filter { $0.phase == .cancelled }.count }

    func chooseFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = UTType.types(tag: "webm", tagClass: .filenameExtension, conformingTo: nil)
        panel.prompt = tr("开始转换")
        if panel.runModal() == .OK { add(panel.urls) }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = folder
        panel.prompt = tr("保存到这里")
        if panel.runModal() == .OK { folder = panel.url }
    }

    func add(_ urls: [URL]) {
        guard onIdle == nil else { return }
        var seen = Set(entries.filter(\.busy).map { $0.source.standardizedFileURL })
        var batch: [Entry] = []
        var invalid = 0
        var duplicates = 0
        for url in urls {
            guard url.isFileURL, url.pathExtension.lowercased() == "webm",
                  (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory != true else {
                invalid += 1
                continue
            }
            guard seen.insert(url.standardizedFileURL).inserted else {
                duplicates += 1
                continue
            }
            batch.append(Entry(source: url, mode: mode, folder: folder))
        }
        var notes: [String] = []
        if invalid > 0 || urls.isEmpty { notes.append(tr("仅支持 WebM，其他文件已跳过。")) }
        if duplicates > 0 { notes.append(tr("已跳过队列中的重复文件。")) }
        message = notes.joined(separator: " ")
        if !batch.isEmpty {
            entries.append(contentsOf: batch)
            NSApp.dockTile.badgeLabel = String(pending)
            startNext()
        }
    }

    private func startNext() {
        guard converter == nil else { return }
        guard let i = entries.firstIndex(where: { $0.phase == .waiting }) else {
            if let activity { ProcessInfo.processInfo.endActivity(activity) }
            activity = nil
            NSApp.dockTile.badgeLabel = nil
            let finish = onIdle
            onIdle = nil
            finish?()
            return
        }
        if activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: tr("正在转换视频"))
        }
        let job = entries[i]
        let worker = Converter()
        converter = worker
        currentID = job.id
        entries[i].phase = .active
        NSApp.dockTile.badgeLabel = String(pending)
        // 只在后台运行一个转码任务，所有队列更新都回到主线程。
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            let result = Result {
                try worker.convert(source: job.source, mode: job.mode, folder: job.folder) { info, value in
                    DispatchQueue.main.async { [self] in
                        guard let row = entries.firstIndex(where: { $0.id == job.id }), entries[row].phase == .active else { return }
                        entries[row].dimensions = "\(info.width) × \(info.height)"
                        entries[row].progress = value
                    }
                }
            }
            DispatchQueue.main.async { [self] in
                if let row = entries.firstIndex(where: { $0.id == job.id }) {
                    switch result {
                    case .success(let url):
                        entries[row].output = url
                        entries[row].phase = .done
                    case .failure(let error):
                        if error is CancellationError || entries[row].phase == .stopping {
                            entries[row].phase = .cancelled
                        } else {
                            entries[row].error = error.localizedDescription
                            entries[row].phase = .failed
                        }
                    }
                }
                converter = nil
                currentID = nil
                startNext()
            }
        }
    }

    func cancel(_ id: UUID) {
        guard let i = entries.firstIndex(where: { $0.id == id && $0.busy }) else { return }
        if id == currentID {
            entries[i].phase = .stopping
            converter?.cancel()
        } else {
            entries[i].phase = .cancelled
        }
        NSApp.dockTile.badgeLabel = String(pending)
    }

    func cancelAll() {
        for i in entries.indices where entries[i].phase == .waiting { entries[i].phase = .cancelled }
        if let id = currentID { cancel(id) }
    }

    func retry(_ item: Entry) {
        if entries.contains(where: { $0.busy && $0.source == item.source }) {
            message = tr("已跳过队列中的重复文件。")
            return
        }
        entries.removeAll { $0.id == item.id }
        add([item.source])
    }

    func clearFinished() {
        entries.removeAll { !$0.busy }
        message = ""
    }

    func showError(_ item: Entry) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = item.source.lastPathComponent
        alert.informativeText = item.error
        alert.addButton(withTitle: tr("好"))
        alert.runModal()
    }
}
