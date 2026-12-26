// Where the program is typed: line numbers, moving lines in and out, mistakes and remarks under their own line, and a line under the letters they are about.
import AppKit

/// what is told of a line, in room made for it under that line. It is no part of the text
final class MessageView: Flipped {
    enum Kind { case mistake, problem, remark }                        // problem: the program that runs told it. remark: nothing is wrong, but maybe it wasn't meant so
    let line: Int, text: String, kind: Kind                            // line 0: nobody knows which
    init(line: Int, text: String, kind: Kind) {
        self.line = line; self.text = text; self.kind = kind
        super.init(frame: .zero)
        setAccessibilityElement(true); setAccessibilityRole(.staticText); setAccessibilityLabel(kind == .remark ? "remark: " + text : text)
    }
    required init?(coder: NSCoder) { fatalError() }
    static let inside = NSSize(width: 8, height: 5)
    private var words: NSAttributedString { Style.rich(text, Style.bone, Style.lines(Style.pageLine)) }
    func height(_ width: CGFloat) -> CGFloat {
        ceil(words.boundingRect(with: NSSize(width: width - 2 * Self.inside.width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin]).height) + 2 * Self.inside.height
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        Style.frame(bounds, kind == .remark ? Style.dim : Style.rec)
        words.draw(with: bounds.insetBy(dx: Self.inside.width, dy: Self.inside.height), options: [.usesLineFragmentOrigin])
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .arrow) }
}

final class Editor: NSTextView, NSLayoutManagerDelegate {
    var onEdit: () -> Void = {}, onCaret: () -> Void = {}, onEscape: () -> Void = {}, onWords: () -> Void = {}      // onWords: somebody asks for the list of words
    var suggest: Suggest?                                              // the list of words that fit. Without one all keys do what they do when it is closed
    private(set) var types = false                                     // a letter is just being typed or deleted, so what changes and scrolls now does so because of that
    /// `line` is where it stands now, 0 is under the last line. letters: those it is about, from the beginning of that line
    typealias Message = (line: Int, view: MessageView, letters: NSRange?)
    private var told: [Message] = []
    /// Those one sees: a remark makes room for a mistake or a problem on its line, and is there again when that goes
    var messages: [Message] {
        let taken = Set(told.filter { $0.view.kind != .remark }.map { $0.line })
        return told.filter { $0.view.kind != .remark || !taken.contains($0.line) }
    }
    private var holds = false, wants = false, first: MessageView?      // between `hold` and `letGo`: whether anything has to be arranged, and what is to be seen then
    /// A program as its file had it. lines: where each of them is in the text now. nil: changed since
    private struct Source { var lines: [Int?], bytes = Data() }
    private var ran = Source(lines: []), saved: [Int?] = []            // the one that runs, and what was last saved
    private var coming: [(over: Bool, source: Source)] = []            // on their way to the player, with `start-over` or `go-on`. It says to each, one after the other, whether it was taken
    private var before = ""
    private let steps = UndoManager()
    private static let mark: CGFloat = 2, thin: CGFloat = 1            // the line under wrong letters, and that of a remark, as beside a plugin (UNDER_LETTER and UNDER_REMARK in plugin/window.h)
    private static let top: CGFloat = 8, around: CGFloat = 5           // room above the first line, and over and under a message

