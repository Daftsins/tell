// What the window's words say in one step: its lines (on top of player.lua and ../words.lua) as events and a picture.
import Foundation

struct Thing { var shape: String, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, color: [Double], text: String }
struct Said { let at: CGPoint?, text: String }                         // no place: the program itself says it
/// A mistake, a problem or a remark. line: 0 if nobody knows it. letters: the first and the last one it is about, as bytes from 1 in that line as the file has it
struct Slip { let line: Int, text: String; var letters: ClosedRange<Int>? }
enum Event {
    case print(String), lost(Int), ask(String), answered, again, loaded, changed, usesKeys, usesMouse
    case mistake(Slip), problem(Slip), remark(Slip)

    /// what one step says. `marks` belongs to the one before it
    static func all(_ lines: [String]) -> [Event] {
        var r: [Event] = []
        for l in lines {
            if l.hasPrefix("marks ") {
                let p = l.split(separator: " ").compactMap { Int($0) }
                guard p.count == 2, p[0] >= 1, p[1] >= p[0], let last = r.popLast() else { continue }
                switch last {
                case .mistake(var s): s.letters = p[0]...p[1]; r.append(.mistake(s))
                case .problem(var s): s.letters = p[0]...p[1]; r.append(.problem(s))
                case .remark(var s): s.letters = p[0]...p[1]; r.append(.remark(s))
                default: r.append(last)
                }
            } else if let e = Event(l) { r.append(e) }
        }
        return r
    }
    private init?(_ line: String) {
        let (word, rest) = split(line)
        func slip() -> Slip { let p = parts(rest, 1); return Slip(line: p.first.flatMap { Int($0) } ?? 0, text: p.count > 1 ? Run.plain(p[1]) : "") }
        switch word {
        case "print": self = .print(Run.plain(rest))
        case "lost": self = .lost(Int(rest) ?? 0)
        case "ask": self = .ask(Run.plain(rest))
        case "answered": self = .answered
        case "again": self = .again
        case "loaded": self = .loaded
        case "changed": self = .changed
        case "uses": self = rest == "keys" ? .usesKeys : .usesMouse
        case "mistake": self = .mistake(slip())
        case "problem": self = .problem(slip())
        case "remark": self = .remark(slip())
        default: return nil
        }
    }
}
struct Picture {
    static let most = 2000                                             // bytes shown of one text: some 40 rows of the widest pane, more than fits
    var back = [0.0, 0.0, 0.0], things: [Thing] = [], shows: [String] = [], says: [Said] = []

    init() {}
    init(_ lines: [String]) { lines.forEach { add($0) } }
    private mutating func add(_ line: String) {
        let (word, rest) = split(line)
        switch word {
        case "back": if let c = color(parts(rest, 3)[...]) { back = c }
        case "thing":
            let p = parts(rest, 8)
            if p.count == 9, let x = number(p[1]), let y = number(p[2]), let w = number(p[3]), let h = number(p[4]), let c = color(p[5...7]) {
                things.append(Thing(shape: String(p[0]), x: x, y: y, width: w, height: h, color: c, text: Run.plain(p[8])))
            }
        case "show": shows.append(Run.plain(rest))
        case "say":
            let p = parts(rest, 2)
            if p.count == 3 { says.append(Said(at: number(p[0]).flatMap { x in number(p[1]).map { CGPoint(x: x, y: $0) } }, text: Run.plain(p[2]))) }
        default: break
        }
    }
}
private func split(_ line: String) -> (word: Substring, rest: Substring) { let word = line.prefix { $0 != " " }; return (word, line.dropFirst(word.count + 1)) }
private func parts(_ rest: Substring, _ n: Int) -> [Substring] { rest.split(separator: " ", maxSplits: n, omittingEmptySubsequences: false) }
private func number(_ s: Substring) -> CGFloat? {                      // what is a million steps away can't be seen, and Quartz draws nonsense far outside
    guard let d = Double(s), d.isFinite else { return nil }
    return CGFloat(max(-1e6, min(1e6, d)))
}
private func color(_ s: ArraySlice<Substring>) -> [Double]? {
    let c = s.compactMap { Double($0) }.map { max(0, min(1, $0)) }
    return c.count == 3 ? c : nil
}
