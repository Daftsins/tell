// Every color and size of the window. Words are 12 high and rows 24.
import AppKit

enum Style {
    private static func hex(_ v: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
    }
    static let bg = hex(0x000000), bone = hex(0xE8E4DA)
    static let product = hex(0x5BC8FF)                   // Tell's own color: for what is live, and for Tell's own words in a program
    // a program has a color for each kind (the owner, 2026-12-24). Set by eye, none near `rec`, all 9 to 1 or more on black
    static let text = hex(0xA6D977), number = hex(0xF7B45C), does = hex(0xC7A4FF), thing = hex(0xFF9CC2)
    static let rec = hex(0xFF453A)                       // a mistake
    static let dim = hex(0x8B8983), rule = hex(0x5D5B57), line = hex(0x383734)
    static func program(_ c: [Double]) -> NSColor {      // a color out of the person's program
        NSColor(srgbRed: c[0], green: c[1], blue: c[2], alpha: 1)
    }
    static func ink(on c: [Double]) -> NSColor {         // black or white, whichever is read better on it
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let light = 0.2126 * linear(c[0]) + 0.7152 * linear(c[1]) + 0.0722 * linear(c[2])
        return light > 0.179 ? program([0, 0, 0]) : program([1, 1, 1])      // where both have the same contrast by WCAG 2: (L + .05)² = .05 · 1.05
    }

    // sizes in points
    static let words: CGFloat = 12, code: CGFloat = 13, pageCode: CGFloat = 12
    static let row: CGFloat = 24, menuBar: CGFloat = 32, strip: CGFloat = 22, control: CGFloat = 22
    static let codeLine: CGFloat = 20, pageLine: CGFloat = 17
    static let pad: CGFloat = 12, gap: CGFloat = 6, cut: CGFloat = 6, square: CGFloat = 7
    static let lights: CGFloat = 78                      // room for the three round Mac buttons (app.md, section 6)
    static let page: CGFloat = 340, gutter: CGFloat = 44, menu: CGFloat = 280
    static let first = NSSize(width: 1240, height: 780), smallest = NSSize(width: 1000, height: 640)

    // Mluvka for words, Azeret Mono for code and numbers. They come with the app (ATSApplicationFontsPath)
    static let word = NSFont(name: "Mluvka-450", size: words) ?? .systemFont(ofSize: words)
    static let name = NSFont(name: "Mluvka-700", size: words) ?? .boldSystemFont(ofSize: words)
    static let brand = NSFont(name: "Mluvka-700", size: 13) ?? .boldSystemFont(ofSize: 13)
    static func mono(_ size: CGFloat) -> NSFont { NSFont(name: "AzeretMono-400", size: size) ?? .monospacedSystemFont(ofSize: size, weight: .regular) }
    static let codeFont = mono(code), numbers = mono(words)

    static func lines(_ height: CGFloat, after: CGFloat = 0, indent: CGFloat = 0, before: CGFloat = 0) -> NSMutableParagraphStyle {
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = height; p.maximumLineHeight = height
        p.paragraphSpacing = after; p.paragraphSpacingBefore = before; p.headIndent = indent; p.firstLineHeadIndent = indent
        return p
    }
    /// words, with what stands in backticks as code
    static func rich(_ text: String, _ color: NSColor, _ p: NSParagraphStyle) -> NSMutableAttributedString {
        let r = NSMutableAttributedString()
        for (i, part) in text.components(separatedBy: "`").enumerated() {
            r.append(NSAttributedString(string: part, attributes: [.font: i % 2 == 1 ? numbers : word, .ligature: i % 2 == 1 ? 0 : 1, .foregroundColor: color, .paragraphStyle: p]))
        }
        return r
    }
    static func draw(_ text: String, _ font: NSFont, _ color: NSColor, x: CGFloat, in r: NSRect, right: Bool = false, most: CGFloat = .greatestFiniteMagnitude) {
        let p = NSMutableParagraphStyle(); p.lineBreakMode = .byTruncatingTail
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: p])
        let size = s.size(), w = min(ceil(size.width), most)
        s.draw(in: NSRect(x: right ? x - w : x, y: r.minY + ((r.height - size.height) / 2).rounded(), width: w, height: ceil(size.height)))
    }
    static func width(_ text: String, _ font: NSFont) -> CGFloat { ceil((text as NSString).size(withAttributes: [.font: font]).width) }
    static func frame(_ r: NSRect, _ color: NSColor) {   // a line of 1 point, inside r
        color.setStroke(); let p = NSBezierPath(rect: r.insetBy(dx: 0.5, dy: 0.5)); p.lineWidth = 1; p.stroke()
    }
    static func slanted(_ r: NSRect) -> NSBezierPath {   // the chosen one: its lower right corner is cut (y grows downward)
        poly([(r.minX, r.minY), (r.maxX, r.minY), (r.maxX, r.maxY - cut), (r.maxX - cut, r.maxY), (r.minX, r.maxY)])
    }
    static func poly(_ points: [(CGFloat, CGFloat)]) -> NSBezierPath {
        let p = NSBezierPath()
        for (i, q) in points.enumerated() { let at = NSPoint(x: q.0, y: q.1); if i == 0 { p.move(to: at) } else { p.line(to: at) } }
        p.close(); return p
    }

    /// The mark: a square with one corner cut and a small tail, something that is told. On a grid of 16, y downward.
    static func mark(in r: NSRect) -> NSBezierPath {
        let u = r.width / 16
        return poly([(1, 1), (11, 1), (15, 5), (15, 12), (7, 12), (3, 16), (3, 12), (1, 12)].map { (r.minX + $0.0 * u, r.minY + $0.1 * u) })
    }
    /// the icon in every size `iconutil` wants
    static func icon(into folder: String) -> Bool {
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let n = size * scale
                guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                                 isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
                      let context = NSGraphicsContext(bitmapImageRep: rep) else { return false }
                NSGraphicsContext.current = context
                let c = context.cgContext; c.translateBy(x: 0, y: CGFloat(n)); c.scaleBy(x: CGFloat(n) / 1024, y: -CGFloat(n) / 1024)
                // Apple's icon grid: 824 of 1024, corners 185.4. Any other shape is put on a grey plate by the Dock
                bg.setFill(); NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185.4, yRadius: 185.4).fill()
                bone.setFill(); mark(in: NSRect(x: 288, y: 280, width: 448, height: 448)).fill()
                context.flushGraphics()
                let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
                guard let png = rep.representation(using: .png, properties: [:]), (try? png.write(to: URL(fileURLWithPath: folder + "/" + name))) != nil else { return false }
            }
        }
        return true
    }
}

