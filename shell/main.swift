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
    /// the list of words: the first one the example itself brings, by its first letter, with real keys. What was shown goes to shown.txt, for tests/shown.lua
    private func words(_ s: Shell, _ folder: URL) -> String {
        let name = "the words that fit come, and tab takes one", e = s.editor, list = e.suggest!
        var shown = ""
        func tap(_ code: UInt16, _ letters: String) { shell.window.sendEvent(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: shell.window.windowNumber, context: nil, characters: letters, charactersIgnoringModifiers: letters, isARepeat: false, keyCode: code)!) }
        func key(_ code: UInt16, _ letters: String, _ why: String) -> String? {
            tap(code, letters)
            guard until(1, { !list.waits }) else { return "no answer: \(why)" }
            if list.isOpen { shown += "at \((e.string as NSString).substring(to: e.selectedRange().location).utf8.count) \(Run.written(e.string))\n" + list.list.rows.map { $0.row.line + "\n" }.joined() }
            return nil
        }
        type(""); e.showWords(nil)
        guard until(1, { list.isOpen }) else { return result(name, false, "asked on an empty line, no list comes") }
        let all = list.list.rows.map { $0.row }, keys = "tab takes it. up and down choose. escape closes."
        func says(_ n: Int) -> Bool { let more = list.list.rows.count > 5; return s.hint.text == (more ? "\(n) of \(list.list.rows.count). " : "") + keys && list.list.bar.isHidden == !more }      // 5: so many are seen
        var right = says(1); picture(s.root, "4 the first of all", folder)
        for _ in 0..<all.count / 2 { tap(125, "\u{F701}") }; right = right && says(all.count / 2 + 1); picture(s.root, "4 a middle one", folder)
        for _ in 0..<all.count { tap(125, "\u{F701}") }; right = right && says(all.count); picture(s.root, "4 the last of all", folder)
        if !right { return result(name, false, "with \(all.count) rows the hint is `\(s.hint.text)`, the bar \(list.list.bar.isHidden ? "hidden" : "there")") }
        guard let word = (all.first { $0.kind == "app" } ?? all.first)?.name else { return result(name, false, "no word at all") }
        if let bad = key(0, String(word.prefix(1)), "a letter") { return result(name, false, bad) }
        guard list.isOpen, let at = list.list.rows.firstIndex(where: { $0.row.name == word }) else { return result(name, false, "`\(word)` isn't there after `\(e.string)`") }
        let caret = e.convert(e.spot(0)!.line, to: s.root), stands = s.root.bounds.contains(list.list.frame) && !list.list.frame.intersects(caret), hint = says(1)
        picture(s.root, "3 the words", folder)
        for _ in 0..<at { tap(125, "\u{F701}") }
        tap(48, "\t"); let taken = e.string
        tap(36, "\r"); if let bad = key(0, String(word.prefix(1)), "a letter below") { return result(name, false, bad) }
        let again = list.isOpen; tap(36, "\r")
        try? shown.write(to: folder.appendingPathComponent("shown.txt"), atomically: true, encoding: .utf8)
        return result(name, stands && hint && taken == word && again && !list.isOpen && e.string == word + "\n" + word.prefix(1) + "\n",
                      "it stands at \(list.list.frame), its line at \(caret), the hint is right: \(hint), tab gave `\(taken)`, open again: \(again), and then `\(e.string)`")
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

        put(words(s, folder))
        type(first); press()                                           // the program as it was, for what the view tries
        _ = until(2) { red().isEmpty }

        s.window.makeFirstResponder(s.pane.view)
        s.pane.check(folder).forEach(put)
        s.window.makeFirstResponder(s.editor)
        type(first + "\n-- not saved")                                 // tests/shell.sh ends it now, and looks whether that was kept
        try? "\(getpid())".write(to: folder.appendingPathComponent("end-me.txt"), atomically: true, encoding: .utf8)
    }
}

let delegate = App()
Start.run(delegate)