    static func make() -> Editor {
        let storage = NSTextStorage(), layout = NSLayoutManager(), box = NSTextContainer(size: NSSize(width: 100, height: CGFloat.greatestFiniteMagnitude))
        storage.addLayoutManager(layout); layout.addTextContainer(box); box.lineFragmentPadding = 0
        let e = Editor(frame: .zero, textContainer: box)
        e.keeper = storage; layout.delegate = e
        e.plain(); e.allowsUndo = true; e.usesFindBar = true
        e.isVerticallyResizable = true; e.autoresizingMask = [.width]; e.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        e.font = Style.codeFont; e.textColor = Style.bone; e.typingAttributes = base
        e.setAccessibilityLabel("your program")
        return e
    }
    var tint: Tint? { didSet { colors() } }
    private var keeper: NSTextStorage?                                 // a text view made by hand doesn't own its storage
    static let base: [NSAttributedString.Key: Any] = [.font: Style.codeFont, .ligature: 0, .foregroundColor: Style.bone, .paragraphStyle: Style.lines(Style.codeLine)]
    // its own steps, so an answer or a name typed elsewhere isn't among them. The window's `undo:` only knows its own
    override var undoManager: UndoManager? { steps }
    @objc func undo(_ sender: Any?) { breakUndoCoalescing(); if steps.canUndo { steps.undo() } }
    @objc func redo(_ sender: Any?) { if steps.canRedo { steps.redo() } }
    override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(undo(_:)): return steps.canUndo
        case #selector(redo(_:)): return steps.canRedo
        case #selector(showWords(_:)): return suggest != nil
        default: return super.validateUserInterfaceItem(item)
        }
    }
    override var textContainerOrigin: NSPoint { NSPoint(x: Style.gutter, y: Self.top) }

    // the text and its lines
    static func split(_ s: String) -> [String] { s.components(separatedBy: "\n") }
    var lineCount: Int { string.utf8.reduce(1) { $0 + ($1 == 10 ? 1 : 0) } }
    private var lineStarts: [Int] {
        var r = [0]; let ns = string as NSString
        var i = 0
        while i < ns.length { let f = ns.range(of: "\n", range: NSRange(location: i, length: ns.length - i)); if f.location == NSNotFound { break }; i = f.location + 1; r.append(i) }
        return r
    }
    func line(at place: Int) -> Int { (string as NSString).substring(to: min(place, (string as NSString).length)).utf8.reduce(1) { $0 + ($1 == 10 ? 1 : 0) } }

    /// keepCaret: another text of the same program. file: what its file holds, if that isn't this text
    func setText(_ s: String, keepCaret: Bool = false, file: String? = nil) {
        let caret = min(selectedRange().location, (s as NSString).length)
        suggest?.close()
        drop { !keepCaret || $0 != .remark }                           // the program that told it runs on, so it stays with its line
        textStorage?.setAttributedString(NSAttributedString(string: s, attributes: Self.base))
        typingAttributes = Self.base; steps.removeAllActions()
        if keepCaret { follow() } else { ran = Source(lines: []); coming = []; before = s }
        saved = Self.moved(file ?? s, s)
        setSelectedRange(NSRange(location: keepCaret ? caret : 0, length: 0))
        colors(); arrange(); if !keepCaret { scrollToBeginningOfDocument(nil) }
    }
    override func didChangeText() {
        super.didChangeText()
        if !types { suggest?.close() }
        follow(); typingAttributes = Self.base; colors(); arrange(); onEdit()
    }
    /// only how it is drawn: the text itself stays as it is, so undo, copying and saving know nothing of it
    private func colors() {
        guard let tint, let layout = layoutManager else { return }
        layout.removeTemporaryAttribute(.foregroundColor, forCharacterRange: NSRange(location: 0, length: (string as NSString).length))
        for p in tint.pieces(string) { layout.addTemporaryAttribute(.foregroundColor, value: Tint.color(p.kind), forCharacterRange: p.range) }
    }
    override func setSelectedRanges(_ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting)
        if !types { suggest?.looked() }
        onCaret()
    }
    /// after an edit: lines above it stay where they are, lines below move, and what was said about the changed ones goes
    private func follow() {
        let to = Self.moved(before, string); before = string
        func now(_ line: Int) -> Int? { line <= to.count ? to[line - 1] : nil }
        ran.lines = ran.lines.map { $0.flatMap(now) }; saved = saved.map { $0.flatMap(now) }
        for i in coming.indices { coming[i].source.lines = coming[i].source.lines.map { $0.flatMap(now) } }
        told = told.compactMap { m in
            if m.line == 0 { return m }
            if let l = now(m.line) { return (l, m.view, m.letters) }
            m.view.removeFromSuperview(); return nil
        }
    }
    /// where each line of one text is in another one. nil: it isn't there, or among what was changed
    private static func moved(_ a: String, _ b: String) -> [Int?] {
        let old = split(a), new = split(b)
        var top = 0; while top < min(old.count, new.count), old[top] == new[top] { top += 1 }
        var end = 0; while end < min(old.count, new.count) - top, old[old.count - 1 - end] == new[new.count - 1 - end] { end += 1 }
        return (1...old.count).map { line in line <= top ? line : line > old.count - end ? line + new.count - old.count : nil }
    }

    // mistakes, problems and remarks
    private func drop(_ which: (MessageView.Kind) -> Bool) { told.filter { which($0.view.kind) }.forEach { $0.view.removeFromSuperview() }; told.removeAll { which($0.view.kind) } }
    private func clear() { drop { _ in true }; arrange() }
    /// a card was changed: what went wrong in the program that runs says nothing any more. A mistake in what was saved last stays, and so do remarks: they are about its lines
    func forgetProblems() { drop { $0 == .problem }; arrange() }
    /// All that one step tells comes and goes at once: what goes and is there again at the same place doesn't move the text
    func hold() { holds = true }
    func letGo() {
        holds = false
        if wants { wants = false; arrange() }
        if let v = first { first = nil; if v.superview != nil { show(v) } }
    }
    /// the text is what the file holds now
    func isSaved() { saved = (1...lineCount).map { $0 } }
    /// the first program of a process, with what its file holds
    func programStarts(_ bytes: Data) { ran = Source(lines: saved, bytes: bytes); coming = []; clear() }
    /// The file was handed to the player: until it answers the old program goes on, and what that one tells has the lines of the old text. Its remarks go when it does
    /// waiting: how many of those that came before it hasn't been given yet. It reads the file when it gets there, so for them it is this one too
    func programComes(_ bytes: Data, over: Bool = false, waiting: Int) {
        let source = Source(lines: saved, bytes: bytes), late = max(0, coming.count - waiting)..<coming.count
        for i in late { coming[i].source = source }
        if !coming[late].contains(where: { $0.over == over }) { coming.append((over, source)) }
        drop { $0 != .remark }; arrange()
    }
    /// the player said `loaded`, or `again` (over). false: a program that began again by itself, and it is the one that ran. It tells its remarks anew, too
    @discardableResult func programTook(over: Bool = false) -> Bool {
        guard let first = coming.first, first.over == over else { drop { $0 == .remark }; arrange(); return false }
        ran = first.source; coming.removeFirst(); clear(); return true
    }
    /// The player said `mistake`: the newest one can't run. false: that line isn't in the text any more
    @discardableResult func tell(mistake s: Slip) -> Bool { tell(s, coming.isEmpty ? ran : coming.removeFirst().source, .mistake) }
    /// The one that runs said it
    func tell(problem s: Slip) { tell(s, ran, .problem) }
    /// That one too, but nothing is wrong: so it scrolls nothing, and nobody loses the keys
    func tell(remark s: Slip) { tell(s, ran, .remark) }
    @discardableResult private func tell(_ slip: Slip, _ source: Source, _ kind: MessageView.Kind) -> Bool {
        var at = 0
        let line = slip.line, text = slip.text
        if line >= 1 && line <= source.lines.count { guard let l = source.lines[line - 1] else { return false }; at = l }      // changed since: it isn't about this line any more
        if let i = told.firstIndex(where: { $0.line == at && ($0.view.kind == .remark) == (kind == .remark) }) {
            if at != 0 || told[i].view.text == text { return true }    // one for each line: the first one. The last one nobody knows the line of counts most
            told[i].view.removeFromSuperview(); told.remove(at: i)
        }
        let view = MessageView(line: line, text: text, kind: kind)
        told.append((at, view, at == 0 ? nil : slip.letters.flatMap { letters($0, of: source, line, at) })); told.sort { ($0.line == 0 ? Int.max : $0.line) < ($1.line == 0 ? Int.max : $1.line) }
        addSubview(view); arrange()
        if kind != .remark && told.filter({ $0.view.kind != .remark }).count == 1 { if holds { first = view } else { show(view) } }
        return true
    }
    /// Which letters of line `at` those bytes are, whole ones as a person sees them. nil: the file has something else in that line than what stands here
    private func letters(_ wrong: ClosedRange<Int>, of source: Source, _ line: Int, _ at: Int) -> NSRange? {
        let rows = source.bytes.split(separator: 10, omittingEmptySubsequences: false)
        guard line <= rows.count else { return nil }
        let start = lineStarts[at - 1], ns = string as NSString, end = ns.range(of: "\n", range: NSRange(location: start, length: ns.length - start)).location
        let here = ns.substring(with: NSRange(location: start, length: (end == NSNotFound ? ns.length : end) - start))
        var row = Data(rows[line - 1]), from = wrong.lowerBound - 1, to = wrong.upperBound      // from 0, and `to` behind the last one
        if row.last == 13 { row.removeLast() }
        if line == 1 && row.starts(with: [0xEF, 0xBB, 0xBF]) { row = Data(row.dropFirst(3)); from -= 3; to -= 3 }      // some editors put it at the beginning. It isn't in the text here
        guard from >= 0, to <= row.count else { return nil }
        if String(data: source.bytes, encoding: .utf8) == nil {        // an old file with one byte for each letter (`read` in Files.swift)
            guard row.count == (here as NSString).length else { return nil }
        } else {
            guard row.elementsEqual(here.utf8) else { return nil }
            func letter(_ byte: Int, _ up: Bool) -> Int {              // the letter that this byte is in, or the next one
                var n = 0, i = 0
                for u in here.unicodeScalars { if i >= byte { return n }; i += u.utf8.count; if i > byte && !up { return n }; n += u.utf16.count }
                return n
            }
            (from, to) = (letter(from, false), letter(to, true))
        }
        return to > from ? (here as NSString).rangeOfComposedCharacterSequences(for: NSRange(location: from, length: to - from)) : nil
    }
    /// the wrong letters, or those that remarks are about, in the text as it is now
    var wrongLetters: [NSRange] { letters(false) }
    var remarkedLetters: [NSRange] { letters(true) }
    private func letters(_ remarks: Bool) -> [NSRange] {
        let starts = lineStarts
        return messages.filter { ($0.view.kind == .remark) == remarks }.compactMap { m in m.letters.map { NSRange(location: starts[m.line - 1] + $0.location, length: $0.length) } }
    }
    /// The lines under them, in each row if theirs is broken into several
    var marks: [NSRect] { under(wrongLetters, Self.mark) }
    var quietMarks: [NSRect] { under(remarkedLetters, Self.thin) }
    private func under(_ letters: [NSRange], _ high: CGFloat) -> [NSRect] {
        guard let layout = layoutManager, let box = textContainer else { return [] }
        var r: [NSRect] = []
        for w in letters {
            let all = layout.glyphRange(forCharacterRange: w, actualCharacterRange: nil)
            layout.enumerateLineFragments(forGlyphRange: all) { row, used, _, glyphs, _ in
                let one = layout.boundingRect(forGlyphRange: NSIntersectionRange(all, glyphs), in: box).intersection(used)      // without the empty rest of a row
                r.append(NSRect(x: self.textContainerOrigin.x + one.minX, y: self.textContainerOrigin.y + row.minY + Style.codeLine - high, width: one.width, height: high))
            }
        }
        return r
    }
    override func draw(_ dirty: NSRect) {                              // over a selection too
        super.draw(dirty)
        Style.dim.setFill(); quietMarks.forEach { $0.fill() }
        Style.rec.setFill(); marks.forEach { $0.fill() }
    }
    private func show(_ v: NSView) { scrollToVisible(v.frame.insetBy(dx: 0, dy: -2 * Style.codeLine)) }

    /// Makes the room under the lines, then puts the messages into it. Room that comes or goes further up moves nothing of what one sees
    private func arrange() {
        if holds { wants = true; return }
        guard let storage = textStorage, let layout = layoutManager, let box = textContainer else { return }
        let typed = types; types = true                                // what scrolls in here does so because of the room: the list of words goes along with its line, and stays open
        let messages = messages, wide = max(100, bounds.width - Style.gutter - Style.pad), top = box.size.width == wide ? topLine() : nil
        for m in told { m.view.isHidden = !messages.contains { $0.view === m.view } }
        if box.size.width != wide { box.size = NSSize(width: wide, height: .greatestFiniteMagnitude) }
        let starts = lineStarts, last = starts.count
        var room: [Int: CGFloat] = [:], heights: [CGFloat] = []
        for m in messages {
            let h = m.view.height(wide); heights.append(h)
            let l = m.line == 0 ? last : m.line
            room[l, default: Self.around] += h + Self.around
        }
        var wanted: [Int: CGFloat] = [:]                               // by where the line starts. Under the last line room comes from the view itself
        for (l, r) in room where l < last { wanted[starts[l - 1]] = r }
        let ns = string as NSString
        storage.beginEditing()
        storage.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            var at = range.location
            while at < NSMaxRange(range) {                             // one paragraph at a time, and only those that change
                let p = ns.paragraphRange(for: NSRange(location: at, length: 0)), r = wanted[p.location] ?? 0
                if (value as? NSParagraphStyle)?.paragraphSpacing != r || (value as? NSParagraphStyle)?.minimumLineHeight != Style.codeLine {
                    storage.addAttribute(.paragraphStyle, value: Style.lines(Style.codeLine, after: r), range: p)
                }
                at = NSMaxRange(p)
            }
        }
        storage.endEditing()
        let below = (Self.top + (room[last] ?? 0) + Style.codeLine) / 2
        if textContainerInset.height != below { textContainerInset = NSSize(width: 0, height: below) }
        layout.ensureLayout(for: box); sizeToFit()
        var y: [Int: CGFloat] = [:]
        for (i, m) in messages.enumerated() {
            let l = m.line == 0 ? last : m.line, top = (y[l] ?? bottom(of: l, starts)) + Self.around
            m.view.frame = NSRect(x: Style.gutter, y: top, width: wide, height: heights[i]); m.view.needsDisplay = true
            y[l] = top + heights[i]
        }
        needsDisplay = true
        if let top, let clip = enclosingScrollView?.contentView, top.start < storage.length {
            let to = max(0, top.seen + topOf(top.start) - top.y)       // from where it was before: the Mac may have moved it by itself meanwhile
            if clip.bounds.minY != to { clip.scroll(to: NSPoint(x: clip.bounds.minX, y: to)); enclosingScrollView?.reflectScrolledClipView(clip) }
        }
        types = typed
        if !types { suggest?.place() }                                 // a message above it moved its line
    }
    /// The first line one sees the text of, how far down it is, and how far the text is scrolled. nil: it isn't
    private func topLine() -> (start: Int, y: CGFloat, seen: CGFloat)? {
        guard let clip = enclosingScrollView?.contentView, clip.bounds.minY > 0, let layout = layoutManager, let box = textContainer, layout.numberOfGlyphs > 0 else { return nil }
        let ns = string as NSString, over = clip.bounds.minY
        let line = ns.lineRange(for: NSRange(location: layout.characterIndexForGlyph(at: layout.glyphIndex(for: NSPoint(x: 0, y: over - textContainerOrigin.y), in: box)), length: 0))
        let next = NSMaxRange(line), end = next == ns.length ? ns.length - 1 : next - 1
        let text = textContainerOrigin.y + layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: end), effectiveRange: nil).minY + Style.codeLine
        let start = text > over || next == ns.length ? line.location : next      // only the room under it is seen: then the next one
        return start < ns.length ? (start, topOf(start), over) : nil
    }
    private func topOf(_ start: Int) -> CGFloat {
        guard let layout = layoutManager else { return 0 }
        return textContainerOrigin.y + layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: start), effectiveRange: nil).minY
    }
    /// where the text of a line ends, without the room under it
    private func bottom(of line: Int, _ starts: [Int]) -> CGFloat {
        guard let layout = layoutManager else { return 0 }
        let length = (string as NSString).length
        if line == starts.count && starts[line - 1] == length {        // an empty last line has no letters
            return textContainerOrigin.y + (length == 0 && layout.extraLineFragmentRect.isEmpty ? 0 : layout.extraLineFragmentRect.minY) + Style.codeLine
        }
        let end = line < starts.count ? starts[line] - 1 : length - 1
        return textContainerOrigin.y + layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: end), effectiveRange: nil).minY + Style.codeLine
    }
    func bottom(of line: Int) -> CGFloat { bottom(of: line, lineStarts) }
    /// for the list of words: the whole line at this place, all its rows if it is broken into several, and how far to the right the place is
    func spot(_ place: Int) -> (line: NSRect, x: CGFloat)? {
        guard let layout = layoutManager, let box = textContainer, let window, place <= (string as NSString).length else { return nil }
        layout.ensureLayout(for: box)
        let starts = lineStarts, line = line(at: place), start = starts[line - 1], end = bottom(of: line, starts)
        let top = start == (string as NSString).length ? end - Style.codeLine : textContainerOrigin.y + layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: start), effectiveRange: nil).minY
        let whole = NSRect(x: 0, y: top, width: bounds.width, height: end - top), ns = string as NSString
        if place < ns.length, ns.character(at: place) != 10 {          // its own letter: a word that begins a new row of a broken line stands there, and not behind the row above
            let glyph = layout.glyphIndexForCharacter(at: place)
            return (whole, textContainerOrigin.x + layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil).minX + layout.location(forGlyphAt: glyph).x)
        }
        let caret = window.convertFromScreen(firstRect(forCharacterRange: NSRange(location: place, length: 0), actualRange: nil))
        return (whole, convert(caret.origin, from: nil).x)
    }
    override func setFrameSize(_ size: NSSize) {
        let other = size.width != frame.width
        super.setFrameSize(NSSize(width: size.width, height: max(size.height, enclosingScrollView?.contentSize.height ?? 0)))
        if other { arrange() }
    }
    func layoutManager(_ m: NSLayoutManager, shouldSetLineFragmentRect r: UnsafeMutablePointer<NSRect>, lineFragmentUsedRect u: UnsafeMutablePointer<NSRect>,
                       baselineOffset b: UnsafeMutablePointer<CGFloat>, in c: NSTextContainer, forGlyphRange g: NSRange) -> Bool {
        b.pointee = Self.baseline; return true
    }
    private static let baseline: CGFloat = {                           // the letters in the middle of the 20: AppKit puts all the spare room above them
        let f = Style.codeFont; return ((Style.codeLine + f.ascender + f.descender) / 2).rounded()
    }()

    // line numbers
    func isRed(_ line: Int) -> Bool { told.contains { $0.line == line && $0.view.kind != .remark } }
    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        guard let layout = layoutManager else { return }
        let starts = lineStarts, length = (string as NSString).length
        for (i, start) in starts.enumerated() {
            let r = start == length ? layout.extraLineFragmentRect : layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: start), effectiveRange: nil)
            let y = r.minY + textContainerOrigin.y
            if y > rect.maxY { break }
            if y + Style.codeLine < rect.minY { continue }
            Style.draw("\(i + 1)", Style.numbers, isRed(i + 1) ? Style.rec : Style.dim, x: Style.gutter - Style.pad, in: NSRect(x: 0, y: y, width: Style.gutter, height: Style.codeLine), right: true)
        }
    }

    // keys
    private static func spaces(_ s: Substring) -> Int { s.prefix { $0 == " " }.count }
    private var beforeCaret: Substring {                               // from the start of the line to the caret
        let ns = string as NSString, at = selectedRange().location, start = ns.lineRange(for: NSRange(location: at, length: 0)).location
        return Substring(ns.substring(with: NSRange(location: start, length: at - start)))
    }
    /// what keys and the Mac's ways to write accents and signs bring. What the editor itself writes, and what is pasted, goes past this
    override func insertText(_ s: Any, replacementRange r: NSRange) {
        let text = (s as? NSAttributedString)?.string ?? s as? String ?? ""
        guard suggest != nil, text.count == 1, text != "\n", !mine else { return super.insertText(s, replacementRange: r) }
        types = true; super.insertText(s, replacementRange: r); types = false
        suggest?.typed()
    }
    private var mine = false
    private func put(_ text: String, _ r: NSRange) { mine = true; insertText(text, replacementRange: r); mine = false }
    override func setMarkedText(_ s: Any, selectedRange: NSRange, replacementRange: NSRange) {      // a letter that is still being composed
        suggest?.close(); super.setMarkedText(s, selectedRange: selectedRange, replacementRange: replacementRange)
    }
    /// a row of the list, in place of what was typed of it. One step for undo
    func take(_ name: String, _ typed: NSRange) { breakUndoCoalescing(); put(name, typed); breakUndoCoalescing() }
    private var isOpen: Bool { suggest?.isOpen ?? false }
    @objc func showWords(_ sender: Any?) {
        onWords()
        types = true; scrollRangeToVisible(selectedRange()); types = false
        suggest?.ask(byKey: true)
    }
    override func moveUp(_ sender: Any?) { if isOpen { suggest?.choose(-1) } else { super.moveUp(sender) } }
    override func moveDown(_ sender: Any?) { if isOpen { suggest?.choose(1) } else { super.moveDown(sender) } }
    override func resignFirstResponder() -> Bool { suggest?.close(); return super.resignFirstResponder() }
    var lineIsEmpty: Bool {                                            // nothing but spaces in the line of the caret
        let ns = string as NSString; return ns.substring(with: ns.lineRange(for: selectedRange())).allSatisfy(\.isWhitespace)
    }
    override func insertNewline(_ sender: Any?) {                      // always a new line, and never a word from the list
        put("\n" + String(repeating: " ", count: Self.spaces(beforeCaret)), selectedRange())
    }
    override func insertTab(_ sender: Any?) { if isOpen { suggest?.take() } else { shift(inward: true) } }
    override func insertBacktab(_ sender: Any?) { shift(inward: false) }
    override func deleteBackward(_ sender: Any?) {
        types = selectedRange().length == 0; deleteOne(sender)
        if types { types = false; suggest?.deleted() }
    }
    private func deleteOne(_ sender: Any?) {
        let front = beforeCaret
        guard selectedRange().length == 0, front.count >= 2, Self.spaces(front) == front.count, front.count % 2 == 0 else { return super.deleteBackward(sender) }
        put("", NSRange(location: selectedRange().location - 2, length: 2))
    }
    private func shift(inward: Bool) {
        let ns = string as NSString, chosen = selectedRange()
        var range = ns.lineRange(for: chosen)
        if range.length > 0 && ns.character(at: NSMaxRange(range) - 1) == 10 { range.length -= 1 }
        let old = Self.split(ns.substring(with: range))
        let new = old.map { l -> String in
            if inward { return l.isEmpty && old.count > 1 ? l : "  " + l }
            return String(l.dropFirst(min(2, Self.spaces(l[...]))))
        }
        if new == old { return }
        let text = new.joined(separator: "\n")
        put(text, range)
        if chosen.length == 0 {                                        // the caret stays at its letter
            let moved = (new[0] as NSString).length - (old[0] as NSString).length
            setSelectedRange(NSRange(location: max(range.location, chosen.location + moved), length: 0))
        } else { setSelectedRange(NSRange(location: range.location, length: (text as NSString).length)) }
    }
    override func paste(_ sender: Any?) {                              // only words, with the line ends and spaces Tell has
        guard let s = NSPasteboard.general.string(forType: .string) else { return }
        put(s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").replacingOccurrences(of: "\t", with: "  "), selectedRange())
    }
    override func complete(_ sender: Any?) { showWords(sender) }       // option-escape. The Mac would offer English words to choose from
    override func cancelOperation(_ sender: Any?) { if isOpen { suggest?.escape() } else { onEscape() } }
    override func pasteAsPlainText(_ sender: Any?) { paste(sender) }
}

extension NSTextView {
    /// The Mac changes nothing in what is typed: a curly quote or a corrected word would be a mistake nobody made
    func plain() {
        isRichText = false; importsGraphics = false; usesFontPanel = false; usesRuler = false
        isAutomaticQuoteSubstitutionEnabled = false; isAutomaticDashSubstitutionEnabled = false; isAutomaticTextReplacementEnabled = false
        isAutomaticSpellingCorrectionEnabled = false; isContinuousSpellCheckingEnabled = false; isGrammarCheckingEnabled = false
        isAutomaticLinkDetectionEnabled = false; isAutomaticDataDetectionEnabled = false; isAutomaticTextCompletionEnabled = false; smartInsertDeleteEnabled = false
        if #available(macOS 14.0, *) { inlinePredictionType = .no }
        if #available(macOS 15.0, *) { writingToolsBehavior = .none }
        drawsBackground = true; backgroundColor = Style.bg; insertionPointColor = Style.product
        selectedTextAttributes = [.backgroundColor: Style.line]
        focusRingType = .none
    }
}
