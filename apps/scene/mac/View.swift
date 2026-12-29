// A room with objects to drag, and below it the card of the one that was picked: the values it begins with, and a word to tell it. What there is to show
// comes in lines, all of it in each step, and what somebody does goes out as events: both stand on top of ../words.lua.
import AppKit

/// What one step says. Two that are equal look the same
private struct Seen: Equatable {
    struct Object: Equatable { let number: Int, there: Bool, held: Bool, x: Double, y: Double, light: Double, called: String, text: String }
    struct Row: Equatable { let name: String, kind: String, own: Bool, from: Double?, to: Double?, holds: Int, value: String }
    struct Answer: Equatable { let number: Int, right: Bool, text: String }
    var kinds: [String] = [], objects: [Object] = [], rows: [Int: [Row]] = [:], words: [Int: [Words.Row]] = [:], answer: Answer?

    init(_ all: [String]) {
        for l in all {
            func cut(_ most: Int) -> [String] { l.split(separator: " ", maxSplits: most, omittingEmptySubsequences: false).map { Run.plain($0) } }
            if l.hasPrefix("kind ") { kinds.append(cut(1)[1]) }
            if l.hasPrefix("object ") { let p = cut(7); objects.append(Object(number: Int(p[1])!, there: p[2] != "off", held: p[2] == "held", x: Double(p[3])!, y: Double(p[4])!, light: Double(p[5])!, called: p[6], text: p[7])) }
            if l.hasPrefix("row ") { let p = cut(8); rows[Int(p[1])!, default: []].append(Row(name: p[2], kind: p[3], own: p[4] == "own", from: Double(p[5]), to: Double(p[6]), holds: Int(p[7])!, value: p[8])) }
            if l.hasPrefix("word ") { let p = cut(3); words[Int(p[1])!, default: []].append(Words.Row(kind: "own", name: p[2], help: "a word that your program teaches.", example: p[2] + (p[3].isEmpty ? "" : " " + p[3]))) }
            if l.hasPrefix("answer ") { let p = cut(3); answer = Answer(number: Int(p[1])!, right: p[2] == "yes", text: p[3]) }
        }
    }
    func object(_ number: Int?) -> Object? { objects.first { $0.number == number } }
}

/// The objects at their places. One drags them, and a click picks one
private final class Room: Flipped {
    private static let wide = 400.0, high = 300.0, brightest = 10.0      // ROOM and BRIGHTEST in ../words.lua
    private static let shape: CGFloat = 32, edge = NSSize(width: 48, height: 44)      // an object, and what its name and its text need around its middle
    var seen = Seen([]) { didSet { needsDisplay = true } }
    var picked: Int? { didSet { needsDisplay = true } }
    var pick: (Int) -> Void = { _ in }, move: (Int, Double, Double) -> Void = { _, _, _ in }
    private var held: (number: Int, x: Double, y: Double)?               // where the mouse has it
    private var off: NSSize?                                             // from the middle of that one to the mouse, while it is down
    let hint = Control(.word, "the room", hint: "drag a thing to move it. a click picks it, and its card is below.")

