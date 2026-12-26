// The falling game: the screen of Tell's own window (Stage.swift), which draws it and sends its keys and the mouse.
import AppKit

final class Catch: Pane {
    let size = NSSize(width: 560, height: 420)                         // the screen's own shape, 4 to 3
    private let stage = Stage()
    var view: NSView { stage }
    var send: (String) -> Void { get { stage.send } set { stage.send = newValue } }

    init() { stage.isLive = { true }; stage.takesEscape = false }      // escape gives the keys back to the text
    func lines(_ lines: [String]) { stage.picture = Picture(lines) }
    func loaded() {}                                                   // each step gives the whole picture, and a key that is held stays held
    func again() { stage.letGo() }                                     // the new round doesn't know of a key that is still held
    func stop() { stage.letGo() }

    // it tries itself
    private var basket: Thing? { stage.picture.things.first { $0.shape == "square" && $0.text.isEmpty } }
    private var fruit: [Thing] { stage.picture.things.filter { $0.shape == "circle" } }
    private func score() -> Int { Int(stage.picture.shows.first?.split(separator: " ").dropFirst().first ?? "") ?? -1 }
    private var sign: String { stage.picture.things.first { !$0.text.isEmpty }?.text ?? "" }      // what stands in the middle, while nobody plays
    private var over: Bool { sign.contains("caught") }
    private var shell: Shell { delegate.shell }
    private func point(_ kind: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat) {      // on the program's screen
        let r = stage.screen, s = r.width / Stage.size.width, e = mouse(kind, NSPoint(x: r.minX + x * s, y: r.minY + y * s), in: stage)
        // straight to the screen: the Mac sends a move only to the window in front, and keeps the first click on another one for itself
        switch kind {
        case .leftMouseDown: stage.mouseDown(with: e)
        case .leftMouseUp: stage.mouseUp(with: e)
        default: stage.mouseMoved(with: e)
        }
    }
    private func click() { point(.leftMouseDown, 400, 300); point(.leftMouseUp, 400, 300) }
    /// a new program, once it runs, and its first click
    private func begin(_ text: String) { let n = shell.loads; save(text); _ = until(2) { self.shell.loads > n }; click() }
    /// how far fruit falls in one of the program's steps
    private func speed() -> CGFloat {
        guard until(3, { !self.fruit.isEmpty }), let a = fruit.last?.y else { return 0 }
        let from = shell.steps
        _ = until(1) { self.shell.steps >= from + 20 }
        return ((fruit.last?.y ?? a) - a) / CGFloat(max(1, shell.steps - from))      // a busy computer looks late, after more than 20
    }
    func check(_ folder: URL) -> [String] {
        var r: [String] = []
        let program = shell.editor.string
        save(program)
        r.append(result("it waits for a click", until(2) { self.sign == "click or press space to play" } && fruit.isEmpty, "it says `\(sign)`"))
        picture(shell.root, "2 it waits", folder)
        begin(program)
        let slow = speed(), at = basket?.x ?? 0
        press(.keyDown, 124, "\u{f703}"); pause(0.3); press(.keyUp, 124, "\u{f703}"); pause(0.1)
        let moved = basket?.x ?? 0
        pause(0.2)
        r.append(result("the right key moves the basket, until it is let go", moved > at + 60 && basket?.x == moved, "from \(at) to \(moved) to \(basket?.x ?? 0)"))
        let before = score()
        let caught = until(15) { if let f = self.fruit.filter({ $0.y < 540 }).max(by: { $0.y < $1.y }) { self.point(.mouseMoved, f.x, 300) }; return self.score() >= before + 4 }
        r.append(result("the basket follows the mouse, and caught fruit counts", caught && !over, "\(score()) caught"))
        _ = until(2) { self.fruit.count > 2 }
        picture(shell.root, "3 in use", folder)
        let rep = stage.bitmapImageRepForCachingDisplay(in: stage.bounds)!
        stage.cacheDisplay(in: stage.bounds, to: rep)
        var colors = Set<NSColor>()
        for x in stride(from: 0, to: rep.pixelsWide, by: 4) { for y in stride(from: 0, to: rep.pixelsHigh, by: 4) { if let c = rep.colorAt(x: x, y: y) { colors.insert(c) } } }
        r.append(result("the picture isn't empty", colors.count > 3, "\(colors.count) colors"))

        point(.mouseMoved, 60, 300)
        r.append(result("a basket that stands still loses", until(30) { self.over }, "\(stage.picture.shows)"))
        picture(shell.root, "4 the end", folder)
        press(.keyDown, 49, " "); press(.keyUp, 49, " ")
        r.append(result("space begins again", until(2) { self.sign.isEmpty && self.score() == 0 }, "\(stage.picture.shows)"))
        r.append(result("and so does a click, after the end", until(30) { self.over } && { self.click(); return until(2) { !self.over } }(), "\(stage.picture.shows)"))

        begin(program.replacingOccurrences(of: "gravity = 1", with: "gravity = 2"))
        let fast = speed()
        r.append(result("a save makes it twice as fast", fast > 1.7 * slow && slow > 2, "\(slow) before, \(fast) now"))
        save(program)
        return r
    }
}
func makePane() -> Pane { Catch() }
