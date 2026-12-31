import AppKit
import SwiftUI

// 让整个窗口都能接收访达拖放，列表滚动时也不影响追加任务。
final class DropArea: NSView {
    let queue: BatchQueue

    init(queue: BatchQueue, frame: NSRect) {
        self.queue = queue
        super.init(frame: frame)
        let content = NSHostingView(rootView: ConverterView(queue: queue))
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) { return nil }

    private func urls(_ sender: NSDraggingInfo) -> [URL] {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        return sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let canAdd = urls(sender).contains { $0.pathExtension.lowercased() == "webm" }
        queue.dragging = canAdd
        return canAdd ? .copy : []
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        queue.dragging ? .copy : []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) { queue.dragging = false }
    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { queue.dragging }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        queue.dragging = false
        let files = urls(sender)
        guard !files.isEmpty else { return false }
        queue.add(files)
        return true
    }

    override func draggingEnded(_ sender: NSDraggingInfo) { queue.dragging = false }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let queue = BatchQueue()
    private var window: NSWindow?
    private let name = tr("WebM 转 MP4")

    private func createMenu() {
        let bar = NSMenu()
        let appMenu = NSMenu()
        let appRoot = bar.addItem(withTitle: name, action: nil, keyEquivalent: "")
        appRoot.submenu = appMenu
        appMenu.addItem(withTitle: tr("关于 WebM 转 MP4"), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        let licenses = appMenu.addItem(withTitle: tr("开源许可…"), action: #selector(showLicenses(_:)), keyEquivalent: "")
        licenses.target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: tr("隐藏 WebM 转 MP4"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: tr("退出 WebM 转 MP4"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let fileMenu = NSMenu(title: tr("文件"))
        bar.addItem(withTitle: fileMenu.title, action: nil, keyEquivalent: "").submenu = fileMenu
        let select = fileMenu.addItem(withTitle: tr("添加文件…"), action: #selector(browse(_:)), keyEquivalent: "o")
        select.target = self
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: tr("关闭窗口"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let windowMenu = NSMenu(title: tr("窗口"))
        bar.addItem(withTitle: windowMenu.title, action: nil, keyEquivalent: "").submenu = windowMenu
        windowMenu.addItem(withTitle: tr("最小化"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: tr("缩放"), action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        NSApp.windowsMenu = windowMenu
        NSApp.mainMenu = bar
    }

    @objc private func showLicenses(_ sender: Any?) {
        if let url = Bundle.main.resourceURL?.appendingPathComponent("Licenses", isDirectory: true) {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func browse(_ sender: Any?) {
        show()
        queue.chooseFiles()
    }

    private func show() {
        if window == nil {
            let frame = NSRect(x: 0, y: 0, width: 630, height: 490)
            let w = NSWindow(contentRect: frame, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            w.title = name
            w.titlebarAppearsTransparent = true
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.contentView = DropArea(queue: queue, frame: frame)
            w.contentMinSize = NSSize(width: 570, height: 465)
            w.center()
            window = w
        }
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillFinishLaunching(_ notification: Notification) { createMenu() }
    func applicationDidFinishLaunching(_ notification: Notification) { show() }

    // 从桌面或程序坞图标拖入的文件由系统直接传给这里。
    func application(_ application: NSApplication, open urls: [URL]) {
        show()
        var files: [URL] = []
        for url in urls {
            if url.isFileURL {
                files.append(url)
                continue
            }
            // 只接受本机扩展的一次性任务，外部链接中的文件路径不会被直接使用。
            guard url.scheme == "lmy-webm-to-mp4", url.host == "queue",
                  let token = UUID(uuidString: url.lastPathComponent) else { continue }
            let name = NSPasteboard.Name("com.lmy.WebMToMP4.job." + token.uuidString)
            let job = NSPasteboard(name: name)
            defer { job.releaseGlobally() }
            guard let payload = job.propertyList(forType: NSPasteboard.PasteboardType("com.lmy.webmtomp4.job")) as? [String: Any],
                  let issued = payload["issued"] as? Double, abs(issued - Date().timeIntervalSince1970) < 90,
                  let paths = payload["paths"] as? [String], !paths.isEmpty,
                  paths.allSatisfy({ $0.hasPrefix("/") && $0.lowercased().hasSuffix(".webm") }) else { continue }
            files.append(contentsOf: paths.map { URL(fileURLWithPath: $0) })
        }
        if !files.isEmpty { queue.add(files) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApp.terminate(nil)
        return false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard queue.busy else { return .terminateNow }
        if queue.onIdle != nil { return .terminateLater }
        let alert = NSAlert()
        alert.messageText = tr("还有视频正在转换")
        alert.informativeText = tr("退出会取消未完成的任务，已完成的 MP4 会保留。")
        alert.addButton(withTitle: tr("继续转换"))
        alert.addButton(withTitle: tr("取消任务并退出"))
        guard alert.runModal() == .alertSecondButtonReturn else { return .terminateCancel }
        guard queue.busy else { return .terminateNow }
        queue.onIdle = { sender.reply(toApplicationShouldTerminate: true) }
        queue.cancelAll()
        return .terminateLater
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