    func spot(_ x: Double, _ y: Double) -> NSPoint {
        NSPoint(x: Self.edge.width + CGFloat(x / Self.wide) * (bounds.width - 2 * Self.edge.width), y: Self.edge.height + CGFloat(y / Self.high) * (bounds.height - 2 * Self.edge.height))
    }
    private func box(_ o: Seen.Object) -> NSRect { let p = spot(o.x, o.y); return NSRect(x: p.x - 22, y: p.y - 22, width: 44, height: 44 + Style.pad) }      // the shape, 6 around it, and its name
    private var order: [Seen.Object] { seen.objects.filter { $0.number != picked } + seen.objects.filter { $0.number == picked } }      // the picked one is on top
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) {
        superview?.mouseDown(with: e)                                    // the keys come here, and what somebody was typing is taken
        let p = convert(e.locationInWindow, from: nil)
        guard let o = order.last(where: { box($0).contains(p) }) else { return }
        let m = spot(o.x, o.y); off = NSSize(width: p.x - m.x, height: p.y - m.y); pick(o.number)
    }
    override func mouseDragged(with e: NSEvent) {
        guard let picked, let off else { return }
        let p = convert(e.locationInWindow, from: nil), room = NSSize(width: bounds.width - 2 * Self.edge.width, height: bounds.height - 2 * Self.edge.height)
        func share(_ v: CGFloat, _ most: Double) -> Double { (max(0, min(1, Double(v))) * most).rounded() }
        held = (picked, share((p.x - off.width - Self.edge.width) / room.width, Self.wide), share((p.y - off.height - Self.edge.height) / room.height, Self.high)); hold()
    }
    override func mouseUp(with e: NSEvent) { held = nil; off = nil }
    /// in each step: so a cat that walks stays where it is held
    func hold() { if let held { move(held.number, held.x, held.y) } }

    /// what is drawn for each name, on a grid of 16. Any other name is a box
    private static let shapes: [String: [(CGFloat, CGFloat)]] = [
        "door": [(3, 0), (13, 0), (13, 16), (3, 16)], "lamp": [(5, 1), (11, 1), (15, 9), (8.5, 9), (8.5, 14), (12, 14), (12, 16), (4, 16), (4, 14), (7.5, 14), (7.5, 9), (1, 9)],
        "cat": [(2, 1), (6, 5), (10, 5), (14, 1), (14, 11), (11, 15), (5, 15), (2, 11)]]
    private func draw(_ o: Seen.Object) {
        let m = spot(o.x, o.y), u = Self.shape / 16, name = String(o.called.prefix { $0 != " " }), chosen = o.number == picked
        func at(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: m.x + (x - 8) * u, y: m.y + (y - 8) * u) }
        let ink = !o.there ? Style.rule : o.held ? Style.dim : Style.bone, light = CGFloat(o.light / Self.brightest)
        let path = Style.poly((Self.shapes[name] ?? [(2, 2), (14, 2), (14, 14), (2, 14)]).map { let p = at($0.0, $0.1); return (p.x.rounded() + 0.5, p.y.rounded() + 0.5) })
        (Style.bg.blended(withFraction: light, of: Style.number) ?? Style.bg).setFill(); path.fill(); ink.setStroke(); path.lineWidth = 1; path.stroke()
        ink.setFill()
        if name == "door" { NSRect(x: at(10, 0).x, y: m.y, width: 3, height: 3).fill() }
        if name == "cat" { for x in [5.0, 9.5] { NSRect(x: at(x, 0).x, y: m.y, width: 3, height: 3).fill() } }
        if light > 0 {                                                   // rays, longer the more light there is
            let rays = NSBezierPath(); rays.lineWidth = 1; Style.number.setStroke()
            for i in 0..<16 { let a = CGFloat(i) * .pi / 8, from = Self.shape * 0.75, to = from + light * Self.shape * 0.75; rays.move(to: NSPoint(x: m.x + cos(a) * from, y: m.y + sin(a) * from)); rays.line(to: NSPoint(x: m.x + cos(a) * to, y: m.y + sin(a) * to)) }
            rays.stroke()
        }
        func write(_ text: String, _ font: NSFont, _ color: NSColor, _ y: CGFloat) {      // in the middle, and never over the edge
            let w = min(Style.width(text, font), chosen ? bounds.width - 4 * Style.gap : 4 * Style.row), r = NSRect(x: max(2 * Style.gap, min(bounds.width - 2 * Style.gap - w, m.x - w / 2)).rounded(), y: y, width: w, height: 16)
            if w > 0 { Style.bg.setFill(); r.insetBy(dx: -2, dy: 0).fill(); Style.draw(text, font, color, x: r.minX, in: r, most: w) }
        }
        write(o.text, Style.word, Style.text, m.y - Self.shape / 2 - 22)
        write(o.called, chosen ? Style.name : Style.word, chosen ? Style.product : ink, m.y + Self.shape / 2 + 4)
        if o.held {                                                      // two lines, as on a button for a pause. They go where the name ends
            let font = chosen ? Style.name : Style.word, right = min(bounds.width - 2 * Style.gap, m.x + min(Style.width(o.called, font), 4 * Style.row) / 2)
            (chosen ? Style.product : ink).setFill()
            for x in [5.0, 9.0] { NSRect(x: right.rounded() + x, y: m.y + Self.shape / 2 + 8, width: 1, height: 8).fill() }
        }
        if chosen { Style.frame(NSRect(x: m.x - 22, y: m.y - 20, width: 44, height: 40).integral, Style.product) }
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill(); Style.frame(bounds.insetBy(dx: Style.gap, dy: Style.gap), Style.line)
        for row in seen.rows[picked ?? 0] ?? [] {                        // from the picked one to each that it holds
            guard let a = seen.object(picked), let b = seen.object(row.holds) else { continue }
            let p = spot(a.x, a.y), q = spot(b.x, b.y), wire = NSBezierPath(); Style.product.setStroke(); wire.lineWidth = 1
            wire.move(to: p); wire.curve(to: q, controlPoint1: NSPoint(x: p.x, y: (p.y + q.y) / 2 + 40), controlPoint2: NSPoint(x: q.x, y: (p.y + q.y) / 2 + 40)); wire.stroke()
        }
        order.forEach(draw)
    }
}

/// A value to type. A number can be dragged too
private final class Field: Flipped, NSTextFieldDelegate {
    private static let step: CGFloat = 4                                 // points of the mouse for 1. Chosen 2026-12-26
    let box = NSTextField(), hint: Control
    private let number: Bool, sends: Bool                                // sends: only with return, and the text stays
    var least: Double?, most: Double?                                    // so far it can be dragged: what its setting allows
    private var typed = false, from: (x: CGFloat, value: Double)?, dragged = false
    var give: (String) -> Void = { _ in }, leave: (Int) -> Void = { _ in }      // leave: to the next one, back, or 0: stay with the keys here
    var changed: () -> Void = {}, key: (Selector) -> Bool = { _ in false }

