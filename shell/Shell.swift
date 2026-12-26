// A small window for one app: its program at the left, what the app shows at the right. A save takes over while it runs and what nobody changed
// goes on, a wrong one is told and the last good one goes on. The editor, the colors and the program's process are those of Tell's own window (apps/window/mac).
import AppKit

final class Shell: NSObject, NSWindowDelegate {
    let name: String, files: Files, url: URL, resources: URL
    let window: NSWindow, root = Root(), bar: MenuBar, hint = HintLine(), frame = KeysFrame()
    let editor = Editor.make(), editorScroll: NSScrollView, textStrip = Strip("the program"), paneStrip: Strip
    let pane = makePane()
    private(set) var save: Control!, again: Control!, run: Run?, steps = 0, loads = 0, agains = 0    // how many there were: for the checks
    private var saved: String?, seen: [Int] = []                       // what the file held when it was last looked at, and its time and size then
    private enum State { case fine, wrong(Int), gone }                 // wrong: the last save, on that line (0: nobody knows which)
    private var state = State.fine, begun = false, isFirst = true, stuck = false, waits = false, anew = false,      // begun: a good one runs. isFirst: its first step is still to come. stuck: it is still busy. waits: a save has no answer yet. anew: cmd-R has none
                 notice = "", over: Control?, just: Timer?             // just: a save was taken a moment ago
    private var timers: [Timer] = [], watching: NSKeyValueObservation?, awake: NSObjectProtocol?
    private static let looks = 0.5                                     // seconds: a person can't tell it from at once
    private static let seen = 2.0                                      // seconds that `saved` stands there: as long as `say` shows a text
    private static let text: CGFloat = 400                             // the program's side at first: 40 letters, as wide as the pages' code, with the numbers and the scroller

