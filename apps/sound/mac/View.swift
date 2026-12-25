// What `sound` shows: play, what goes through the program, a knob for each `knob` line, how loud it is and what it costs. The lines it gets are on
// top of ../words.lua, what plays them in live.h and core.h.
import AVFoundation
import AppKit
import UniformTypeIdentifiers

/// A line `knob NUMBER NAME KIND START FROM TO`. What it is worth is only known to the sound that plays (live_knob)
struct Knob {
    let number: Int32, name: String, kind: String
    init?(_ line: String) {
        let p = line.split(separator: " ")
        guard p.count == 7, p[0] == "knob", let n = Int32(p[1]) else { return nil }
        number = n; name = Run.plain(p[2]); kind = String(p[3])
    }
    /// at most three digits that count: what one turns to can be typed into the program
    static func short(_ v: Double) -> Double {
        guard v != 0 else { return 0 }
        let by = pow(10, 2 - floor(log10(abs(v)))); return (v * by).rounded() / by
    }
    private static func digits(_ v: Double) -> String {
        let s = String(format: "%.\(v == 0 ? 0 : max(0, 2 - Int(floor(log10(abs(v))))))f", v)
        return s.contains(".") ? s.replacingOccurrences(of: "\\.?0+$", with: "", options: .regularExpression) : s
    }
    /// as it would stand in the program
    func shown(_ value: Double) -> String {
        let v = Self.short(value)
        switch kind {
        case "percent": return Self.digits(Self.short(value * 100)) + "%"
        case "time": return abs(v) < 1 ? Self.digits(Self.short(value * 1000)) + "ms" : Self.digits(v) + "s"
        case "yes": return v >= 0.5 ? "yes" : "no"
        default: return Self.digits(v)
        }
    }
}

/// One of them: its name, its value and unit, and a bar to pull
final class KnobRow: Flipped {
    static let high: CGFloat = Style.row + Style.square + 2 * Style.gap
    let knob: Knob
    var turn: (Double) -> Void = { _ in }
    var is_ = LiveKnob() { didSet { needsDisplay = true; setAccessibilityValue(knob.shown(is_.value)) } }
    private let hint = Control(.word, "", hint: "")                      // only what the hint line says of it
    private var hovered = false

    init(_ knob: Knob) {
        self.knob = knob; super.init(frame: .zero)
        hint.title = knob.name; hint.hint = "pull to turn it. a double-click takes it back to its start."
        setAccessibilityElement(true); setAccessibilityRole(.slider); setAccessibilityLabel(knob.name)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
    }
    required init?(coder: NSCoder) { fatalError() }
    /// The ear hears pitches and times in ratios. So a knob that goes over two powers of ten or more goes by the same ratio everywhere, the others straight. Chosen 2026-12-24
    private var ratio: Bool { is_.from > 0 && is_.to >= 100 * is_.from }
    private var place: Double {
        guard is_.to > is_.from else { return 0 }
        return ratio ? log(is_.value / is_.from) / log(is_.to / is_.from) : (is_.value - is_.from) / (is_.to - is_.from)
    }
    private func value(at place: Double) -> Double {
        if place <= 0 { return is_.from }; if place >= 1 { return is_.to }
        return min(is_.to, max(is_.from, Knob.short(ratio ? is_.from * pow(is_.to / is_.from, place) : is_.from + (is_.to - is_.from) * place)))
    }
    var bar: NSRect { NSRect(x: 0, y: Style.row, width: bounds.width, height: Style.square) }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { hovered = true; needsDisplay = true; Control.onHover(hint) }
    override func mouseExited(with event: NSEvent) { hovered = false; needsDisplay = true; Control.onHover(nil) }
    override func viewWillMove(toWindow w: NSWindow?) { if w == nil && hovered { hovered = false; Control.onHover(nil) } }
    override func mouseDown(with event: NSEvent) { if event.clickCount == 2 { turn(is_.start) } else { mouseDragged(with: event) } }
    override func mouseDragged(with event: NSEvent) { if event.clickCount < 2 { turn(value(at: Double((convert(event.locationInWindow, from: nil).x - bar.minX) / bar.width))) } }
    override func accessibilityPerformIncrement() -> Bool { turn(value(at: place + 0.05)); return true }
    override func accessibilityPerformDecrement() -> Bool { turn(value(at: place - 0.05)); return true }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        let top = NSRect(x: 0, y: 0, width: bounds.width, height: Style.row), text = knob.shown(is_.value)
        Style.draw(knob.name, Style.word, hovered ? Style.product : Style.bone, x: 0, in: top, most: bounds.width - Style.width(text, Style.numbers) - Style.pad)
        Style.draw(text, Style.numbers, is_.value == is_.start ? Style.bone : Style.product, x: bounds.width, in: top, right: true)
        Style.frame(bar, hovered ? Style.product : Style.rule)
        Style.product.setFill(); NSRect(x: bar.minX, y: bar.minY, width: (bar.width * CGFloat(place)).rounded(), height: bar.height).fill()
    }
}