    init(_ name: String, _ hint: String, number: Bool = false, sends: Bool = false) {
        self.number = number; self.sends = sends; self.hint = Control(.word, name, hint: hint); super.init(frame: .zero)
        box.isBordered = false; box.drawsBackground = false; box.textColor = Style.bone; box.font = Style.numbers; box.focusRingType = .none
        box.cell?.isScrollable = true; box.cell?.wraps = false; box.delegate = self; box.setAccessibilityLabel(name); addSubview(box)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
    }
    required init?(coder: NSCoder) { fatalError() }
    private(set) var typing = false                                      // the editor is still there while the typing ends, so that one isn't asked
    func show(_ text: String) { if !typing && box.stringValue != text { box.stringValue = text } }
    func edit() {
        window?.makeFirstResponder(box); typing = true; typed = false; needsDisplay = true
        if let e = box.currentEditor() as? NSTextView { e.plain(); e.drawsBackground = false }; box.currentEditor()?.selectAll(nil); Control.onHover(hint); changed()
    }
    override func layout() { super.layout(); box.frame = NSRect(x: 4, y: 4, width: max(0, bounds.width - 8), height: bounds.height - 6) }
    override func draw(_ dirty: NSRect) { Style.frame(bounds, typing || from != nil ? Style.product : Style.rule) }
    override func hitTest(_ p: NSPoint) -> NSView? { let v = super.hitTest(p); return v != nil && !typing ? self : v }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func resetCursorRects() { addCursorRect(bounds, cursor: number ? .resizeLeftRight : .iBeam) }
    override func mouseEntered(with e: NSEvent) { Control.onHover(hint) }
    override func mouseExited(with e: NSEvent) { Control.onHover(nil) }
    override func viewWillMove(toWindow w: NSWindow?) { if w == nil { Control.onHover(nil) } }
    override func mouseDown(with e: NSEvent) { leave(0); from = (e.locationInWindow.x, Double(box.stringValue) ?? 0); dragged = false; needsDisplay = true }
    override func mouseDragged(with e: NSEvent) {
        guard number, let from else { return }
        let by = Double(((e.locationInWindow.x - from.x) / Self.step).rounded()); dragged = dragged || by != 0
        if dragged { let v = min(most ?? .infinity, max(least ?? -.infinity, from.value + by)); give(v == v.rounded() ? "\(Int(v))" : "\(v)") }
    }
    override func mouseUp(with e: NSEvent) { from = nil; if dragged { needsDisplay = true } else { edit() } }
    func controlTextDidChange(_ n: Notification) { typed = true; changed() }
    func take(_ text: String) { box.currentEditor()?.string = text; box.currentEditor()?.selectedRange = NSRange(location: (text as NSString).length, length: 0); changed() }
    func controlTextDidEndEditing(_ n: Notification) { typing = false; needsDisplay = true; changed(); if typed && !sends { typed = false; give(box.stringValue) } }
    func control(_ c: NSControl, textView: NSTextView, doCommandBy what: Selector) -> Bool {
        if key(what) { return true }
        switch what {
        case #selector(NSResponder.insertNewline(_:)): if sends { give(box.stringValue); textView.selectAll(nil) } else { leave(0) }
        case #selector(NSResponder.cancelOperation(_:)): typed = false; leave(0)
        case #selector(NSResponder.insertTab(_:)): leave(1)
        case #selector(NSResponder.insertBacktab(_:)): leave(-1)
        default: return false
        }
        return true
    }
}

/// One line of the card: the name, its value as something to change, and of which kind it is
private final class CardRow: Flipped {
    let value: NSView?, row: Seen.Row, of: Int                           // no view: it can't be changed here. of: the number of the object
    private(set) var now: Seen.Row { didSet { needsDisplay = true } }
    init(_ row: Seen.Row, _ value: NSView?, of: Int) { self.row = row; self.of = of; now = row; self.value = value; super.init(frame: .zero); value.map(addSubview); show(row) }
    required init?(coder: NSCoder) { fatalError() }
    func show(_ new: Seen.Row) {
        if new != now { now = new }
        (value as? Field)?.show(new.value)
        if let c = value as? Control { c.title = row.kind == "thing" && new.holds == 0 && new.value == "nothing" ? "nothing yet: pick one" : new.value }
    }
    private static let left: CGFloat = 130, right: CGFloat = 124          // for the names, and for `yes or no, set here`
    private var long: Bool { Style.width(row.name, Style.word) > Self.left - Style.pad - Style.gap }      // then the name has a line of its own
    var high: CGFloat { long ? 2 * Style.row : Style.row }
    private var middle: NSRect { NSRect(x: Self.left, y: high - Style.row + 1, width: max(0, bounds.width - Self.left - Self.right), height: Style.control) }
    override func layout() { super.layout(); value?.frame = middle }
    override func draw(_ dirty: NSRect) {
        let line = NSRect(x: 0, y: high - Style.row, width: bounds.width, height: Style.row)
        Style.draw(row.name, Style.word, Style.bone, x: Style.pad, in: NSRect(x: 0, y: 0, width: bounds.width, height: Style.row), most: bounds.width - 2 * Style.pad)
        if value == nil { Style.draw(now.value, Style.numbers, Style.dim, x: middle.minX + 4, in: line, most: middle.width - 4) }
        Style.draw((row.kind.isEmpty ? "can't be told" : row.kind) + (now.own ? ", set here" : ""), Style.word, now.own ? Style.bone : Style.dim, x: middle.maxX + Style.gap, in: line)
    }
}