class Flipped: NSView {
    override var isFlipped: Bool { true }
}

/// Everything that can be clicked in the frame. Hovering changes its color at once and tells the hint line what it does.
final class Control: Flipped {
    enum Look { case word, tab, main, box, row }
    let look: Look
    var title: String { didSet { if title != oldValue { needsDisplay = true; setAccessibilityLabel(title) } } }
    var detail = "" { didSet { needsDisplay = true } }                 // at the right of a row
    var hint: String
    var on = false { didSet { needsDisplay = true } }
    var enabled = true { didSet { needsDisplay = true } }
    var marked = false                                                 // a row with a square in front
    var action: () -> Void
    private(set) var hovered = false
    static var onHover: (Control?) -> Void = { _ in }

    init(_ look: Look, _ title: String, hint: String, action: @escaping () -> Void = {}) {
        self.look = look; self.title = title; self.hint = hint; self.action = action
        super.init(frame: .zero)
        setAccessibilityElement(true); setAccessibilityRole(.button); setAccessibilityLabel(title); setAccessibilityHelp(hint)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
    }
    required init?(coder: NSCoder) { fatalError() }
    var wide: CGFloat { Style.width(title, Style.word) + (look == .word ? Style.pad : 2 * 9) }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }      // one click is enough, also with another app in front
    override func accessibilityPerformPress() -> Bool { press(); return true }
    override func mouseEntered(with event: NSEvent) { hover(true) }
    override func mouseExited(with event: NSEvent) { hover(false) }
    override func viewWillMove(toWindow w: NSWindow?) { if w == nil && hovered { hover(false) } }
    func hover(_ yes: Bool) { hovered = yes; needsDisplay = true; Control.onHover(yes ? self : nil) }
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) { if bounds.contains(convert(event.locationInWindow, from: nil)) { press() } }
    func press() { if enabled { action() } }

    override func draw(_ dirty: NSRect) {
        let live = hovered && enabled, ink = !enabled ? Style.rule : live ? Style.product : Style.bone
        func middle(_ c: NSColor) { Style.draw(title, Style.word, c, x: ((bounds.width - Style.width(title, Style.word)) / 2).rounded(), in: bounds) }
        switch look {
        case .word: middle(ink)
        case .tab:
            if on { (live ? Style.product : Style.bone).setFill(); Style.slanted(bounds).fill(); middle(Style.bg) } else { middle(ink) }
        case .main:
            if live { Style.frame(bounds, Style.product); middle(Style.product) } else { Style.product.setFill(); bounds.fill(); middle(Style.bg) }
        case .box: Style.frame(bounds, ink); middle(ink)
        case .row:
            var x = Style.pad
            if marked {
                let q = NSRect(x: x, y: ((bounds.height - Style.square) / 2).rounded(), width: Style.square, height: Style.square)
                if on { ink.setFill(); q.fill() } else { Style.frame(q, ink) }
                x += Style.square + Style.gap
            }
            let taken = detail.isEmpty ? 0 : Style.width(detail, Style.numbers) + Style.pad
            Style.draw(title, Style.word, ink, x: x, in: bounds, most: bounds.width - x - Style.pad - taken)
            if !detail.isEmpty { Style.draw(detail, Style.numbers, live ? Style.product : Style.dim, x: bounds.width - Style.pad, in: bounds, right: true) }
        }
    }
}

/// The bone strip on top of a pane: what it is, and at the right how it is doing
final class Strip: Flipped {
    var title: String { didSet { if title != oldValue { needsDisplay = true } } }
    var status = "" { didSet { if status != oldValue { needsDisplay = true } } }
    init(_ title: String) { self.title = title; super.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ dirty: NSRect) {
        Style.bone.setFill(); bounds.fill()
        let right = status.isEmpty ? 0 : Style.width(status, Style.numbers) + Style.pad
        Style.draw(title, Style.word, Style.bg, x: Style.pad, in: bounds, most: bounds.width - 2 * Style.pad - right)
        Style.draw(status, Style.numbers, Style.bg, x: bounds.width - Style.pad, in: bounds, right: true)
    }
}