/// A sound file as two sides of that rate
func decoded(_ url: URL, _ rate: Double) throws -> (left: [Float], right: [Float]) {
    let file = try AVAudioFile(forReading: url), from = file.processingFormat
    let many = min(file.length, AVAudioFramePosition(Sounds.longest * from.sampleRate))
    guard many > 0, let all = AVAudioPCMBuffer(pcmFormat: from, frameCapacity: AVAudioFrameCount(many)) else { throw CocoaError(.fileReadCorruptFile) }
    try file.read(into: all, frameCount: AVAudioFrameCount(many))
    var out = all
    if from.sampleRate != rate {
        guard let to = AVAudioFormat(standardFormatWithSampleRate: rate, channels: from.channelCount), let converter = AVAudioConverter(from: from, to: to),
              let new = AVAudioPCMBuffer(pcmFormat: to, frameCapacity: AVAudioFrameCount(Double(all.frameLength) * rate / from.sampleRate) + 1) else { throw CocoaError(.fileReadUnknown) }
        var given = false, bad: NSError?
        converter.convert(to: new, error: &bad) { _, status in
            status.pointee = given ? .endOfStream : .haveData
            defer { given = true }
            return given ? nil : all
        }
        if let bad { throw bad }
        out = new
    }
    guard out.frameLength > 0, let sides = out.floatChannelData else { throw CocoaError(.fileReadCorruptFile) }
    func side(_ i: Int) -> [Float] { Array(UnsafeBufferPointer(start: sides[min(i, Int(out.format.channelCount) - 1)], count: Int(out.frameLength))) }      // one with a single side is on both
    return (side(0), side(1))
}

final class Sounds: Flipped, Pane {
    static let longest = 600.0                                           // seconds of a file: some 230 MB of numbers. Chosen 2026-12-24
    private static let types = ["mp3", "wav", "m4a"]
    private enum Through { case notes, drum, own }
    var view: NSView { self }
    let size = NSSize(width: 400, height: 300)                           // as wide as the program beside it
    var send: (String) -> Void = { _ in }
    private let output = Output(), rows = Flipped(), scroll: NSScrollView
    private var live: OpaquePointer { core_live(output.core) }
    private var plays = false, without = false, through = Through.notes, file: URL?, made: (text: String, knobs: [Knob])?
    private var note = "", wrong = "", untaken = "", timer: Timer?, cost = "", level = 0.0
    private var fresh = true                                             // a new program has begun, and what it tells comes with these lines
    private lazy var button = Control(.main, "play", hint: "space does the same.") { [weak self] in self.map { $0.window?.makeFirstResponder($0); $0.press() } }      // so space is for it, too
    private lazy var bare = Control(.box, "without the program", hint: "what goes in, as it is. to compare.") { [weak self] in self?.compare() }
    private lazy var tabs: [(Through, Control)] = [
        (.notes, Control(.tab, "plucked notes", hint: "they go through your program, round and round.") { [weak self] in self?.choose(.notes) }),
        (.drum, Control(.tab, "a drum", hint: "it goes through your program, round and round.") { [weak self] in self?.choose(.drum) }),
        (.own, Control(.tab, "your own file", hint: "an mp3, wav or m4a goes through your program. click again for another one.") { [weak self] in self?.ask() })]

