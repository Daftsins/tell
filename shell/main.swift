// The app around one example: how it starts, its menu, how it ends, and how it tries itself.
//   --home FOLDER    its program and everything else go there instead of ~/Tell examples
//   --check FOLDER   tries itself, writes `ok NAME` or `FAIL NAME: why` to FOLDER/results.txt, and stays open. tests/shell.sh starts it
//   --icon FOLDER    draws the icon and ends (Start.swift)
import AppKit

final class App: NSObject, NSApplicationDelegate {
    var shell: Shell!
    func applicationDidFinishLaunching(_ n: Notification) {
        let name = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? ""
        shell = Shell(name: name, home: Start.option("--home"), resources: Bundle.main.resourceURL!)
        NSApp.mainMenu = Start.menu(name, file: [Start.item("Save", "s", #selector(save), target: self), Start.item("Show in Finder", "", #selector(finder), target: self)])
        if let folder = Start.option("--check") {
            shell.window.orderFrontRegardless()
            // from a timer and not from the main queue: while the checks let time go by, that queue has to go on
            RunLoop.main.add(Timer(timeInterval: 0, repeats: false) { [self] _ in check(URL(fileURLWithPath: folder)) }, forMode: .common)
        } else { shell.window.makeKeyAndOrderFront(nil) }
    }
    func applicationDidBecomeActive(_ n: Notification) { shell?.look() }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { shell?.window.makeKeyAndOrderFront(nil); return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ n: Notification) { shell?.quit() }
    func applicationSupportsSecureRestorableState(_ a: NSApplication) -> Bool { true }
    @objc func save() { shell.saveNow() }
    @objc func finder() { NSWorkspace.shared.activateFileViewerSelecting([shell.url]) }

    // ---------------------------------------------------------------- it tries itself, with any program
    private func type(_ text: String) { shell.editor.selectAll(nil); shell.editor.insertText(text, replacementRange: shell.editor.selectedRange()) }
    private func press() {                                             // cmd-S, through the menu
        let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: shell.window.windowNumber, context: nil, characters: "s", charactersIgnoringModifiers: "s", isARepeat: false, keyCode: 1)!
        _ = NSApp.mainMenu!.performKeyEquivalent(with: e)
    }
    private func check(_ folder: URL) {
        let s = shell!, first = (try? String(contentsOf: s.url, encoding: .utf8)) ?? ""
        var lines: [String] = []
        func put(_ l: String) { lines.append(l); try? (lines.joined(separator: "\n") + "\n").write(to: folder.appendingPathComponent("results.txt"), atomically: true, encoding: .utf8) }
        func onDisk(_ u: URL) -> String { (try? String(contentsOf: u, encoding: .utf8)) ?? "no file" }
        func red() -> [Int] { s.editor.messages.map { $0.line } }
        func last() -> Int { s.editor.lineCount }

        var ok = until(3) { s.steps > 5 } && red().isEmpty
        put(result("opens", ok && !first.isEmpty && s.editor.string == first, "after 3 s \(s.steps) steps, told on \(red())"))
        pause(0.2); picture(s.root, "1 \(s.name)", folder)

        type(first + "\n-- saved while it runs"); press()
        ok = until(2) { s.loads == 1 }
        put(result("a right save takes over", ok && red().isEmpty && onDisk(s.url) == s.editor.string, "\(s.loads) took over, told on \(red())"))

        type(first + "\nnosuchword 5"); press()
        ok = until(2) { !red().isEmpty }
        let line = last(), before = s.steps
        let on = until(2) { s.steps > before + 10 }
        put(result("a wrong save keeps the old one, and shows the line", ok && on && s.loads == 1 && red() == [line] && s.hint.text == "line \(line) needs a look. the last good one goes on.",
                   "\(s.loads) took over, told on \(red()) and not \(line), \(s.steps - before) steps later, `\(s.hint.text)`"))
        pause(0.1); picture(s.root, "2 a mistake", folder)

        try? (first + "\n-- from another editor").write(to: s.url, atomically: true, encoding: .utf8)
        ok = until(3) { s.loads == 2 }
        put(result("a save from outside", ok && red().isEmpty && s.editor.string == onDisk(s.url), "\(s.loads) took over, the text is `\(s.editor.string.suffix(40))`"))

        type(first + "\n-- typed here"); try? first.write(to: s.url, atomically: true, encoding: .utf8)
        ok = until(3) { s.loads == 3 }
        let beside = s.files.programs.appendingPathComponent(s.name + " 2.tell")
        put(result("both changed it, and nothing is lost", ok && s.editor.string == first && onDisk(beside) == first + "\n-- typed here", "\(s.loads) took over, beside it: `\(onDisk(beside).suffix(40))`"))

        type(first + "\n-- typed again"); try? (first + "\n-- theirs").write(to: s.url, atomically: true, encoding: .utf8); press()      // at once, before anybody looked
        let third = s.files.programs.appendingPathComponent(s.name + " 3.tell")
        put(result("cmd-S right after somebody else's save", onDisk(s.url) == first + "\n-- theirs" && s.editor.string == onDisk(s.url) && onDisk(third) == first + "\n-- typed again" && s.hint.text.contains("saved somewhere else"),
                   "the file: `\(onDisk(s.url).suffix(20))`, beside it: `\(onDisk(third).suffix(20))`, `\(s.hint.text)`"))

        // a second window on the same folder, as after a quit: what it had typed belongs to an older file
        try? s.files.keep(first + "\n-- from last time", of: s.url, from: first)
        let again = Shell(name: s.name, home: Start.option("--home"), resources: s.resources), fourth = s.files.programs.appendingPathComponent(s.name + " 4.tell")
        put(result("opened again after somebody else's save", again.editor.string == first + "\n-- theirs" && onDisk(fourth) == first + "\n-- from last time", "it has `\(again.editor.string.suffix(20))`, beside it: `\(onDisk(fourth).suffix(20))`"))
        again.quit(); again.window.orderOut(nil)

        if let run = s.run { kill(run.pid, SIGKILL) }
        ok = until(2) { s.run == nil }
        type(first + "\nnosuchword 5"); press()
        ok = until(2) { !red().isEmpty } && ok
        put(result("a wrong save after it stopped by itself", ok && s.hint.text == "line \(last()) needs a look. nothing runs yet.", "`\(s.hint.text)`"))
        type(first); press()
        ok = until(2) { red().isEmpty && s.hint.text == "change something and press cmd-S." }
        put(result("and a right one begins", ok, "`\(s.hint.text)`, told on \(red())"))

        s.window.makeFirstResponder(s.pane.view)
        s.pane.check(folder).forEach(put)
        s.window.makeFirstResponder(s.editor)
        type(first + "\n-- not saved")                                 // tests/shell.sh ends it now, and looks whether that was kept
        try? "\(getpid())".write(to: folder.appendingPathComponent("end-me.txt"), atomically: true, encoding: .utf8)
    }
}

let delegate = App()
Start.run(delegate)
