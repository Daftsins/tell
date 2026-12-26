// `Tell.app --check FOLDER`: the app does by itself what a person does, with key and mouse events sent to its own window.
// Writes `ok NAME` or `FAIL NAME why` to FOLDER/results.txt, and pictures. tests/window.sh starts it and knows all the names.
import AppKit
import Carbon

struct Bad: Error { let why: String }

@MainActor final class Check {
    private let w: Window, folder: URL
    private var drawn: (Picture) -> Void = { _ in }
    init(_ w: Window, _ folder: URL) { self.w = w; self.folder = folder; w.stage.onDraw = { [weak self] p in self?.drawn(p) } }

    // what a person does
    private lazy var keyboard: [Character: (UInt16, Bool)] = {         // which key gives which letter on this Mac's keyboard
        var r: [Character: (UInt16, Bool)] = [:]
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(), let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return r }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        data.withUnsafeBytes { b in
            let layout = b.bindMemory(to: UCKeyboardLayout.self).baseAddress!
            for shift in [true, false] {
                for code in UInt16(0)..<51 {
                    var dead: UInt32 = 0, n = 0, out = [UniChar](repeating: 0, count: 4)
                    UCKeyTranslate(layout, code, UInt16(kUCKeyActionDown), shift ? 2 : 0, UInt32(LMGetKbdType()), 0, &dead, 4, &n, &out)
                    if n == 1, dead == 0, let u = Unicode.Scalar(out[0]) { r[Character(u)] = (code, shift) }
                }
            }
        }
        return r
    }()
    private func event(_ kind: NSEvent.EventType, _ letters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(with: kind, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.window.windowNumber, context: nil,
                         characters: letters, charactersIgnoringModifiers: letters, isARepeat: false, keyCode: code)!
    }
    private var pressed = 0.0                                          // when the last key went down
    private func down(_ letters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) { pressed = Run.clock; w.window.sendEvent(event(.keyDown, letters, code, flags)) }
    private func up(_ letters: String, _ code: UInt16) { w.window.sendEvent(event(.keyUp, letters, code)) }
    private func press(_ letters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) { down(letters, code, flags); up(letters, code) }
    private func command(_ letter: String, _ flags: NSEvent.ModifierFlags = .command) {
        pressed = Run.clock
        let items = NSApp.mainMenu!.items.flatMap { $0.submenu!.items }
        guard let i = items.first(where: { $0.keyEquivalent == letter && $0.keyEquivalentModifierMask == flags }) else { return }
        if i.target != nil { _ = NSApp.mainMenu!.performKeyEquivalent(with: event(.keyDown, letter, keyboard[Character(letter)]?.0 ?? 0, .command)); return }
        // undo and the like go to whoever has the keys in the window in front. This one stays in the background, so it is asked here
        if i.action == #selector(Editor.undo(_:)) && !w.editor.validateUserInterfaceItem(i) { return }
        _ = w.window.firstResponder?.tryToPerform(i.action!, with: i)
    }
    private func enter() { press("\r", 36) }
    private func back() { press("\u{7f}", 51) }
    private func write(_ text: String) { for c in text { let k = keyboard[c] ?? (0, false); press(String(c), k.0, k.1 ? .shift : []) } }
    /// a whole program, line by line: after Enter the window moves the line in like the one above, Tab and Backspace do the rest
    private func type(_ program: String) {
        for (i, line) in program.components(separatedBy: "\n").enumerated() {
            if i > 0 { enter() }
            let want = line.prefix { $0 == " " }.count
            @MainActor func has() -> Int { let e = w.editor, ns = e.string as NSString, at = e.selectedRange().location; return at - ns.lineRange(for: NSRange(location: at, length: 0)).location }
            while has() < want { press("\t", 48) }
            while has() > want { back() }
            write(String(line.dropFirst(want)))
        }
    }
    private func click(_ v: NSView, _ at: NSPoint? = nil) {
        let p = v.convert(at ?? NSPoint(x: v.bounds.midX, y: v.bounds.midY), to: nil)
        func mouse(_ kind: NSEvent.EventType) -> NSEvent {
            NSEvent.mouseEvent(with: kind, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        // straight to the view that lies there, title bar and all: the Mac keeps the first click on a window in the background for itself
        let all = w.window.contentView!.superview!, hit = all.hitTest(all.convert(p, from: nil))
        if let hit, hit.acceptsFirstResponder { w.window.makeFirstResponder(hit) }          // what a window does before it
        if hit is NSTextView { NSApp.postEvent(mouse(.leftMouseUp), atStart: false) }      // first, because a text waits for it inside `mouseDown`
        hit?.mouseDown(with: mouse(.leftMouseDown))
        if !(hit is NSTextView) { hit?.mouseUp(with: mouse(.leftMouseUp)) }
    }
    private func fresh(_ program: String) throws {                     // a new program, typed
        command("n"); try need(w.editor.string.isEmpty, "a new program isn't empty"); type(program)
        try need(w.editor.string == program, "typed, and the text is `\(w.editor.string)`")
    }

    // looking
    private func need(_ yes: Bool, _ why: @autoclosure () -> String) throws { if !yes { throw Bad(why: why()) } }
    private func pause(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    /// The Mac closes a step of undo when the app has taken an event from its queue. A person's keys all come that way, these don't
    private func turn() async {
        NSApp.postEvent(NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: 0, data1: 0, data2: 0)!, atStart: false)
        await pause(0.05)
    }
    private func until(_ s: Double, _ why: @autoclosure () -> String, _ yes: () -> Bool) async throws {
        let end = Run.clock + s
        while !yes() { if Run.clock > end { throw Bad(why: "not within \(s) s: " + why()) }; await pause(0.01) }
    }
    private func picture(_ name: String, _ view: NSView? = nil) {
        let v = view ?? w.root
        v.layoutSubtreeIfNeeded()
        guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent(name + ".png"))
    }
    // the list of words
    private var list: Suggest { w.editor.suggest! }
    private var names: [String] { list.isOpen ? list.list.rows.map { $0.row.name } : [] }
    private var quoted: String { list.list.rows[0].row.name }          // the last one that was on top
    private var shown = ""
    /// waits until the answer to what stands there now is on the screen, and says how long that took, and writes down what was shown, for tests/shown.lua
    private func seen() async throws -> Double {
        let from = pressed, end = from + 1
        while list.waits { if Run.clock > end { throw Bad(why: "no answer within 1 s for `\(w.editor.string.suffix(40))`") }; try? await Task.sleep(nanoseconds: 200_000) }
        w.window.displayIfNeeded(); let took = Run.clock - from
        if list.isOpen {
            let at = (w.editor.string as NSString).substring(to: w.editor.selectedRange().location).utf8.count
            shown += "at \(at) \(Run.written(w.editor.string))\n" + list.list.rows.map { $0.row.line + "\n" }.joined()
        }
        return took
    }
    /// the line of the caret, all its rows, in the window
    private func lineNow() -> NSRect {
        let e = w.editor, ns = e.string as NSString, layout = e.layoutManager!, at = e.selectedRange().location, p = ns.lineRange(for: NSRange(location: at, length: 0))
        var r = NSRect.null
        layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(forCharacterRange: p, actualCharacterRange: nil)) { f, _, _, _, _ in r = r.union(NSRect(x: f.minX, y: f.minY, width: f.width, height: Style.codeLine)) }
        if p.length == 0 { r = layout.extraLineFragmentRect }
        return e.convert(r.offsetBy(dx: e.textContainerOrigin.x, dy: e.textContainerOrigin.y), to: w.root)
    }
    /// what says that there are more rows: the hint, and the bar at the edge, which has to be where the seen part is
    private func goesOn(_ yes: Bool) throws {
        let l = list.list, seen = l.scroll.contentView.bounds, all = l.scroll.documentView!.frame.height, keys = "tab takes it. up and down choose. escape closes."
        let want = yes ? "\(l.chosen + 1) of \(l.rows.count). \(keys)" : keys
        try need(w.hint.text == want, "the hint is `\(w.hint.text)` and not `\(want)`")
        try need(l.bar.isHidden == !yes, "with \(l.rows.count) rows the bar is \(l.bar.isHidden ? "hidden" : "there")")
        guard yes else { return }
        let b = l.bar.frame, tall = l.bounds.height - 8                // the frame, and 3 at each end
        try need(abs(b.height - tall * seen.height / all) < 1 && abs(b.minY - 4 - tall * seen.minY / all) < 1 && b.maxX == l.bounds.width - 4 && b.maxY < l.bounds.height, "the bar is at \(b), seen is \(seen) of \(all)")
        if l.chosen == 0 && seen.minY == 0 { try need(abs(b.minY - 4) < 1, "at the first row the bar isn't at the top") }
        if l.chosen == l.rows.count - 1 { try need(abs(b.maxY - 4 - tall) < 1, "at the last row the bar isn't at the bottom") }
    }
    /// it is whole, in the editor's part of the window, on top of everything, leaves its line free, and the chosen row is all there
    private func standsRight() throws {
        try need(list.isOpen, "there is no list after `\(w.editor.string.suffix(30))`")
        let l = list.list, f = l.frame, room = w.editorScroll.convert(w.editorScroll.bounds, to: w.root), line = lineNow()
        try need(room.contains(f) && f.height > 2 * Style.pageLine, "the list is at \(f), the editor at \(room)")
        try need(w.root.subviews.last === l, "something lies on top of it")
        try need(!f.intersects(line) && (abs(f.minY - line.maxY) < 1 || abs(f.maxY - line.minY) < 1), "the list is at \(f), its line at \(line)")
        let clip = l.scroll.contentView.bounds, one = l.rows[l.chosen]
        try need(clip.insetBy(dx: 0, dy: -0.5).contains(one.frame), "the chosen row is at \(one.frame), seen is \(clip)")
        let whole = l.rows.filter { clip.insetBy(dx: 0, dy: -0.5).contains($0.frame) }.count
        try need(whole >= min(5, l.rows.count), "\(whole) rows of \(l.rows.count) are whole")
        try need(w.editor.selectedRange().length == 0 && w.keys == .text, "the text hasn't got the keys")
    }
    private func onDisk() -> String { (try? String(contentsOf: w.url, encoding: .utf8)) ?? "no file" }
    private func gone(_ pid: pid_t) -> Bool { kill(pid, 0) != 0 }
    private var red: [Int] { w.editor.messages.map { $0.line } }

    // the program that runs
    private var status: String { w.stageStrip.status }
    /// in the programs here the cat comes first, and the coin is round or comes behind it
    private var cat: Thing? { w.stage.picture.things.first { $0.shape == "square" } }
    private var coin: Thing? { w.stage.picture.things.first { $0.shape != "square" } ?? w.stage.picture.things.dropFirst().first }
    private var score: Int { Int(w.stage.picture.shows.first?.split(separator: " ").last ?? "") ?? -1 }
    /// a piece of the text is chosen and typed over, somewhere in the program
    private func change(_ old: String, _ new: String) throws {
        let r = (w.editor.string as NSString).range(of: old)
        try need(r.location != NSNotFound, "there is no `\(old)`")
        w.window.makeFirstResponder(w.editor); w.editor.setSelectedRange(r)
        if new.isEmpty { back() } else { write(new) }
    }
    /// The space bar for the program that runs, which looks at the keys once in each step. It is down as long as a person's keys are, and as far
    /// from the one before: 116 and 239 ms, the means in "Observations on Typing from 136 Million Keystrokes" (Dhakal and others, CHI 2018)
    private func space() async {
        await pause(max(0, pressed + 0.239 - Run.clock))
        down(" ", 49); await pause(0.116); up(" ", 49)
    }
    /// to the coin with the arrow keys, until there are so many points
    private func walk(_ points: Int) async throws {
        try need(w.keys == .stage, "the keys go to \(w.keys)")
        var held: UInt16 = 0
        func let_go() { if held != 0 { up(held == 124 ? "\u{F703}" : "\u{F702}", held); held = 0 } }
        let end = Run.clock + 15                                       // for one or a few: the screen is 160 steps of the cat wide
        while score < points {
            guard Run.clock < end, let cat, let coin else { let_go(); throw Bad(why: "\(score) points and not \(points)") }
            let want: UInt16 = coin.x > cat.x ? 124 : 123
            if want != held { let_go(); down(want == 124 ? "\u{F703}" : "\u{F702}", want); held = want }
            await pause(0.01)
        }
        let_go(); await pause(0.1)                                     // a step or two until the cat stands
    }
    /// By chance the coin comes to where the cat is, and a coin that begins anew there counts at once: its `when` is true. Both are 40 wide, and in
    /// step 7 the coin gets round: then its `x` is its middle, so it reaches 20 further to the left. And the cat goes 5 in a step
    private var together: Bool { if let cat, let coin { return abs(cat.x - coin.x) < 65 }; return false }

    private var lines: [String] = []
    private func put(_ line: String) { lines.append(line.replacingOccurrences(of: "\n", with: "⏎")); try? (lines.joined(separator: "\n") + "\n").write(to: folder.appendingPathComponent("results.txt"), atomically: true, encoding: .utf8) }
    private func check(_ name: String, _ body: @MainActor () async throws -> String?) async {
        do { let more = try await body(); put("ok   \(name)" + (more.map { ": " + $0 } ?? "")) } catch { put("FAIL \(name): \((error as? Bad)?.why ?? "\(error)")"); picture("FAIL " + name) }
        drawn = { _ in }; w.stop()
    }

    func start(again: Bool) {
        // latencyCritical: some half a minute after the start the Mac slows the timers of a window that nobody sees, from 60 a second to 10 (measured 2026-12-26)
        let awake = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "checks")
        Task { @MainActor in
            if again { await self.second(); NSApp.terminate(nil) } else { await self.all() }
            ProcessInfo.processInfo.endActivity(awake)
        }
    }

    private func all() async {
        await check("opens") {
            try await until(2, "the window isn't there") { w.window.isVisible }
            var info = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride, what = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
            sysctl(&what, 4, &info, &size, nil, 0)
            let t = info.kp_proc.p_starttime, took = Date().timeIntervalSince1970 - Double(t.tv_sec) - Double(t.tv_usec) / 1e6
            try need(took < 2, "it took \(took) s")
            try need(w.editor.string.isEmpty && Files.name(w.url) == "program 1" && w.files.exists(w.url), "it isn't an empty program 1")
            try need(!w.pane.isHidden && w.pane.page == "first" && w.pane.step == 0, "the first 10 minutes aren't open")
            try need(w.keys == .text, "the keys don't go to the text")
            try need(Style.word.fontName == "Mluvka-450" && Style.name.fontName == "Mluvka-700" && Style.codeFont.fontName == "AzeretMono-400", "the fonts aren't there")
            await pause(0.1); picture("1 first start")
            return String(format: "%.2f s", took)
        }
        await check("runs within a second") {
            type("show \"hi there\"")
            var at: Double?
            drawn = { if $0.shows == ["hi there"] && at == nil { at = Run.clock } }
            let from = Run.clock; command("s")
            try await until(1, "no picture") { at != nil }
            try need(onDisk() == "show \"hi there\"" && !w.isUnsaved, "the file isn't what was typed")
            return String(format: "%.0f ms", (at! - from) * 1000)
        }
        await check("mistake on its line") {
            let right = "cat\n  x = 100\n  color = orange\n  say \"meow\"\n  size = 80", wrong = right.replacingOccurrences(of: "orange", with: "orang")
            try fresh(right); command("s")
            try await until(1, "the right program doesn't run") { !w.stage.picture.things.isEmpty }
            w.editor.selectAll(nil); type(wrong); command("s")
            try await until(1, "nothing is told") { !w.editor.messages.isEmpty }
            await pause(0.05); picture("3 a mistake")
            let m = w.editor.messages[0], three = w.editor.bottom(of: 3), four = w.editor.bottom(of: 4) - Style.codeLine
            try need(w.editor.messages.count == 1 && m.line == 3 && w.editor.isRed(3), "it is told on \(red)")
            try need(m.view.frame.minY >= three && m.view.frame.maxY <= four && m.view.frame.height > 20, "it stands from \(m.view.frame.minY) to \(m.view.frame.maxY), line 3 ends at \(three) and line 4 begins at \(four)")
            try need(w.stage.picture.things.count == 1 && status == "the last good one goes on" && w.hint.text == "line 3 needs a look. the last good one goes on.", "the cat is gone, or it says `\(status)`, `\(w.hint.text)`")
            try need(onDisk() == wrong && w.editor.string == wrong, "the message is in the text or in the file")
            w.editor.setSelectedRange(NSRange(location: (wrong as NSString).length, length: 0))
            await turn(); write("0"); await turn()
            try need(red == [3], "typing on another line took the message away")
            command("z"); try need(w.editor.string == wrong && red == [3], "undo gave `\(w.editor.string)`")
            w.editor.setSelectedRange(NSRange(location: 0, length: 0)); enter()
            try need(red == [4] && w.editor.isRed(4), "a new line above it, and it didn't move along"); back()
            w.editor.setSelectedRange(NSRange(location: (wrong as NSString).range(of: "orang").location + 5, length: 0)); write("e")
            try need(red.isEmpty && !w.editor.isRed(3) && w.editor.string == right, "it stays although its line was changed")
            command("s"); try await until(1, "put right, it isn't taken: `\(status)`") { status == "saved" }
            try need(red.isEmpty && w.stage.picture.things.count == 1, "put right, and it is still told")
            try fresh(wrong); command("s")                             // and before anything ran
            try await until(1, "nothing is told") { red == [3] }
            try need(w.run == nil && w.stage.picture.things.isEmpty && status == "line 3 needs a look" && w.main.title == "save and run" && w.again.isHidden && w.keys == .text, "with no program before it: `\(status)`")
            return nil
        }
        await check("mistake while running") {
            try fresh("x = 0\nwait 200ms\nprint 5 / x\nprint \"on\""); command("s")
            try await until(1, "nothing is told") { !w.editor.messages.isEmpty }
            try need(red == [3] && w.run != nil, "told on \(red)")
            return nil
        }
        await check("goes on") {
            try fresh("score = 0\nshow \"score {score}\"\ncat\n  color = orange\n  while key right\n    move right 10\n  when key space\n    score += 1\nbell\n  hidden = yes\n  wait 2s\n  print \"ding {score}\"\ncoin\n  shape = circle\n  x = 700\n  color = yellow"); command("s")
            let begun = Run.clock; var rung: Double?, empty = 0
            drawn = { if $0.things.count != 2 || $0.shows.count != 1 { empty += 1 }; if rung == nil && self.w.printed.lines.contains("ding 2") { rung = Run.clock } }
            try await until(1, "it doesn't run") { w.keys == .stage && w.stage.picture.things.count == 2 }; empty = 0
            let pid = w.run!.pid; await space(); try await until(1, "no point") { score == 1 }; await space(); try await until(1, "no second point") { score == 2 }
            down("\u{F703}", 124); await pause(0.2); up("\u{F703}", 124); await pause(0.1); let at = cat!.x, yellow = coin!.color
            try change("yellow", "red"); command("s")
            try await until(1, "the coin is still yellow") { coin?.color != yellow }
            try need(status == "saved" && w.hint.text.hasPrefix("saved. what you didn't change goes on."), "it says `\(status)`, `\(w.hint.text)`"); picture("26 saved, and it goes on")
            try need(score == 2 && cat?.x == at && w.run?.pid == pid && at > 420, "score \(score), the cat at \(cat?.x ?? 0) and not \(at)")
            try need(w.keys == .stage && !w.again.isHidden, "the keys go to \(w.keys)")
            try await until(3, "the bell never rings: \(w.printed.lines)") { rung != nil }
            try need(empty == 0, "\(empty) pictures without something of it"); let took = rung! - begun
            try need(took > 1.9 && took < 2.6, "the bell rang after \(took) s and not 2")
            try await until(1, "`saved` stays") { status == "running" }; try need(w.hint.text.hasPrefix("keys go to the program"), "the hint stays: `\(w.hint.text)`")
            command("s"); await pause(0.1); try need(status == "nothing new" && score == 2 && w.hint.text.contains("cmd-R"), "saved with nothing new it says `\(status)`, `\(w.hint.text)`"); picture("27 nothing new")
            await space(); try await until(1, "no point any more") { score == 3 }
            try change("  while key right\n    move right 10\n  when key space\n    score += 1\n", ""); command("s")
            try await until(1, "it isn't taken") { status == "saved" }; try need(w.keys == .text && score == 3, "nobody asks for keys any more, and they go to \(w.keys)")
            // saved again before the first answer: the newest one counts
            try fresh("prnt 1"); command("s"); w.editor.setText("print 2"); command("s")
            try await until(1, "printed: \(w.printed.lines), told on \(red)") { w.printed.lines == ["2"] && red.isEmpty && w.run != nil }
            return String(format: "the bell after %.2f s", took)
        }
        await check("slip while it runs") {
            let program = "score = 0\nshow \"score {score}\"\nzero = 0\ncat\n  x = 100\n  color = orange\n  repeat\n    move right 1\nclock\n  hidden = yes\n  every 100ms\n    score += 1\nbell\n  hidden = yes\n  wait 1500ms\n  print 5 / zero"
            try fresh(program); command("s")
            try await until(1, "it doesn't run") { score > 1 }; let pid = w.run!.pid
            @MainActor func goesOn(_ what: String, _ line: Int) async throws {
                try await until(1, "\(what): nothing is told") { red == [line] }
                let was = score, x = cat!.x; await pause(0.3)
                try need(w.run?.pid == pid && score > was && cat!.x > x, "\(what): the old one doesn't go on: \(was) then \(score)")
                try need(status == "the last good one goes on" && w.hint.text == "line \(line) needs a look. the last good one goes on." && w.keys == .text, "\(what): it says `\(status)`, `\(w.hint.text)`, keys \(w.keys)")
            }
            try change("orange", "orang"); command("s"); try await goesOn("a word nobody knows", 6); picture("28 a slip while it runs")
            try change("orang", "orange"); try change("zero = 0", "zero = 0\nnew = 1 / 0"); command("s"); try await goesOn("one that shows in its first moment", 4)
            // what the old one tells has the lines of its own text, and that one is a line longer now
            try await until(2, "the bell's mistake isn't told, only \(red)") { red == [4, 17] }
            try change("1 / 0", "2"); command("s"); try await until(1, "mended, it isn't taken") { status == "saved" }
            try need(red.isEmpty && w.run?.pid == pid && score > 5, "mended, told on \(red), score \(score)")
            try change("orange", "orang"); command("s"); w.editor.setText(program.replacingOccurrences(of: "orange", with: "red"), keepCaret: true)      // mended before it was told
            try await until(1, "it doesn't say that the line is another one now: `\(w.hint.text)`") { w.hint.text.contains("save again") }
            return nil
        }
        await check("starts over") {
            let program = "score = 0\nshow \"score {score}\"\ncat\n  color = orange\n  when key space\n    score += 1\n    print score"
            try fresh(program); try need(w.again.isHidden, "nothing runs, and the button is there"); command("s")
            @MainActor func points() async throws { try await until(1, "it doesn't run") { w.keys == .stage && score == 0 }; await space(); try await until(1, "no point") { score == 1 && w.printed.lines == ["1"] } }
            @MainActor func over(_ what: String, _ old: pid_t) async throws {
                try await until(1.5, "\(what): score \(score)") { score == 0 && w.printed.lines.isEmpty && gone(old) && w.run != nil && w.keys == .stage }
            }
            try await points(); var pid = w.run!.pid; command("r"); try await over("the key", pid)
            try need(status == "from the beginning", "it says `\(status)`"); picture("29 from the beginning")
            try await points(); pid = w.run!.pid; w.again.hover(true); try need(w.hint.text == "runs your program from the beginning. cmd-R does the same.", w.hint.text); w.again.hover(false)
            click(w.again); try await over("the button", pid)
            // it saves nothing
            try await points(); pid = w.run!.pid; try change("score += 1", "score += 5"); let typed = w.editor.string; command("r"); try await over("with something typed", pid)
            try need(w.editor.string == typed && w.isUnsaved && onDisk() == program && w.hint.text.contains("last saved"), "it saved, or says `\(w.hint.text)`"); try await points()
            w.editor.setText(program)
            // one that hangs
            pid = w.run!.pid; kill(pid, SIGSTOP); try await until(1.5, "`still busy` doesn't come") { status == "still busy" }; command("r"); try await over("while it hangs", pid)
            try await points()
            command("."); try need(w.run == nil && w.again.isHidden && status == "stopped", "it isn't stopped"); command("r"); try await until(1, "nothing begins") { score == 0 && w.run != nil }
            return nil
        }
        await check("a save waits") {
            @MainActor func busy(_ what: String) async throws { try await until(2, "\(what): `still busy` doesn't come, it says `\(status)`") { status == "still busy" } }
            // one that gives no answer at all, saved while that shows and before it does
            try fresh("score = 0\nshow \"score {score}\"\ncat\n  when key space\n    score += 1"); command("s")
            try await until(1, "it doesn't run") { w.keys == .stage && score == 0 }; await space(); try await until(1, "no point") { score == 1 }
            let stopped = w.run!.pid; let from = w.loads
            for wait in [0.8, 0.1] {
                kill(stopped, SIGSTOP); await pause(wait); command("s"); command("s"); await pause(1)
                try need(w.run?.pid == stopped && !gone(stopped) && status == "still busy" && w.hint.text == Run.saveWaits, "a save ended it, or it says `\(status)`, `\(w.hint.text)`")
                kill(stopped, SIGCONT); try await until(1, "it isn't taken: `\(status)`") { w.loads == from + (wait == 0.8 ? 1 : 2) && w.keys == .stage }; try need(status != "still busy" && w.hint.text != Run.saveWaits, "it still says `\(w.hint.text)`")
                await space(); try await until(1, "the point is gone: \(score)") { score == (wait == 0.8 ? 2 : 3) }
            }
            try need(w.loads == from + 2, "\(w.loads - from) saves were taken and not 2: those behind each other are one")
            // one that calculates for some 2 s, and one with a test without an end, which is told after 5 s
            for (what, lines) in [("2 s", "  n = 0\n  repeat 18000000\n    n += 1\n  give n"), ("without an end", "  repeat while k > 0\n    n = 1\n  give 9")] {
                let program = "score = 41\nshow \"score {score}\"\nk = 1\nteach heavy\n\(lines)\ngo = no\nwait 200ms\nscore = 42\ngo = yes\nwhen go and heavy > 5\n  go = no\n"
                @MainActor func run() async throws { w.editor.setText(program); command("r"); w.stop(); command("s"); try await until(2, "\(what): it doesn't run") { score == 41 }; try await busy(what) }
                try await run(); var pid = w.run!.pid; let loads = w.loads
                let mended = program.replacingOccurrences(of: "k > 0", with: "k > 5")      // else the new one hangs too, in its first moment, and the old one goes on
                for n in 1...3 { w.editor.setText(mended + "print \"\(n) at {score}\"", keepCaret: true); command("s") }
                try await until(1, "\(what): the hint is `\(w.hint.text)`") { w.hint.text == Run.saveWaits }; try need(w.run?.pid == pid && status == "still busy", "\(what): it says `\(status)`"); if what == "2 s" { picture("37 a save waits") }
                try await until(12, "\(what): the save isn't taken, printed \(w.printed.lines)") { w.printed.lines.contains("3 at 42") }
                try need(w.run?.pid == pid && w.loads == loads + 1 && !w.printed.lines.contains { $0.hasPrefix("1 at") || $0.hasPrefix("2 at") }, "\(what): \(w.loads - loads) taken, printed \(w.printed.lines)")
                try await run(); pid = w.run!.pid; w.editor.setText(program + "prnt 1", keepCaret: true); command("s"); let line = w.editor.lineCount
                try await until(12, "\(what): the wrong one isn't told, only \(red)") { red.contains(line) }
                try await until(6, "\(what), a wrong save: the score is \(score)") { score == 42 }; try need(w.run?.pid == pid && (status == "the last good one goes on" || status == "still busy"), "\(what), a wrong save: score \(score), `\(status)`")
                try await run(); pid = w.run!.pid; command("r"); let at = Run.clock
                try await until(1, "\(what): cmd-R does nothing") { gone(pid) && score == 41 }; try need(w.run != nil && w.run!.pid != pid && Run.clock - at < 1, "\(what): cmd-R")
            }
            return nil
        }
        await check("marks the letter") {
            let family = "👨‍👩‍👧", accent = "e\u{301}"
            let one = "print \"é ab\"", two = "print \"\(family) c\"", three = "print \"\(accent) d\"", long = "print \"" + String(repeating: "word ", count: 30) + "\""
            w.editor.setText([one, two, three, long].joined(separator: "\n")); command("s")
            try await until(1, "it doesn't run") { w.printed.lines.count == 4 }
            func bytes(_ part: String, _ line: String) -> String { let from = line[..<line.range(of: part)!.lowerBound].utf8.count + 1; return "\(from) \(from + part.utf8.count - 1)" }
            @MainActor func marked() -> [String] { w.editor.wrongLetters.map { (w.editor.string as NSString).substring(with: $0) } }
            /// the red dots of each line are where the letters are, and nowhere beside them
            @MainActor func dots(_ what: String) throws {
                for m in w.editor.marks {
                    let area = NSRect(x: m.minX - 8, y: m.minY, width: m.width + 16, height: m.height)
                    guard let rep = w.editor.bitmapImageRepForCachingDisplay(in: area) else { throw Bad(why: "no picture") }
                    w.editor.cacheDisplay(in: area, to: rep)
                    let s = CGFloat(rep.pixelsWide) / area.width
                    let red = (0..<rep.pixelsWide).filter { x in let c = rep.colorAt(x: x, y: rep.pixelsHigh / 2)!.usingColorSpace(.sRGB)!; return c.redComponent > 0.8 && c.greenComponent < 0.5 && c.blueComponent < 0.5 }
                    try need(!red.isEmpty && abs(CGFloat(red.first!) / s - 8) <= 1 && abs(CGFloat(red.last! + 1) / s - 8 - m.width) <= 1 && red.count == red.last! - red.first! + 1, "\(what): red from \(red.first ?? -1) to \(red.last ?? -1) of \(rep.pixelsWide), the letters are \(m.width) wide")
                }
            }
            let family4 = two[..<two.range(of: family)!.lowerBound].utf8.count + 6      // in the middle of it
            let said = ["problem 1 There is no `ab`.", "marks " + bytes("ab", one), "problem 2 No families.", "marks \(family4) \(family4)",
                        "problem 3 No accents.", "marks \(three[..<three.range(of: accent)!.lowerBound].utf8.count + 2) \(three[..<three.range(of: accent)!.lowerBound].utf8.count + 3)"]
            w.step(Event.all(said), w.stage.picture)
            try need(marked() == ["ab", family, accent] && red == [1, 2, 3], "marked are \(marked()) on \(red)"); try dots("each kind"); picture("30 the wrong letters")
            let m = w.editor.marks[0], x = w.editor.spot((one as NSString).range(of: "ab").location)!
            try need(m.minX == x.x && m.maxY == x.line.maxY && m.maxY < w.editor.messages[0].view.frame.minY, "the line is at \(m), its letters at \(x)")
            w.editor.setSelectedRange(NSRange(location: 0, length: 0)); w.window.makeFirstResponder(w.editor); enter()
            try need(marked() == ["ab", family, accent] && red == [2, 3, 4] && w.editor.string.hasPrefix("\n" + one), "after a new line above: \(marked()) on \(red)"); try dots("after a new line above")
            await turn(); command("z"); try need(w.editor.string.hasPrefix(one) && marked().count == 3, "undo gives `\(w.editor.string.prefix(20))`, \(marked())")
            try change("ab", "a"); try need(marked() == [family, accent] && red == [2, 3], "after a change of its line: \(marked()) on \(red)")
            command("s"); try await until(1, "it isn't taken") { status == "saved" }; try need(marked().isEmpty && red.isEmpty, "a save leaves \(marked())")
            let all = "word " + String(repeating: "word ", count: 29).dropLast()
            w.step(Event.all(["mistake 4 Too long.", "marks " + bytes(all, long)]), w.stage.picture)
            w.editor.setSelectedRange(NSRange(location: (w.editor.string as NSString).length, length: 0)); let rows = Int((lineNow().height / Style.codeLine).rounded())
            try need(marked() == [all] && rows > 2 && w.editor.marks.count == rows && Set(w.editor.marks.map { $0.minY }).count == rows && status == "the last good one goes on", "a line in several rows: \(w.editor.marks)"); try dots("in several rows"); picture("31 wrong letters in several rows")
            w.step(Event.all(["problem 1 Nobody has so many.", "marks 40 41"]), w.stage.picture); try need(marked() == [all], "letters that aren't there are marked: \(marked())")
            // files as other editors write them: with a mark at the beginning and other line ends, or with one byte for each letter
            for (name, data, row) in [("mark", Data([0xEF, 0xBB, 0xBF]) + Data("print \"é x\"\r\nprint \"é y\"\r\n".utf8), "\u{FEFF}print \"é x\""), ("old", Data([112, 114, 105, 110, 116, 32, 34, 0xE9, 32, 120, 34, 10]), "")] {
                let there = folder.appendingPathComponent(name + ".tell"); try data.write(to: there); w.open(w.files.known(there)); command("r")
                try await until(1, "\(name) doesn't run") { !w.printed.lines.isEmpty }
                w.step(Event.all(["problem 1 There is no `x`.", "marks " + (row.isEmpty ? "10 10" : bytes("x", row))] + (row.isEmpty ? [] : ["problem 2 There is no `y`.", "marks " + bytes("y", "print \"é y\"")])), w.stage.picture)
                try need(marked() == (row.isEmpty ? ["x"] : ["x", "y"]), "\(name): marked are \(marked())"); try dots(name)
            }
            return nil
        }
        await check("remarks") {
            let program = "player1 = 0\nplayer2 = 0\nprint player1", text = "`player2` gets a value, but nothing ever uses it. Did you mean `player1`?"
            @MainActor func kinds() -> [String] { w.editor.messages.map { "\($0.line) \($0.view.kind)" } }
            @MainActor func marked() -> [String] { w.editor.remarkedLetters.map { (w.editor.string as NSString).substring(with: $0) } }
            @MainActor func steps(_ lines: [String]) { w.step(Event.all(lines), w.stage.picture) }
            /// how many red dots there are in a part of the editor, by the same bounds as `dots` above, and how many gray ones
            @MainActor func dots(_ area: NSRect) -> (red: Int, gray: Int) {
                guard let rep = w.editor.bitmapImageRepForCachingDisplay(in: area) else { return (-1, -1) }
                w.editor.cacheDisplay(in: area, to: rep); var red = 0, gray = 0
                for x in 0..<rep.pixelsWide { for y in 0..<rep.pixelsHigh {
                    let c = rep.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!, r = c.redComponent, g = c.greenComponent, b = c.blueComponent
                    if r > 0.8 && g < 0.5 && b < 0.5 { red += 1 } else if min(r, g, b) > 0.4 && max(r, g, b) < 0.7 { gray += 1 }
                } }
                return (red, gray)
            }
            try fresh(program); let caret = w.editor.selectedRange(); command("s")
            try await until(1, "told is \(kinds()), printed \(w.printed.lines)") { kinds() == ["2 remark"] && w.printed.lines == ["0"] }
            var m = w.editor.messages[0]; let two = w.editor.bottom(of: 2), three = w.editor.bottom(of: 3) - Style.codeLine
            try need(m.view.text == text && m.view.accessibilityLabel() == "remark: " + text && marked() == ["player2"], "it says `\(m.view.text)` about \(marked())")
            try need(m.view.frame.minY >= two && m.view.frame.maxY <= three && m.view.frame.height > 20, "it stands from \(m.view.frame.minY) to \(m.view.frame.maxY), between \(two) and \(three)")
            try need(w.run != nil && status == "running" && !w.hint.text.contains("needs a look") && !w.editor.isRed(2) && w.keys == .text && w.editor.selectedRange() == caret, "`\(status)`, `\(w.hint.text)`, the keys go to \(w.keys)")
            let mark = w.editor.quietMarks[0], x = w.editor.spot((program as NSString).range(of: "player2").location)!
            try need(mark.minX == x.x && mark.maxY == x.line.maxY && mark.height == 1 && w.editor.marks.isEmpty, "the line under the letters is at \(mark)")
            try need(dots(w.editor.bounds).red == 0 && dots(mark).gray > Int(mark.width), "\(dots(w.editor.bounds)) dots, \(dots(mark)) under the letters, at \(mark)"); picture("34 a remark")
            // one that is wrong: the old program goes on, and what it said too
            try change("print player1", "print playr1"); command("s"); try await until(1, "told is \(kinds())") { kinds() == ["2 remark", "3 mistake"] }
            try need(status == "the last good one goes on" && w.hint.text.hasPrefix("line 3 needs a look") && w.editor.isRed(3) && !w.editor.isRed(2) && w.editor.wrongLetters.isEmpty && marked() == ["player2"], "`\(status)`, `\(w.hint.text)`"); picture("35 a remark and a mistake")
            try change("playr1", "player1"); command("s"); try await until(1, "mended, told is \(kinds())") { status == "saved" && kinds() == ["2 remark"] }
            // a problem goes before it, and it comes back
            m = w.editor.messages[0]; let place = m.view.frame
            steps(["problem 2 It went wrong.", "marks 11 11"]); try need(kinds() == ["2 problem"] && marked().isEmpty && m.view.isHidden && w.editor.isRed(2) && w.editor.marks.count == 1 && dots(w.editor.bounds).red > 0, "behind a problem: \(kinds()), \(marked())"); picture("36 a problem before the remark")
            steps(["remark 2 Another one."]); try need(kinds() == ["2 problem"], "a later one: \(kinds())")
            steps(["changed"]); try need(kinds() == ["2 remark"] && w.editor.messages[0].view === m.view && !m.view.isHidden && m.view.frame == place && !w.editor.isRed(2) && w.editor.marks.isEmpty && marked() == ["player2"], "after `changed`: \(kinds()), \(marked())")
            // it goes along with its line, and goes when that is changed
            w.editor.setSelectedRange(NSRange(location: 0, length: 0)); enter(); try need(kinds() == ["3 remark"] && marked() == ["player2"], "a new line above: \(kinds()), \(marked())"); back()
            try change("player2", "player3"); try need(kinds().isEmpty && marked().isEmpty, "its line is another one: \(kinds())")
            command("s"); try await until(1, "the new program's own: \(kinds())") { kinds() == ["2 remark"] && marked() == ["player3"] }
            // a new program tells its own
            steps(["again"]); try need(kinds().isEmpty, "it began again, and the old one stays: \(kinds())")
            steps(["remark 2 One.", "again", "remark 3 Two."]); try need(kinds() == ["3 remark"] && w.editor.messages[0].view.text == "Two.", "after `again`: \(kinds())")
            try change("print player1", "print player1 + player3"); command("s"); try await until(1, "all is right, and told is \(kinds())") { status == "saved" && kinds().isEmpty && marked().isEmpty }
            try fresh("playr = 1\nprint playr2"); command("s"); try await until(1, "nothing is told") { kinds() == ["2 mistake"] }; try need(w.run == nil, "a wrong one runs")
            // somebody writes further down: nothing moves, whatever comes and goes above
            let long = "player1 = 0\nplayer2 = 0\n" + String(repeating: "print player1\n", count: 80), below = "\n" + String(repeating: "print player1\n", count: 20)
            w.editor.setText(long + below); w.window.makeFirstResponder(w.editor); let at = NSRange(location: (long as NSString).length, length: 0)
            w.editor.setSelectedRange(at); w.editor.scrollRangeToVisible(NSRange(location: ((long + below) as NSString).length, length: 0))
            @MainActor func seen() -> CGFloat { w.editor.spot(at.location)!.line.minY - w.editorScroll.contentView.bounds.minY }
            let was = seen(); try need(was > 0 && was < w.editorScroll.contentView.bounds.height && w.editorScroll.contentView.bounds.minY > 200, "(it is scrolled: \(was))")
            command("s"); try await until(1, "nothing is told in a long one") { kinds() == ["2 remark"] }
            try need(abs(seen() - was) < 1 && w.keys == .text && w.editor.selectedRange() == at, "it comes, and the line one writes in goes from \(was) to \(seen())")
            command("s"); await pause(0.2); try need(kinds() == ["2 remark"] && abs(seen() - was) < 1, "saved again, it is at \(seen()) and not \(was)")
            write("p"); _ = try await self.seen(); try need(list.isOpen && abs(seen() - was) < 1, "typed there, the list is open: \(list.isOpen), \(seen()) and not \(was)"); let listed = list.list.frame
            steps(["again"]); try need(kinds().isEmpty && list.isOpen && abs(seen() - was) < 1 && list.list.frame == listed, "it goes while the list is open: \(list.isOpen), \(seen()) and not \(was)"); try standsRight()
            steps(["remark 82 Just here.", "remark 2 There."]); try need(kinds() == ["2 remark", "82 remark"] && list.isOpen && abs(seen() - was) < Style.codeLine * 3, "two come while the list is open: \(kinds()), \(list.isOpen)"); try standsRight(); press("\u{1b}", 53)
            // many of them
            let many = (1...300).map { "print \($0)" }.joined(separator: "\n"); w.editor.setText(many); command("s"); try await until(1, "it doesn't run") { w.printed.lines.last == "300" }
            let from = Run.clock; steps((1...300).map { "remark \($0) This is the text of a remark, and it goes on for a while so that it needs two rows." }); let took = Run.clock - from
            try need(kinds().count == 300, "\(kinds().count) of 300"); w.editor.setText("")
            return String(format: "300 of them in %.0f ms", took * 1000)
        }
        await check("never ends") {
            let letters = "abcdefghijklmnopqrstuvwxyzabcdefghijklmn"; var times: [String] = []
            for body in ["  n += 1", "  n += 1\n  print n"] {          // the second one also prints without an end
                let program = "n = 0\nrepeat while yes\n" + body
                try fresh(program); enter(); back(); command("s"); let pid = w.run!.pid
                await pause(0.6); let from = Run.clock
                for c in letters { write(String(c)); await pause(0.005) }
                let took = Run.clock - from; times.append(String(format: "%.2f s", took))
                try need(w.editor.string == program + "\n" + letters && took < 1, "`\(w.editor.string)` after \(took) s")
                try need(!gone(pid) && w.run != nil && w.main.title == "stop", "it doesn't run any more")
                click(w.main)
                try await until(1, "it wasn't stopped") { w.run == nil && gone(pid) }
                try need(w.editor.string == program + "\n" + letters && w.isUnsaved, "the text isn't whole")
            }
            try need(w.printed.lines.count == 1000, "\(w.printed.lines.count) lines are kept"); picture("10 stopped")
            return "40 letters in " + times.joined(separator: " and ")
        }
        await check("hangs") {
            try fresh("say \"hello\""); command("s"); let pid = w.run!.pid
            try await until(1, "it doesn't run") { !w.stage.picture.says.isEmpty }
            kill(pid, SIGSTOP)
            try await until(1.5, "`still busy` doesn't come") { w.stageStrip.status == "still busy" }
            write("x"); try need(w.editor.string == "say \"hello\"x", "typing doesn't go on"); back()
            command("."); try need(w.run == nil, "stop does nothing")
            try await until(1, "the process is still there") { gone(pid) }
            return nil
        }
        await check("killed") {
            command("s"); let pid = w.run!.pid
            try await until(1, "it doesn't run") { !w.stage.picture.says.isEmpty }
            kill(pid, SIGKILL)
            try await until(1, "nothing is said") { w.hint.text == "the program stopped by itself. your text is safe." }
            try need(w.run == nil && w.main.title == "save and run" && w.editor.string == "say \"hello\"", "the window doesn't know")
            return nil
        }
        await check("asks") {
            try fresh("a = ask \"How many?\"\nprint a * 2"); command("s")
            try await until(1, "no question") { w.keys == .question && w.printed.lines == ["How many?"] }
            write("21"); await pause(0.05)
            let first = w.printed.view.convert(NSRect(x: 0, y: w.printed.view.textContainerInset.height, width: 1, height: 18), to: w.printed)
            try need(first.minY >= 0 && first.maxY <= w.printed.boxFrame.frame.minY, "the question isn't whole above its box: \(first), \(w.printed.boxFrame.frame)")
            picture("4 a question"); enter()
            try await until(1, "printed: \(w.printed.lines)") { w.printed.lines.last == "42" }
            try need(w.printed.lines == ["How many?", "› 21", "42"] && !w.printed.asks && w.keys == .text, "the box is still there")
            try await until(0.2, "to be seen: \(w.printed.view.string)") { w.printed.view.string == "How many?\n› 21\n42" }
            return nil
        }
        await check("plays") {
            try fresh("score = 0\nshow \"score {score}\"\nsay \"catch the coin\"\ncat\n  x = 100\n  color = orange\n  text = \"cat\"\n  say \"meow\"\n  while key right\n    move right 10\n  when clicked\n    print \"ouch\"\ncoin\n  x = 600\n  color = yellow\n  shape = circle\n  when touches cat\n    score += 1\nmoon\n  y = 120\n  x = 650\n  size = 90\n  shape = triangle\n  color = blue")
            command("s")
            try await until(1, "the keys don't go to the program") { w.keys == .stage && w.stage.picture.things.count == 3 }
            @MainActor func x() -> CGFloat { w.stage.picture.things[0].x }
            down("\u{F703}", 124); try await until(1, "a held key doesn't move it") { x() > 200 }
            w.main.hover(true); await pause(0.02); picture("2 a game with a hint"); w.main.hover(false)
            up("\u{F703}", 124); await pause(0.1); var at = x(); await pause(0.15)
            try need(x() == at, "it goes on after the key came up")
            let r = w.stage.screen, s = r.width / Stage.size.width
            click(w.stage, NSPoint(x: r.minX + x() * s, y: r.minY + 300 * s))
            try await until(1, "a click doesn't count") { w.printed.lines == ["ouch"] }
            down("\u{F703}", 124); try await until(1.5, "it never touches the coin") { w.stage.picture.shows == ["score 1"] }
            click(w.editorScroll, NSPoint(x: 200, y: 200)); await pause(0.1); at = x(); await pause(0.15)
            try need(w.keys == .text && x() == at && w.stage.held.isEmpty, "after the change to the text: \(w.keys), x \(at) then \(x()), held \(w.stage.held)")
            return nil
        }
        await check("files") {
            let one = w.url!
            command("n"); let two = w.url!; try need(two != one && w.files.exists(two) && Files.name(two).hasPrefix("program "), "no new program")
            write("print 1"); command("s")
            @MainActor func rename(_ to: String) { w.rename(); w.window.firstResponder?.selectAll(nil); write(to); enter() }
            rename("moon"); try need(Files.name(w.url) == "moon" && w.files.exists(w.url) && !w.files.exists(two), "it wasn't renamed: \(w.url.path)")
            let moon = w.url!, before = try? String(contentsOf: one, encoding: .utf8)
            rename(Files.name(one)); try need(w.url == moon && w.hint.text.contains("already a program") && (try? String(contentsOf: one, encoding: .utf8)) == before, "a taken name: \(w.hint.text)")
            press("\u{1b}", 53); try need(w.keys == .text, "escape doesn't close the name")
            try? "print 2".write(to: moon, atomically: true, encoding: .utf8); w.look()
            try need(w.editor.string == "print 2" && !w.isUnsaved, "a file changed from outside isn't read again")
            write("x"); try? "print 3".write(to: moon, atomically: true, encoding: .utf8); w.look()
            try need(w.editor.string == "print 2x", "what wasn't saved was written over: \(w.editor.string)")
            click(w.program); try need(w.menu != nil, "the menu doesn't open")
            press("\u{1b}", 53); try need(w.menu == nil && w.editor.string == "print 2x", "escape doesn't close the menu")
            click(w.program); try need(w.menu != nil, "the menu doesn't open again")
            await pause(0.05); picture("5 the program menu")
            let rows = w.menu!.rows
            try need(rows.contains { $0.title == "moon" && $0.on && $0.detail == "not saved yet" }, "the menu doesn't show it")
            click(rows.first { $0.title == Files.name(one) }!)
            try await until(1, "the other one doesn't open") { w.url == one && w.menu == nil }
            w.open(moon); try need(w.editor.string == "print 2x" && w.isUnsaved, "what wasn't saved didn't come back")
            command("s"); let beside = moon.deletingLastPathComponent().appendingPathComponent("moon 2.tell")
            func text(_ u: URL) -> String? { try? String(contentsOf: u, encoding: .utf8) }
            try need(text(moon) == "print 2x" && text(beside) == "print 3" && w.hint.text.contains("moon 2"), "a file changed from outside was written over: \(w.hint.text)")
            // a place for unsaved text that can't be written: nothing may take the text's place
            let unsaved = w.files.programs.deletingLastPathComponent().appendingPathComponent("support/unsaved")
            write("y"); w.keep(); try? FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: unsaved.path)
            write("z"); w.open(one); let stayed = w.url == moon && w.editor.string.contains("yz"); command("n"); let still = w.url == moon && w.editor.string.contains("yz"), told = w.hint.text
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: unsaved.path)
            try need(stayed && still && told.contains("can't be kept"), "text that couldn't be kept was thrown away: \(told)")
            let there = folder.appendingPathComponent("elsewhere.tell"); try? "print 4\r\nprint 5".write(to: there, atomically: true, encoding: .utf8)
            w.open(w.files.known(there)); try need(w.editor.string == "print 4\nprint 5" && w.url == there, "a file from somewhere else")
            return nil
        }
        await check("suggests") {
            try fresh(""); w.showPage("first")
            write("p"); let first = try await seen()
            try need(names.first == "print" && list.isOpen, "after `p` there are \(names)")
            let top = list.list.rows[0].row
            try need(top.help == "Writes texts and values on a line." && top.example == "print \"hello\"", "print says `\(top.help)`, `\(top.example)`")
            try standsRight(); try goesOn(false); picture("14 the first list"); await turn()
            press("\t", 48); try need(w.editor.string == "print" && !list.isOpen, "tab gave `\(w.editor.string)`")
            await turn(); command("z"); try need(w.editor.string == "p", "one undo gave `\(w.editor.string)`")
            // slowly, as a person types: the list opens once for a word, and doesn't come and go
            try fresh(""); var changes = 0, open = false; let before = list.onChange; list.onChange = { [weak self] in if let now = self?.list.isOpen, now != open { open = now; changes += 1 }; before() }
            for c in "print" { write(String(c)); _ = try await seen(); try need(list.isOpen, "it is gone after `\(w.editor.string)`"); await pause(0.05) }
            list.onChange = before; try need(changes == 1, "it opened and closed \(changes) times in one word")
            // an empty line
            try fresh(""); command(" ", .control); _ = try await seen()
            try need(names.count > 20 && names.contains("when") && names.contains("move"), "ctrl-space on an empty line shows \(names)"); try standsRight(); picture("15 an empty line")
            for _ in 0..<names.count { press("\u{F701}", 125) }
            try need(list.list.chosen == names.count - 1 && w.editor.string.isEmpty, "down doesn't go to the last one"); try standsRight()
            press("\u{F700}", 126); try need(list.list.chosen == names.count - 2, "up doesn't go back")
            press("\u{1b}", 53); try need(!list.isOpen && w.hint.text.contains("ctrl-space"), "escape leaves it, or the hint is `\(w.hint.text)`")
            press("\u{1b}", 53, .option); _ = try await seen(); try need(list.isOpen, "option-escape brings no list"); press("\u{1b}", 53)
            // colors, in a thing
            try fresh("cat\n  color ="); write(" "); _ = try await seen()
            try need(names.count > 5 && names.first == "black", "for a color there are \(names)"); try standsRight(); try goesOn(true); picture("16 colors to choose from")
            let count = names.count
            for _ in 0..<count / 2 { press("\u{F701}", 125) }; try standsRight(); try goesOn(true); picture("24 a middle row")
            for _ in 0..<count { press("\u{F701}", 125) }; try standsRight(); try goesOn(true); picture("25 the last row")
            for _ in 0..<count { press("\u{F700}", 126) }; try goesOn(true)
            write("b"); _ = try await seen(); try goesOn(names.count > 5); try need(names.count < count, "`b` leaves all \(count)"); back(); _ = try await seen()
            let second = names[1]; await turn(); press("\u{F701}", 125); press("\t", 48)
            try need(w.editor.string == "cat\n  color = " + second, "down and tab gave `\(w.editor.string)`")
            await turn(); command("z"); try need(w.editor.string == "cat\n  color = ", "one undo gave `\(w.editor.string)`")
            // a value to type: its name isn't a word. And a click takes
            try fresh("wait"); write(" "); _ = try await seen()
            try standsRight(); try need(list.list.rows[0].row.kind == "typed" && names[0] == "2s", "after `wait ` there are \(names)"); picture("17 a value to type")
            click(list.list.rows[0]); try need(w.editor.string == "wait 2s" && w.keys == .text, "a click gave `\(w.editor.string)`, keys \(w.keys)")
            try fresh("x = load"); write(" "); _ = try await seen(); try standsRight()
            try need(names[0].hasPrefix("\""), "after `load ` there are \(names)"); press("\t", 48); try need(w.editor.string == "x = load " + quoted, "a text gave `\(w.editor.string)`")
            // the longest help, and the wheel
            try fresh("x = sor"); _ = try await seen(); try need(names == ["sorted"], "after `sor`: \(names)")
            let row = list.list.rows[0]; try need(row.row.help.count > 130 && row.frame.height > 4 * Style.pageLine, "its help has \(row.row.help.count) letters in a row \(row.frame.height) high"); try standsRight(); picture("18 a long help")
            try fresh(""); command(" ", .control); _ = try await seen()
            let wheel = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -100, wheel2: 0, wheel3: 0)!
            let was = list.list.scroll.contentView.bounds.minY; list.list.scroll.scrollWheel(with: NSEvent(cgEvent: wheel)!)
            try await until(1, "the wheel doesn't scroll it") { list.list.scroll.contentView.bounds.minY > was }
            try need(list.isOpen, "the wheel closed it"); try goesOn(true)
            // how long it takes
            let body = String(repeating: "score = 5\nwhen score is 5\n  print \"a {score}\" -- note\ncat\n  size = 40\n", count: 200).components(separatedBy: "\n").enumerated().map { $1 == "cat" ? "cat\($0)" : $1 }.joined(separator: "\n")
            w.editor.setText(body); w.editor.setSelectedRange(NSRange(location: (body as NSString).length, length: 0))
            try need(w.editor.lineCount > 1000, "\(w.editor.lineCount) lines"); var slowest = 0.0, n = 0
            for line in ["print score", "when score is", "tell cat4 to", "x = biggest sco"] { for c in line { if n < 40 { write(String(c)); slowest = max(slowest, try await seen()); n += 1 } }; enter() }
            w.editor.setText("")
            try need(n == 40 && first < 0.1 && slowest < 0.1, "\(n) letters: the first list took \(first) s, the slowest in 1000 lines \(slowest) s")
            return String(format: "the first list after %.0f ms, in 1000 lines the slowest of 40 letters %.0f ms", first * 1000, slowest * 1000)
        }
        await check("suggests nothing by force") {
            let program = "score = 0\ncat\n  color = orange\n  when clicked\n    move up 5\n    if score is 5\n      say \"it is {score}\"\nteach hop far\n  move up far\nhop 10\nwait 2s\nprint \"over\""
            try fresh(program)                                         // at once, faster than any answer
            // and with all the time for the list to come: it is there again and again, and nothing of it gets into the text
            try fresh(""); var open = 0
            for (i, line) in program.components(separatedBy: "\n").enumerated() {
                if i > 0 { enter(); try need(!list.isOpen, "it is open after a return") }
                let want = line.prefix { $0 == " " }.count, has = w.editor.string.reversed().prefix { $0 == " " }.count
                for _ in 0..<max(0, want - has) / 2 { press("\t", 48) }
                for _ in 0..<max(0, has - want) / 2 { back() }
                for c in line.dropFirst(want) { write(String(c)); _ = try await seen(); if list.isOpen { open += 1; try standsRight() } }
            }
            try need(w.editor.string == program && open > 40, "with the list open \(open) times the text is `\(w.editor.string)`")
            try fresh("score = 1"); enter(); write("scor"); _ = try await seen(); try need(list.isOpen, "no list for `scor`")
            enter(); try need(w.editor.string == "score = 1\nscor\n" && !list.isOpen, "return gave `\(w.editor.string)`")
            press("\t", 48); try need(w.editor.string.hasSuffix("\n  "), "tab on an empty line gave `\(w.editor.string)`")
            write("pri"); _ = try await seen(); press("\u{1b}", 53); try need(!list.isOpen, "escape doesn't close it")
            write("n"); await pause(0.1); try need(!list.isOpen, "it comes back in the same word")
            press("\t", 48); try need(w.editor.string.hasSuffix("\n    prin"), "tab with the list closed gave `\(w.editor.string)`")
            press("\u{19}", 48, .shift); try need(w.editor.string.hasSuffix("\n  prin"), "shift-tab gave `\(w.editor.string)`")
            click(w.program); press("\u{1b}", 53); try need(w.menu == nil, "escape doesn't close the menu any more")
            write("t s"); _ = try await seen(); try need(list.isOpen, "the next word brings no list")
            press("\u{19}", 48, .shift); try need(w.editor.string.hasSuffix("\nprint s"), "shift-tab with the list open gave `\(w.editor.string)`")
            // what closes it
            @MainActor func closes(_ why: String, _ what: () -> Void) async throws {
                try fresh("score = 1"); enter(); write("sc"); _ = try await seen(); try need(list.isOpen, "no list before: \(why)")
                what(); await pause(0.05); try need(!list.isOpen, "it stays open: \(why)")
            }
            try await closes("the caret goes left") { press("\u{F702}", 123) }
            try await closes("a click elsewhere") { click(w.editor, NSPoint(x: Style.gutter + 5, y: 12)) }
            try await closes("undo") { command("z") }
            try await closes("a save") { command("s") }
            try await closes("the menu") { click(w.program) }; w.closeMenu()
            try await closes("the window loses the keys") { NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: w.window) }
            try await closes("another view has the keys") { w.window.makeFirstResponder(w.stage) }
            let long = String(repeating: "print 1\n", count: 10) + "\n" + String(repeating: "print 1\n", count: 90)
            w.editor.setText(long); w.window.makeFirstResponder(w.editor); w.editor.setSelectedRange(NSRange(location: 8 * 10, length: 0)); write("p"); _ = try await seen(); try need(list.isOpen, "no list in a long program")
            w.editorScroll.contentView.scroll(to: NSPoint(x: 0, y: 60)); try need(!list.isOpen, "it stays while the text scrolls")
            w.editor.setText("score = 1\n"); w.editor.setSelectedRange(NSRange(location: 10, length: 0))
            w.editor.setMarkedText("s", selectedRange: NSRange(location: 1, length: 0), replacementRange: NSRange(location: NSNotFound, length: 0)); await pause(0.05)
            try need(!list.isOpen, "it comes while a letter is composed"); w.editor.unmarkText(); w.editor.setText("")
            return "open after \(open) letters"
        }
        await check("suggests with a mistake elsewhere") {
            w.editor.setText("name = \"never closed\nels\n  print 1\nhero\n  x = 1\nteach dance\n  print 1\nscore = 5\n")
            for word in ["hero", "dance", "score"] {
                w.editor.setSelectedRange(NSRange(location: (w.editor.string as NSString).length, length: 0))
                write(word == "hero" ? "tell he" : String(word.prefix(2))); _ = try await seen()
                try need(names.contains(word), "`\(word)` isn't in \(names)"); enter()
            }
            w.editor.setText(""); return nil
        }
        await check("suggests though its process dies") {
            try fresh("print"); enter(); let old = list.words.pid!
            write("p"); kill(old, SIGKILL); try await until(1, "it doesn't notice") { list.words.pid == nil }
            write("r"); let again = try await seen(); try need(list.isOpen && names.first == "print" && list.words.pid != old, "it doesn't come again")
            let pid = list.words.pid!; kill(pid, SIGSTOP); enter()
            let from = Run.clock; write("print 12"); let took = Run.clock - from; await pause(0.3)
            let stopped = !list.isOpen && w.editor.string == "print\npr\nprint 12"; kill(pid, SIGCONT)
            try need(stopped && took < 0.5, "while it hangs the text is `\(w.editor.string)` after \(took) s")
            enter(); write("p"); _ = try await seen(); try need(list.isOpen, "it goes on, and there is no list")
            // one that always dies at once isn't begun for ever
            let own = Words(resources: w.resources, app: "window", errors: .standardError)
            for i in 1...3 { _ = own.ask("p", 1); try need(own.pid != nil, "it isn't begun again after \(i - 1) ends"); kill(own.pid!, SIGKILL); try await until(1, "it doesn't notice") { own.pid == nil } }
            _ = own.ask("p", 1); try need(own.pid == nil, "it is begun a fourth time"); own.end()
            return String(format: "back after %.0f ms, 8 letters in %.0f ms while it hangs", again * 1000, took * 1000)
        }
        await check("suggests where there is room") {
            @MainActor func end(_ text: String) { w.editor.setText(text); let at = NSRange(location: (text as NSString).length, length: 0); w.editor.setSelectedRange(at); w.editor.scrollRangeToVisible(at) }
            end(String(repeating: "print 1\n", count: 60)); write("p"); _ = try await seen(); try standsRight()
            try need(list.list.frame.maxY <= lineNow().minY, "at the last line it isn't above"); let high = list.list.frame.maxY
            write("r"); _ = try await seen(); try standsRight(); try need(list.list.frame.maxY == high, "it jumps while the word is typed on"); picture("19 at the last line")
            end("score = 5\nx = 1"); while w.editor.spot((w.editor.string as NSString).length)!.x < w.editorScroll.contentView.bounds.width - 60 { write(" + 1") }
            write(" + sc"); _ = try await seen(); try standsRight(); picture("20 at the right edge")
            let left = w.editor.convert(NSPoint(x: Style.gutter, y: 0), to: w.root).x
            try need(lineNow().height > Style.codeLine && abs(list.list.frame.minX - left) <= 1, "its word begins a new row at \(left), and the list is at \(list.list.frame.minX)")
            for _ in 0..<12 { write(" + 1") }; write(" + sc"); _ = try await seen(); try standsRight()      // the line is broken into two rows now
            end("café = \"é\"\nprint \"é\" "); write("caf"); _ = try await seen(); try standsRight(); try need(names == ["café"], "with é before it: \(names)")
            press("\t", 48); try need(w.editor.string == "café = \"é\"\nprint \"é\" café", "with é before it tab gave `\(w.editor.string)`")
            w.editor.setText("print 1\n\nnosuchword 5\nprint 2"); command("s"); try await until(1, "nothing is told") { red == [3] }
            w.editor.setSelectedRange(NSRange(location: 8, length: 0)); write("p"); _ = try await seen()
            try need(red == [3] && list.isOpen, "told on \(red), open \(list.isOpen)"); try standsRight()
            try need(list.list.frame.intersects(w.editor.convert(w.editor.messages[0].view.frame, to: w.root)), "it isn't over the message"); picture("21 over a message")
            w.editor.tell(problem: Slip(line: 0, text: "one more")); try standsRight()
            let was = w.window.frame; w.window.setContentSize(Style.smallest); w.showPage("first"); w.root.layoutSubtreeIfNeeded()
            end("cat\n  color ="); write(" "); _ = try await seen(); try standsRight(); picture("22 the smallest window")
            end("x = sor"); write("t"); _ = try await seen(); try standsRight(); picture("23 a long help in the smallest window")
            w.window.setFrame(was, display: true); w.editor.setText(""); return nil
        }
        await check("curly quotes") {
            try fresh("print \"it's -- a (c)\"  teh"); return nil
        }
        await check("colors") {
            let program = """
            Score = 5 -- each note
            print "a {score + 2} is" 2s
            when score is 5
              box.each = "{joined bag ", "}"
            css = "body { color: " + name + " }"
            - if yes
              print 1
            print "it's -- no note"
            cat
              teach hop
                move up 5
            tell cat hop
            """
            try fresh(""); w.editor.setText(program)
            @MainActor func look() -> String {                                    // one letter for each: w a word of Tell, d one that does something, c a thing, t a text, v a number, n a note, . the rest
                let layout = w.editor.layoutManager!, text = w.editor.string as NSString
                return String((0..<text.length).map { i -> Character in
                    if text.character(at: i) == 10 { return "\n" }
                    switch layout.temporaryAttribute(.foregroundColor, atCharacterIndex: i, effectiveRange: nil) as? NSColor {
                    case Style.product?: return "w"; case Style.does?: return "d"; case Style.thing?: return "c"; case Style.text?: return "t"; case Style.number?: return "v"; case Style.dim?: return "n"; default: return "."
                    }
                })
            }
            let want = """
            ........v.nnnnnnnnnnnn
            ddddd.tttt........vttttt.vv
            wwww.......ww.v
            .............ttdddddd.....tttttt
            ......tttttttttttttttt..........tttt
            nnnnnnnn
            ..nnnnnnn
            ddddd.ttttttttttttttttt
            ccc
            ..wwwww.ddd
            ....dddd.dd.v
            wwww.ccc.ddd
            """
            let got = look()
            try need(got == want, "it is\n\(got)")
            picture("13 colors")
            w.editor.setSelectedRange(NSRange(location: 0, length: 0)); write("-"); write(" ")
            try need(look().hasPrefix("nnnnnnnnnn"), "a line that was just turned off isn't dim")
            command("z"); try need(!w.editor.string.hasPrefix("- S") && look().hasPrefix("....."), "undo leaves its colors: \(w.editor.string.prefix(12))")
            let long = String(repeating: "when score is 5 and name is \"a {b}\"\n  print 12 -- note\n", count: 500), start = Date()
            w.editor.setText(long); let took = Date().timeIntervalSince(start)
            _ = w.editor.tint!.pieces(long); let all = Date(); _ = w.editor.tint!.pieces(long); let alone = Date().timeIntervalSince(all)
            try need(w.editor.tint!.words.count == 25, "Tell has \(w.editor.tint!.words.count) words here")
            try need(w.editor.tint!.does.isSuperset(of: ["print", "move", "sorted", "key", "red", "circle", "size"]), "what the window brings isn't known")
            w.editor.setText("")
            return "1000 lines read in \(Int(alone * 1000)) ms, shown in \(Int(took * 1000)) ms"
        }
        await check("pages") {
            for (page, n) in [("card", 1), ("rules", 1), ("words", 1), ("library", 1), ("first", w.pane.stepCount)] {
                let tab = w.tabs.first { $0.0 == page }!.1
                if w.files.state.page != page { click(tab); try await until(1, "\(page) doesn't open") { w.files.state.page == page } }
                w.root.layoutSubtreeIfNeeded()
                for step in 0..<n {
                    if page == "first" { try need(w.pane.step == step && w.pane.strip.status == "step \(step + 1) of 9", "it is \(w.pane.strip.status)") }
                    try whole("\(page) \(step + 1)")
                    if page == "first" {
                        let program = w.pane.code(step: step).joined(separator: "\n")
                        if step == 0 { try fresh(program) } else { w.window.makeFirstResponder(w.editor); w.editor.selectAll(nil); type(program); try need(w.editor.string == program, "typed, and the text is `\(w.editor.string)`") }
                        do { try await promised(step) } catch { throw Bad(why: "step \(step + 1): \((error as? Bad)?.why ?? "")") }
                        if step < n - 1 { click(w.pane.next); try await until(1, "next does nothing") { w.pane.step == step + 1 } } else { try need(!w.pane.next.enabled, "there is a step 10") }
                    } else { picture("7 \(page)"); picture("8 \(page), all of it", w.pane.view) }
                }
            }
            return "\(w.pane.stepCount) steps"
        }
        try? shown.write(to: folder.appendingPathComponent("shown.txt"), atomically: true, encoding: .utf8)
        // the rest is for the second start: something typed, and the end comes at once
        w.open(w.files.programs.appendingPathComponent("moon.tell")); w.editor.selectAll(nil)
        w.window.setFrame(NSRect(x: w.window.frame.minX + 10, y: w.window.frame.minY + 20, width: 1100, height: 700), display: true)
        w.showPage("card"); write("-- not saved")
        let f = w.window.frame
        try? "\(f.minX) \(f.minY) \(f.width) \(f.height)".write(to: folder.appendingPathComponent("frame.txt"), atomically: true, encoding: .utf8)
        try? "\(getpid())".write(to: folder.appendingPathComponent("end-me.txt"), atomically: true, encoding: .utf8)
    }
    /// Saves this step of the first 10 minutes while the one before it runs, and looks for all that stands under `What should happen`
    private func promised(_ step: Int) async throws {
        if step == 7 || step == 8 { try await until(10, "the coin stays at the cat") { !together } }      // it goes away by itself
        let before = score, old = cat, loads = w.loads
        command("s")
        if step == 2 {
            try await until(1, "no mistake") { red == [2] }
            try need(w.editor.messages[0].view.text.contains("`orange`") && w.run != nil && cat?.x == old?.x && cat != nil, "it says `\(w.editor.messages[0].view.text)`, and the cat is \(cat == nil ? "gone" : "there")")
            picture("6 step 3")
            try change("orang", "orange"); command("s"); try await until(1, "mended, it isn't taken") { red.isEmpty && w.loads > loads }
            return try need(cat != nil, "the cat is gone")
        }
        try await until(1, "it doesn't start: `\(status)`, \(w.editor.messages.first?.view.text ?? "")") { w.run != nil && (step == 0 || w.loads > loads) }
        picture("6 step \(step + 1)")
        @MainActor func says(_ text: String, _ at: Thing?) -> Bool { w.stage.picture.says.contains { $0.text == text && $0.at.map { p in p.x == at?.x && p.y == at?.y } ?? (at == nil) } }
        switch step {
        case 0:
            try await until(1, "no hello") { says("hello", nil) }; let from = Run.clock
            try await until(3, "hello stays") { w.stage.picture.says.isEmpty }; try need(Run.clock - from > 1.5, "hello was there for \(Run.clock - from) s")
        case 1: try await until(1, "no cat that says meow") { cat?.x == 400 && cat?.y == 300 && says("meow", cat) }
        case 3:
            try await until(1, "the keys go to \(w.keys)") { w.keys == .stage }; let x = cat!.x
            down("\u{F703}", 124); try await until(1, "it doesn't walk to the right") { cat!.x > x + 50 }; up("\u{F703}", 124); await pause(0.1)
            let far = cat!.x; await pause(0.1); try need(cat!.x == far, "it doesn't stop")
            down("\u{F702}", 123); try await until(1, "it doesn't walk to the left") { cat!.x < far - 50 }; up("\u{F702}", 123)
        case 4:
            try await until(1, "the keys go to \(w.keys)") { w.keys == .stage }; let floor = cat!.y; var jumps = 0, high = false
            drawn = { if let y = $0.things.first?.y { if y < floor - 20 && !high { high = true; jumps += 1 } else if y == floor { high = false } } }
            down(" ", 49); try await until(1, "it doesn't jump") { jumps == 1 }; await pause(1.2); up(" ", 49); try need(jumps == 1 && !high, "it jumps \(jumps) times"); drawn = { _ in }
        case 5: try need(score == 0, "score \(score)"); let x = coin!.x; try await walk(1); try await until(0.5, "the coin is where it was") { coin!.x != x }
            let left = cat!.x > 400; if together { down(left ? "\u{F702}" : "\u{F703}", left ? 123 : 124); try await until(1, "the cat doesn't go") { !together }; up(left ? "\u{F702}" : "\u{F703}", left ? 123 : 124); await pause(0.1) }
        case 6:
            try need(score == before && before > 0 && coin?.shape == "circle", "score \(score) after \(before), the cat at \(cat?.x ?? -1), the coin at \(coin?.x ?? -1), a \(coin?.shape ?? "")")
            let x = coin!.x; try await until(3.5, "the coin stays") { coin!.x != x }
        case 7:
            try need(score == before, "score \(score) after \(before)"); try await walk(before + 1); try await until(0.5, "met, and no `here!`") { says("here!", coin) }
            // 2 s after the last hop. It may hop by itself or meet the cat again meanwhile, but between two hops by itself are 3 s
            try await until(8, "`here!` stays") { !says("here!", coin) }; try await until(3.5, "and no `here!` by itself") { says("here!", coin) }
            try await somethingElse()
        default:
            try need(score == before, "score \(score) after \(before)"); command("r"); try await until(1, "cmd-R leaves \(score) points") { score == 0 && w.keys == .stage }
            for n in 1...5 { try await walk(n); if n == 4 { try need(!says("You win!", nil), "it is won with 4") } }
            try await until(0.5, "5 points, and nobody wins") { says("You win!", nil) }; picture("6 step 9, won")
        }
        try need(red.isEmpty, "told on \(red)")
    }
    /// in the game of step 8: another color, then a slip, and it can still be played
    private func somethingElse() async throws {
        try await walk(max(2, score)); try await until(10, "the coin stays at the cat") { !together }
        let was = score, at = cat!.x, color = coin!.color; var loads = w.loads
        try change("yellow", "red"); command("s"); try await until(1, "another color isn't taken") { w.loads > loads && coin!.color != color }
        try need(score == was && cat!.x == at, "another color: score \(score) after \(was), the cat at \(cat!.x) after \(at)"); picture("32 step 8, another color")
        try change("circle", "circl"); command("s"); try await until(1, "the slip isn't told") { red.count == 1 }
        click(w.stage); down("\u{F703}", 124); try await until(1, "the cat doesn't walk any more") { abs(cat!.x - at) > 50 }; up("\u{F703}", 124); picture("33 step 8, a slip")
        loads = w.loads; try change("circl", "circle"); command("s"); try await until(1, "mended, it isn't taken") { w.loads > loads }
    }
    private func whole(_ name: String) throws {                        // all the text is laid out inside the pane, and no line of code is broken in two
        let v = w.pane.view, layout = v.layoutManager!, box = v.textContainer!, ns = v.string as NSString
        layout.ensureLayout(for: box)
        try need(v.frame.width == Style.page && ns.length > 100, "\(name) is \(v.frame.width) wide with \(ns.length) letters")
        try need(layout.glyphRange(for: box).length == layout.numberOfGlyphs && layout.usedRect(for: box).maxY + v.textContainerOrigin.y <= v.frame.height, "\(name) doesn't fit")
        var why: String?
        layout.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: layout.numberOfGlyphs)) { _, used, _, glyphs, _ in
            if used.maxX + v.textContainerOrigin.x > v.frame.width { why = "\(name) is too wide" }
            let at = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil), p = ns.paragraphRange(for: at)
            if v.textStorage!.attribute(PageView.code, at: p.location, effectiveRange: nil) != nil, at.length != p.length { why = "\(name): a line of code is broken: \(ns.substring(with: p))" }
        }
        if let why { throw Bad(why: why) }
    }

    private func second() async {
        await check("nothing lost") {
            try need(w.editor.string == "-- not saved" && Files.name(w.url) == "moon", "`\(w.editor.string)` in \(Files.name(w.url))")
            try need(w.isUnsaved && onDisk() == "print 2x", "it doesn't say that it isn't saved")
            try need(w.files.state.page == "card" && !w.pane.isHidden, "the page isn't open")
            let f = w.window.frame, old = (try? String(contentsOf: folder.appendingPathComponent("../one/frame.txt"), encoding: .utf8)) ?? ""
            try need(old == "\(f.minX) \(f.minY) \(f.width) \(f.height)", "the window was at \(old) and is at \(f)")
            try need(w.run == nil, "it runs by itself")
            await pause(0.1); picture("9 opened again")
            w.window.setContentSize(Style.smallest); w.showPage("first"); await pause(0.05); picture("11 the smallest")
            w.showPage(nil); w.rename(); await pause(0.05); picture("12 no page, renaming")
            return nil
        }
    }
}