    init() {
        scroll = scroller(rows); super.init(frame: .zero)
        ([button, bare, scroll] + tabs.map(\.1)).forEach(addSubview)
        output.renewed = { [weak self] in self?.renew() }
        output.failed = { [weak self] why in self?.silent(why) }
        pass(); set(false)
        let t = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in self?.tick() }      // as often as a number can be read
        RunLoop.main.add(t, forMode: .common); timer = t
    }
    required init?(coder: NSCoder) { fatalError() }

    // ---------------------------------------------------------------- the program
    func lines(_ lines: [String]) {
        var text: String?, knobs: [Knob] = []
        for l in lines {
            if l == "again" { fresh = true } else if l.hasPrefix("mistake ") { fresh = false }
            else if l.hasPrefix("sound ") { text = Run.plain(l.dropFirst(6)) } else if let k = Knob(l) { knobs.append(k) }
        }
        guard text != nil || fresh else { return }
        fresh = false
        if load(text.map { ($0, knobs) }) { note = made == nil ? "nothing is heard: the program has no line `every sample`." : "" }
        needsDisplay = true
    }
    func loaded() { fresh = true }
    /// false: it wasn't taken, which is a mistake of who made Tell and not of the program. What there was stays, and the window says so
    @discardableResult private func load(_ next: (text: String, knobs: [Knob])?) -> Bool {
        let names = (next?.knobs ?? []).map { strdup($0.name) }; defer { names.forEach { free($0) } }
        if let bad = live_load(live, next?.text, names.map { UnsafePointer($0) }, Int32(names.count)) {
            untaken = "this sound can't be played, and it isn't your mistake: \(String(cString: bad))"; needsDisplay = true
            return false
        }
        untaken = ""; made = next
        rows.subviews.forEach { $0.removeFromSuperview() }
        for k in made?.knobs ?? [] {
            if k.kind == "yes" {
                let c = Control(.row, k.name, hint: "a click turns it on or off.")
                c.marked = true; c.action = { [weak self] in self?.turn(k, c.on ? 0 : 1) }
                rows.addSubview(c)
            } else {
                let r = KnobRow(k); r.turn = { [weak self] in self?.turn(k, $0) }
                rows.addSubview(r)
            }
        }
        show(); needsLayout = true
        return true
    }
    private func turn(_ k: Knob, _ value: Double) { live_turn(live, k.number, value); show() }
    private func values() -> [LiveKnob] { (made?.knobs ?? []).map { k in var v = LiveKnob(); live_knob(live, k.number, &v); return v } }
    private func show() {
        for (row, v) in zip(rows.subviews, values()) {
            if let r = row as? KnobRow { r.is_ = v } else if let c = row as? Control { c.on = v.value >= 0.5; c.detail = c.on ? "yes" : "no" }
        }
    }
    /// the output has another rate, so the core is a new one that knows nothing yet
    private func renew() {
        let were = rows.subviews.map { row -> Double in (row as? KnobRow)?.is_.value ?? ((row as? Control)?.on == true ? 1 : 0) }
        if load(made) { for (k, v) in zip(made?.knobs ?? [], were) { live_turn(live, k.number, v) }; show() }
        live_without(live, without); pass()
    }

    // ---------------------------------------------------------------- what goes through it
    private func pass() {
        switch through {
        case .notes: core_notes(output.core)
        case .drum: core_drum(output.core)
        case .own: if let file { open(file) }
        }
    }
    private func choose(_ x: Through) { through = x; wrong = ""; pass(); mark() }
    private func mark() { for (x, c) in tabs { c.on = x == through }; tabs[2].1.title = file.map { Self.brief($0.lastPathComponent) } ?? "your own file"; needsLayout = true; needsDisplay = true }
    private static func brief(_ name: String) -> String { name.count <= 22 ? name : name.prefix(12) + "..." + name.suffix(7) }      // as much as fits beside the other two
    private func ask() {
        let p = NSOpenPanel(); p.allowedContentTypes = Self.types.compactMap { UTType(filenameExtension: $0) }; p.message = "What should go through your program?"
        guard let window else { return }
        p.beginSheetModal(for: window) { [weak self] in if $0 == .OK, let url = p.url { self?.open(url) } }
    }
    private func open(_ url: URL) {
        let rate = output.rate
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in    // a long one takes a moment, and the window goes on
            let got = Result { try decoded(url, rate) }
            DispatchQueue.main.async {
                guard let self else { return }
                switch got {
                case .success(let s):
                    guard rate == self.output.rate else { return self.open(url) }
                    core_loop(self.output.core, s.left, s.right, s.left.count)
                    self.file = url; self.through = .own; self.wrong = ""
                case .failure: self.wrong = "\(url.lastPathComponent) can't be read. an mp3, a wav or an m4a can."
                }
                self.mark()
            }
        }
    }
    private func compare() {
        without.toggle(); live_without(live, without); set(plays)
    }

    // ---------------------------------------------------------------- play
    private func tick() {
        output.tidy()
        var line: Int32 = 0, why: UnsafePointer<CChar>?
        while live_told(live, &line, &why) { if let why { (window?.delegate as? Shell)?.problem(Int(line), String(cString: why)) } }
        let now = live_level(live), text = plays ? "costs \(Self.percent(live_cost(live))) of the time" : ""
        if now != level || text != cost { level = now; cost = text; needsDisplay = true }
    }
    private static func percent(_ x: Double) -> String { x < 0.01 ? "under 1%" : "\(Int((x * 100).rounded()))%" }
    private func press() {
        wrong = ""
        if plays { output.stop(); set(false) } else if let why = output.play() { silent(why) } else { set(true) }
    }
    private func silent(_ why: String) { wrong = "nothing can be heard: " + why; set(false) }
    private func set(_ on: Bool) {
        plays = on
        button.title = on ? "stop" : "play"; button.hint = on ? "it fades out, and goes on from there. space does the same." : "space does the same."
        bare.title = without ? "with the program" : "without the program"; bare.hint = without ? "what your program makes of it." : "what goes in, as it is. to compare."
        mark()
    }
    func stop() { fresh = true; output.end(); set(false) }

    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }
    override func keyDown(with event: NSEvent) { if event.charactersIgnoringModifiers == " " { if !event.isARepeat { press() } } else { super.keyDown(with: event) } }
    private var foot: NSRect { NSRect(x: Style.pad, y: bounds.height - Style.row - Style.gap, width: bounds.width - 2 * Style.pad, height: Style.row) }
    private var says: NSRect { NSRect(x: Style.pad, y: 2 * Style.pad + 2 * Style.control, width: bounds.width - 2 * Style.pad, height: Style.row) }
    override func layout() {
        super.layout()
        button.frame = NSRect(x: Style.pad, y: Style.pad, width: 56, height: Style.control)
        bare.frame = NSRect(x: bounds.width - Style.pad - bare.wide, y: Style.pad, width: bare.wide, height: Style.control)
        var x = Style.pad
        for (_, c) in tabs {
            c.clipsToBounds = true
            c.frame = NSRect(x: x, y: button.frame.maxY + Style.pad, width: min(c.wide, max(0, bounds.width - Style.pad - x)), height: Style.control); x = c.frame.maxX + Style.gap
        }
        let top = says.maxY + Style.gap
        scroll.frame = NSRect(x: 0, y: top, width: bounds.width, height: max(0, foot.minY - Style.gap - top))
        var y: CGFloat = 0
        for r in rows.subviews {
            let high = r is KnobRow ? KnobRow.high : Style.row + Style.gap
            r.frame = r is KnobRow ? NSRect(x: Style.pad, y: y, width: bounds.width - 2 * Style.pad, height: high) : NSRect(x: 0, y: y, width: bounds.width, height: Style.row)
            y += high
        }
        rows.setFrameSize(NSSize(width: bounds.width, height: max(y, scroll.frame.height)))
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        let bad = untaken.isEmpty ? wrong : untaken, text = !bad.isEmpty ? bad : !note.isEmpty ? note : without ? "you hear what goes in, without the program." : ""
        Style.draw(text.replacingOccurrences(of: "`", with: ""), Style.word, bad.isEmpty ? Style.dim : Style.rec, x: says.minX, in: says, most: says.width)
        let bar = NSRect(x: foot.minX, y: foot.midY - Style.square / 2, width: (foot.width * 0.4).rounded(), height: Style.square)      // the rest is for what it costs
        Style.frame(bar, Style.rule)
        let long = level <= 0 ? 0 : max(0, min(1, 1 + 20 * log10(level) / 48))      // the ear hears in ratios: each 6 dB is an eighth of it, as in echoes
        Style.product.setFill(); NSRect(x: bar.minX, y: bar.minY, width: (bar.width * long).rounded(), height: bar.height).fill()
        Style.draw(cost, Style.numbers, Style.dim, x: foot.maxX, in: foot, right: true)
    }

    // ---------------------------------------------------------------- it tries itself: all through the real node, and nothing goes to the speakers
    /// so many blocks of 512, and time goes on beside it. Gives both sides
    private func hear(_ blocks: Int) -> [[Float]] {
        var r: [[Float]] = [[], []]
        for _ in 0..<blocks {
            guard let got = output.render(512), let all = got.floatChannelData else { return r }
            for i in 0..<2 { r[i] += UnsafeBufferPointer(start: all[i], count: Int(got.frameLength)) }
            pause(512 / 48000)
        }
        return r
    }
    private func step(_ s: [Float]) -> Float { zip(s, s.dropFirst()).map { abs($0 - $1) }.max() ?? 0 }      // the greatest from one sample to the next
    private func at(_ row: Int, _ share: CGFloat, clicks: Int) -> NSEvent {
        let r = rows.subviews[row] as! KnobRow, p = r.convert(NSPoint(x: r.bar.minX + r.bar.width * share, y: r.bar.midY), to: nil)
        return NSEvent.mouseEvent(with: .leftMouseDown, location: p, modifierFlags: [], timestamp: 0, windowNumber: window!.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1)!
    }
    func check(_ folder: URL) -> [String] {
        let shell = delegate.shell!, first = shell.editor.string
        var all: [String] = [], loads = shell.loads
        func put(_ name: String, _ ok: Bool, _ why: @autoclosure () -> String) { all.append(result(name, ok, why())) }
        func took(_ text: String) -> Bool { loads = shell.loads; save(text); return until(3) { shell.loads > loads } }      // the view has it by then: both come with one step
        func program(_ line: String, _ top: String = "") -> String { top + "\nevery sample\n  " + line + "\n" }
        func loudest(_ s: [[Float]]) -> Float { s.flatMap { $0 }.map(abs).max() ?? 0 }

        if let bad = output.renderHere(atRate: 48000) { return [result("the output", false, bad)] }
        layoutSubtreeIfNeeded()
        put("its knobs", made?.knobs.map(\.name) == ["gap", "again"] && (rows.subviews as? [KnobRow])?.map { $0.knob.shown($0.is_.value) } == ["300ms", "40%"], "\(made?.knobs ?? [])")
        put("silent at first", !plays && loudest(hear(4)) == 0, "it plays")
        button.press(); let notes = hear(100)
        put("play begins it", plays && loudest(notes) > 0.05 && loudest(notes) <= 1, "the loudest is \(loudest(notes))")
        pause(0.1); picture(shell.root, "3 it plays", folder)
        tabs[1].1.press(); let drum = hear(100)
        put("a drum", tabs[1].1.on && loudest(drum) > 0.05 && drum != notes, "the loudest is \(loudest(drum))")

        // a sound that is one number all the time: each gap and each jump can be seen in it
        var ok = took(program("sound = 0.5")); _ = hear(4); let before = hear(4)
        put("a save is heard while it plays", ok && before[0].allSatisfy { $0 == 0.5 }, "it is \(before[0].last ?? 0)")
        loads = shell.loads; save(program("sound = 0.25"))
        var over: [Float] = []; for _ in 0..<100 where over.last != 0.25 { over += hear(1)[0] }
        let least = over.min() ?? 0, jump = step([0.5] + over)
        put("without a gap or a jump", over.last == 0.25 && least >= 0.25 && jump <= 0.25 / 960 * 1.01, "least \(least), the greatest step \(jump), at the end \(over.last ?? 0)")
        save(program("sound = 0.75\n  wait 1s"))
        put("a wait has its message on its line", until(3) { shell.editor.messages.map { $0.line } == [4] } && shell.editor.messages[0].view.text.contains("wait"), "\(shell.editor.messages.map { ($0.line, $0.view.text) })")
        put("and the sound goes on", hear(10)[0].allSatisfy { $0 == 0.25 }, "it changed")
        pause(0.1); picture(shell.root, "4 a mistake", folder)

        ok = took(program("sound = amount", "amount = knob 0.5 0 1\nother = knob yes\nif_time = knob 1.5s 0s 2s")); layoutSubtreeIfNeeded(); _ = hear(4)
        (rows.subviews.first as? KnobRow)?.mouseDown(with: at(0, 1, clicks: 1))
        let block = output.render(512)!.floatChannelData![0]
        put("a turn is heard in the block it comes in", ok && block[0] > 0.5 && block[511] > block[0], "\(block[0]) and \(block[511])")
        _ = hear(4); let most = hear(1)[0]
        put("and gets there", most.last == 1 && (rows.subviews[0] as? KnobRow)?.is_.value == 1, "\(most.last ?? 0)")
        let flip = rows.subviews[1] as? Control, was = flip?.on; flip?.press()
        put("a yes or no is a switch", was == true && flip?.on == false && flip?.detail == "no" && values()[1].value == 0, "\(String(describing: flip?.on))")
        put("a time is shown as one", (rows.subviews[2] as? KnobRow).map { $0.knob.shown($0.is_.value) } == "1.5s", "it isn't")
        ok = took(program("sound = amount / 2", "amount = knob 0.5 0 1")); _ = hear(4)
        put("a knob stays where it was turned", ok && hear(1)[0].last == 0.5, "\(values())")
        let taken = load(("no sound", [])); _ = hear(4)
        put("a sound that can't be loaded is told, and what there was goes on", !taken && !untaken.isEmpty && made?.knobs.count == 1 && hear(1)[0].last == 0.5, "`\(untaken)`, \(values())")
        layoutSubtreeIfNeeded(); (rows.subviews.first as? KnobRow)?.mouseDown(with: at(0, 0.9, clicks: 2)); _ = hear(4)
        put("a double-click takes it back", values().first?.value == 0.5 && hear(1)[0].last == 0.25, "\(values())")

        ok = took(program("sound = sound / zero", "zero = 0")); _ = hear(6); pause(0.1)
        put("what goes wrong while it plays is on its line, once", ok && shell.editor.messages.map { $0.line } == [3], "\(shell.editor.messages.map { ($0.line, $0.view.text) })")

        ok = took(program("sound = 0.125")); bare.press(); _ = hear(4); let dry = hear(100)
        put("without the program", ok && loudest(dry) > 0.05 && Set(dry[0]).count > 1000, "the loudest is \(loudest(dry))")
        bare.press(); _ = hear(4)
        put("and with it again", hear(1)[0].allSatisfy { $0 == 0.125 }, "it isn't")

        // one's own file: a short one with a single side and another rate, as wav and as m4a
        ok = took(program("sound *= 1"))
        for (ending, kind) in [("wav", kAudioFormatLinearPCM), ("m4a", kAudioFormatMPEG4AAC)] {
            let url = folder.appendingPathComponent("My own recording of WWWWW." + ending), format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
            do {
                let f = try AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kind, AVSampleRateKey: 44100.0, AVNumberOfChannelsKey: 1]), b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 22050)!
                b.frameLength = 22050; for i in 0..<22050 { b.floatChannelData![0][i] = 0.5 * Float(sin(Double(i) * 2 * .pi * 441 / 44100)) }
                try f.write(from: b)
            } catch { put("a \(ending)", false, "\(error)"); continue }
            open(url)
            let there = until(3) { self.file == url }; _ = hear(4); let own = hear(94)      // twice around
            let ups = zip(own[0], own[0].dropFirst()).filter { $0 <= 0 && $1 > 0 }.count
            put("one's own \(ending) goes round", ok && there && tabs[2].1.on && abs(loudest(own) - 0.5) < 0.05 && own[0] == own[1] && abs(ups - 441) < 25, "the loudest is \(loudest(own)), \(ups) waves, \(wrong)")
        }
        try? "no sound".write(to: folder.appendingPathComponent("bad.wav"), atomically: true, encoding: .utf8)
        open(folder.appendingPathComponent("bad.wav"))
        put("one that can't be read is told", until(3) { !self.wrong.isEmpty } && file?.lastPathComponent == "My own recording of WWWWW.m4a", "it isn't")
        ok = took(program("sound = 0", "pitch = knob 900 20 18000\non = knob yes\nhow_far_it_goes_to_the_side_each_time = knob 3ms 0ms 8ms\nspeed = knob 0.05 0.05 5\nmore = knob 1 0 2\nlast_one = knob 100% 0% 200%")) && ok
        put("six knobs", ok && rows.subviews.count == 6, "\(rows.subviews.count)"); pause(0.1); picture(shell.root, "5 many knobs", folder)
        choose(.notes)

        ok = took(program("sound = amount", "amount = knob 0.5 0 1")); live_turn(live, 1, 0.75); show()
        if let bad = output.renderHere(atRate: 44100) { put("an output of another rate", false, bad) }
        button.press(); if !plays { button.press() }; _ = hear(6)
        put("an output of another rate, and the knob is where it was", ok && hear(1)[0].last == 0.75, "\(values())")
        output.failed?("no output.")                                     // as if the headset went away
        put("an output that goes away is told", !plays && button.title == "play" && wrong == "nothing can be heard: no output.", "`\(wrong)`, \(button.title)")
        button.press(); put("and play tries again", plays && wrong.isEmpty, wrong)
        ok = took("x = 5"); _ = hear(4)
        put("a program without a sound is silent, and it says why", ok && loudest(hear(4)) == 0 && rows.subviews.isEmpty && note.contains("every sample"), note)
        ok = took(first); _ = hear(20)
        put("and back", ok && rows.subviews.count == 2 && loudest(hear(60)) > 0.05, "nothing is heard")
        button.press(); _ = hear(4)
        put("stop is silence", !plays && core_rests(output.core) && loudest(hear(4)) == 0, "it goes on")
        return all
    }
}
func makePane() -> Pane { Sounds() }
