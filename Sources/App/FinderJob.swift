import AppKit
import Security

enum FinderJob: Equatable {
    case convert([URL])
    case newText(target: URL, isItem: Bool)

    init?(host: String, payload: [String: Any], now: TimeInterval) {
        guard let issued = payload["issued"] as? Double, abs(now - issued) < 90,
              let paths = payload["paths"] as? [String], !paths.isEmpty,
              paths.allSatisfy({ $0.hasPrefix("/") && !$0.utf8.contains(0) }) else { return nil }
        switch host {
        case "queue":
            guard paths.allSatisfy({ $0.lowercased().hasSuffix(".webm") }) else { return nil }
            self = .convert(paths.map { URL(fileURLWithPath: $0) })
        case "new-txt":
            guard paths.count == 1, let isItem = payload["isItem"] as? Bool else { return nil }
            self = .newText(target: URL(fileURLWithPath: paths[0]), isItem: isItem)
        default:
            return nil
        }
    }

    // 具名交换区只用于传输数据。新建文件前，另用系统提供的发送者身份核对随包扩展的签名。
    private static func sentByFinderExtension() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              let audit = event.attributeDescriptor(forKeyword: AEKeyword(keySenderAuditTokenAttr))?.data,
              let plugin = Bundle.main.builtInPlugInsURL?.appendingPathComponent("WebMFinder.appex") else { return false }
        var sender: SecCode?
        var expected: SecStaticCode?
        var requirement: SecRequirement?
        let attributes = [kSecGuestAttributeAudit: audit] as CFDictionary
        guard SecCodeCopyGuestWithAttributes(nil, attributes, [], &sender) == errSecSuccess, let sender,
              SecStaticCodeCreateWithPath(plugin as CFURL, [], &expected) == errSecSuccess, let expected,
              SecCodeCopyDesignatedRequirement(expected, [], &requirement) == errSecSuccess, let requirement else {
            return false
        }
        return SecCodeCheckValidity(sender, [], requirement) == errSecSuccess
    }

    static func consume(_ url: URL) -> FinderJob? {
        guard url.scheme == "lmy-webm-to-mp4", let host = url.host,
              host == "queue" || host == "new-txt",
              let token = UUID(uuidString: url.lastPathComponent),
              url.path == "/" + url.lastPathComponent,
              host != "new-txt" || sentByFinderExtension() else { return nil }
        let job = NSPasteboard(name: .init("com.lmy.WebMToMP4.job." + token.uuidString))
        defer { job.releaseGlobally() }
        guard let payload = job.propertyList(forType: .init("com.lmy.webmtomp4.job")) as? [String: Any] else { return nil }
        return FinderJob(host: host, payload: payload, now: Date().timeIntervalSince1970)
    }
}

func createTextFile(at target: URL, isItem: Bool) throws -> URL {
    var folder = target
    if isItem {
        let values = try target.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        if values.isDirectory != true || values.isPackage == true {
            folder = target.deletingLastPathComponent()
        }
    }
    let stem = tr("未命名")
    for n in 1...99999 {
        let name = n == 1 ? "\(stem).txt" : "\(stem) (\(n)).txt"
        let url = folder.appendingPathComponent(name, isDirectory: false)
        // 独占创建：文件、目录和悬空链接都占用名称，同时点击也不会覆盖已有内容。
        let fd = open(url.path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0o666)
        if fd >= 0 {
            close(fd)
            return url
        }
        let code = errno
        if code != EEXIST {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code), userInfo: [NSFilePathErrorKey: url.path])
        }
    }
    throw CocoaError(.fileWriteFileExists)
}
