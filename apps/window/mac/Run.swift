// A person's program with the words of an app, in a process of its own (`lua player.lua`): it gets lines and gives lines back, and what
// stands in them is on top of player.lua. Whatever the program does, the window goes on: nothing here waits for it on the main thread.
import Foundation

/// a script of Tell as a process of its own, that gets lines and answers with lines up to an `end`. Whatever it does, nobody here waits for it
final class Lua {
    private let process = Process(), into = Pipe(), out = Pipe(), writing = DispatchQueue(label: "tell.write"), reader: Reader
    private(set) var alive = false
    var onAnswer: ([String]) -> Void = { _ in }, onEnd: () -> Void = {}
    var pid: pid_t { process.processIdentifier }

    /// most: a longer line is cut there, in bytes
    init(most: Int = .max) { reader = Reader(most: most) }
    /// folder: where Tell and its apps are. errors: what who makes an app has to read (nothing for a person)
    func start(_ lua: URL, _ folder: URL, _ script: String, _ arguments: [String], errors: FileHandle) throws {
        process.executableURL = lua
        process.arguments = [folder.appendingPathComponent(script).path, folder.path] + arguments
        process.environment = [:]                                      // nothing on this Mac can change how Lua starts
        process.standardInput = into; process.standardOutput = out; process.standardError = errors
        try process.run()
        alive = true
        out.fileHandleForReading.readabilityHandler = { [weak self, reader] h in
            let data = h.availableData
            if data.isEmpty {                                          // it closed its end: it is over
                h.readabilityHandler = nil
                DispatchQueue.main.async { guard let self, self.alive else { return }; self.kill(); self.onEnd() }
                return
            }
            for answer in reader.read(data) {
                DispatchQueue.main.async { guard let self, self.alive else { return }; self.onAnswer(answer) }
            }
        }
    }
    func write(_ text: String) {
        let handle = into.fileHandleForWriting
        writing.async { try? handle.write(contentsOf: Data(text.utf8)) }
    }
    func kill() {
        guard alive else { return }
        alive = false
        out.fileHandleForReading.readabilityHandler = nil
        if process.isRunning { Darwin.kill(process.processIdentifier, SIGKILL) }
        let handle = into.fileHandleForWriting
        writing.async { try? handle.close() }
    }
}

final class Run {
    private let process: Lua
    private var waiting: [String] = []                                 // sent with the next step: a program that hangs can't fill the pipe
    private var due = 0.0, last = 0.0, asked = 0.0                     // seconds of the clock that never jumps
    private(set) var busy = false
    /// the lines of one step
    var onStep: ([String]) -> Void = { _ in }, onEnd: () -> Void = {}

    /// most: a longer line is cut there, in bytes
    init(most: Int = .max) { process = Lua(most: most) }
    static var clock: Double { ProcessInfo.processInfo.systemUptime }
    var alive: Bool { process.alive }
    var pid: pid_t { process.pid }
    private static let late = 0.5                                      // seconds without an answer, from the plan of the window
    /// it has owed an answer for so long that it may hang. Then it reads no line either
    var isLate: Bool { busy && Run.clock - asked > Run.late }
    /// The file was saved, or all of it begins anew. The player reads the file when it gets there, so of each one is enough
    static let goOn = "go-on", startOver = "start-over"
    func hand(_ line: String) { if !keeps(line) { send(line) } }
    static let saveWaits = "the program is still busy, and your save waits for it. cmd-R starts over."
    /// is that line still here, because the last step has no answer yet?
    func keeps(_ line: String) -> Bool { waiting.contains(line) }
    /// how many of those two are
    var handed: Int { [Run.goOn, Run.startOver].filter(keeps).count }

    func start(lua: URL, folder: URL, file: URL, app: String, errors: FileHandle = .nullDevice) throws {
        process.onAnswer = { [weak self] in self?.busy = false; self?.onStep($0) }
        process.onEnd = { [weak self] in self?.busy = false; self?.onEnd() }
        try process.start(lua, folder, "player.lua", [file.path, app], errors: errors)
        last = Run.clock
        step(1)
    }
    /// called about 60 times a second
    func tick() {
        let now = Run.clock
        due += (now - last) * 60; last = now
        guard alive, !busy else { return }
        // 4 ticks at most, 15 pictures a second: a slower program runs slower and never catches up. Rounded, so a timer
        // that comes a little early or late still means one tick
        let n = min(4, Int(min(due, 4) + 0.5))
        if n < 1 { return }
        due = min(due - Double(n), 0.5)
        step(n)
    }
    private func step(_ n: Int) {
        let text = (waiting + ["step \(n)\n"]).joined(separator: "\n"); waiting = []
        busy = true; asked = Run.clock
        process.write(text)
    }
    /// an event of the app
    func send(_ line: String) { if alive { waiting.append(line) } }
    /// a text as it stands at the end of a line, and back
    static func written(_ text: String) -> String { text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\n", with: "\\n") }
    static func plain(_ s: Substring) -> String {
        var r = "", backslash = false
        for c in s {
            if backslash { r.append(c == "n" ? "\n" : c == "s" ? " " : c); backslash = false } else if c == "\\" { backslash = true } else { r.append(c) }
        }
        return r
    }
    func kill() { busy = false; process.kill() }
}

/// what comes out of the pipe, as the lines of each answer. Lives on the thread that reads
private final class Reader {
    private let most: Int
    private var left = Data(), lines: [String] = []
    init(most: Int) { self.most = most }

    func read(_ data: Data) -> [[String]] {
        var done: [[String]] = []
        left.append(data)
        var from = left.startIndex
        while let end = left[from...].firstIndex(of: 10) {
            let raw = left[from..<end], line = String(decoding: raw.prefix(most), as: UTF8.self) + (raw.count > most ? "..." : "")
            if line == "end" { done.append(lines); lines = [] } else { lines.append(line) }
            from = end + 1
        }
        left = Data(left[from...])
        return done
    }
}
