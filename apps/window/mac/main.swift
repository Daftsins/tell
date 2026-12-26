// The app: how it starts, the Mac's own menu, and how it ends. The window is in Window.swift.
//   --home FOLDER    programs and everything else go there instead of ~/Tell
//   --check FOLDER   tries itself (Check.swift). --again: the second start of that
//   --icon FOLDER    draws the icon and ends (Start.swift)
import AppKit

final class App: NSObject, NSApplicationDelegate {
    var window: Window!, check: Check?
    private var wanted: URL?

    func applicationDidFinishLaunching(_ n: Notification) {
        window = Window(home: Start.option("--home"), resources: Bundle.main.resourceURL!)
        NSApp.mainMenu = menu()
        if let u = wanted { window.open(window.files.known(u)) }
        if let folder = Start.option("--check") {
            window.window.orderFrontRegardless()
            check = Check(window, URL(fileURLWithPath: folder)); check?.start(again: CommandLine.arguments.contains("--again"))
        } else { window.window.makeKeyAndOrderFront(nil) }
    }
    func application(_ a: NSApplication, open urls: [URL]) {
        guard let u = urls.last else { return }
        if window == nil { wanted = u } else { window.open(window.files.known(u)) }
    }
    func applicationDidBecomeActive(_ n: Notification) { window?.look() }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { window?.window.makeKeyAndOrderFront(nil); return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { true }
    func applicationShouldTerminate(_ a: NSApplication) -> NSApplication.TerminateReply { window == nil || window.mayQuit() ? .terminateNow : .terminateCancel }
    func applicationWillTerminate(_ n: Notification) { window?.quit() }
    func applicationSupportsSecureRestorableState(_ a: NSApplication) -> Bool { true }

    private func menu() -> NSMenu {
        func mine(_ title: String, _ key: String, _ what: Selector) -> NSMenuItem { Start.item(title, key, what, target: self) }
        return Start.menu("Tell", file: [mine("New", "n", #selector(new)), mine("Save and Run", "s", #selector(save)), mine("Start Over", "r", #selector(startOver)), mine("Stop", ".", #selector(stop)),
                                         .separator(), mine("Rename", "", #selector(rename)), mine("Show in Finder", "", #selector(finder))],
                          help: [mine("First 10 Minutes", "", #selector(first)), mine("Card", "", #selector(card)), mine("Rules", "", #selector(rules)), mine("Words", "", #selector(words)), mine("Library", "", #selector(library))])
    }
    @objc func new() { window.new() }
    @objc func save() { window.save() }
    @objc func startOver() { window.startOver() }
    @objc func stop() { window.stop() }
    @objc func rename() { window.rename() }
    @objc func finder() { window.showInFinder() }
    @objc func first() { window.showPage("first") }
    @objc func card() { window.showPage("card") }
    @objc func rules() { window.showPage("rules") }
    @objc func words() { window.showPage("words") }
    @objc func library() { window.showPage("library") }
}

let delegate = App()
Start.run(delegate)
