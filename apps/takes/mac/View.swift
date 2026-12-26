// The lines and the buttons of a program: what it says in one step is all there is to show (`lines` in ../words.lua).
import AppKit

/// What one step says. Two that are equal look the same, so nothing has to be drawn
private struct Shown: Equatable {
    struct Button: Equatable { let number: Int, on: Bool, label: String }
    var lines: [String] = [], buttons: [Button] = []

    init(_ all: [String]) {
        for l in all {
            let p = l.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: false)
            if p[0] == "line" { lines.append(Run.plain(l.dropFirst(5))) }
            if p[0] == "button", p.count == 4, let n = Int(p[1]) { buttons.append(Button(number: n, on: p[2] == "on", label: Run.plain(p[3]))) }
        }
    }
}

/// The lines from the top down, and the buttons under them, as wide as it is told and as high as they need
private final class Board: Flipped {
    private static let big = Style.name.withSize(3 * Style.words)      // the first line: read from where one plays
    private static let tall = Style.menuBar, least: CGFloat = 5 * Style.row      // a button: high enough to hit without looking, and wide enough for two words
    private(set) var said = Shown([]), buttons: [Control] = []
    var press: (Int) -> Void = { _ in }

    /// gives whether anything changed
    func show(_ new: Shown) -> Bool {
        if new == said { return false }
        while buttons.count > new.buttons.count { buttons.removeLast().removeFromSuperview() }
        for (i, b) in new.buttons.enumerated() {
            if i == buttons.count {
                let c = Control(.box, "", hint: i == 0 ? "space and return press it too." : "does what stands under its when pressed.")
                c.clipsToBounds = true; buttons.append(c); addSubview(c)
            }
            buttons[i].title = b.label; buttons[i].enabled = b.on
            buttons[i].action = { [weak self] in self?.press(b.number) }
        }
        said = new; needsDisplay = true
        return true
    }
    private func text(_ i: Int) -> NSAttributedString { NSAttributedString(string: said.lines[i], attributes: [.font: i == 0 ? Self.big : Style.word, .foregroundColor: Style.bone]) }
    private func eachLine(_ width: CGFloat, _ do: (NSAttributedString, NSRect) -> Void) -> CGFloat {      // gives where the last one ends
        var y = Style.pad
        for i in said.lines.indices {
            let a = text(i), high = ceil(a.boundingRect(with: NSSize(width: width - 2 * Style.pad, height: .greatestFiniteMagnitude), options: .usesLineFragmentOrigin).height)
            `do`(a, NSRect(x: Style.pad, y: y, width: width - 2 * Style.pad, height: high))
            y += high + Style.gap
        }
        return y
    }
    /// Columns of one width. So a new label leaves every button where it is, unless it needs one column more
    func place(_ width: CGFloat, atLeast height: CGFloat) {
        let room = width - 2 * Style.pad, columns = max(1, Int((room + Style.gap) / (Self.least + Style.gap)))
        let one = ((room + Style.gap) / CGFloat(columns)).rounded(.down)
        var y = eachLine(width) { _, _ in } + Style.pad, column = 0
        for b in buttons {
            let takes = min(columns, max(1, Int(((b.wide + Style.gap) / one).rounded(.up))))
            if column + takes > columns { column = 0; y += Self.tall + Style.gap }
            b.frame = NSRect(x: Style.pad + CGFloat(column) * one, y: y, width: CGFloat(takes) * one - Style.gap, height: Self.tall)
            column += takes
        }
        setFrameSize(NSSize(width: width, height: max(height, y + Self.tall + Style.pad)))
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        _ = eachLine(bounds.width) { a, r in a.draw(with: r, options: .usesLineFragmentOrigin) }
    }
}

final class Takes: Flipped, Pane {
    var view: NSView { self }
    let size = NSSize(width: 320, height: 300)
    var send: (String) -> Void = { _ in }
    private let board = Board(), scroll: NSScrollView

