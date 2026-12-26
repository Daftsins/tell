// What `echoes` shows: the parts of the sound from the strings to the ear, with the values they have right now, and `play`. The lines it gets are
// on top of ../words.lua, what it does with them is in core.h.
import AVFoundation
import AppKit

/// The sound as the program described it last
struct Described {
    struct Part { let name: String, what: String; var values: [(name: String, value: Double)] = [] }
    var parts: [Part] = [], ways: [[String]] = [], volume = 0.5

    /// takes one line, if it is about the sound
    mutating func take(_ line: String) -> Bool {
        let all = line.split(separator: " ").map(String.init)
        switch all.first {
        case "sound": self = Described()
        case "part" where all.count == 3: parts.append(Part(name: all[1], what: all[2]))
        case "value" where all.count == 4:
            guard let i = parts.firstIndex(where: { $0.name == all[1] }), let v = Double(all[3]) else { return false }
            if let k = parts[i].values.firstIndex(where: { $0.name == all[2] }) { parts[i].values[k].value = v } else { parts[i].values.append((all[2], v)) }
        case "volume" where all.count == 2: volume = Double(all[1]) ?? volume
        case "connect": ways.append(Array(all.dropFirst()))
        case "done": break
        default: return false
        }
        return true
    }
    /// all of it once more, for a core that knows nothing yet
    var lines: [String] {
        ["sound"] + parts.map { "part \($0.name) \($0.what)" } + parts.flatMap { p in p.values.map { "value \(p.name) \($0.name) \($0.value)" } }
            + ["volume \(volume)"] + ways.map { "connect " + $0.joined(separator: " ") } + ["done"]
    }
    /// how many parts the sound has gone through before it comes to each: its place in the row
    var places: [String: Int] {
        var r = Dictionary(parts.map { ($0.name, 0) }, uniquingKeysWith: { a, _ in a })
        for _ in parts { for way in ways { for (a, b) in zip(way, way.dropFirst()) { r[b] = max(r[b] ?? 0, (r[a] ?? 0) + 1) } } }
        return r
    }
}
/// A line of the app, done to a core. Gives what is wrong with it: that is a mistake of who made the app
func hand(_ line: String, to core: OpaquePointer) -> String? {
    let all = line.split(separator: " ").map(String.init)
    var why: UnsafePointer<CChar>?
    switch all[0] {
    case "sound": core_begin(core)
    case "part": core_part(core, all[1], all[2])
    case "value": why = core_setting(core, all[1], all[2], Double(all[3]) ?? .nan)
    case "volume": why = core_volume(core, Double(all[1]) ?? .nan)
    case "connect":
        let names = all.dropFirst().map { strdup($0) }
        core_connect(core, names.map { UnsafePointer($0) }, Int32(names.count)); names.forEach { free($0) }
    default: why = core_commit(core)
    }
    return why.map { "\(line): \(String(cString: $0))" }
}

/// The row of parts. It is as wide as it needs to be
final class Row: Flipped {
    static let wide: CGFloat = 122, between: CGFloat = 18                // a box holds `cutoff` and `20000 Hz` side by side
    private static let lane = Style.gap                                  // between two ways that pass under the boxes
    var sound = Described() { didSet { arrange() } }
    var number: (_ part: String, _ setting: String) -> Double = { _, _ in 0 }, level = 0.0, plays = false
    private var boxes: [String: NSRect] = [:], ear = NSRect.zero

