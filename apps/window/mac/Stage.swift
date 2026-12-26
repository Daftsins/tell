// What the program shows: the screen, 800 by 600, and what it printed.
import AppKit

final class Stage: Flipped {
    static let size = NSSize(width: 800, height: 600)
    private static let text: CGFloat = 22                              // in the program's 800: some 13 points in the first window, as big as the code
    var picture = Picture() { didSet { needsDisplay = true } }
    /// who gets the keys and the mouse, as events of the window's words, and whether there is somebody
    var send: (String) -> Void = { _ in }, isLive: () -> Bool = { false }
    var takesEscape = true                                             // else that key isn't the program's, and goes on to what is around this
    var onDraw: (Picture) -> Void = { _ in }
    private(set) var held: [UInt16: [String]] = [:]                    // by the key on the keyboard
    private var shift = false

    override var isOpaque: Bool { true }
    override var acceptsFirstResponder: Bool { isLive() }
    override init(frame: NSRect) {
        super.init(frame: frame)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
        setAccessibilityElement(true); setAccessibilityRole(.image); setAccessibilityLabel("the screen of your program")
    }
    required init?(coder: NSCoder) { fatalError() }

    /// the screen inside the pane, whole and in its own shape
    var screen: NSRect {
        let room = bounds.insetBy(dx: Style.gap, dy: Style.gap)
        let s = max(0.01, min(room.width / Self.size.width, room.height / Self.size.height))
        let w = (Self.size.width * s).rounded(.down), h = (Self.size.height * s).rounded(.down)
        return NSRect(x: ((bounds.width - w) / 2).rounded(), y: ((bounds.height - h) / 2).rounded(), width: w, height: h)
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        let r = screen, s = r.width / Self.size.width
        Style.program(picture.back).setFill(); r.fill()
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: r).addClip()
        let place = NSAffineTransform(); place.translateX(by: r.minX, yBy: r.minY); place.scale(by: s); place.concat()
        for t in picture.things { draw(t) }
        var y: CGFloat = 12
        for text in picture.shows where y < Self.size.height {
            let a = words(text, Style.ink(on: picture.back)), h = height(a, Self.size.width - 24)
            a.draw(with: NSRect(x: 12, y: y, width: Self.size.width - 24, height: h), options: [.usesLineFragmentOrigin])
            y += h + 4
        }
        for one in picture.says { say(one) }
        NSGraphicsContext.restoreGraphicsState()
        Style.frame(r.insetBy(dx: -1, dy: -1), Style.line)             // so a black screen has an edge too
        onDraw(picture)
    }
    private func words(_ s: String, _ color: NSColor, _ align: NSTextAlignment = .left) -> NSAttributedString {
        let p = NSMutableParagraphStyle(); p.alignment = align
        return NSAttributedString(string: s, attributes: [.font: Style.word.withSize(Self.text), .foregroundColor: color, .paragraphStyle: p])
    }
    private func measure(_ a: NSAttributedString, _ width: CGFloat) -> NSSize {
        let b = a.boundingRect(with: NSSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin]); return NSSize(width: ceil(b.width), height: ceil(b.height))
    }
    private func height(_ a: NSAttributedString, _ width: CGFloat) -> CGFloat { measure(a, width).height }

    private func draw(_ t: Thing) {
        guard t.width > 0, t.height > 0 else { return }
        let r = NSRect(x: t.x - t.width / 2, y: t.y - t.height / 2, width: t.width, height: t.height), shape: NSBezierPath
        switch t.shape {
        case "circle": shape = NSBezierPath(ovalIn: r)
        case "triangle": shape = Style.poly([(r.midX, r.minY), (r.maxX, r.maxY), (r.minX, r.maxY)])
        default: shape = NSBezierPath(rect: r)
        }
        Style.program(t.color).setFill(); shape.fill()
        if t.text.isEmpty { return }
        // a text wider than its thing goes over the edge: there it has the color that is read on the background
        func write(_ on: [Double], _ clip: NSBezierPath) {
            NSGraphicsContext.saveGraphicsState(); clip.addClip()
            let a = words(t.text, Style.ink(on: on), .center), s = measure(a, Self.size.width)
            a.draw(with: NSRect(x: t.x - s.width / 2, y: t.y - s.height / 2, width: s.width, height: s.height), options: [.usesLineFragmentOrigin])
            NSGraphicsContext.restoreGraphicsState()
        }
        write(t.color, shape)
        let outside = NSBezierPath(rect: NSRect(origin: .zero, size: Self.size).union(r)); outside.append(shape); outside.windingRule = .evenOdd
        write(picture.back, outside)
    }
    private func say(_ one: Said) {
        let a = words(one.text, Style.bone), s = measure(a, 360)       // a box of at most half the screen
        var r = NSRect(x: 0, y: 0, width: s.width + 20, height: s.height + 10)
        if let at = one.at {
            let high = picture.things.first { $0.x == at.x && $0.y == at.y }?.height ?? 0
            r.origin = NSPoint(x: at.x - r.width / 2, y: at.y - high / 2 - 8 - r.height)
        } else { r.origin = NSPoint(x: (Self.size.width - r.width) / 2, y: Self.size.height - r.height - 12) }
        r.origin.x = max(4, min(Self.size.width - r.width - 4, r.minX)); r.origin.y = max(4, min(Self.size.height - r.height - 4, r.minY))
        Style.bg.setFill(); r.fill()
        Style.bone.setStroke(); let edge = NSBezierPath(rect: r); edge.lineWidth = 2; edge.stroke()
        a.draw(with: r.insetBy(dx: 10, dy: 5), options: [.usesLineFragmentOrigin])
    }

    // the mouse
    private func point(_ e: NSEvent) -> String {
        let p = convert(e.locationInWindow, from: nil), r = screen, s = r.width / Self.size.width
        return String(format: "%.1f %.1f", max(0, min(Self.size.width, (p.x - r.minX) / s)), max(0, min(Self.size.height, (p.y - r.minY) / s)))
    }
    override func mouseMoved(with e: NSEvent) { send("mouse " + point(e)) }
    override func mouseUp(with e: NSEvent) { send("free") }
    override func mouseDragged(with e: NSEvent) { send("mouse " + point(e)) }
    override func mouseDown(with e: NSEvent) {
        window?.makeFirstResponder(self)
        if screen.contains(convert(e.locationInWindow, from: nil)) { send("mouse " + point(e)); send("click " + point(e)) }
    }

    // the keys, by the names in KEYS of apps/keys/words.lua
    private static let named: [UInt16: String] = [123: "left", 124: "right", 125: "down", 126: "up", 49: "space", 36: "enter", 76: "enter", 53: "escape", 48: "tab", 51: "backspace"]
    static func names(_ e: NSEvent) -> [String] {
        if let n = named[e.keyCode] { return [n] }
        func typed(_ m: NSEvent.ModifierFlags) -> Character? {
            guard let s = e.characters(byApplyingModifiers: m)?.lowercased(), s.count == 1, let c = s.first, c.isLetter || ("0"..."9").contains(c) else { return nil }
            return c
        }
        let one = typed([]), two = typed(.shift)                       // on a Czech or French keyboard a digit needs shift. In a game the key is meant, so it counts without it too
        var r: [String] = []
        if let one { r.append(String(one)) }
        if let two, two != one, two.isNumber { r.append(String(two)) }
        return r
    }
    override func keyDown(with e: NSEvent) {
        if e.keyCode == 53 && !takesEscape { return super.keyDown(with: e) }
        if e.isARepeat || e.modifierFlags.contains(.command) { return }
        let names = Self.names(e)
        if held[e.keyCode] == nil && !names.isEmpty { held[e.keyCode] = names; names.forEach { send("down " + $0) } }
    }
    override func keyUp(with e: NSEvent) { held.removeValue(forKey: e.keyCode)?.forEach { send("up " + $0) } }
    override func flagsChanged(with e: NSEvent) {
        if e.modifierFlags.contains(.command) { letGo(); return }      // the Mac doesn't tell when a key comes up while cmd is down
        let now = e.modifierFlags.contains(.shift)
        if now != shift { shift = now; send(now ? "down shift" : "up shift") }
    }
    /// no key stays down when the keys go somewhere else
    func letGo() {
        for names in held.values { names.forEach { send("up " + $0) } }
        held = [:]
        if shift { shift = false; send("up shift") }
    }
    override func resignFirstResponder() -> Bool { letGo(); return super.resignFirstResponder() }
}