    init(name: String, home: String?, resources: URL) {
        self.name = name; self.resources = resources; files = Files(home: home, name: "Tell examples", own: name)
        url = files.programs.appendingPathComponent(name + ".tell"); bar = MenuBar(name); paneStrip = Strip(name); editorScroll = scroller(editor)
        let least = NSSize(width: Self.text + pane.size.width + 3, height: max(pane.size.height, 300) + Style.menuBar + 2 * Style.strip + 4)      // 3 and 4: the lines between. 300: a dozen lines of a program
        window = NSWindow(contentRect: NSRect(origin: .zero, size: least), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        super.init()
        window.title = name; window.titleVisibility = .hidden; window.titlebarAppearsTransparent = true; window.isReleasedWhenClosed = false
        window.backgroundColor = Style.bg; window.contentMinSize = least; window.delegate = self; window.tabbingMode = .disallowed
        window.contentView = root; window.acceptsMouseMovedEvents = true; window.center()
        if let f = files.state.frame, f.count == 4, NSScreen.screens.contains(where: { $0.visibleFrame.intersects(NSRect(x: f[0], y: f[1], width: f[2], height: f[3])) }) {
            window.setFrame(NSRect(x: f[0], y: f[1], width: max(f[2], least.width), height: max(f[3], least.height)), display: false)
        }
        editor.tint = Tint(folder: resources.appendingPathComponent("tell"))
        editor.suggest = Suggest(editor, Words(resources: resources, app: name, errors: .standardError)); editor.suggest?.words.program(url)
        if !files.exists(url) { try? FileManager.default.copyItem(at: resources.appendingPathComponent("program.tell"), to: url) }      // the first start
        build(); open()
    }

    private func build() {
        save = Control(.box, "save", hint: "saves your program, and what is at the right follows it at once. cmd-S does the same.") { [weak self] in self?.saveNow() }
        again = Control(.box, "start over", hint: "runs your program from the beginning. cmd-R does the same.") { [weak self] in self?.startOver() }
        [again, save].forEach(bar.addSubview)
        [bar, textStrip, editorScroll, paneStrip, pane.view, hint, frame].forEach(root.addSubview)
        root.place = { [weak self] in self?.place($0) }
        editor.onEdit = { [weak self] in self?.notice = ""; self?.refresh() }
        editor.onCaret = { [weak self] in self?.refresh() }
        editor.onEscape = { [weak self] in
            guard let self, takesKeys, !(NSApp.currentEvent.map { $0.type == .keyDown && $0.isARepeat } ?? false) else { return }      // held, it would go there and back
            window.makeFirstResponder(pane.view)
        }
        root.onEscape = { [weak self] in if let self { window.makeFirstResponder(editor) } }
        editor.suggest?.onChange = { [weak self] in self?.refresh() }
        pane.send = { [weak self] in self?.run?.send($0) }
        Control.onHover = { [weak self] c in self?.over = c; self?.refresh() }
        watching = window.observe(\.firstResponder) { [weak self] _, _ in DispatchQueue.main.async { self?.refresh() } }
    }
    private func place(_ r: NSRect) {
        bar.frame = NSRect(x: r.minX, y: r.minY, width: r.width, height: Style.menuBar)
        hint.frame = NSRect(x: r.minX, y: r.maxY - Style.strip, width: r.width, height: Style.strip)
        let top = bar.frame.maxY + 1, tall = hint.frame.minY - 1 - top - Style.strip
        // what is over goes to both sides, in the shares they have
        let spare = max(0, r.width - 1 - Self.text - pane.size.width), left = Self.text + (spare * Self.text / (Self.text + pane.size.width)).rounded()
        textStrip.frame = NSRect(x: r.minX, y: top, width: left, height: Style.strip)
        editorScroll.frame = NSRect(x: r.minX, y: top + Style.strip, width: left, height: tall)
        let x = r.minX + left + 1
        paneStrip.frame = NSRect(x: x, y: top, width: r.maxX - x, height: Style.strip)
        pane.view.frame = NSRect(x: x, y: top + Style.strip, width: r.maxX - x, height: tall)
        save.frame = NSRect(x: r.width - save.wide - Style.pad, y: 5, width: save.wide, height: Style.control)
        again.frame = NSRect(x: save.frame.minX - Style.gap - again.wide, y: 5, width: again.wide, height: Style.control)
        bar.nameStart = MenuBar.brandEnd(bar.brand) + Style.pad; bar.nameEnd = again.frame.minX - Style.pad
        refresh()
    }
    private var isUnsaved: Bool { editor.string != (saved ?? "") }
    private var takesKeys: Bool { pane.view.acceptsFirstResponder }
    private var paneHasKeys: Bool { (window.firstResponder as? NSView)?.isDescendant(of: pane.view) ?? false }
    func refresh() {
        frame.frame = paneHasKeys ? pane.view.frame : editorScroll.frame
        frame.isHidden = !paneHasKeys && window.firstResponder !== editor; frame.needsDisplay = true
        bar.say(name + ".tell", unsaved: isUnsaved)
        textStrip.status = editor.lineCount == 1 ? "1 line" : "\(editor.lineCount) lines"
        let place = "line \(editor.line(at: editor.selectedRange().location))"
        let goes = begun ? "the last good one goes on." : "nothing runs yet."
        switch state {
        case .fine: paneStrip.status = just?.isValid == true ? "saved" : ""
        case .wrong: paneStrip.status = begun ? "the last good one" : "nothing runs yet"
        case .gone: paneStrip.status = "stopped by itself"
        }
        if stuck { paneStrip.status = "still busy" }
        if let c = over { hint.say(c.title, c.hint, place) } else if !notice.isEmpty { hint.say("", notice, place) } else if let s = editor.suggest, s.isOpen { hint.say("", s.hint, place) } else if stuck && waits { hint.say("", Run.saveWaits, place) } else {
            switch state {
            case .wrong(let l): hint.say("", (l > 0 ? "line \(l) needs a look. " : "this program can't run. ") + goes, place)
            case .gone: hint.say("", "the program stopped by itself. your text is safe. save to begin again.", place)
            case .fine: hint.say("", paneHasKeys ? "keys go to \(name). escape: back to the text." : "change something and press cmd-S." + (takesKeys ? " escape: the keys go to \(name)." : ""), place)
            }
        }
    }
    private func tell(_ text: String) { notice = text; refresh() }

    // the file
    private func stamp() -> [Int] {
        guard let a = try? FileManager.default.attributesOfItem(atPath: url.resolvingSymlinksInPath().path) else { return [] }
        return [Int(((a[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0) * 1e6), (a[.size] as? Int) ?? 0]
    }
    private func open() {
        let typed = files.unsavedText(of: url), text = (try? files.read(url)) ?? nil
        saved = typed == nil ? text : files.began(of: url)             // what was typed belongs to what the file held then
        editor.setText(typed ?? text ?? "", file: saved ?? "")
        window.makeFirstResponder(editor)
        look()                                                         // and that may be another text by now
        if run == nil { start() }
        let looks = Timer(timeInterval: Self.looks, repeats: true) { [weak self] _ in self?.look() }
        let ticks = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in self?.tick() }
        timers = [looks, ticks]; timers.forEach { RunLoop.main.add($0, forMode: .common) }      // also while the window is being resized
    }
    /// Another editor may save the file too. If both changed it, the text on the screen goes beside it, so neither is lost.
    /// false: they did, so what is on the screen now isn't what the person wanted to save, or it couldn't be put beside it
    @discardableResult func look() -> Bool {
        let now = stamp()
        guard now != seen, !now.isEmpty, let text = try? files.read(url) else { return true }      // no file for a moment: somebody is writing it
        if text == saved { seen = now; return true }
        var beside: URL?
        if isUnsaved && editor.string != text {
            do { beside = try files.beside(url, editor.string) } catch { tell((error as? Told)?.text ?? ""); return false }
        }
        seen = now; saved = text; files.forget(url); editor.setText(text, keepCaret: true); load()
        if let beside { tell("`\(name)` was saved somewhere else too. what you had here is now `\(Files.name(beside))`.") }
        return beside == nil
    }
    func saveNow() {
        editor.breakUndoCoalescing(); editor.suggest?.close(); notice = ""
        guard look() else { return }                                   // it may have been changed since
        do { try files.save(editor.string, url) } catch { keep(); return tell((error as? Told)?.text ?? "") }
        saved = editor.string; seen = stamp(); files.forget(url); editor.isSaved()
        load()
    }
    private func keep() { if isUnsaved { try? files.keep(editor.string, of: url, from: saved) } else { files.forget(url) } }

    // running
    private func start() {
        let r = Run()
        r.onStep = { [weak self, weak r] lines in if let self, self.run === r { self.step(lines) } }
        r.onEnd = { [weak self, weak r] in if let self, self.run === r { self.run = nil; self.begun = false; self.stuck = false; self.waits = false; self.anew = false; self.state = .gone; self.pane.stop(); self.refresh() } }
        editor.programStarts(files.bytes(url)); state = .fine
        do { try r.start(lua: resources.appendingPathComponent("lua"), folder: resources.appendingPathComponent("tell"), file: url, app: name, errors: .standardError) } catch { state = .gone; return refresh() }
        run = r; begun = false; isFirst = true; stuck = false; waits = false; anew = false
        awake = awake ?? ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "a program runs")
        refresh()
    }
    /// The program takes it over as soon as it answers: a save never ends it. Only one whose first answer is still to come is begun anew
    private func load() {
        guard let run, !isFirst else { return begin() }
        hand(Run.goOn, run); waits = true; refresh()
    }
    /// from the beginning, with what was last saved
    func startOver() {
        editor.suggest?.close(); notice = ""
        // the player does it, and what plays stays open. One that hangs reads nothing any more: then there is a new one, at once or as soon as that shows (`tick`)
        if let run, !run.isLate, !isFirst { hand(Run.startOver, run); anew = true } else { begin() }
        if isUnsaved { tell("this is what you last saved. cmd-S saves what you changed since.") }
    }
    private func begin() {
        if let run { run.kill(); pane.again() }
        start()
    }
    private func hand(_ line: String, _ run: Run) { editor.programComes(files.bytes(url), over: line == Run.startOver, waiting: run.handed); run.hand(line); refresh() }
    private func tick() {
        guard let run else { return }
        run.tick()
        if run.isLate && anew { return begin() }
        if run.isLate != stuck { stuck = run.isLate; refresh() }
    }
    /// of the program that runs
    func problem(_ at: Int, _ text: String) { editor.tell(problem: Slip(line: at, text: text)) }
    private func step(_ lines: [String]) {
        steps += 1
        let first = isFirst; isFirst = false
        anew = anew && run?.keeps(Run.startOver) ?? false
        if waits || stuck { waits = run?.keeps(Run.goOn) ?? false; stuck = false; refresh() }
        if first { begun = true }                                      // unless this step says otherwise
        editor.hold()
        for e in Event.all(lines) {
            switch e {
            case .mistake(let slip):
                if first { begun = false }                             // not even the first one
                state = .wrong(slip.line); editor.tell(mistake: slip); refresh()
            case .problem(let slip): editor.tell(problem: slip)
            case .remark(let slip): editor.tell(remark: slip)
            case .changed: editor.forgetProblems()
            case .loaded:
                loads += 1; begun = true; state = .fine; editor.programTook(); pane.loaded(); just?.invalidate()
                just = Timer.scheduledTimer(withTimeInterval: Self.seen, repeats: false) { [weak self] t in t.invalidate(); self?.refresh() }
                refresh()
            case .again:
                agains += 1
                if editor.programTook(over: true) { begun = true; state = .fine }
                pane.again(); refresh()
            default: break
            }
        }
        editor.letGo()
        pane.lines(lines)
    }

    // the window itself
    func windowWillClose(_ n: Notification) { NSApp.terminate(nil) }
    /// a key that is held comes up elsewhere: the view is told as if the keys had gone to something else
    func windowDidResignKey(_ n: Notification) { if paneHasKeys, let v = window.firstResponder { window.makeFirstResponder(nil); window.makeFirstResponder(v) } }
    func quit() {
        keep(); timers.forEach { $0.invalidate() }
        pane.stop(); run?.kill(); editor.suggest?.words.end()
        let f = window.frame; files.state.frame = [f.minX, f.minY, f.width, f.height].map(Double.init); files.keepState()
    }
}
