// All that an example with a window has to fill: a view beside its program. Its folder mac/ has `func makePane() -> Pane`.
// The colors, sizes and controls of the house are in apps/window/mac/Style.swift, and are compiled in.
import AppKit

protocol Pane: AnyObject {
    var view: NSView { get }
    var size: NSSize { get }                                           // the least it needs. It gets more if the window is bigger
    var send: (String) -> Void { get set }                             // an event line for the app, like `press 2`; what may stand in one: player.lua
    func lines(_ lines: [String])                                      // what the app said in one step
    func loaded()                                                      // a new program took over. What nobody changed goes on, if its words can (`goes_on` in KIT.md)
    func again()                                                       // it began from the beginning: what is on the screen is of before
    func stop()                                                        // the window closes, or the program is gone
    func check(_ folder: URL) -> [String]                              // it tries itself; one line `ok   name` or `FAIL name: why` for each. Pictures go to that folder
}
extension Pane { func again() { loaded() } }                           // for a view that makes no difference between the two

/// For checks: lets time go by, and everything else goes on
func pause(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
func until(_ seconds: Double, _ yes: () -> Bool) -> Bool {
    let end = Run.clock + seconds
    while !yes() { if Run.clock > end { return false }; pause(0.01) }
    return true
}
func result(_ name: String, _ ok: Bool, _ why: @autoclosure () -> String) -> String { ok ? "ok   \(name)" : "FAIL \(name): \(why())" }
/// a key, as the Mac sends it to the window
func press(_ kind: NSEvent.EventType, _ code: UInt16, _ letters: String) {
    let w = delegate.shell.window
    w.sendEvent(NSEvent.keyEvent(with: kind, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: w.windowNumber, context: nil, characters: letters, charactersIgnoringModifiers: letters, isARepeat: false, keyCode: code)!)
}
/// the mouse, at a place in that view
func mouse(_ kind: NSEvent.EventType, _ at: NSPoint, in view: NSView) -> NSEvent {
    NSEvent.mouseEvent(with: kind, location: view.convert(at, to: nil), modifierFlags: [], timestamp: 0, windowNumber: delegate.shell.window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}
/// another program, as a person writes and saves it
func save(_ text: String) { delegate.shell.editor.setText(text, keepCaret: true); delegate.shell.saveNow() }
/// what a view looks like, as a picture in that folder
func picture(_ view: NSView, _ name: String, _ folder: URL) {
    view.layoutSubtreeIfNeeded()
    guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
    view.cacheDisplay(in: view.bounds, to: rep)
    try? rep.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent(name + ".png"))
}
