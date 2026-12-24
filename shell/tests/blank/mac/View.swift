// The view of the tiny app: a line of text and a button.
import AppKit

final class Blank: Flipped, Pane {
    var view: NSView { self }
    let size = NSSize(width: 320, height: 300)
    var send: (String) -> Void = { _ in }
    private var text = ""
    private(set) lazy var button = Control(.box, "", hint: "counts one more.") { [weak self] in self?.send("press") }

    init() { super.init(frame: .zero); addSubview(button) }
    required init?(coder: NSCoder) { fatalError() }
    func lines(_ lines: [String]) {
        for l in lines {
            if l.hasPrefix("text ") { text = Run.plain(l.dropFirst(5)) } else if l.hasPrefix("button ") { button.title = Run.plain(l.dropFirst(7)) }
        }
        needsLayout = true; needsDisplay = true
    }
    func loaded() { text = "" }
    func stop() {}
    override func layout() { super.layout(); button.frame = NSRect(x: Style.pad, y: Style.pad + Style.row, width: button.wide, height: Style.control) }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        Style.draw(text, Style.name, Style.bone, x: Style.pad, in: NSRect(x: 0, y: Style.gap, width: bounds.width, height: Style.row))
    }
    func check(_ folder: URL) -> [String] {
        _ = until(2) { self.text == "0 so far" }
        button.press(); button.press(); pause(0.1); button.press()     // two in one step are one: `when` looks once in a step
        return [result("the button counts", until(2) { self.text == "2 so far" }, "it says `\(text)`"), result("and says what it does", button.title == "one more", button.title)]
    }
}
func makePane() -> Pane { Blank() }