    init() {
        scroll = scroller(board)
        super.init(frame: .zero)
        addSubview(scroll)
        board.press = { [weak self] n in
            guard let self else { return }
            window?.makeFirstResponder(self)                           // so space presses the first one from now on
            send("press \(n)")
        }
    }
    required init?(coder: NSCoder) { fatalError() }
    func lines(_ lines: [String]) { if board.show(Shown(lines)) { needsLayout = true } }
    func loaded() {}                                                   // each step says all there is, so nothing of the old one stays
    func stop() {}
    override func layout() { super.layout(); scroll.frame = bounds; board.place(bounds.width, atLeast: bounds.height) }

    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with e: NSEvent) { window?.makeFirstResponder(self) }
    override func keyDown(with e: NSEvent) {
        guard let key = Stage.names(e).first, key == "space" || key == "enter", !e.modifierFlags.contains(.command) else { return super.keyDown(with: e) }
        if !e.isARepeat { board.buttons.first?.press() }
    }

    // it tries itself
    /// The check runs with another app in front: a button has to take the first click there
    private func click(_ b: Control) {
        let middle = NSPoint(x: b.bounds.midX, y: b.bounds.midY)
        for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] { window!.sendEvent(mouse(kind, middle, in: b)) }
        pause(0.1)
    }
    private func space() { press(.keyDown, 49, " "); pause(0.1) }
    func check(_ folder: URL) -> [String] {
        func now() -> String { (board.said.lines + board.said.buttons.map { $0.label + ($0.on ? "" : " (off)") }).joined(separator: ", ") }
        func says(_ name: String, _ want: String) -> String { result(name, until(2) { now() == want }, "it says `\(now())` and not `\(want)`") }
        let labels = "next take, good one, start again", program = delegate.shell.editor.string
        var r = [says("begins with the first take", "take 1, good takes: nothing, " + labels)]
        click(board.buttons[1]); click(board.buttons[1])
        r.append(says("a take that is good, once", "take 1, good takes: 1, next take, good one (off), start again"))
        click(board.buttons[0]); space(); click(board.buttons[1])
        r.append(says("a click and the space key go on", "take 3, good takes: 1, 3, next take, good one (off), start again"))
        picture(delegate.shell.root, "3 in use", folder)
        save(program.replacingOccurrences(of: "\"good one\"", with: "\"keep it\""))
        r.append(says("a save changes a label, and the takes stay", "take 3, good takes: 1, 3, next take, keep it (off), start again"))
        delegate.shell.startOver()
        r.append(says("starting over runs what was saved, from the first take", "take 1, good takes: nothing, next take, keep it, start again"))
        save(program); click(board.buttons[0]); click(board.buttons[2])
        r.append(says("from the start again", "take 1, good takes: nothing, " + labels))

        let places = board.buttons.map { $0.frame }
        save(program.replacingOccurrences(of: "\"good one\"", with: "\"keep it\""))
        r.append(says("a save changes a label", "take 1, good takes: nothing, next take, keep it, start again"))
        layoutSubtreeIfNeeded()
        r.append(result("and every button stays in its place", board.buttons.map { $0.frame } == places, "\(board.buttons.map { $0.frame }) and not \(places)"))

        save((1...20).map { "b\($0)\n  label = \"button \($0)\"\n  when pressed\n    show \"\($0) was pressed\"\n" }.joined())
        _ = until(2) { self.board.buttons.count == 20 }
        layoutSubtreeIfNeeded()
        let all = board.buttons, apart = !all.indices.contains { i in all.indices.contains { $0 > i && all[$0].frame.intersects(all[i].frame) } }
        r.append(result("twenty buttons have room", all.count == 20 && apart && all.allSatisfy { board.bounds.contains($0.frame) }, "\(all.map { $0.frame }) in \(board.bounds)"))
        picture(delegate.shell.root, "4 twenty buttons", folder)
        if let last = all.last { last.scrollToVisible(last.bounds); click(last) }
        r.append(result("and the last one can be reached", until(2) { self.board.said.lines == ["20 was pressed"] }, now()))
        save(program)
        r.append(says("the first program is back", "take 1, good takes: nothing, " + labels))
        return r
    }
}
func makePane() -> Pane { Takes() }