/// Text that can be read, selected and copied. Typing goes on in the program
class ReadingView: NSTextView {
    weak var typing: NSView?
    private var keeper: NSTextStorage?
    static func make<V: ReadingView>(_ kind: V.Type) -> V {
        let storage = NSTextStorage(), layout = NSLayoutManager(), box = NSTextContainer(size: NSSize(width: 100, height: CGFloat.greatestFiniteMagnitude))
        storage.addLayoutManager(layout); layout.addTextContainer(box); box.lineFragmentPadding = 0; box.widthTracksTextView = true
        let v = V(frame: .zero, textContainer: box)
        v.keeper = storage; v.plain(); v.isEditable = false; v.isVerticallyResizable = true; v.autoresizingMask = [.width]
        v.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        v.textContainerInset = NSSize(width: Style.pad, height: 8)
        return v
    }
    required override init(frame: NSRect, textContainer: NSTextContainer?) { super.init(frame: frame, textContainer: textContainer) }
    required init?(coder: NSCoder) { fatalError() }
    override func keyDown(with e: NSEvent) {
        guard let typing, window?.makeFirstResponder(typing) == true else { return super.keyDown(with: e) }
        typing.keyDown(with: e)
    }
}

func scroller(_ inside: NSView) -> NSScrollView {
    let s = NSScrollView()
    s.documentView = inside; s.hasVerticalScroller = true; s.scrollerStyle = .overlay; s.autohidesScrollers = true; s.scrollerKnobStyle = .light
    s.drawsBackground = true; s.backgroundColor = Style.bg; s.borderType = .noBorder; s.focusRingType = .none
    return s
}