    private static func high(_ rows: Int) -> CGFloat { Style.row + CGFloat(rows) * Style.codeLine + Style.gap }
    var need: NSSize { NSSize(width: ear.maxX + Style.pad, height: ear.maxY + Style.pad) }
    private func arrange() {
        let places = sound.places
        var below: [Int: CGFloat] = [:]                                  // how far down each column is filled
        boxes = [:]
        for p in sound.parts {
            let at = places[p.name] ?? 0, y = below[at] ?? Style.gap
            boxes[p.name] = NSRect(x: Style.pad + CGFloat(at) * (Self.wide + Self.between), y: y, width: Self.wide, height: Self.high(1 + p.values.count))
            below[at] = y + Self.high(1 + p.values.count) + Self.between
        }
        ear = NSRect(x: Style.pad + CGFloat((places.values.max() ?? -1) + 1) * (Self.wide + Self.between), y: Style.gap, width: Self.wide, height: Self.high(2))
        setFrameSize(NSSize(width: need.width, height: max(need.height, (boxes.values.map(\.maxY).max() ?? 0) + Style.pad + Self.between * 2)))
        needsDisplay = true
    }
    /// each connection once, and the box it leads to. nil: the ear
    private var links: [(String, String?)] {
        var seen = Set<String>(), r: [(String, String?)] = []
        for way in sound.ways {
            for (a, b) in zip(way, way.dropFirst().map(Optional.some) + [nil]) where seen.insert("\(a) \(b ?? "")").inserted { r.append((a, b)) }
        }
        return r
    }
    static func shown(_ value: Double, _ unit: String) -> String {
        switch unit {
        case "Hz": return "\(Int(value.rounded())) Hz"
        case "s": return "\(Int((value * 1000).rounded())) ms"
        case "%": return "\(Int((value * 100).rounded()))%"
        default: return value > 0.5 ? "yes" : "no"
        }
    }
    private func box(_ r: NSRect, _ name: String, _ rows: [(String, String)]) {
        Style.bg.setFill(); r.fill(); Style.frame(r, Style.bone)
        let top = NSRect(x: r.minX, y: r.minY, width: r.width, height: Style.row)
        Style.bone.setFill(); top.fill()
        Style.draw(name, Style.name, Style.bg, x: r.minX + Style.gap, in: top, most: r.width - 2 * Style.gap)
        for (i, (what, value)) in rows.enumerated() {
            let line = NSRect(x: r.minX, y: top.maxY + Style.gap / 2 + CGFloat(i) * Style.codeLine, width: r.width, height: Style.codeLine)
            Style.draw(what, Style.word, value.isEmpty ? Style.dim : Style.bone, x: r.minX + Style.gap, in: line, most: r.width - 2 * Style.gap)
            Style.draw(value, Style.numbers, plays ? Style.product : Style.bone, x: r.maxX - Style.gap, in: line, right: true)
        }
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); dirty.fill()
        Style.bone.setStroke()
        let bottom = (boxes.values.map(\.maxY).max() ?? 0) + Self.between
        var under: CGFloat = 0                                           // how many ways pass under the boxes so far
        for (from, to) in links {
            guard let a = boxes[from], let b = to == nil ? ear : boxes[to!] else { continue }
            let p = NSBezierPath(), y1 = a.minY + Style.row / 2, y2 = b.minY + Style.row / 2, turn = b.minX - Self.between / 2
            p.lineWidth = 1; p.move(to: NSPoint(x: a.maxX, y: y1.rounded() + 0.5))
            if b.minX - a.maxX > Self.between + 1 {                      // there are boxes in between
                let y = bottom + under * Self.lane + 0.5, down = a.maxX + Self.between / 2 - Self.lane / 2; under += 1
                for q in [NSPoint(x: down, y: y1 + 0.5), NSPoint(x: down, y: y), NSPoint(x: turn, y: y), NSPoint(x: turn, y: y2 + 0.5)] { p.line(to: q) }
            } else { p.line(to: NSPoint(x: turn, y: y1 + 0.5)); p.line(to: NSPoint(x: turn, y: y2 + 0.5)) }
            p.line(to: NSPoint(x: b.minX, y: y2 + 0.5)); p.stroke()
        }
        for p in sound.parts {
            guard let r = boxes[p.name] else { continue }
            box(r, p.name, [(p.values.isEmpty ? "plays by itself" : p.what, "")] + p.values.map { v in (v.name, Self.shown(number(p.name, v.name), String(cString: core_unit(p.what, v.name)))) })
        }
        box(ear, "your ear", [("volume", Self.shown(sound.volume, "%")), ("", "")])
        let bar = NSRect(x: ear.minX + Style.gap, y: ear.maxY - Style.gap - Style.square - 5, width: ear.width - 2 * Style.gap, height: Style.square)
        Style.frame(bar, Style.rule)
        Style.product.setFill(); NSRect(x: bar.minX, y: bar.minY, width: (bar.width * Self.long(level)).rounded(), height: bar.height).fill()
    }
    /// how long the bar is, from 0 to 1. The ear hears in ratios, so each 6 dB is an eighth of it: it begins at -48 dB (chosen 2026-12-24)
    static func long(_ level: Double) -> Double { level <= 0 ? 0 : max(0, min(1, 1 + 20 * log10(level) / 48)) }
}

final class Echoes: Flipped, Pane {
    var view: NSView { self }
    let size = NSSize(width: 4 * Row.wide + 3 * Row.between + 2 * Style.pad, height: 300)      // strings, two parts and the ear
    var send: (String) -> Void = { _ in }
    private let output = Output(), row = Row(), scroll: NSScrollView
    private var plays = false, note = "", wrong = "", timer: Timer?
    private lazy var button = Control(.main, "play", hint: "the strings begin. space does the same.") { [weak self] in self.map { $0.window?.makeFirstResponder($0); $0.press() } }      // so space is for it, too
    private var record: [(Int, String)]?, heard = 0                      // for the check: what was done to the core, after how many samples

