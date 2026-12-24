// The pages: the first 10 minutes, the card, the rules, the words and the library. It draws what they use and nothing else:
// `# `, `## `, paragraphs, `- ` rows, code moved in by 4 spaces, and `code`.
import AppKit

enum Block { case title(String), section(String), text(String), row(String), code([String]) }

struct Pages {
    let tint: Tint
    let card: [Block], rules: [Block], words: [Block], library: [Block], intro: [Block], steps: [[Block]]
    init(folder: URL) {
        tint = Tint(folder: folder)
        func read(_ name: String) -> [Block] { Pages.parse((try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)) ?? "") }
        card = read("CARD.md"); rules = read("RULES.md"); words = read("apps/window/WORDS.md"); library = read("apps/library/WORDS.md") + read("apps/library/EXAMPLES.md")
        var parts: [[Block]] = [[]]
        for b in read("apps/window/FIRST.md") { if case .section = b { parts.append([b]) } else { parts[parts.count - 1].append(b) } }
        intro = parts[0]; steps = Array(parts.dropFirst())
    }
    static func parse(_ s: String) -> [Block] {
        var r: [Block] = [], code: [String] = []
        func end() { if !code.isEmpty { r.append(.code(code)); code = [] } }
        for l in s.components(separatedBy: "\n") {
            if l.hasPrefix("    ") { code.append(String(l.dropFirst(4))); continue }
            end()
            if l.hasPrefix("## ") { r.append(.section(String(l.dropFirst(3)))) }
            else if l.hasPrefix("# ") { r.append(.title(String(l.dropFirst(2)))) }
            else if l.hasPrefix("- ") { r.append(.row(String(l.dropFirst(2)))) }
            else if !l.isEmpty { r.append(.text(l)) }
        }
        end(); return r
    }
    static func code(_ blocks: [Block]) -> [String] { blocks.flatMap { b -> [String] in if case .code(let c) = b { return c }; return [] } }
}

final class PageView: ReadingView {
    var tint: Tint?
    static let bullet = NSAttributedString.Key("tell.bullet"), rule = NSAttributedString.Key("tell.rule"), code = NSAttributedString.Key("tell.code")
    private static let side: CGFloat = 14                              // left of the text: a square for a new line or a row
    override var textContainerOrigin: NSPoint { NSPoint(x: Self.side, y: 10) }

    /// `old`: the code of the step before. Lines that weren't in it are light with a square, the others dim
    func show(_ blocks: [Block], old: [String]? = nil) {
        let all = NSMutableAttributedString()
        func add(_ a: NSMutableAttributedString, _ extra: [NSAttributedString.Key: Any] = [:]) {
            a.append(NSAttributedString(string: "\n", attributes: a.length > 0 ? a.attributes(at: a.length - 1, effectiveRange: nil) : [:]))
            a.addAttributes(extra, range: NSRange(location: 0, length: a.length)); all.append(a)
        }
        var prints = false                                             // what comes now is what a program prints, not a program
        for b in blocks {
            defer { if case .text(let t) = b { prints = t == "It prints:" } else { prints = false } }
            switch b {
            case .title(let t): add(NSMutableAttributedString(string: t.lowercased(), attributes: [.font: Style.brand, .foregroundColor: Style.bone, .paragraphStyle: Style.lines(Style.pageLine, after: 6)]))
            case .section(let t): add(NSMutableAttributedString(string: t.lowercased(), attributes: [.font: Style.name, .foregroundColor: Style.bone, .paragraphStyle: Style.lines(Style.pageLine, after: 5, before: all.length == 0 ? 0 : 8)]), [Self.rule: true])
            case .text(let t): add(Style.rich(t, Style.bone, Style.lines(Style.pageLine, after: 8)))
            case .row(let t): add(Style.rich(t, Style.bone, Style.lines(Style.pageLine, after: 5)), [Self.bullet: Style.dim])
            case .code(let lines):
                var new = Set<Int>()
                if let old { for c in lines.difference(from: old) { if case .insert(let i, _, _) = c { new.insert(i) } } }
                let colors = prints ? [] : tint?.pieces(lines.joined(separator: "\n")) ?? []
                var from = 0
                for (i, l) in lines.enumerated() {
                    let long = (l as NSString).length; defer { from += long + 1 }
                    let light = old == nil || new.contains(i)
                    let p = Style.lines(Style.pageLine, after: i == lines.count - 1 ? 10 : 0)
                    let text = NSMutableAttributedString(string: l, attributes: [.font: Style.mono(Style.pageCode), .ligature: 0, .foregroundColor: light ? Style.bone : Style.dim, .paragraphStyle: p])
                    if light { for c in colors where c.range.location >= from && NSMaxRange(c.range) <= from + long { text.addAttribute(.foregroundColor, value: Tint.color(c.kind), range: NSRange(location: c.range.location - from, length: c.range.length)) } }
                    add(text,
                        old != nil && light && !l.isEmpty ? [Self.bullet: Style.bone, Self.code: true] : [Self.code: true])
                }
            }
        }
        textStorage?.setAttributedString(all)
        if let l = layoutManager, let c = textContainer { l.ensureLayout(for: c) }
        sizeToFit(); scrollToBeginningOfDocument(nil); needsDisplay = true
        enclosingScrollView?.flashScrollers()                          // so it can be seen that there is more below
    }
    override func setFrameSize(_ s: NSSize) {                          // the inset is the same left and right, and here the left one is for the squares
        super.setFrameSize(s)
        textContainer?.widthTracksTextView = false
        textContainer?.size = NSSize(width: max(50, s.width - Self.side - 10), height: .greatestFiniteMagnitude)
    }
    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        guard let storage = textStorage, let layout = layoutManager else { return }
        let ns = storage.string as NSString
        var at = 0
        while at < ns.length {
            let p = ns.paragraphRange(for: NSRange(location: at, length: 0)); at = NSMaxRange(p)
            let marks = storage.attributes(at: p.location, effectiveRange: nil)
            let first = layout.lineFragmentUsedRect(forGlyphAt: layout.glyphIndexForCharacter(at: p.location), effectiveRange: nil)
            let y = textContainerOrigin.y + first.maxY - Style.pageLine / 2
            if let c = marks[Self.bullet] as? NSColor { c.setFill(); NSRect(x: 4, y: (y - 2).rounded(), width: 5, height: 5).fill() }
            if marks[Self.rule] != nil { Style.line.setFill(); NSRect(x: Self.side + first.maxX + 8, y: y.rounded(), width: max(0, bounds.width - Self.side - first.maxX - 8 - 10), height: 1).fill() }
        }
    }
}