/// A list to choose from, over everything else. A click beside it closes it
private final class Choices: Flipped {
    let rows: [Control], close: () -> Void
    private let scroll: NSScrollView, inside = Flipped(), under: NSRect
    private var at = 0
    init(_ names: [String], on: Int?, under: NSRect, close: @escaping () -> Void, take: @escaping (Int) -> Void) {
        self.under = under; self.close = close; scroll = scroller(inside)
        rows = names.indices.map { i in Control(.row, names[i], hint: "return or a click takes it.") { close(); take(i) } }
        super.init(frame: .zero); addSubview(scroll)
        for (i, r) in rows.enumerated() { r.marked = on != nil; r.on = i == on; inside.addSubview(r) }
        at = on ?? 0
    }
    required init?(coder: NSCoder) { fatalError() }
    func go(_ by: Int) { rows[at].hover(false); at = max(0, min(rows.count - 1, at + by)); rows[at].hover(true); rows[at].scrollToVisible(rows[at].bounds) }
    func take() { rows[at].press() }
    override func layout() {
        super.layout()
        let all = CGFloat(rows.count) * Style.row, below = bounds.height - under.maxY - Style.pad, above = under.minY - Style.pad, down = below >= min(all, above), high = min(all, down ? below : above)
        scroll.frame = NSRect(x: under.minX + 1, y: down ? under.maxY + 1 : under.minY - high - 1, width: under.width - 2, height: high)
        inside.frame = NSRect(x: 0, y: 0, width: scroll.frame.width, height: all)
        for (i, r) in rows.enumerated() { r.frame = NSRect(x: 0, y: CGFloat(i) * Style.row, width: scroll.frame.width, height: Style.row) }
        needsDisplay = true
    }
    override func draw(_ dirty: NSRect) { let r = scroll.frame.insetBy(dx: -1, dy: -1); Style.bg.setFill(); r.fill(); Style.frame(r, Style.product) }
    override func mouseDown(with e: NSEvent) { close() }
}

final class SceneView: Flipped, Pane {
    var view: NSView { self }
    let size = NSSize(width: 440, height: 560)                           // the room, and a card of five rows
    var send: (String) -> Void = { _ in }
    private var wrong: String?                                           // what went wrong in the program, until somebody does something
    private var seen = Seen([]), fresh = true, picked: Int?, rows: [CardRow] = [], list: Choices?, at = 0, mark = KeysFrame()      // fresh: the first one is picked by itself. at: which stop has the keys
    private let room = Room(), title = Strip(""), inside = Flipped(), scroll: NSScrollView
    private let offered = WordList()                                     // the words for `tell`, in the list that comes while one types a program
    private let tell = Field("tell it", "a word that its lines teach, with its values. tab takes one from the list, and return sends it.", sends: true)
    private lazy var add = Control(.box, "add", hint: "brings one more into the room: any thing of your program.") { [weak self] in self?.chooseKind() }
    private lazy var take = Control(.box, "take away", hint: "the picked one leaves the room.") { [weak self] in self.map { $0.send("take \($0.picked ?? 0)") } }

    private static let stands = "it stands still in the middle of its lines, and all others go on."
    private lazy var hold = Control(.box, "hold", hint: Self.stands) { [weak self] in self.map { me in if let o = me.seen.object(me.picked) { me.wrong = nil; me.send("hold \(o.number) \(o.held ? "no" : "yes")") } } }

    init() {
        scroll = scroller(inside); super.init(frame: .zero)
        [room, title, scroll, tell, add, take, hold].forEach(addSubview)
        room.pick = { [weak self] in self?.pick($0) }
        room.move = { [weak self] n, x, y in self?.send("move \(n) \(Int(x)) \(Int(y))") }
        tell.give = { [weak self] text in self.map { if let n = $0.picked { $0.wrong = nil; $0.send("do \(n) " + Run.written(text)) } } }
        tell.changed = { [weak self] in self?.offer() }; tell.key = { [weak self] in self?.offeredKey($0) ?? false }
        offered.take = { [weak self] row in self.map { me in me.tell.take(row.name + (row.example == row.name ? "" : " ")) } }
        tell.leave = { [weak self] by in self.map { $0.leave($0.tell, by) } }
    }
    required init?(coder: NSCoder) { fatalError() }

    // what the app tells
    func lines(_ lines: [String]) {
        guard lines.contains(where: { $0.hasPrefix("object ") }) || !seen.objects.isEmpty else { return }
        let new = Seen(lines)
        room.hold()
        for l in lines {
            if l == "changed" { wrong = nil; needsDisplay = true }       // a card is another one: what was told says nothing any more
            if l.hasPrefix("problem ") { let p = l.split(separator: " ", maxSplits: 2); wrong = "line \(p[1]): " + Run.plain(p[2]); needsDisplay = true }
        }
        if new == seen { return }
        seen = new; room.seen = new
        if fresh { fresh = false; pick(new.objects.first?.number) } else if new.object(picked) == nil { pick(nil) } else { refresh() }
    }
    func loaded() { wrong = nil; needsDisplay = true }
    func again() { fresh = true; loaded() }                                        // another room, with the numbers from 1 on
    func stop() {}