    init() {
        scroll = scroller(row); super.init(frame: .zero)
        scroll.hasHorizontalScroller = true
        [button, scroll].forEach(addSubview)
        row.number = { [weak self] part, setting in self.map { core_number($0.output.core, part, setting) } ?? 0 }
        output.renewed = { [weak self] in self.map { me in me.row.sound.lines.forEach(me.act) } }
        output.failed = { [weak self] why in self?.silent(why) }
        let t = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in self?.tick() }      // as often as a number can be read
        RunLoop.main.add(t, forMode: .common); timer = t
    }
    required init?(coder: NSCoder) { fatalError() }

    private func act(_ line: String) {
        record?.append((heard, line))
        if let bad = hand(line, to: output.core) { FileHandle.standardError.write(Data((bad + "\n").utf8)) }
    }
    private func tick() {
        record?.append((heard, "tidy")); output.tidy()
        row.level = core_level(output.core); row.plays = plays
        if plays || row.level > 0 { row.needsDisplay = true }
    }
    private func press() {
        wrong = ""
        if plays { output.stop(); set(false) } else if let why = output.play() { silent(why) } else { set(true) }
    }
    private func silent(_ why: String) { wrong = "nothing can be heard: " + why; set(false) }
    private func set(_ on: Bool) {
        plays = on; record?.append((heard, on ? "play" : "stop"))
        button.title = on ? "stop" : "play"; button.hint = on ? "it fades out, and goes on from there." : "the strings begin. space does the same."
        row.plays = on; row.needsDisplay = true; needsDisplay = true; needsLayout = true
    }

    // what the app tells
    func lines(_ lines: [String]) {
        var sound = row.sound, changed = false
        for l in lines {
            if l.hasPrefix("note ") { note = Run.plain(l.dropFirst(5)); needsDisplay = true } else if sound.take(l) { act(l); changed = true }
        }
        if changed { row.sound = sound }
    }
    func loaded() {}                                                     // the new program tells all of its sound: what differs is changed while it plays
    func again() { note = ""; needsDisplay = true }                      // the same, and the notes come anew
    func stop() { output.end(); set(false) }

    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }
    override func keyDown(with event: NSEvent) { if event.charactersIgnoringModifiers == " " { if !event.isARepeat { press() } } else { super.keyDown(with: event) } }
    override func layout() {
        super.layout()
        button.frame = NSRect(x: Style.pad, y: Style.pad, width: 56, height: Style.control)
        scroll.frame = NSRect(x: 0, y: button.frame.maxY + Style.pad, width: bounds.width, height: max(0, bounds.height - button.frame.maxY - Style.pad))
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        let text = wrong.isEmpty ? note : wrong
        Style.draw(text.replacingOccurrences(of: "`", with: ""), Style.word, wrong.isEmpty ? Style.dim : Style.rec, x: button.frame.maxX + Style.pad,
                   in: NSRect(x: 0, y: Style.pad, width: bounds.width, height: Style.control), most: bounds.width - button.frame.maxX - 2 * Style.pad)
    }

    // ---------------------------------------------------------------- it tries itself: all through the real node, and nothing goes to the speakers
    /// so many samples in pieces of 512, and time goes on beside it. Gives them
    private func hear(_ seconds: Double, onThread: Bool = false) -> [Float] {
        var r: [Float] = []
        while Double(r.count) < seconds * 48000 {
            var got: AVAudioPCMBuffer?
            if onThread { let t = DispatchSemaphore(value: 0); Thread { [output] in got = output.render(512); t.signal() }.start(); t.wait() } else { got = output.render(512) }
            guard let got, let all = got.floatChannelData else { return r }
            r += UnsafeBufferPointer(start: all[0], count: Int(got.frameLength)); heard += Int(got.frameLength)
            pause(512 / 48000)
        }
        return r
    }
    /// how much of it is high: the squares of its steps against its own. A sine of f Hz has (2 pi f / 48000)²
    private func bright(_ s: [Float]) -> Double {
        let steps = zip(s, s.dropFirst()).reduce(0.0) { $0 + pow(Double($1.1 - $1.0), 2) }, all = s.reduce(0.0) { $0 + pow(Double($1), 2) }
        return all > 0 ? steps / all : 0
    }
    /// the same once more, without Tell and without the Mac's output: a new core gets the same lines after as many samples
    private func again(_ record: [(Int, String)], _ count: Int) -> [Float] {
        guard let core = core_make(48000) else { return [] }
        defer { core_free(core) }
        var r = [Float](repeating: 0, count: count), at = 0
        for (when, line) in record + [(count, "tidy")] {
            r.withUnsafeMutableBufferPointer { if when > at { core_render(core, $0.baseAddress! + at, Int32(when - at)) } }
            at = max(at, when)
            switch line { case "tidy": core_tidy(core); case "play", "stop": core_play(core, line == "play"); default: _ = hand(line, to: core) }
        }
        return r
    }
    func check(_ folder: URL) -> [String] {
        let shell = delegate.shell!, first = shell.editor.string
        func has(_ part: String, _ setting: String, _ value: Double) -> Bool {
            row.sound.parts.first { $0.name == part }?.values.contains { $0.name == setting && $0.value == value } ?? false }
        var all: [String] = []
        func put(_ name: String, _ ok: Bool, _ why: @autoclosure () -> String) { all.append(result(name, ok, why())) }

        if let bad = output.renderHere(atRate: 48000) { return [result("the output", false, bad)] }
        let fixed = first.replacingOccurrences(of: "  every 2s\n    cutoff = random 300 3000\n", with: "").replacingOccurrences(of: "800", with: "3000")
        save(fixed)
        put("a save comes to the sound", until(3) { has("wah", "cutoff", 3000) }, "\(row.sound)")
        put("silent at first", !plays && core_rests(output.core), "it plays")
        record = row.sound.lines.map { (0, $0) }
        button.press()
        let light = hear(2), whole = light.map(abs).max() ?? 0
        put("play begins it", plays && whole > 0.02 && whole <= 0.8913, "the loudest is \(whole)")
        pause(0.1); picture(shell.root, "3 it plays", folder)

        save(fixed.replacingOccurrences(of: "3000", with: "300"))
        put("a save while it plays", until(3) { has("wah", "cutoff", 300) }, "\(row.sound)")
        var sound = light + hear(0.5); let dark = hear(2); sound += dark
        put("makes it darker", bright(dark) < bright(light) / 2, "\(bright(light)) before, \(bright(dark)) after")
        put("and the number goes along", abs(core_number(output.core, "wah", "cutoff") - 300) < 0.01, "\(core_number(output.core, "wah", "cutoff"))")

        let before = row.sound.lines, done = record!.filter { $0.1 != "tidy" }.count
        save(fixed.replacingOccurrences(of: "connect", with: "conect").replacingOccurrences(of: "300ms", with: "500ms"))
        put("a wrong save shows its line", until(3) { !shell.editor.messages.isEmpty }, "nothing is told")
        sound += hear(0.5)
        put("and changes nothing", row.sound.lines == before && record!.filter { $0.1 != "tidy" }.count == done, "\(record!.suffix(5))")

        let pid = shell.run!.pid, steps = shell.steps
        kill(pid, SIGSTOP)
        let alone = hear(3, onThread: true); sound += alone
        put("Tell stands still for 3 s", shell.steps <= steps + 1, "\(shell.steps - steps) steps")      // one may have been on its way
        put("and the sound goes on", alone.suffix(48000).map(abs).max() ?? 0 > 0.01, "silence")
        put("on a thread of its own", output.renderThread != 0 && output.renderThread != Output.thread(), "it is this one")
        kill(pid, SIGCONT)
        save(fixed.replacingOccurrences(of: "3000", with: "2000").replacingOccurrences(of: "300ms", with: "450ms"))
        put("and on with Tell", until(3) { has("wah", "cutoff", 2000) && has("tail", "gap", 0.45) }, "\(row.sound)")
        sound += hear(1)

        // only what was described makes the sound, sample for sample
        let twin = again(record!, sound.count), other = zip(sound, twin).enumerated().first { $1.0 != $1.1 }?.offset
        put("sample for sample as described", other == nil && sound.count == twin.count, "the sample \(other ?? -1) of \(sound.count) is another one")
        record = nil
        save(first + "\nsecond\n  part = drive\nconnect strings second tail\nthird\n  part = filter\nconnect strings third")
        _ = until(3) { self.row.sound.parts.count == 5 }; _ = hear(0.3); picture(shell.root, "4 two ways", folder)
        save(first.replacingOccurrences(of: "connect strings wah tail", with: "connect strings tail"))
        put("a part nobody hears is told", until(3) { !self.note.isEmpty }, "it isn't"); pause(0.1); picture(shell.root, "5 not connected", folder)
        save(first); _ = until(3) { self.row.sound.parts.count == 3 }
        output.failed?("no output.")                                     // as if the headset went away
        put("an output that goes away is told", !plays && button.title == "play" && wrong == "nothing can be heard: no output.", "`\(wrong)`, \(button.title)")
        button.press(); put("and play tries again", plays && wrong.isEmpty, wrong)
        button.press(); _ = hear(0.1)
        put("stop is silence", !plays && core_rests(output.core), "it goes on")
        return all
    }
}
func makePane() -> Pane { Echoes() }