/// The pane at the left. `first` has its steps, the others are one long page
final class PagePane: Flipped {
    let strip = Strip(""), view = PageView.make(PageView.self), scroll: NSScrollView
    let back = Control(.box, "back", hint: "goes to the step before. your program stays as it is.")
    let next = Control(.box, "next", hint: "goes to the next step. your program stays as it is.")
    private let pages: Pages
    private(set) var page = "", step = 0
    var onStep: (Int) -> Void = { _ in }
    var stepCount: Int { pages.steps.count }

    init(_ pages: Pages) {
        self.pages = pages; scroll = scroller(view)
        super.init(frame: .zero)
        view.tint = pages.tint
        [strip, scroll, back, next].forEach(addSubview)
        back.action = { [weak self] in self?.go(-1) }; next.action = { [weak self] in self?.go(1) }
    }
    required init?(coder: NSCoder) { fatalError() }
    private func go(_ n: Int) { show("first", step: step + n); onStep(step) }
    func code(step: Int) -> [String] { Pages.code(pages.steps[step]) }

    func show(_ page: String, step wanted: Int) {
        self.page = page; step = max(0, min(stepCount - 1, wanted))
        let first = page == "first"
        [back, next].forEach { $0.isHidden = !first }; needsLayout = true; layoutSubtreeIfNeeded()
        switch page {
        case "card": strip.title = "card"; strip.status = ""; view.show(pages.card)
        case "rules": strip.title = "rules"; strip.status = ""; view.show(pages.rules)
        case "words": strip.title = "words"; strip.status = ""; view.show(pages.words)
        case "library": strip.title = "library"; strip.status = ""; view.show(pages.library)
        default:
            guard stepCount > 0 else { return }
            strip.title = "first 10 minutes"; strip.status = "step \(step + 1) of \(stepCount)"
            back.enabled = step > 0; next.enabled = step < stepCount - 1
            view.show((step == 0 ? pages.intro : []) + pages.steps[step], old: step == 0 ? [] : code(step: step - 1))
        }
    }
    override func layout() {
        super.layout()
        let foot = page == "first" ? Style.row + 2 * Style.gap : 0
        strip.frame = NSRect(x: 0, y: 0, width: bounds.width, height: Style.strip)
        scroll.frame = NSRect(x: 0, y: Style.strip, width: bounds.width, height: max(0, bounds.height - Style.strip - foot))
        let wide = (bounds.width - 2 * Style.pad - Style.gap) / 2, y = bounds.height - foot + Style.gap + 1
        back.frame = NSRect(x: Style.pad, y: y, width: wide, height: Style.control); next.frame = NSRect(x: Style.pad + wide + Style.gap, y: y, width: wide, height: Style.control)
    }
    override func draw(_ dirty: NSRect) {
        Style.bg.setFill(); bounds.fill()
        if page == "first" { Style.bone.setFill(); NSRect(x: 0, y: bounds.height - Style.row - 2 * Style.gap, width: bounds.width, height: 1).fill() }
    }
}