/// Everything printed, and the box a question opens under it
final class Printed: Flipped, NSTextFieldDelegate {
    private static let most = 1000                                     // lines that stay, as many as player.lua sends of one step
    let view = ReadingView.make(ReadingView.self)
    private let scroll: NSScrollView
    let box = NSTextField(), boxFrame = Flipped()
    private(set) var lines: [String] = []
    private var fresh: [(String, NSColor)] = [], sizes: [Int] = [], shown = 0.0
    var onAnswer: (String) -> Void = { _ in }

    override init(frame: NSRect) {
        scroll = scroller(view)
        super.init(frame: frame)
        box.isBordered = false; box.drawsBackground = true; box.backgroundColor = Style.bg; box.textColor = Style.bone; box.font = Style.codeFont
        box.focusRingType = .none; box.cell?.isScrollable = true; box.cell?.wraps = false; box.delegate = self; box.setAccessibilityLabel("your answer")
        addSubview(scroll); addSubview(boxFrame); boxFrame.addSubview(box); boxFrame.isHidden = true
        view.setAccessibilityLabel("printed")
    }
    required init?(coder: NSCoder) { fatalError() }
    var asks: Bool { !boxFrame.isHidden }

    func add(_ text: String, dim: Bool = false) { fresh.append((text, dim ? Style.dim : Style.bone)); lines.append(text) }
    func clear() { lines = []; fresh = []; sizes = []; view.string = ""; close(); needsLayout = true }
    /// `slowly`: at most 15 times a second, as fast as anyone can see lines going by, so a flood of them doesn't hold up the window
    func flush(slowly: Bool = false) {
        guard !fresh.isEmpty, !slowly || Run.clock - shown > 1 / 15, let storage = view.textStorage else { return }
        shown = Run.clock
        let new = NSMutableAttributedString(), p = Style.lines(18); p.headIndent = 16
        if fresh.count >= Self.most { storage.setAttributedString(new); sizes = [] }
        for (text, color) in fresh.suffix(Self.most) {                 // the new line goes in front, so there is no empty line at the end
            let a = NSAttributedString(string: (sizes.isEmpty ? "" : "\n") + text, attributes: [.font: Style.codeFont, .ligature: 0, .foregroundColor: color, .paragraphStyle: p])
            new.append(a); sizes.append((text as NSString).length)
        }
        storage.beginEditing()
        storage.append(new)
        if sizes.count > Self.most {
            let old = sizes.prefix(sizes.count - Self.most)
            storage.deleteCharacters(in: NSRange(location: 0, length: old.reduce(0) { $0 + $1 + 1 })); sizes.removeFirst(old.count)
        }
        storage.endEditing()
        fresh = []; if lines.count > Self.most { lines.removeFirst(lines.count - Self.most) }
        needsLayout = true; layoutSubtreeIfNeeded()
        view.scrollToEndOfDocument(nil)
    }
    func open() { box.stringValue = ""; boxFrame.isHidden = false; needsLayout = true; layoutSubtreeIfNeeded() }
    func close() { boxFrame.isHidden = true; needsLayout = true }
    override func layout() {
        super.layout()
        let tall: CGFloat = 28
        if asks {                                                      // right under the question
            if let l = view.layoutManager, let c = view.textContainer { l.ensureLayout(for: c) }
            scroll.frame.size.width = bounds.width
            let text = (view.layoutManager?.usedRect(for: view.textContainer!).height ?? 0) + 2 * view.textContainerInset.height
            let y = max(0, min(text, bounds.height - tall - Style.gap))
            scroll.frame = NSRect(x: 0, y: 0, width: bounds.width, height: y)
            boxFrame.frame = NSRect(x: Style.pad, y: y, width: max(0, bounds.width - 2 * Style.pad), height: tall)
            box.frame = NSRect(x: 8, y: 5, width: max(0, boxFrame.frame.width - 16), height: 18)
        } else { scroll.frame = bounds }
        view.scrollToEndOfDocument(nil)
    }
    override func draw(_ dirty: NSRect) { Style.bg.setFill(); bounds.fill() }
    func control(_ c: NSControl, textView: NSTextView, doCommandBy what: Selector) -> Bool {
        guard what == #selector(NSResponder.insertNewline(_:)) else { return false }
        onAnswer(textView.string); return true
    }
}
