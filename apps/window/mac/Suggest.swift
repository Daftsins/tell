// The words that fit while somebody types: the list under the caret, for every window with an `Editor`. Which words fit, in which order, and when the
// list comes by itself is Tell's answer (`typing.lua` at the top of Tell, a process of its own). Here it is only asked for, drawn and taken from.
import AppKit

/// `typing.lua` as a process. Nobody ever waits for it: an answer comes later, or never
final class Words {
    struct Row: Equatable {
        let kind: String, name: String, help: String, example: String
        /// as it came: for the checks
        var line: String { (["row"] + [kind, name, help].map { Run.written($0).replacingOccurrences(of: " ", with: "\\s") } + [Run.written(example)]).joined(separator: " ") }
    }
    /// from: where the word that is typed begins, in bytes
    struct Answer { let number: Int, from: Int, comes: Bool, rows: [Row] }
    var onAnswer: (Answer) -> Void = { _ in }
    private let lua: URL, folder: URL, app: String, errors: FileHandle
    private var process: Lua?, file: URL?, asked = 0
    private var busy = false, waiting: String?                         // one question is on its way at most, and only the newest one waits
    private var ends = 0                                               // so often it has ended since its last answer
    private static let most = 3                                        // after so many it stays off (chosen 2026-12-25)

    init(resources: URL, app: String, errors: FileHandle) {
        lua = resources.appendingPathComponent("lua"); folder = resources.appendingPathComponent("tell"); self.app = app; self.errors = errors
        start()
    }
    var pid: pid_t? { process?.pid }
    private func start() {
        guard process == nil, ends < Self.most else { return }
        let p = Lua(); busy = false; waiting = nil
        p.onAnswer = { [weak self, weak p] in if let self, self.process === p { self.read($0) } }
        p.onEnd = { [weak self, weak p] in if let self, self.process === p { self.process = nil; self.ends += 1 } }
        do { try p.start(lua, folder, "typing.lua", [app], errors: errors); process = p } catch { ends += 1; return }
        if let file { tell(file) }
    }
    private func tell(_ file: URL) { process?.write("program \(Run.written(file.path))\n") }
    /// the file somebody types in, for what stands beside it
    func program(_ url: URL) { file = url; tell(url) }
    /// what fits in this text, so many bytes behind its start? The answer has the same number
    func ask(_ text: String, _ at: Int) -> Int {
        start(); asked += 1
        let line = "look \(asked) \(at) \(Run.written(text))\n"
        if busy { waiting = line } else if let process { busy = true; process.write(line) }
        return asked
    }
    private func read(_ lines: [String]) {
        ends = 0; busy = false
        if let line = waiting { waiting = nil; busy = true; process?.write(line) }
        var head: [Substring] = [], rows: [Row] = []
        for l in lines {
            let p = l.split(separator: " ", maxSplits: 4, omittingEmptySubsequences: false)
            if p[0] == "list" { head = p } else if p[0] == "row", p.count == 5 { rows.append(Row(kind: String(p[1]), name: Run.plain(p[2]), help: Run.plain(p[3]), example: Run.plain(p[4]))) }
        }
        guard head.count == 4, let number = Int(head[1]), let from = Int(head[2]) else { return }
        onAnswer(Answer(number: number, from: from, comes: head[3] == "yes", rows: rows))
    }
    func end() { process?.kill(); process = nil; ends = Self.most }
}

/// one word: its name, what it does, and an example under that. The chosen one has all of its help
final class WordRow: Flipped {
    let row: Words.Row
    var chosen = false { didSet { if chosen != oldValue { needsDisplay = true } } }
    var take: () -> Void = {}
    private static let column: CGFloat = 80                            // where the help begins, for all names of up to 7 letters: a longer one pushes its own aside. Set by eye, 2026-12-25
    static let under: CGFloat = 4                                      // room under a row, so its two lines belong together. Set by eye, 2026-12-25
    static let least = 2 * Style.pageLine + under
    init(_ row: Words.Row) {
        self.row = row; super.init(frame: .zero)
        setAccessibilityElement(true); setAccessibilityRole(.button)
        setAccessibilityLabel("\(row.name). \(row.help) \(row.example)".replacingOccurrences(of: "`", with: ""))
    }
    required init?(coder: NSCoder) { fatalError() }

