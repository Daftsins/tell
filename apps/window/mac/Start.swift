// How an app with a window starts, its menu on top of the screen, and how it ends. For Tell's own window and for shell/.
import AppKit

enum Start {
    static func option(_ name: String) -> String? {
        let a = CommandLine.arguments
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    private static var signals: [DispatchSourceSignal] = []

    /// doesn't come back. With `--icon FOLDER` it only draws the icon
    static func run(_ delegate: NSApplicationDelegate) {
        if let folder = option("--icon") { exit(Style.icon(into: folder) ? 0 : 1) }
        signal(SIGPIPE, SIG_IGN)
        for s in [SIGTERM, SIGINT, SIGHUP] {                           // quits like cmd-Q, so the text is kept
            signal(s, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: s, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }; source.resume(); signals.append(source)
        }
        // the Mac's own corrections, off for this app only: two spaces would become a period, and lines begin with two spaces
        var arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        for name in ["NSAutomaticPeriodSubstitutionEnabled", "NSAutomaticCapitalizationEnabled", "NSAutomaticQuoteSubstitutionEnabled", "NSAutomaticDashSubstitutionEnabled",
                     "NSAutomaticTextReplacementEnabled", "NSAutomaticSpellingCorrectionEnabled"] { arguments[name] = false }
        UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.appearance = NSAppearance(named: .darkAqua)
        app.delegate = delegate
        app.run()
    }

    static func item(_ title: String, _ key: String, _ what: Selector?, _ flags: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: what, keyEquivalent: key); i.keyEquivalentModifierMask = flags; i.target = target; return i
    }
    private static func find(_ title: String, _ key: String, _ tag: NSTextFinder.Action, _ flags: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let i = item(title, key, #selector(NSTextView.performFindPanelAction(_:)), flags); i.tag = tag.rawValue; return i
    }
    /// Without it there would be no copy, undo or quit
    static func menu(_ name: String, file: [NSMenuItem], help: [NSMenuItem] = []) -> NSMenu {
        let all = NSMenu()
        func add(_ title: String, _ items: [NSMenuItem]) {
            let m = NSMenu(title: title), holder = NSMenuItem(); items.forEach(m.addItem); holder.submenu = m; all.addItem(holder)
        }
        add(name, [item("About \(name)", "", #selector(NSApplication.orderFrontStandardAboutPanel(_:))), .separator(),
                   item("Hide \(name)", "h", #selector(NSApplication.hide(_:))), item("Hide Others", "h", #selector(NSApplication.hideOtherApplications(_:)), [.command, .option]),
                   .separator(), item("Quit \(name)", "q", #selector(NSApplication.terminate(_:)))])
        add("File", file + [.separator(), item("Close", "w", #selector(NSWindow.performClose(_:)))])
        add("Edit", [item("Undo", "z", #selector(Editor.undo(_:))), item("Redo", "z", #selector(Editor.redo(_:)), [.command, .shift]), .separator(),
                     item("Cut", "x", #selector(NSText.cut(_:))), item("Copy", "c", #selector(NSText.copy(_:))), item("Paste", "v", #selector(NSText.paste(_:))),
                     item("Select All", "a", #selector(NSText.selectAll(_:))), .separator(),
                     find("Find", "f", .showFindInterface), find("Find Next", "g", .nextMatch), find("Find Previous", "g", .previousMatch, [.command, .shift]), .separator(),
                     item("Show Words", " ", #selector(Editor.showWords(_:)), .control)])
        if !help.isEmpty { add("Help", help) }
        return all
    }
}
