// The window: where everything stands, who has the keys, and what happens on save, stop, open and quit.
import AppKit

/// the `program` menu. A click anywhere else closes it
final class DropDown: Flipped {
    let box = Flipped(), rows: [Control], scroll: NSScrollView
    var close: () -> Void = {}
    private let head: Int
    init(head: [Control], list: [Control], at x: CGFloat) {
        rows = head + list; self.head = head.count
        let inside = Flipped(); scroll = scroller(inside)
        super.init(frame: .zero)
        addSubview(box); head.forEach(box.addSubview); box.addSubview(scroll); list.forEach(inside.addSubview); box.setFrameOrigin(NSPoint(x: x, y: Style.menuBar + 1))
        for (i, r) in list.enumerated() { r.frame = NSRect(x: 0, y: CGFloat(i) * Style.row, width: Style.menu - 2, height: Style.row) }
        inside.frame = NSRect(x: 0, y: 0, width: Style.menu - 2, height: CGFloat(list.count) * Style.row)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layout() {
        super.layout()
        let top = CGFloat(head) * Style.row + 1, list = scroll.documentView!.frame.height
        let tall = min(top + 1 + list + 1, bounds.height - box.frame.minY - Style.row)
        box.frame.size = NSSize(width: Style.menu, height: tall)
        for (i, r) in rows.prefix(head).enumerated() { r.frame = NSRect(x: 1, y: 1 + CGFloat(i) * Style.row, width: Style.menu - 2, height: Style.row) }
        scroll.frame = NSRect(x: 1, y: top + 1, width: Style.menu - 2, height: max(0, tall - top - 2))
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); box.frame.fill(); Style.frame(box.frame, Style.bone)
        Style.bone.setFill(); NSRect(x: box.frame.minX, y: box.frame.minY + CGFloat(head) * Style.row + 1, width: box.frame.width, height: 1).fill()
    }
    override func mouseDown(with e: NSEvent) { close() }
}

final class Window: NSObject, NSWindowDelegate, NSTextFieldDelegate {
    enum Keys { case text, stage, question, name, page }
    let files: Files, resources: URL
    let window: NSWindow, root = Root(), bar = MenuBar("tell"), hint = HintLine(), frame = KeysFrame()
    let editor = Editor.make(), editorScroll: NSScrollView, textStrip = Strip("your program")
    let stage = Stage(frame: .zero), stageStrip = Strip("screen 800 x 600"), printed = Printed(frame: .zero), printedStrip = Strip("printed")
    let pane: PagePane
    private(set) var program: Control!, tabs: [(String, Control)] = [], main: Control!, again: Control!, menu: DropDown?
    let nameField = NSTextField(), nameFrame = KeysFrame(), nameBack = Flipped()
    private(set) var run: Run?, url: URL!, loads = 0                   // loads: how many saves were taken over, for the checks
    private var saved: String?                                         // what the file holds. nil: there is no file
    private var usesKeys = false, first = false, typedSince = false, stuck = false, waits = false      // first: the first answer is still to come. waits: a save has no answer yet
    private var wrong: Int?                                            // what was saved last can't run, because of that line (0: nobody knows which), and the last good one goes on
    private var ended = "nothing runs yet", just = ""                  // for the strip: while nothing runs, and what happened a moment ago
    private var timer: Timer?, keepTimer: Timer?, watching: NSKeyValueObservation?, awake: NSObjectProtocol?
    private var over: Control?, notice = "", brief = "", moment: Timer?      // brief: what `notice` only says for a moment
    private static let kept = 0.5                                      // seconds after the last key, from the plan
    private static let seen = 2.0                                      // seconds that something is said for a moment: as long as `say` shows a text

