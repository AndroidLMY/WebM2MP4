// 在项目根目录运行 swift docs/render-finder-menu.swift，生成 README 使用的两份 2× 访达菜单示意图。
import AppKit

let resources = URL(fileURLWithPath: "Resources/Finder", isDirectory: true)
let size = NSSize(width: 900, height: 380)
let ink = NSColor(srgbRed: 0.12, green: 0.14, blue: 0.17, alpha: 1)
let muted = NSColor(srgbRed: 0.39, green: 0.44, blue: 0.54, alpha: 1)
let blue = NSColor(srgbRed: 0.025, green: 0.41, blue: 0.90, alpha: 1)

func box(_ frame: NSRect, _ radius: CGFloat, _ color: NSColor, shadow: Bool = false) {
    let shape = NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius)
    let cg = NSGraphicsContext.current!.cgContext
    cg.saveGState()
    if shadow {
        cg.setShadow(offset: CGSize(width: 0, height: -10), blur: 32, color: ink.withAlphaComponent(0.22).cgColor)
    }
    color.setFill()
    shape.fill()
    cg.restoreGState()
    if shadow {
        muted.withAlphaComponent(0.25).setStroke()
        shape.stroke()
    }
}

func label(_ text: String, _ x: CGFloat, _ centerY: CGFloat, _ points: CGFloat,
           _ weight: NSFont.Weight, _ color: NSColor) {
    let style: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: points, weight: weight),
                                               .foregroundColor: color]
    let y = centerY - text.size(withAttributes: style).height / 2
    text.draw(at: NSPoint(x: x, y: y.rounded()), withAttributes: style)
}

func drawWindow(chinese: Bool) {
    box(NSRect(x: 38, y: 53, width: 616, height: 274), 18, .white, shadow: true)
    for (i, color) in [NSColor.systemRed, .systemYellow, .systemGreen].enumerated() {
        box(NSRect(x: 59 + i * 22, y: 75, width: 14, height: 14), 7, color)
    }
    label(chinese ? "WebM 示例" : "WebM Examples", 150, 81, 20, .semibold, ink)
    box(NSRect(x: 39, y: 110, width: 600, height: 1), 0, muted.withAlphaComponent(0.18))
    label(chinese ? "名称" : "Name", 64, 132, 16, .medium, muted)
    box(NSRect(x: 52, y: 153, width: 580, height: 112), 10, blue)
    box(NSRect(x: 52, y: 209, width: 580, height: 1), 0, .white.withAlphaComponent(0.22))
    let names = chinese ? ["屏幕录制.webm", "竖屏演示.webm"] : ["Screen Recording.webm", "Portrait Demo.webm"]
    for (index, name) in names.enumerated() {
        let y = CGFloat(181 + index * 56)
        box(NSRect(x: 72, y: y-11, width: 32, height: 22), 5, .white)
        let play = NSBezierPath()
        play.move(to: NSPoint(x: 85, y: y-6))
        play.line(to: NSPoint(x: 94, y: y))
        play.line(to: NSPoint(x: 85, y: y+6))
        blue.setFill()
        play.fill()
        label(name, 119, y, 21, .semibold, .white)
    }
    label(chinese ? "已选中 2 项" : "2 selected", 64, 295, 16, .medium, muted)
}

func drawMenu(locale: String) throws {
    let strings = resources.appendingPathComponent("\(locale).lproj/Localizable.strings")
    let titles = try PropertyListDecoder().decode([String: String].self, from: Data(contentsOf: strings))
    let chinese = locale == "zh-Hans"
    let panel = NSColor(srgbRed: 0.98, green: 0.985, blue: 0.995, alpha: 1)
    box(NSRect(x: 482, y: 26, width: 370, height: 328), 18, panel, shadow: true)
    let systemItems = chinese ? ["打开方式", "快速操作", "服务"] : ["Open With", "Quick Actions", "Services"]
    for (text, y) in zip(systemItems, [58, 106, 318] as [CGFloat]) {
        label(text, 548, y, 20, .regular, ink)
        let arrow = NSBezierPath()
        arrow.move(to: NSPoint(x: 818, y: y-6))
        arrow.line(to: NSPoint(x: 824, y: y))
        arrow.line(to: NSPoint(x: 818, y: y+6))
        arrow.lineWidth = 2.5
        arrow.lineJoinStyle = .round
        arrow.lineCapStyle = .round
        ink.setStroke()
        arrow.stroke()
    }
    for y in [134, 286] {
        box(NSRect(x: 500, y: y, width: 334, height: 1), 0, muted.withAlphaComponent(0.24))
    }
    let commands = [("convert", "MenuIcon"), ("copyPath", "CopyPath"), ("newText", "NewText")]
    for (index, command) in commands.enumerated() {
        let (key, icon) = command
        guard let title = titles[key], let image = NSImage(contentsOf: resources.appendingPathComponent(icon + ".png"))
        else { fatalError("缺少菜单资源 \(locale) / \(key)") }
        let y = CGFloat(162 + 48 * index)
        let selected = key == "newText"
        if selected { box(NSRect(x: 491, y: y-23, width: 352, height: 46), 9, blue) }
        image.draw(in: NSRect(x: 505, y: y-16, width: 32, height: 32), from: .zero,
                   operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        label(title, 548, y, 20, .semibold, selected ? .white : ink)
    }

    let cursor = NSBezierPath()
    cursor.move(to: NSPoint(x: 792, y: 252))
    for point in [NSPoint(x: 791, y: 283), NSPoint(x: 799, y: 275), NSPoint(x: 806, y: 290),
                  NSPoint(x: 813, y: 287), NSPoint(x: 806, y: 273), NSPoint(x: 819, y: 273)] {
        cursor.line(to: point)
    }
    cursor.close()
    cursor.lineWidth = 2.3
    cursor.lineJoinStyle = .round
    NSColor.black.setFill()
    cursor.fill()
    NSColor.white.setStroke()
    cursor.stroke()
}

for (locale, suffix) in [("zh-Hans", ""), ("en", "-en")] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width*2), pixelsHigh: Int(size.height*2),
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let cg = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
    cg.translateBy(x: 0, y: size.height * 2)
    cg.scaleBy(x: 2, y: -2)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    box(NSRect(origin: .zero, size: size), 20, NSColor(srgbRed: 0.93, green: 0.95, blue: 0.99, alpha: 1))
    drawWindow(chinese: locale == "zh-Hans")
    try drawMenu(locale: locale)
    NSGraphicsContext.restoreGraphicsState()
    let url = URL(fileURLWithPath: "docs/images/finder-menu\(suffix).png")
    try bitmap.representation(using: .png, properties: [:])!.write(to: url, options: .atomic)
}
