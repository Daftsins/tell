// What the window's words say in one step: its lines (on top of player.lua and ../words.lua) as events and a picture.
import Foundation

struct Thing { var shape: String, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, color: [Double], text: String }
struct Said { let at: CGPoint?, text: String }                         // no place: the program itself says it
enum Event {
    case print(String), lost(Int), ask(String), answered, again, usesKeys, usesMouse
    case mistake(Int, String), problem(Int, String)

    init?(_ line: String) {
        let (word, rest) = split(line)
        func numbered() -> (Int, String) { let p = parts(rest, 1); return (p.first.flatMap { Int($0) } ?? 0, p.count > 1 ? Run.plain(p[1]) : "") }
        switch word {
        case "print": self = .print(Run.plain(rest))
        case "lost": self = .lost(Int(rest) ?? 0)
        case "ask": self = .ask(Run.plain(rest))
        case "answered": self = .answered
        case "again": self = .again
        case "uses": self = rest == "keys" ? .usesKeys : .usesMouse
        case "mistake": let (l, t) = numbered(); self = .mistake(l, t)
        case "problem": let (l, t) = numbered(); self = .problem(l, t)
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