    // the card
    private func pick(_ number: Int?) { if number != picked { closeList(); tell.box.stringValue = ""; wrong = nil }; picked = number; room.picked = number; refresh() }
    private func refresh() {
        let its = seen.rows[picked ?? 0] ?? [], object = seen.object(picked)
        if its.count != rows.count || zip(its, rows).contains(where: { $0.name != $1.row.name || $0.kind != $1.row.kind || $0.from != $1.row.from || $0.to != $1.row.to || $1.of != picked }) {
            closeList(); rows.forEach { $0.removeFromSuperview() }
            rows = its.map { CardRow($0, value(picked!, $0), of: picked!) }; rows.forEach(inside.addSubview); at = min(at, stops.count - 1); needsLayout = true
        }
        zip(rows, its).forEach { $0.show($1) }
        let held = object?.there == true && object?.held == true
        if held != (hold.title == "go on") {
            hold.title = held ? "go on" : "hold"; hold.hint = held ? "it goes on from where it was." : Self.stands; needsLayout = true
            if hold.hovered { Control.onHover(hold) }
        }
        title.title = object?.called ?? "no card"; title.status = object.map { $0.there ? "" : "no lines in the program" } ?? ""
        scroll.isHidden = object == nil; tell.isHidden = object?.there != true; take.enabled = object != nil; hold.enabled = object?.there == true; add.enabled = !seen.kinds.isEmpty; needsDisplay = true
    }
    private func value(_ of: Int, _ row: Seen.Row) -> NSView? {          // what one changes it with
        func give(_ text: String) { send("card \(of) \(row.name) " + Run.written(text)) }
        switch row.kind {
        case "number", "text":
            let f = Field(row.name, row.kind == "number" ? "pull to the side, or click and type a number." : "click and type. return takes it.", number: row.kind == "number")
            f.least = row.from; f.most = row.to
            f.give = give; f.leave = { [weak self, weak f] by in if let f { self?.leave(f, by) } }
            return f
        case "yes or no":
            let c = Control(.box, "", hint: "a click turns it to the other one."); c.action = { [weak c] in give(c?.title == "yes" ? "no" : "yes") }
            return c
        case "thing":
            let c = Control(.box, "", hint: "a click shows all that \(row.name) can be."); c.clipsToBounds = true
            c.action = { [weak self, weak c] in
                guard let self, let c else { return }
                let all = seen.objects.filter(\.there), now = seen.rows[of]?.first { $0.name == row.name }?.holds
                open(["nothing"] + all.map(\.called), on: all.firstIndex { $0.number == now }.map { $0 + 1 } ?? 0, under: c) { give($0 == 0 ? "nothing" : "\(all[$0 - 1].number)") }
            }
            return c
        default: return nil
        }
    }
    /// the words that begin as what stands there. None once there is a space: then come values, and only the program knows which
    private func offer() {
        let e = tell.box.currentEditor(), all = (e?.string ?? "") as NSString, chosen = e?.selectedRange ?? NSRange()      // what is chosen goes with the next letter
        let text = all.substring(to: chosen.location), fits = tell.typing && NSMaxRange(chosen) == all.length ? (seen.words[picked ?? 0] ?? []).filter { $0.name.hasPrefix(text) } : []
        guard !fits.isEmpty, let root = window?.contentView else { return offered.removeFromSuperview() }
        offered.show(fits, 0); root.addSubview(offered)
        offered.place(line: tell.convert(tell.bounds, to: root), x: tell.convert(tell.bounds, to: root).minX, room: convert(bounds, to: root))
    }
    private func offeredKey(_ what: Selector) -> Bool {
        guard offered.superview != nil else { return false }
        switch what {
        case #selector(NSResponder.insertTab(_:)): offered.take(offered.rows[offered.chosen].row)
        case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.moveUp(_:)): offered.choose(offered.chosen + (what == #selector(NSResponder.moveDown(_:)) ? 1 : -1))
        case #selector(NSResponder.cancelOperation(_:)): offered.removeFromSuperview()
        case #selector(NSResponder.insertNewline(_:)): offered.removeFromSuperview(); return false
        default: return false
        }
        return true
    }
    private func chooseKind() { let all = seen.kinds; open(all, on: nil, under: add) { [weak self] in self?.send("add " + all[$0]) } }
    private func open(_ names: [String], on: Int?, under c: NSView, take: @escaping (Int) -> Void) {
        closeList()
        var r = c.convert(c.bounds, to: self); r.size.width = max(r.width, 5 * Style.row)      // wide enough for a name
        let l = Choices(names, on: on, under: r, close: { [weak self] in self?.closeList() }, take: take)
        l.frame = bounds; addSubview(l); list = l; window?.makeFirstResponder(self); l.layoutSubtreeIfNeeded(); l.go(0)
    }
    private func closeList() { list?.removeFromSuperview(); list = nil }

    // the keys: tab goes from one stop to the next, and what has them is in a frame
    private var stops: [NSView] { [room] + rows.compactMap(\.value) + (tell.isHidden ? [] : [tell]) + [add, take, hold].filter(\.enabled) }
    private func go(_ to: Int) {
        let all = stops; at = (to + all.count) % all.count
        let v = all[at]; mark.removeFromSuperview(); v.scrollToVisible(v.bounds)
        if let f = v as? Field { return f.edit() }
        window?.makeFirstResponder(self); mark.frame = v.bounds; v.addSubview(mark); Control.onHover(v as? Control ?? room.hint)
    }
    private func leave(_ f: Field, _ by: Int) { at = stops.firstIndex(of: f) ?? 0; if by == 0 { window?.makeFirstResponder(self) } else { go(at + by) } }
    override var acceptsFirstResponder: Bool { true }
    override func resignFirstResponder() -> Bool { mark.removeFromSuperview(); Control.onHover(nil); at = 0; return super.resignFirstResponder() }
    override func mouseDown(with event: NSEvent) { at = 0; mark.removeFromSuperview(); window?.makeFirstResponder(self) }
    override func keyDown(with e: NSEvent) {
        if e.modifierFlags.contains(.command) { return super.keyDown(with: e) }
        let arrows: [UInt16: (Double, Double)] = [123: (-1, 0), 124: (1, 0), 125: (0, 1), 126: (0, -1)], ok = [36, 49, 76].contains(e.keyCode)      // return, space, enter
        if let list {
            if let a = arrows[e.keyCode] { list.go(Int(a.0 + a.1)) } else if ok { list.take() } else if e.keyCode == 53 || e.keyCode == 48 { closeList() }
        } else if e.keyCode == 48 { go(e.modifierFlags.contains(.shift) ? at - 1 : mark.superview == nil && at == 0 ? 0 : at + 1) }
        else if e.keyCode == 53 { super.keyDown(with: e) }               // the window gives the keys to the text
        else if at > 0 { if ok { (stops[min(at, stops.count - 1)] as? Control)?.press() } }
        else if ok, let i = seen.objects.firstIndex(where: { $0.number == picked }) { pick(seen.objects[(i + 1) % seen.objects.count].number) }      // in the room: the next one
        else if let a = arrows[e.keyCode], let o = seen.object(picked) { room.move(o.number, max(0, min(400, o.x + 10 * a.0)), max(0, min(300, o.y + 10 * a.1))) }
        else { super.keyDown(with: e) }
    }

    private var said: NSRect { NSRect(x: Style.pad, y: tell.frame.maxY + Style.gap, width: bounds.width - 2 * Style.pad, height: 2 * Style.pageLine) }      // two lines of an answer
    override func layout() {
        super.layout()
        let foot = Style.pad + Style.control + Style.gap, low = foot + 2 * Style.pageLine + Style.gap + Style.control + Style.gap      // the buttons, the answer, and the field above
        room.frame = NSRect(x: 0, y: 0, width: bounds.width, height: (bounds.height * 0.52).rounded())      // so a card of five rows has room at the least size
        title.frame = NSRect(x: 0, y: room.frame.maxY, width: bounds.width, height: Style.strip)
        scroll.frame = NSRect(x: 0, y: title.frame.maxY + Style.gap, width: bounds.width, height: max(0, bounds.height - low - title.frame.maxY - 2 * Style.gap))
        var y: CGFloat = 0
        for r in rows { r.frame = NSRect(x: 0, y: y, width: bounds.width, height: r.high); y += r.high }
        inside.setFrameSize(NSSize(width: bounds.width, height: max(scroll.frame.height, y)))
        let x = Style.pad + Style.width("tell it", Style.word) + Style.pad
        tell.frame = NSRect(x: x, y: bounds.height - low, width: bounds.width - x - Style.pad, height: Style.control)
        add.frame = NSRect(x: Style.pad, y: bounds.height - foot + Style.gap, width: add.wide, height: Style.control)
        take.frame = NSRect(x: add.frame.maxX + Style.gap, y: add.frame.minY, width: take.wide, height: Style.control)
        hold.frame = NSRect(x: take.frame.maxX + Style.gap, y: add.frame.minY, width: hold.wide, height: Style.control)
        list?.frame = bounds; needsDisplay = true
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        if !tell.isHidden { Style.draw("tell it", Style.word, Style.bone, x: Style.pad, in: tell.frame) }
        if picked == nil { Style.draw("click a thing in the room, and its card comes here.", Style.word, Style.dim, x: Style.pad, in: NSRect(x: 0, y: scroll.frame.minY, width: bounds.width, height: Style.row)) }
        let answer = seen.answer?.number == picked ? seen.answer : nil
        let text = NSAttributedString(string: (wrong ?? answer?.text ?? "").replacingOccurrences(of: "`", with: ""), attributes: [.font: Style.word, .foregroundColor: wrong == nil && answer?.right != false ? Style.dim : Style.rec])
        text.draw(with: said, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }

    // it tries itself: clicks and keys go through the window, as a person's do
    private func click(_ v: NSView, _ at: NSPoint? = nil, to: NSPoint? = nil) {
        let from = at ?? NSPoint(x: v.bounds.midX, y: v.bounds.midY)
        window!.sendEvent(mouse(.leftMouseDown, from, in: v))
        if let to { for i in 1...4 { let s = CGFloat(i) / 4; window!.sendEvent(mouse(.leftMouseDragged, NSPoint(x: from.x + (to.x - from.x) * s, y: from.y + (to.y - from.y) * s), in: v)); pause(0.03) } }
        window!.sendEvent(mouse(.leftMouseUp, to ?? from, in: v)); pause(0.1)
    }
    private func type(_ text: String) { window!.firstResponder?.insertText(text); press(.keyDown, 36, "\r"); pause(0.1) }
    private func row(_ name: String) -> CardRow? { rows.first { $0.row.name == name } }
    private func called(_ name: String) -> Seen.Object? { seen.objects.first { $0.called == name } }
    private func click(object name: String, to: NSPoint? = nil) { if let o = called(name) { click(room, room.spot(o.x, o.y), to: to) } }
    private func choose(_ name: String) { if let r = list?.rows.first(where: { $0.title == name }) { r.scrollToVisible(r.bounds); click(r) } }
    private var lights: String { seen.objects.filter { $0.called.hasPrefix("lamp") }.map { "\($0.light)" }.joined(separator: " ") }
    func check(_ folder: URL) -> [String] {
        let shell = delegate.shell!, first = shell.editor.string
        var r: [String] = []
        func put(_ name: String, _ why: @autoclosure () -> String = "it isn't", _ ok: () -> Bool) { r.append(result(name, until(2, ok), why())) }
        func look(_ name: String) { pause(0.1); picture(shell.root, "5 \(r.count) \(name)", folder) }
        func changed(_ from: String, _ to: String) -> String { first.replacingOccurrences(of: from, with: to) }

        put("begins with the first one picked", title.title) { self.title.title == "door 1" && self.rows.count == 5 }; look("at the start")
        click(object: "lamp 3", to: room.spot(300, 30))
        put("a lamp is dragged, and picked", "\(String(describing: called("lamp 3")))") { self.called("lamp 3")?.x == 300 && self.called("lamp 3")?.y == 30 && self.title.title == "lamp 3" }; look("a lamp is dragged")
        click(object: "cat 1", to: room.spot(200, 150)); click(object: "door 1")
        put("a door is picked", title.title) { self.title.title == "door 1" }
        click(tell); type("unlock \"gold\""); put("with nothing picked it is told, here and on its line", wrong ?? "") { self.wrong?.contains("my_lamp") == true && shell.editor.messages.count == 1 }; look("nothing was picked")
        click(row("my_lamp")!.value!); put("a list of all there are", "\(list?.rows.map(\.title) ?? [])") { self.list?.rows.map(\.title) == ["nothing", "door 1", "lamp 1", "lamp 2", "lamp 3", "door 2", "cat 1"] }; look("the list")
        choose("lamp 2"); put("the second lamp is picked", row("my_lamp")?.now.value ?? "") { self.row("my_lamp")?.now.holds == 3 && self.list == nil }; look("a lamp for the door")
        put("and what was told goes", "\(shell.editor.messages.map(\.view.text)), \(wrong ?? "")") { shell.editor.messages.isEmpty && self.wrong == nil }
        click(tell); put("the words of the door are offered") { self.offered.superview != nil && self.offered.rows.map(\.row.name) == ["unlock"] }; look("the words of a door")
        press(.keyDown, 53, "\u{1B}"); pause(0.05); put("escape closes the list") { self.offered.superview == nil && self.tell.typing }
        window!.firstResponder?.insertText("u"); pause(0.05); press(.keyDown, 48, "\t"); put("tab takes one", tell.box.stringValue) { self.tell.typing && self.tell.box.currentEditor()?.string == "unlock " && self.offered.superview == nil }
        (tell.box.currentEditor() as? NSTextView)?.selectAll(nil); type("unlock \"gold\"")
        put("only that lamp gets light, and only that door opens", lights) { self.lights == "1.0 10.0 1.0" && self.called("door 1")?.text == "open" && self.called("door 2")?.text == "closed" }
        put("and it is answered", "\(String(describing: seen.answer))") { self.seen.answer?.right == true }; look("unlocked")
        click(tell); type("unlok \"gold\""); put("a wrong word is told", "\(String(describing: seen.answer))") { self.seen.answer?.text.contains("Did you mean `unlock`") == true }; look("a wrong word")
        click(object: "lamp 1"); click(row("flicker")!.value!)
        put("a click turns yes and no", lights) { self.row("flicker")?.now.value == "yes" && self.called("lamp 1")?.light == 9 }; look("it flickers")
        click(row("flicker")!.value!); click(object: "lamp 3")
        let light = row("light")!.value!; click(light, NSPoint(x: 20, y: 9), to: NSPoint(x: 40, y: 9))
        put("a number is dragged", lights) { self.called("lamp 3")?.light == 6 && self.row("light")?.now.own == true }
        click(light, NSPoint(x: 20, y: 9), to: NSPoint(x: 220, y: 9)); put("it stops at the most", "\(lights), \(String(describing: seen.answer))") { self.called("lamp 3")?.light == 10 && self.seen.answer?.right != false }; look("at the most")
        click(light, NSPoint(x: 120, y: 9), to: NSPoint(x: 20, y: 9)); put("and at the least", lights) { self.called("lamp 3")?.light == 0 && self.seen.answer?.right != false }
        click(light); type("4"); put("and typed", lights) { self.called("lamp 3")?.light == 4 }
        click(light); type("40"); put("too much is told, and nothing changes", "\(String(describing: seen.answer))") { self.seen.answer?.right == false && self.called("lamp 3")?.light == 4 }; look("too much")

        save(changed("light = 1\n  flicker", "light = 2\n  flicker"))
        put("other lines: all lamps are there, and one has its own light", lights) { self.lights.hasPrefix("2.0") && self.lights.hasSuffix("4.0") && self.seen.objects.count == 6 && self.called("lamp 3")?.x == 300 }
        save(changed("speed = 1", "speed = 1 1")); put("a slip leaves all as it is") { !shell.editor.messages.isEmpty && self.seen.objects.count == 6 && self.lights.hasPrefix("2.0") && self.lights.hasSuffix("4.0") }; look("a slip")
        save(changed("\nlamp", "\nlanp")); put("without lines a lamp is gray", lights) { self.called("lamp 3")?.there == false && self.rows.isEmpty }; look("without lines")
        save(first); put("and it comes back with its card", lights) { self.called("lamp 3")?.there == true && self.called("lamp 3")?.light == 4 }

        // lamps that blink, and one of them stands still. Lamp 1 has `flicker` turned off on its card by now, so lamp 3 is the other one
        save(changed("flicker = no", "flicker = yes")); click(object: "lamp 2"); click(hold)
        put("one is held", hold.title) { self.called("lamp 2")?.held == true && self.called("lamp 3")?.held == false && self.hold.title == "go on" }
        let still = called("lamp 2")!.light, other = called("lamp 3")!.light
        put("the others go on", lights) { self.called("lamp 3")!.light != other }
        put("and on, and it doesn't", lights) { self.called("lamp 3")!.light == other && self.called("lamp 2")!.light == still }; look("one is held")
        click(object: "lamp 2", to: room.spot(230, 60)); put("the hand moves a held one") { self.called("lamp 2")?.x == 230 && self.called("lamp 2")?.held == true }
        click(object: "lamp 3"); put("another one has the button to hold it") { self.hold.title == "hold" }; look("the held one isn't picked")
        click(object: "lamp 2"); click(hold); put("let go, it blinks again", lights) { self.called("lamp 2")!.light != still && self.called("lamp 2")?.held == false }
        click(object: "lamp 2", to: room.spot(200, 70)); save(first); click(object: "lamp 3")

        // without a mouse
        window!.makeFirstResponder(self); click(room, NSPoint(x: 8, y: 8)); func tab() { press(.keyDown, 48, "\t"); pause(0.05) }
        press(.keyDown, 49, " "); put("space picks the next one", title.title) { self.title.title == "door 2" }
        press(.keyDown, 123, "\u{F702}"); put("an arrow moves it") { self.called("door 2")?.x == 340 }
        tab(); tab(); put("tab goes to the first value") { self.mark.superview === self.row("my_lamp")?.value }; look("the keys")
        press(.keyDown, 49, " "); for _ in 0..<3 { press(.keyDown, 125, "\u{F701}") }; press(.keyDown, 36, "\r"); put("a thing is picked with keys", row("my_lamp")?.now.value ?? "") { self.row("my_lamp")?.now.value == "lamp 2" }
        tab(); type("silver"); put("a text is typed", row("key")?.now.value ?? "") { self.row("key")?.now.value == "silver" }
        for _ in 0..<4 { tab() }; put("tab goes on to the word") { self.tell.typing }; type("unlock \"silver\"")
        put("and it is told") { self.called("door 2")?.text == "open" }
        tab(); put("then to the buttons") { self.mark.superview === self.add }
        press(.keyDown, 49, " "); press(.keyDown, 125, "\u{F701}"); press(.keyDown, 36, "\r"); put("one more", "\(seen.objects.map(\.called))") { self.called("lamp 4") != nil }
        click(object: "lamp 4"); click(take); put("and away") { self.called("lamp 4") == nil && self.picked == nil }; look("nothing is picked")

        save(first + "\nthe_longest_name_of_a_thing_in_here\n  text = \"a text that is longer than the room above it has\"\n" + (1...20).map { "  how_far_it_goes_to_the_side_each_time_\($0) = \($0 % 4 == 0 ? "nothing" : $0 % 4 == 1 ? "yes" : $0 % 4 == 2 ? "\"a text that goes on and on, for longer than its field\"" : "2.5s")\n" }.joined())
        put("a new thing can be added") { self.seen.kinds.count == 4 }
        for i in 0..<24 { send(i < 23 ? "add lamp" : "add the_longest_name_of_a_thing_in_here"); send("move \(8 + i) \(i % 8 * 57) \(170 + i / 8 * 60)") }
        put("thirty of them", "\(seen.objects.count)") { self.seen.objects.count == 30 }
        if let last = seen.objects.last { click(room, room.spot(last.x, last.y)) }
        put("a card with many rows") { self.rows.count == 23 }; look("much of everything")
        if let last = rows.last(where: { $0.value != nil }) { last.scrollToVisible(last.bounds); layoutSubtreeIfNeeded() }; look("much of everything, below")
        click(object: "door 1"); click(row("my_lamp")!.value!); look("a long list"); choose("lamp 26")
        put("the last one of a long list", row("my_lamp")?.now.value ?? "") { self.row("my_lamp")?.now.value == "lamp 26" }
        shell.startOver(); put("over: the room of the beginning", "\(seen.objects.count)") { self.seen.objects.count == 6 && self.title.title == "door 1" && self.row("my_lamp")?.now.holds == 0 && self.called("lamp 3")?.x == 270 }
        save(first); put("the first program is back") { self.seen.kinds.count == 3 }
        return r
    }
}
func makePane() -> Pane { SceneView() }
