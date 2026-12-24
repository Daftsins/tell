// Where the program is typed: line numbers, moving lines in and out, and mistakes under their own line.
import AppKit

/// a mistake, in room made for it under its line. It is no part of the text
final class MessageView: Flipped {
    let line: Int, text: String                                        // line 0: nobody knows which
    init(line: Int, text: String) {
        self.line = line; self.text = text
        super.init(frame: .zero)
        setAccessibilityElement(true); setAccessibilityRole(.staticText); setAccessibilityLabel(text)
    }
    required init?(coder: NSCoder) { fatalError() }
    static let inside = NSSize(width: 8, height: 5)
    private var words: NSAttributedString { Style.rich(text, Style.bone, Style.lines(Style.pageLine)) }
    func height(_ width: CGFloat) -> CGFloat {
        ceil(words.boundingRect(with: NSSize(width: width - 2 * Self.inside.width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin]).height) + 2 * Self.inside.height
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        Style.frame(bounds, Style.rec)
        words.draw(with: bounds.insetBy(dx: Self.inside.width, dy: Self.inside.height), options: [.usesLineFragmentOrigin])
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .arrow) }
}

final class Editor: NSTextView, NSLayoutManagerDelegate {
    var onEdit: () -> Void = {}, onCaret: () -> Void = {}, onEscape: () -> Void = {}
    private(set) var messages: [(line: Int, view: MessageView)] = []   // `line` is where it stands now, 0 is under the last line
    private var ran: [Int?] = []                                       // where the lines of the running program are now. nil: changed since
    private var before = ""
    private let steps = UndoManager()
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

    func setText(_ s: String, keepCaret: Bool = false) {
        let caret = min(selectedRange().location, (s as NSString).length)
        messages.forEach { $0.view.removeFromSuperview() }; messages = []; ran = []
        textStorage?.setAttributedString(NSAttributedString(string: s, attributes: Self.base))
        typingAttributes = Self.base; steps.removeAllActions(); before = s
        setSelectedRange(NSRange(location: keepCaret ? caret : 0, length: 0))
        colors(); arrange(); if !keepCaret { scrollToBeginningOfDocument(nil) }
    }
    override func didChangeText() {
        super.didChangeText()
        follow(); typingAttributes = Self.base; colors(); arrange(); onEdit()
    }
    /// only how it is drawn: the text itself stays as it is, so undo, copying and saving know nothing of it
    private func colors() {
        guard let tint, let layout = layoutManager else { return }
        layout.removeTemporaryAttribute(.foregroundColor, forCharacterRange: NSRange(location: 0, length: (string as NSString).length))
        for p in tint.pieces(string) { layout.addTemporaryAttribute(.foregroundColor, value: Tint.color(p.kind), forCharacterRange: p.range) }
    }
    override func setSelectedRanges(_ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting); onCaret()
    }
    /// after an edit: lines above it stay where they are, lines below move, and what was said about the changed ones goes
    private func follow() {
        let old = Self.split(before), new = Self.split(string); before = string
        guard !messages.isEmpty || !ran.isEmpty else { return }
        var top = 0; while top < min(old.count, new.count), old[top] == new[top] { top += 1 }
        var end = 0; while end < min(old.count, new.count) - top, old[old.count - 1 - end] == new[new.count - 1 - end] { end += 1 }
        func now(_ line: Int) -> Int? { line <= top ? line : line > old.count - end ? line + new.count - old.count : nil }
        ran = ran.map { $0.flatMap(now) }
        messages = messages.compactMap { m in
            if m.line == 0 { return m }
            if let l = now(m.line) { return (l, m.view) }
            m.view.removeFromSuperview(); return nil
        }
    }

    // mistakes
    func programStarts() { ran = (1...lineCount).map { $0 }; messages.forEach { $0.view.removeFromSuperview() }; messages = []; arrange() }
    /// `line` as the program had it when it was started
    func tell(_ line: Int, _ text: String) {
        var at = 0
        if line >= 1 && line <= ran.count { guard let l = ran[line - 1] else { return }; at = l }      // changed since: it isn't about this line any more
        if let i = messages.firstIndex(where: { $0.line == at }) {
            if at != 0 || messages[i].view.text == text { return }     // one for each line: the first one. The last one nobody knows the line of counts most
            messages[i].view.removeFromSuperview(); messages.remove(at: i)
        }
        let view = MessageView(line: line, text: text)
        messages.append((at, view)); messages.sort { ($0.line == 0 ? Int.max : $0.line) < ($1.line == 0 ? Int.max : $1.line) }
        addSubview(view); arrange()
        if messages.count == 1 { show(view) }
    }
    private func show(_ v: NSView) { scrollToVisible(v.frame.insetBy(dx: 0, dy: -2 * Style.codeLine)) }

    /// makes the room under the lines, then puts the messages into it
    private func arrange() {
        guard let storage = textStorage, let layout = layoutManager, let box = textContainer else { return }
        let wide = max(100, bounds.width - Style.gutter - Style.pad)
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
    func isRed(_ line: Int) -> Bool { messages.contains { $0.line == line } }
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
    override func insertNewline(_ sender: Any?) {
        insertText("\n" + String(repeating: " ", count: Self.spaces(beforeCaret)), replacementRange: selectedRange())
    }
    override func insertTab(_ sender: Any?) { shift(inward: true) }
    override func insertBacktab(_ sender: Any?) { shift(inward: false) }
    override func deleteBackward(_ sender: Any?) {
        let front = beforeCaret
        guard selectedRange().length == 0, front.count >= 2, Self.spaces(front) == front.count, front.count % 2 == 0 else { return super.deleteBackward(sender) }
        insertText("", replacementRange: NSRange(location: selectedRange().location - 2, length: 2))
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
        insertText(text, replacementRange: range)
        if chosen.length == 0 {                                        // the caret stays at its letter
            let moved = (new[0] as NSString).length - (old[0] as NSString).length
            setSelectedRange(NSRange(location: max(range.location, chosen.location + moved), length: 0))
        } else { setSelectedRange(NSRange(location: range.location, length: (text as NSString).length)) }
    }
    override func paste(_ sender: Any?) {                              // only words, with the line ends and spaces Tell has
        guard let s = NSPasteboard.general.string(forType: .string) else { return }
        insertText(s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").replacingOccurrences(of: "\t", with: "  "), replacementRange: selectedRange())
    }
    override func complete(_ sender: Any?) { onEscape() }              // escape would offer English words to choose from
    override func cancelOperation(_ sender: Any?) { onEscape() }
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
