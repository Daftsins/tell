// What stands around the panes of a window: the lines between them, the bar on top, the hint line, and who has the keys.
import AppKit

/// Bone, with the panes on it one point apart: so every line between them is one point wide
final class Root: Flipped {
    var place: (NSRect) -> Void = { _ in }, onEscape: (() -> Void)?    // onEscape: nobody in a pane has a use for that key
    override func keyDown(with e: NSEvent) {
        guard e.keyCode == 53, let onEscape else { return super.keyDown(with: e) }
        if !e.isARepeat { onEscape() }                                 // held, it would go there and back
    }
    override func draw(_ dirty: NSRect) { Style.bone.setFill(); bounds.fill() }
    override func layout() { super.layout(); place(bounds.insetBy(dx: 1, dy: 1)) }
}
/// a frame in Tell's color around whoever has the keys
final class KeysFrame: Flipped {
    override func draw(_ dirty: NSRect) { Style.frame(bounds, Style.product) }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
}
/// The mark and what this window is; at the right the program, and whether it is saved
final class MenuBar: Flipped {
    let brand: String
    private var name = "", unsaved = false
    init(_ brand: String) { self.brand = brand; super.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError() }
    static func brandEnd(_ brand: String) -> CGFloat { Style.lights + 22 + Style.width(brand, Style.brand) }
    var nameIsHidden = false { didSet { needsDisplay = true } }
    var nameEnd: CGFloat = 0, nameStart: CGFloat = 0
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        Style.bone.setFill(); Style.mark(in: NSRect(x: Style.lights, y: 9, width: 14, height: 14)).fill()
        Style.draw(brand, Style.brand, Style.bone, x: Style.lights + 22, in: bounds)
        if nameIsHidden { return }
        var x = nameEnd
        if unsaved { let t = "not saved yet"; Style.draw(t, Style.word, Style.dim, x: x, in: bounds, right: true); x -= Style.width(t, Style.word) + Style.pad }
        Style.draw(name, Style.word, Style.bone, x: x, in: bounds, right: true, most: max(0, x - nameStart))
    }
    func say(_ name: String, unsaved: Bool) { if name != self.name || unsaved != self.unsaved { self.name = name; self.unsaved = unsaved; needsDisplay = true } }
}
final class HintLine: Flipped {
    var name = "", text = "", right = ""
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        var x = Style.pad
        if !name.isEmpty { Style.draw(name, Style.name, Style.bone, x: x, in: bounds); x += Style.width(name, Style.name) + Style.pad }
        Style.draw(text.replacingOccurrences(of: "`", with: ""), Style.word, Style.dim, x: x, in: bounds, most: bounds.width - x - 90)
        Style.draw(right, Style.numbers, Style.dim, x: bounds.width - Style.pad, in: bounds, right: true)
    }
    func say(_ name: String, _ text: String, _ right: String) {
        if name != self.name || text != self.text || right != self.right { self.name = name; self.text = text; self.right = right; needsDisplay = true; setAccessibilityLabel(name + " " + text) }
    }
}