    private var color: NSColor {                                       // the one it has in a program
        switch row.kind {
        case "tell": return Style.product
        case "app": return Style.does
        case "thing": return Style.thing
        case "typed": return row.name.hasPrefix("\"") ? Style.text : Style.number
        default: return Style.bone
        }
    }
    private var isTyped: Bool { row.kind == "typed" }
    private func helpStart(_ width: CGFloat) -> CGFloat {              // a very long name leaves the help half of the row
        min(max(Self.column, Style.pad + Style.width(row.name, Style.numbers) + Style.pad), (width / 2).rounded())
    }
    private func help(_ width: CGFloat, cut: Bool) -> NSAttributedString {
        let p = Style.lines(Style.pageLine); if cut { p.lineBreakMode = .byTruncatingTail }
        return Style.rich(row.help, Style.bone, p)
    }
    func height(_ width: CGFloat) -> CGFloat {
        if !chosen { return Self.least }
        let room = NSSize(width: width - helpStart(width) - Style.pad, height: .greatestFiniteMagnitude)
        return ceil(help(width, cut: false).boundingRect(with: room, options: [.usesLineFragmentOrigin]).height) + Style.pageLine + Self.under
    }
    override func draw(_ dirty: NSRect) {
        (chosen ? Style.line : Style.bg).setFill(); bounds.fill()
        let x = helpStart(bounds.width), wide = bounds.width - x - Style.pad, last = bounds.height - Self.under - Style.pageLine
        func line(_ text: String, _ color: NSColor, _ x: CGFloat, _ y: CGFloat, _ most: CGFloat) {
            let p = Style.lines(Style.pageLine); p.lineBreakMode = .byTruncatingTail
            NSAttributedString(string: text, attributes: [.font: Style.numbers, .ligature: 0, .foregroundColor: color, .paragraphStyle: p])
                .draw(with: NSRect(x: x, y: y, width: most, height: Style.pageLine), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        }
        line(row.name, color, Style.pad, 0, x - 2 * Style.pad)
        if isTyped {                                                   // no word but a value, for you to type another one: it has a line under it, like a gap to fill in
            color.setFill(); NSRect(x: Style.pad, y: Style.pageLine, width: min(Style.width(row.name, Style.numbers), x - 2 * Style.pad), height: 1).fill()
        }
        help(bounds.width, cut: !chosen).draw(with: NSRect(x: x, y: 0, width: wide, height: last), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        line(row.example, chosen ? Style.bone : Style.dim, x, last, wide)      // `dim` on `line` has a contrast of 3.4 to 1, too little to read
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .arrow) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func mouseDown(with e: NSEvent) {}
    override func mouseUp(with e: NSEvent) { if bounds.contains(convert(e.locationInWindow, from: nil)) { take() } }
    override func accessibilityPerformPress() -> Bool { take(); return true }
}

/// at the right edge of a list that goes on: as high as the part that is seen, and where that part is. It only shows, a click goes to the row under it
final class PlaceBar: Flipped {
    static let wide: CGFloat = 3, off: CGFloat = 3                     // its width, and how far it is from the frame. Set by eye, 2026-12-25
    override func draw(_ dirty: NSRect) { Style.dim.setFill(); bounds.fill() }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
}

/// The rows in their frame. It lies on top of everything in the window, and never has the keys
final class WordList: Flipped {
    private(set) var rows: [WordRow] = [], chosen = 0
    var take: (Words.Row) -> Void = { _ in }
    let scroll: NSScrollView, bar = PlaceBar()
    private let inside = Flipped()
    private var watching: NSObjectProtocol?
    private static let wide: CGFloat = 380, seen = 5, more: CGFloat = 3 // rows seen at once, and the lines the longest help has beside its first one at this width
    /// as high as it can get. Where it stands goes by that, so it stays on its side of the line while it gets shorter
    private static let full = CGFloat(seen) * WordRow.least + more * Style.pageLine + 2

    init() {
        scroll = scroller(inside); super.init(frame: .zero); addSubview(scroll); addSubview(bar)
        // the Mac's own bar comes and goes by itself. This one stands there as long as there is more
        scroll.hasVerticalScroller = false; scroll.verticalScrollElasticity = .none
        watching = NotificationCenter.default.addObserver(forName: NSView.boundsDidChangeNotification, object: scroll.contentView, queue: nil) { [weak self] _ in self?.placeBar() }
        setAccessibilityElement(true); setAccessibilityRole(.list); setAccessibilityLabel("words that fit here")
    }
    required init?(coder: NSCoder) { fatalError() }
    deinit { watching.map(NotificationCenter.default.removeObserver) }
    override func draw(_ dirty: NSRect) { Style.bg.setFill(); bounds.fill(); Style.frame(bounds, Style.bone) }
    /// there are more rows than one sees
    var goesOn: Bool { inside.frame.height > scroll.frame.height + 0.5 }
    private func placeBar() {
        bar.isHidden = !goesOn
        guard goesOn else { return }
        let all = inside.frame.height, seen = scroll.contentView.bounds, room = scroll.frame.insetBy(dx: 0, dy: PlaceBar.off)
        bar.frame = NSRect(x: room.maxX - PlaceBar.off - PlaceBar.wide, y: room.minY + room.height * max(0, seen.minY) / all, width: PlaceBar.wide, height: room.height * seen.height / all)
    }

    func show(_ list: [Words.Row], _ at: Int) {
        if list != rows.map({ $0.row }) {
            rows.forEach { $0.removeFromSuperview() }
            rows = list.map { r in let v = WordRow(r); v.take = { [weak self] in self?.take(r) }; inside.addSubview(v); return v }
        }
        choose(at)
    }
    func choose(_ at: Int) {
        chosen = max(0, min(rows.count - 1, at))
        for (i, r) in rows.enumerated() { r.chosen = i == chosen }
    }
    /// line: the whole line somebody types in, x: where its word begins, room: where the list may stand
    func place(line: NSRect, x: CGFloat, room: NSRect) {
        guard !rows.isEmpty else { return }
        let width = min(Self.wide, room.width), below = room.maxY - line.maxY, above = line.minY - room.minY
        let isBelow = below >= Self.full || below >= above
        var y: CGFloat = 0
        for r in rows { let h = r.height(width - 2); r.frame = NSRect(x: 0, y: y, width: width - 2, height: h); y += h }
        let extra = rows[chosen].frame.height - WordRow.least
        let tall = max(0, min(CGFloat(min(rows.count, Self.seen)) * WordRow.least + extra + 2, isBelow ? below : above)).rounded(.down)
        inside.frame = NSRect(x: 0, y: 0, width: width - 2, height: y)
        frame = NSRect(x: max(room.minX, min(x, room.maxX - width)).rounded(), y: isBelow ? line.maxY : line.minY - tall, width: width, height: tall)
        scroll.frame = bounds.insetBy(dx: 1, dy: 1)
        inside.scrollToVisible(rows[chosen].frame); placeBar()
        needsDisplay = true
    }
}

/// what brings the list, narrows it, takes from it and closes it
final class Suggest {
    private static let keys = "tab takes it. up and down choose. escape closes."
    let words: Words, list = WordList()
    var onChange: () -> Void = {}                                      // it opened or closed, or its hint is another one
    /// for the hint line: which row it is, if there are more than one sees, and the keys
    var hint: String { (list.goesOn ? "\(list.chosen + 1) of \(list.rows.count). " : "") + Self.keys }
    private var told = ""                                              // the hint when it was last told
    private unowned let editor: Editor
    private var wanted: (number: Int, byKey: Bool)?                    // the question whose answer would be shown now
    private var caret = 0                                              // where it was then
    private var from = 0, byKey = false, moved = false                 // of the open list: where its word begins, whether somebody asked for it, whether another row was chosen
    private var away: Int?                                             // escape closed it for the word that begins there
    private var watching: [NSObjectProtocol] = []

    init(_ editor: Editor, _ words: Words) {
        self.editor = editor; self.words = words
        words.onAnswer = { [weak self] in self?.answer($0) }
        list.take = { [weak self] in self?.take($0) }
        func close(_ name: Notification.Name, _ of: AnyObject?, _ when: @escaping (Notification) -> Bool = { _ in true }) {
            watching.append(NotificationCenter.default.addObserver(forName: name, object: of, queue: nil) { [weak self] n in
                if let self, !self.editor.types, when(n) { self.close() }
            })
        }
        close(NSView.boundsDidChangeNotification, editor.enclosingScrollView?.contentView)
        close(NSMenu.didBeginTrackingNotification, nil)
        close(NSWindow.didResignKeyNotification, nil) { [weak self] n in n.object as? NSWindow === self?.editor.window }
    }
    deinit { watching.forEach(NotificationCenter.default.removeObserver) }
    var isOpen: Bool { list.superview != nil }
    var waits: Bool { wanted != nil }                                  // for an answer: for the checks

    // asking
    func ask(byKey: Bool) {
        let at = editor.selectedRange()
        guard at.length == 0, !editor.hasMarkedText() else { return }
        let text = editor.string; caret = at.location
        wanted = (words.ask(text, (text as NSString).substring(to: at.location).utf8.count), byKey)
    }
    private func answer(_ a: Words.Answer) {
        guard let w = wanted, w.number == a.number else { return }     // about another text or another place
        wanted = nil
        let begins = String(decoding: editor.string.utf8.prefix(a.from), as: UTF8.self).utf16.count
        let stays = isOpen && byKey && begins == from                  // somebody asked for it, and types on in the same word
        if begins != away { away = nil }
        guard !a.rows.isEmpty, w.byKey || stays || a.comes && away == nil else { return close() }
        if w.byKey { away = nil }
        byKey = w.byKey || stays
        if begins != from || !isOpen { moved = false }
        from = begins
        show(a.rows)
    }
    private func show(_ rows: [Words.Row]) {
        let old = isOpen && moved ? list.rows[list.chosen].row.name : nil, opens = !isOpen
        list.show(rows, old.flatMap { n in rows.firstIndex { $0.name == n } } ?? 0)
        if opens { editor.window?.contentView?.addSubview(list) }
        if opens { told = "" }
        place()
    }
    func place() {
        guard isOpen, let root = list.superview, let clip = editor.enclosingScrollView?.contentView, let spot = editor.spot(from) else { return }
        list.place(line: editor.convert(spot.line, to: root), x: editor.convert(NSPoint(x: spot.x, y: 0), to: root).x, room: clip.convert(clip.bounds, to: root).insetBy(dx: 1, dy: 1))      // 1: the frame of who has the keys
        if hint != told { told = hint; onChange() }                    // also when it has just opened
    }

    // what somebody does
    /// a letter was typed, or one deleted while the list is open. Until the answer comes the old rows are narrowed
    func typed() {
        let at = editor.selectedRange().location, open = isOpen
        if let a = away, at <= a { away = nil }
        if open {
            let typed = at >= from ? (editor.string as NSString).substring(with: NSRange(location: from, length: at - from)).lowercased() : nil
            let rows = typed.map { t in list.rows.map { $0.row }.filter { $0.name.lowercased().hasPrefix(t) } } ?? []
            if rows.isEmpty { close() } else { show(rows) }
        }
        ask(byKey: false)
    }
    func deleted() {
        if isOpen { typed() } else { wanted = nil; if let a = away, editor.selectedRange().location <= a { away = nil } }
    }
    /// the caret may be somewhere else now
    func looked() { if isOpen || wanted != nil, editor.selectedRange() != NSRange(location: caret, length: 0) { close() } }
    func choose(_ by: Int) { moved = true; list.choose(list.chosen + by); place() }
    func take() { if isOpen { take(list.rows[list.chosen].row) } }
    private func take(_ row: Words.Row) {
        guard isOpen else { return }
        let word = NSRange(location: from, length: caret - from)
        close(); editor.take(row.name, word)
    }
    func escape() { away = from; close() }
    func close() {
        wanted = nil
        guard isOpen else { return }
        list.removeFromSuperview(); byKey = false; told = ""; onChange()
    }
}