    init(home: String?, resources: URL) {
        self.resources = resources; files = Files(home: home)
        pane = PagePane(Pages(folder: resources.appendingPathComponent("tell")))
        editorScroll = scroller(editor)
        window = NSWindow(contentRect: NSRect(origin: .zero, size: Style.first), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        super.init()
        editor.tint = pane.view.tint
        editor.suggest = Suggest(editor, Words(resources: resources, app: "window", errors: .standardError))
        window.title = "Tell"; window.titleVisibility = .hidden; window.titlebarAppearsTransparent = true; window.isReleasedWhenClosed = false
        window.backgroundColor = Style.bg; window.contentMinSize = Style.smallest; window.delegate = self; window.tabbingMode = .disallowed
        window.contentView = root; window.acceptsMouseMovedEvents = true
        if let f = files.state.frame, f.count == 4 {
            let r = NSRect(x: f[0], y: f[1], width: f[2], height: f[3])
            if NSScreen.screens.contains(where: { $0.visibleFrame.intersection(r).width > 200 && $0.visibleFrame.intersection(r).height > 200 }) { window.setFrame(r, display: false) } else { window.center() }      // 200: enough of it to take hold of
        } else { window.center() }
        build()
        watching = window.observe(\.firstResponder) { [weak self] _, _ in DispatchQueue.main.async { self?.refresh() } }
        Control.onHover = { [weak self] c in self?.over = c; self?.refresh() }
        showPage(files.isFirstStart ? "first" : files.state.page)
        let last = files.state.last.map { URL(fileURLWithPath: $0) }.flatMap { files.exists($0) || files.unsavedText(of: $0) != nil ? files.known($0) : nil }
        if let u = last ?? files.list().first { open(u) }
        if url == nil { new() }
        window.makeFirstResponder(editor)
    }

    private func build() {
        program = Control(.word, "program", hint: "your programs: make a new one, open another one, or give this one a name.") { [weak self] in self?.toggleMenu() }
        tabs = [("first", Control(.tab, "first 10 minutes", hint: "nine small steps to a game of your own.") { [weak self] in self?.toggle("first") }),
                ("card", Control(.tab, "card", hint: "all of tell on one page.") { [weak self] in self?.toggle("card") }),
                ("rules", Control(.tab, "rules", hint: "exactly what tell does, each rule with an example to copy.") { [weak self] in self?.toggle("rules") }),
                ("words", Control(.tab, "words", hint: "what you can write here: `say`, `move`, `color` and all the others.") { [weak self] in self?.toggle("words") }),
                ("library", Control(.tab, "library", hint: "words for lists, texts, dates and files: `sorted`, `split`, `date`, `save`.") { [weak self] in self?.toggle("library") })]
        main = Control(.main, "save and run", hint: "") { [weak self] in guard let self else { return }; if self.run != nil { self.stop() } else { self.save() } }
        again = Control(.box, "start over", hint: "runs your program from the beginning. cmd-R does the same.") { [weak self] in self?.startOver() }
        ([program, again, main] + tabs.map { $0.1 }).forEach(bar.addSubview)
        nameField.isBordered = false; nameField.drawsBackground = true; nameField.backgroundColor = Style.bg; nameField.textColor = Style.bone; nameField.font = Style.word; nameField.focusRingType = .none
        nameField.cell?.isScrollable = true; nameField.cell?.wraps = false; nameField.delegate = self; nameField.setAccessibilityLabel("the name of your program")
        nameBack.addSubview(nameField); nameBack.addSubview(nameFrame); nameBack.isHidden = true; bar.addSubview(nameBack)
        [bar, pane, textStrip, editorScroll, stageStrip, stage, printedStrip, printed, hint, frame].forEach(root.addSubview)
        root.place = { [weak self] in self?.place($0) }
        pane.view.typing = editor; printed.view.typing = editor
        pane.onStep = { [weak self] in self?.files.state.step = $0; self?.files.keepState() }
        editor.onEdit = { [weak self] in self?.edited() }
        editor.onCaret = { [weak self] in self?.refresh() }
        editor.onEscape = { [weak self] in self?.closeMenu() }; editor.onWords = { [weak self] in self?.closeMenu() }
        editor.suggest?.onChange = { [weak self] in guard let self else { return }; if self.wordsOpen { self.closeMenu() }; self.refresh() }
        stage.send = { [weak self] in self?.run?.send($0) }; stage.isLive = { [weak self] in self?.run != nil }
        printed.onAnswer = { [weak self] in self?.answer($0) }
    }

    private func place(_ r: NSRect) {
        bar.frame = NSRect(x: r.minX, y: r.minY, width: r.width, height: Style.menuBar)
        hint.frame = NSRect(x: r.minX, y: r.maxY - Style.strip, width: r.width, height: Style.strip)
        let top = bar.frame.maxY + 1, tall = hint.frame.minY - 1 - top
        var x = r.minX
        pane.isHidden = files.state.page == nil
        if !pane.isHidden { pane.frame = NSRect(x: x, y: top, width: Style.page, height: tall); x += Style.page + 1 }
        let room = r.maxX - x, right = max(300, (room * 0.52).rounded())      // half for each, a little more for the screen; 300 is what the smallest window leaves
        let text = room - right - 1
        textStrip.frame = NSRect(x: x, y: top, width: text, height: Style.strip)
        editorScroll.frame = NSRect(x: x, y: top + Style.strip, width: text, height: tall - Style.strip)
        x += text + 1
        let wish = ((right - 2 * Style.gap) * Stage.size.height / Stage.size.width).rounded(.up) + 2 * Style.gap      // as high as the screen is at this width
        let high = min(wish, tall - 2 * Style.strip - 1 - 6 * Style.row)     // and six rows for what is printed
        stageStrip.frame = NSRect(x: x, y: top, width: right, height: Style.strip)
        stage.frame = NSRect(x: x, y: top + Style.strip, width: right, height: high)
        printedStrip.frame = NSRect(x: x, y: stage.frame.maxY + 1, width: right, height: Style.strip)
        printed.frame = NSRect(x: x, y: printedStrip.frame.maxY, width: right, height: hint.frame.minY - 1 - printedStrip.frame.maxY)

        var at = MenuBar.brandEnd(bar.brand) + 10
        for c in [program!] + tabs.map({ $0.1 }) { c.frame = NSRect(x: at, y: 5, width: c.wide, height: Style.control); at += c.wide + 4 }
        let w = Style.width("save and run", Style.word) + 24
        main.frame = NSRect(x: bar.bounds.width - w - Style.pad, y: 5, width: w, height: Style.control)
        again.frame = NSRect(x: main.frame.minX - Style.gap - again.wide, y: 5, width: again.wide, height: Style.control)
        bar.nameStart = at + Style.pad
        menu?.frame = root.bounds
        refresh()
    }

    // who has the keys, and all that stands somewhere because of it
    var keys: Keys {
        guard let r = window.firstResponder else { return .page }
        if r === editor { return .text }
        if r === stage { return .stage }
        if let t = r as? NSTextView, t.isFieldEditor { return (t.delegate as? NSTextField) === nameField ? .name : .question }
        return .page
    }
    /// how the program is doing, at the right of the strip above the screen
    private var doing: String { run == nil ? ended : stuck ? "still busy" : wrong != nil ? "the last good one goes on" : just.isEmpty ? "running" : just }
    private var wordsOpen: Bool { editor.suggest?.isOpen ?? false }
    func refresh() {
        guard url != nil else { return }
        let k = keys
        switch k {
        case .text: frame.frame = editorScroll.frame
        case .stage: frame.frame = stage.frame
        case .question: frame.frame = printed.convert(printed.boxFrame.frame, to: root)
        default: break
        }
        frame.isHidden = k == .page || k == .name || (k == .question && !printed.asks); frame.needsDisplay = true
        bar.say(Files.name(url), unsaved: isUnsaved)
        again.isHidden = run == nil
        let end = (run == nil ? main : again).frame.minX - Style.pad   // the name has the room that is left
        if bar.nameEnd != end {
            bar.nameEnd = end; bar.needsDisplay = true
            nameBack.frame = NSRect(x: end - 220, y: 5, width: 220, height: Style.control); nameFrame.frame = nameBack.bounds; nameField.frame = nameBack.bounds.insetBy(dx: 8, dy: 3)
        }
        main.title = run == nil ? "save and run" : "stop"
        main.hint = run == nil ? "saves your program and runs it. cmd-S does the same." : "ends your program. your text stays."
        stageStrip.status = doing
        textStrip.status = editor.lineCount == 1 ? "1 line" : "\(editor.lineCount) lines"
        printedStrip.status = printed.lines.isEmpty ? "" : printed.lines.count == 1 ? "1 line" : "\(printed.lines.count) lines"
        for (n, c) in tabs { c.on = files.state.page == n }
        let place = "line \(editor.line(at: editor.selectedRange().location))"
        if let c = over { hint.say(c.look == .row ? "" : c.title, c.hint, place) }
        else if !notice.isEmpty { hint.say("", notice, place) }
        else if stuck && waits { hint.say("", Run.saveWaits, place) }
        else {
            switch k {
            case .stage: hint.say("", "keys go to the program. click the text to write on.", place)
            case .question: hint.say("", "type your answer and press enter.", place)
            case .name: hint.say("", "type the name and press enter. escape leaves it as it was.", place)
            default: hint.say("", wordsOpen ? editor.suggest!.hint : wrong.map { ($0 > 0 ? "line \($0) needs a look. " : "this can't run. ") + "the last good one goes on." }
                              ?? (k == .text && editor.lineIsEmpty ? "ctrl-space shows the words that fit here." : run == nil ? "type your program. cmd-S saves and runs it." : "change something. cmd-S saves it, and what you didn't change goes on."), place)
            }
        }
    }
    func tell(_ text: String) { hush(); notice = text; refresh() }
    /// for a moment: in the strip, and in the hint line if nothing stands there that has to be read
    private func tell(briefly strip: String, _ text: String) {
        hush(); just = strip
        if notice.isEmpty { notice = text; brief = text }
        moment = Timer.scheduledTimer(withTimeInterval: Self.seen, repeats: false) { [weak self] _ in self?.hush(); self?.refresh() }
        refresh()
    }
    private func hush() { moment?.invalidate(); just = ""; if notice == brief { notice = "" }; brief = "" }

    // text and files
    var isUnsaved: Bool { editor.string != (saved ?? "") }
    private func edited() {
        typedSince = true; notice = ""
        keepTimer?.invalidate()
        keepTimer = Timer.scheduledTimer(withTimeInterval: Self.kept, repeats: false) { [weak self] _ in self?.keep() }
        refresh()
    }
    /// what isn't saved goes to a place of its own, and comes back with the program
    /// false: it couldn't be kept, so nothing may take its place
    @discardableResult func keep() -> Bool {
        keepTimer?.invalidate(); keepTimer = nil
        guard url != nil else { return true }
        guard isUnsaved else { files.forget(url); return true }
        do { try files.keep(editor.string, of: url, from: saved); return true } catch { tell((error as? Told)?.text ?? ""); return false }
    }
    func open(_ to: URL) {
        do {
            let text = try files.read(to)
            guard keep() else { closeMenu(); return }
            end(); notice = ""; closeMenu(); closeName()
            let typed = files.unsavedText(of: to)
            url = to; editor.suggest?.words.program(to); saved = typed == nil ? text : files.began(of: to); editor.setText(typed ?? text ?? "", file: saved ?? "")
            printed.clear(); stage.picture = Picture(); ended = "nothing runs yet"
            files.state.last = to.path; files.keepState()
            window.makeFirstResponder(editor); refresh()
        } catch { tell((error as? Told)?.text ?? "") }
    }
    func new() {
        guard keep() else { return }
        do { open(try files.new()) } catch {
            if url == nil { url = files.programs.appendingPathComponent("program 1.tell") }      // nowhere to write: typing still works
            tell((error as? Told)?.text ?? "")
        }
    }
    /// something else may have changed the file
    func look() {
        guard url != nil, !isUnsaved, let text = try? files.read(url) else { if url != nil && !files.exists(url) { saved = nil; keep(); refresh() }; return }
        if text != saved { saved = text; editor.setText(text, keepCaret: true) }
        refresh()
    }
    func save() {
        closeMenu(); closeName(); editor.suggest?.close(); notice = ""
        editor.breakUndoCoalescing()                                   // one undo never goes back past a save
        let text = editor.string
        var other: URL?                                                // what something else wrote there in the meantime, put beside it
        do {
            if let now = try files.read(url), now != saved, now != text { other = try files.beside(url, now) }
            try files.save(text, url)
        } catch { let e = (error as? Told)?.text ?? ""; keep(); tell(e); return }
        let same = text == saved
        saved = text; files.forget(url); keepTimer?.invalidate(); editor.isSaved()
        load(same)
        if let other { tell("`\(Files.name(url))` was changed by something else too. that text is now `\(Files.name(other))`.") }
    }

    // running
    /// The file was saved, and the program that runs takes over what is new in it, as soon as it answers: a save never ends it, or what somebody reached would be gone.
    /// Only one that hasn't said yet whether it can run at all is begun anew.
    /// same: nothing in it is new
    private func load(_ same: Bool) {
        guard let run, !first else { return start() }
        let same = same && !waits && wrong == nil
        editor.programComes(files.bytes(url), waiting: run.handed); run.hand(Run.goOn); waits = true; typedSince = false
        if same { tell(briefly: "nothing new", Self.nothingNew) } else { notice = ""; refresh() }
    }
    private static let nothingNew = "nothing was changed, so it goes on as it was. cmd-R runs it from the beginning."
    /// from the beginning, with what was last saved. In a process of its own, so it helps one that hangs too
    func startOver() {
        closeMenu(); closeName(); editor.suggest?.close(); notice = ""
        guard files.exists(url) else { return tell("save your program first: cmd-S.") }
        start()
        if isUnsaved { tell("this is what you last saved. cmd-S saves what you changed since.") } else { tell(briefly: "from the beginning", "your program runs from the beginning.") }
    }
    private func start() {
        end()
        editor.programStarts(files.bytes(url)); printed.clear(); stage.picture = Picture()
        first = true; usesKeys = false; typedSince = false; stuck = false; waits = false; ended = ""
        let r = Run(most: Picture.most)
        r.onStep = { [weak self, weak r] lines in if let self, self.run === r { self.step(Event.all(lines), Picture(lines)) } }
        r.onEnd = { [weak self, weak r] in if let self, self.run === r { self.stoppedByItself() } }
        do { try r.start(lua: resources.appendingPathComponent("lua"), folder: resources.appendingPathComponent("tell"), file: url, app: "window") } catch { tell("your program couldn't be started. your text is safe."); return }
        run = r
        awake = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "a program runs")
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common); timer = t                // also while the window is being resized
        refresh()
    }
    private func tick() {
        guard let run else { return }
        run.tick(); printed.flush(slowly: true)
        if run.isLate != stuck { stuck = run.isLate; refresh() }
    }
    /// what the player said in one step
    func step(_ events: [Event], _ picture: Picture) {
        var asked = false, moved = false, taken = false, slipped = false
        waits = run?.keeps(Run.goOn) ?? false; stuck = false
        editor.hold(); defer { editor.letGo() }
        for e in events {
            switch e {
            case .print(let t): printed.add(t)
            case .lost(let n): printed.add("... \(n) more lines ...", dim: true)
            case .ask(let t): printed.add(t); printed.flush(); printed.open(); asked = true
            case .answered: if printed.asks { printed.close(); moved = keys == .question }
            case .again: stage.letGo(); editor.programTook(over: true)
            case .usesKeys: usesKeys = true
            case .usesMouse: break
            case .loaded:
                editor.programTook(); wrong = nil; usesKeys = false; taken = true; loads += 1      // which keys and whether is said right after it
                if notice != Self.nothingNew { tell(briefly: "saved", "saved. what you didn't change goes on. cmd-R runs all of it from the beginning.") }
            case .problem(let s): editor.tell(problem: s)
            case .remark(let s): editor.tell(remark: s)
            case .changed: editor.forgetProblems()
            case .mistake(let s):
                let there = editor.tell(mistake: s)
                if first {                                             // nothing ran before it
                    printed.flush(); end()
                    stage.picture = Picture(); ended = s.line > 0 ? "line \(s.line) needs a look" : "needs a look"
                } else { wrong = s.line; slipped = true }
                hush()
                window.makeFirstResponder(editor)
                if !there { tell("what you saved can't run because of line \(s.line). you changed that line since, so save again.") }
                if first { refresh(); return }
            }
        }
        stage.picture = picture; printed.flush(slowly: true)
        // the keys go where they are needed, but never away from someone who is typing
        if slipped {} else if asked && !typedSince { focusQuestion() } else if ((first || taken) && !typedSince) || moved { if printed.asks { focusQuestion() } else { window.makeFirstResponder(usesKeys ? stage : editor) } }
        first = false; refresh()
    }
    private func focusQuestion() { window.makeFirstResponder(printed.box) }
    private func answer(_ text: String) {
        guard let run else { return }
        printed.add("› " + text, dim: true); printed.close(); printed.flush()
        run.send("answer " + Run.written(text)); typedSince = false
        window.makeFirstResponder(usesKeys ? stage : editor); refresh()
    }
    private func end() {
        guard let r = run else { return }
        stage.letGo(); r.kill(); run = nil; timer?.invalidate(); timer = nil; wrong = nil; just = ""
        if let a = awake { ProcessInfo.processInfo.endActivity(a); awake = nil }
        let had = keys
        printed.flush(); printed.close()
        if had == .stage || had == .question { window.makeFirstResponder(editor) }
    }
    func stop() { if run != nil { end(); ended = "stopped"; refresh() } }
    private func stoppedByItself() {
        let text = "the program stopped by itself. your text is safe."
        printed.add(text, dim: true); end(); ended = "stopped by itself"; tell(text)
    }

    // pages and the menu
    func toggle(_ page: String) { showPage(files.state.page == page ? nil : page) }
    func showPage(_ page: String?) {
        files.state.page = page
        if let page { pane.show(page, step: files.state.step) } else if keys == .page && url != nil { window.makeFirstResponder(editor) }
        if url != nil { files.keepState() }
        root.needsLayout = true; refresh()
    }
    func toggleMenu() {
        if menu != nil { return closeMenu() }
        closeName(); editor.suggest?.close(); keep()
        func row(_ title: String, _ detail: String, _ hint: String, _ act: @escaping (Window) -> Void) -> Control {
            let c = Control(.row, title, hint: hint) { [weak self] in guard let self else { return }; self.closeMenu(); act(self) }
            c.detail = detail; return c
        }
        let head = [row("new", "cmd-N", "makes an empty program.") { $0.new() },
                    row("rename", "", "gives this program another name.") { $0.rename() },
                    row("show in finder", "", "shows the file of this program.") { $0.showInFinder() }]
        let list = files.list().map { u -> Control in
            let c = row(Files.name(u), files.unsavedText(of: u) != nil ? "not saved yet" : "", "opens this program.") { w in if u != w.url { w.open(u) } }
            c.marked = true; c.on = u == url; return c
        }
        let m = DropDown(head: head, list: list, at: program.frame.minX)
        m.close = { [weak self] in self?.closeMenu() }
        m.frame = root.bounds; root.addSubview(m); menu = m
        m.layoutSubtreeIfNeeded()
    }
    func closeMenu() { menu?.removeFromSuperview(); menu = nil }
    func showInFinder() { NSWorkspace.shared.activateFileViewerSelecting([url]) }
    func rename() {
        closeMenu(); notice = ""
        nameField.stringValue = Files.name(url); nameBack.isHidden = false; bar.nameIsHidden = true
        window.makeFirstResponder(nameField); refresh()
    }
    private func closeName() {
        guard !nameBack.isHidden else { return }
        nameBack.isHidden = true; bar.nameIsHidden = false
        window.makeFirstResponder(editor); refresh()
    }
    func control(_ c: NSControl, textView: NSTextView, doCommandBy what: Selector) -> Bool {
        if what == #selector(NSResponder.cancelOperation(_:)) { notice = ""; closeName(); return true }
        guard what == #selector(NSResponder.insertNewline(_:)) else { return false }
        keep()
        do { url = try files.rename(url, to: textView.string); editor.suggest?.words.program(url); files.state.last = url.path; files.keepState(); notice = ""; closeName() } catch { tell((error as? Told)?.text ?? "") }
        return true
    }
    func controlTextDidEndEditing(_ n: Notification) { if keys != .name { closeName() } }

    // the window itself
    private lazy var fields: NSTextView = { let t = NSTextView(); t.isFieldEditor = true; t.plain(); return t }()
    func windowWillReturnFieldEditor(_ w: NSWindow, to client: Any?) -> Any? { client is NSTextField ? fields : nil }
    func windowDidResignKey(_ n: Notification) { stage.letGo() }
    func windowWillClose(_ n: Notification) { NSApp.terminate(nil) }
    /// before quitting. false: stay, because the text would be lost
    func mayQuit() -> Bool {
        if keep() { return true }
        let a = NSAlert(); a.messageText = "Your text can't be kept"; a.informativeText = "The disk may be full. If you quit now, what you typed since you last saved is lost."
        a.addButton(withTitle: "Stay"); a.addButton(withTitle: "Quit anyway")
        return a.runModal() == .alertSecondButtonReturn
    }
    func quit() {
        run?.kill(); editor.suggest?.words.end()
        let f = window.frame; files.state.frame = [f.minX, f.minY, f.width, f.height].map(Double.init); files.keepState()
    }
}
