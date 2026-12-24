// The colors of a program, so its shape shows: Tell's own words, what an app brings, things, texts, numbers, notes and lines that are off.
// It reads a line into pieces as `pieces` in compiler/pieces.lua does, only as far as a color needs it. A mistake is never shown by a color.
import AppKit

struct Tint {
    enum Kind { case word, does, thing, text, number, note }                               // everything else is as it was
    struct Piece: Equatable { let range: NSRange, kind: Kind }
    static func color(_ k: Kind) -> NSColor { 
        switch k { case .word: return Style.product; case .does: return Style.does; case .thing: return Style.thing; case .text: return Style.text; case .number: return Style.number; case .note: return Style.dim }
    }

    /// Tell's own words, and what the library and the window bring: words, and names for values (`print`, `red`), and what every thing has
    /// (`color`). vocabulary.lua writes them all, and build.sh puts them into names.txt, one on each line: `tell when`, `app print`, `value red`, `setting color`
    let words: Set<String>, does: Set<String>, settings: Set<String>
    init(folder: URL) {
        let lines = ((try? String(contentsOf: folder.appendingPathComponent("names.txt"), encoding: .utf8)) ?? "").split(separator: "\n")
        func all(_ whose: String) -> Set<String> { Set(lines.filter { $0.hasPrefix(whose) }.map { String($0.dropFirst(whose.count)) }) }
        words = all("tell "); settings = all("setting "); does = all("app ").union(all("value ")).union(settings)
    }

    func pieces(_ program: String) -> [Piece] {
        let s = Array(program.utf16), mine = own(program)
        var r: [Piece] = [], at = 0, off: Int? = nil                   // off: how far in the line stands that is turned off. What is under it is off too
        while at <= s.count {
            var end = at; while end < s.count && s[end] != 10 { end += 1 }
            var i = at, deep = 0
            while i < end, s[i] == 32 || s[i] == 9 { deep += s[i] == 9 ? 2 : 1; i += 1 }
            if i < end {
                let note = s[i] == 45 && i + 1 < end && s[i + 1] == 45
                if !note, let o = off, deep <= o { off = nil }
                if !note, off == nil, s[i] == 45 { off = deep }
                if note || off != nil { r.append(Piece(range: NSRange(location: i, length: end - i), kind: .note)) } else { line(s, i, end, mine, &r) }
            }
            at = end + 1
        }
        return r
    }

    /// the names this program gives: its things, the words it teaches, and its values, which are no words even if they are called like one
    private struct Own { var things = Set<String>(), does = Set<String>(), values = Set<String>() }
    private func own(_ program: String) -> Own {
        var r = Own(), last: (name: String, deep: Int)? = nil          // a name alone on its line: a thing, if the next line is moved in
        for l in program.components(separatedBy: "\n") {
            let deep = l.prefix { $0 == " " }.count
            var t = l.dropFirst(deep)
            if t.hasPrefix("-") && !t.hasPrefix("--") { t = t.dropFirst().drop { $0 == " " } }
            let note = t.range(of: "--"), said = t[..<(note?.lowerBound ?? t.endIndex)].lowercased().split(separator: " ").map(String.init)
            guard let first = said.first else { continue }
            if let one = last, deep > one.deep { r.things.insert(one.name) }
            last = nil
            if words.contains(first) { if first == "teach", said.count > 1 { r.does.insert(said[1]) } }
            else if said.count == 1, first.utf16.allSatisfy({ letter($0) || digit($0) }) { last = (first, deep) }
            else if said.count > 2, said[1] == "=", !settings.contains(first) { r.values.insert(first) }      // `size = 10` gives no new name
        }
        return r
    }
    private func letter(_ c: UInt16) -> Bool { c >= 65 && c <= 90 || c >= 97 && c <= 122 || c == 95 || c >= 128 }
    private func digit(_ c: UInt16) -> Bool { c >= 48 && c <= 57 }
    private func line(_ s: [UInt16], _ from: Int, _ to: Int, _ mine: Own, _ r: inout [Piece]) {
        var i = from
        func add(_ a: Int, _ b: Int, _ k: Kind) { if b > a { r.append(Piece(range: NSRange(location: a, length: b - a), kind: k)) } }
        while i < to {
            let c = s[i], a = i
            if c == 45 && i + 1 < to && s[i + 1] == 45 { add(i, to, .note); return }
            if c == 34 {                                               // a text. What stands between { and } in it is program again
                i += 1; var part = a
                while i < to && s[i] != 34 {
                    if s[i] == 123, let close = brace(s, i, to) {
                        add(part, i + 1, .text); line(s, i + 1, close, mine, &r); part = close; i = close
                    }
                    i += 1
                }
                i = min(i + 1, to); add(part, i, .text)
            } else if digit(c) {                                       // with its unit: 2s, 50%
                while i < to, digit(s[i]) || s[i] == 46 && i + 1 < to && digit(s[i + 1]) { i += 1 }
                while i < to, letter(s[i]) || s[i] == 37 { i += 1 }
                add(a, i, .number)
            } else if letter(c) {
                while i < to, letter(s[i]) || digit(s[i]) { i += 1 }
                let name = String(decoding: s[a..<i], as: UTF16.self).lowercased()
                if a > from && s[a - 1] == 46 { continue }             // `box.each` is a value of the box
                if words.contains(name) { add(a, i, .word) } else if mine.things.contains(name) { add(a, i, .thing) }
                else if mine.does.contains(name) || does.contains(name) && !mine.values.contains(name) { add(a, i, .does) }
            } else { i += 1 }
        }
    }
    /// where the } of this { is, or nil if it isn't one with a value in it: `"body { color: "`. A quote may stand in it where a value is wanted
    private func brace(_ s: [UInt16], _ open: Int, _ to: Int) -> Int? {
        var k = open + 1, quoted = false
        while k < to {
            if s[k] == 34 {
                if !quoted {
                    let first = s[open + 1], last = s[k - 1]
                    let starts = letter(first) || digit(first) || first == 40 || first == 45
                    if k == open + 1 || !starts || !(last == 32 || last == 46 || last == 40 || last == 44) { return nil }
                    if s[(open + 1)..<k].contains(where: { $0 == 58 || $0 == 59 || $0 == 35 || $0 == 123 || $0 == 39 }) { return nil }
                }
                quoted.toggle()
            } else if s[k] == 125 && !quoted { return k }
            k += 1
        }
        return nil
    }
}
