// The programs in ~/Tell, what isn't saved yet, and where the window was. Nothing here shows anything.
import AppKit
import CryptoKit

struct Told: Error { let text: String }                                // what went wrong, in words for the hint line

final class Files {
    struct State: Codable { var last: String?, frame: [Double]?, page: String?, step = 0 }
    let programs: URL
    private let support: URL, unsaved: URL, disk = FileManager.default
    var state: State
    let isFirstStart: Bool

    /// name: the folder of the programs, and the one for the rest. own: several apps keep their programs there, and each has the rest for itself.
    /// home: all goes there, instead of where a person has it
    init(home: String?, name: String = "Tell", own: String = "") {
        let user = disk.homeDirectoryForCurrentUser
        programs = (home.map { URL(fileURLWithPath: $0) } ?? user).appendingPathComponent(name)
        support = home.map { URL(fileURLWithPath: $0).appendingPathComponent("support") } ?? user.appendingPathComponent("Library/Application Support/" + name).appendingPathComponent(own)
        unsaved = support.appendingPathComponent("unsaved")
        let known = try? JSONDecoder().decode(State.self, from: Data(contentsOf: support.appendingPathComponent("state.json")))
        state = known ?? State(); isFirstStart = known == nil
        try? disk.createDirectory(at: programs, withIntermediateDirectories: true)
        try? disk.createDirectory(at: unsaved.appendingPathComponent("elsewhere"), withIntermediateDirectories: true)
    }
    func keepState() { if let d = try? JSONEncoder().encode(state) { try? d.write(to: support.appendingPathComponent("state.json"), options: .atomic) } }

    static func name(_ url: URL) -> String { url.deletingPathExtension().lastPathComponent }
    private func program(_ name: String) -> URL { programs.appendingPathComponent(name + ".tell") }
    private func isHere(_ url: URL) -> Bool { url.deletingLastPathComponent().resolvingSymlinksInPath().path == programs.resolvingSymlinksInPath().path }
    /// a file from the Finder: the same address as in the list if it lies in ~/Tell
    func known(_ url: URL) -> URL { isHere(url) ? programs.appendingPathComponent(url.lastPathComponent) : url }
    func exists(_ url: URL) -> Bool { disk.fileExists(atPath: url.path) }

    /// all programs, the one changed last first. One whose file is gone is still here if something of it isn't saved
    func list() -> [URL] {
        func tells(_ folder: URL) -> [URL] {
            ((try? disk.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []).filter { $0.pathExtension.lowercased() == "tell" && !$0.lastPathComponent.hasPrefix(".") }
        }
        func changed(_ u: URL) -> Date { (try? u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
        var when: [String: Date] = [:]
        for u in tells(programs) + tells(unsaved) { when[u.lastPathComponent] = max(changed(u), when[u.lastPathComponent] ?? .distantPast) }
        return when.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.map { programs.appendingPathComponent($0.key) }
    }
    func new() throws -> URL {
        for n in 1... {
            let url = program("program \(n)")
            if exists(url) || exists(kept(url)) { continue }
            let f = open(url.path, O_WRONLY | O_CREAT | O_EXCL, 0o644)  // never over a file that came in between
            if f >= 0 { close(f); return url }
            if errno != EEXIST { break }
        }
        throw Told(text: "a new program can't be made in \(programs.path).")
    }
    /// as they lie on the disk, for what counts in bytes
    func bytes(_ url: URL) -> Data { (try? Data(contentsOf: url)) ?? Data() }
    /// nil: there is no such file
    func read(_ url: URL) throws -> String? {
        guard exists(url) else { return nil }
        guard let data = try? Data(contentsOf: url) else { throw Told(text: "`\(Files.name(url))` can't be opened.") }
        let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .windowsCP1250) ?? String(data: data, encoding: .isoLatin1) ?? ""
        return text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
    }
    /// in one piece: written beside it, then renamed, so there is never half a file
    func save(_ text: String, _ url: URL) throws {
        let real = url.resolvingSymlinksInPath(), beside = real.deletingLastPathComponent().appendingPathComponent(".\(UUID().uuidString).saving")
        do {
            try Data(text.utf8).write(to: beside)
            if let rights = try? disk.attributesOfItem(atPath: real.path)[.posixPermissions] { try? disk.setAttributes([.posixPermissions: rights], ofItemAtPath: beside.path) }
            guard Darwin.rename(beside.path, real.path) == 0 else { throw Told(text: "") }
        } catch {
            try? disk.removeItem(at: beside)
            throw Told(text: "`\(Files.name(url))` couldn't be saved. your text is kept here in the window.")
        }
    }
    func rename(_ url: URL, to wanted: String) throws -> URL {
        let name = wanted.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { throw Told(text: "a program needs a name.") }
        if name.hasPrefix(".") || name.contains("/") || name.contains(":") { throw Told(text: "a name can't have `/` or `:` in it, or begin with a dot.") }
        if name.utf8.count > 200 { throw Told(text: "that name is too long.") }      // a file's name has 255 bytes at most (NAME_MAX), with `.tell` and room to spare
        if name == Files.name(url) { return url }
        let to = url.deletingLastPathComponent().appendingPathComponent(name + ".tell")
        let taken = Told(text: "there is already a program called `\(name)`.")
        func file(_ u: URL) -> Int? { (try? disk.attributesOfItem(atPath: u.path)[.systemFileNumber]) as? Int }
        let onlyCapitals = file(to) != nil && file(to) == file(url)     // `Cat` for `cat` is the same file on a Mac
        if !onlyCapitals && (exists(to) || exists(kept(to))) { throw taken }
        if exists(url) {
            let done = onlyCapitals ? Darwin.rename(url.path, to.path) : renamex_np(url.path, to.path, UInt32(RENAME_EXCL))
            if done != 0 { throw errno == EEXIST ? taken : Told(text: "`\(Files.name(url))` can't be renamed.") }
        }
        if exists(kept(url)) { Darwin.rename(kept(url).path, kept(to).path); Darwin.rename(began(url).path, began(to).path) }
        return to
    }

    // what isn't saved yet
    private func kept(_ url: URL) -> URL {
        if isHere(url) { return unsaved.appendingPathComponent(url.lastPathComponent) }
        let sum = SHA256.hash(data: Data(url.path.utf8)).map { String(format: "%02x", $0) }.joined()
        return unsaved.appendingPathComponent("elsewhere/\(sum).tell")
    }
    private func began(_ url: URL) -> URL { kept(url).appendingPathExtension("from") }      // what the file held when that text was begun
    /// from: what the file held then. nil: there was none
    func keep(_ text: String, of url: URL, from: String?) throws {
        do {
            try disk.createDirectory(at: unsaved.appendingPathComponent("elsewhere"), withIntermediateDirectories: true)
            if let from { try Data(from.utf8).write(to: began(url), options: .atomic) } else if exists(began(url)) { try disk.removeItem(at: began(url)) }
            try Data(text.utf8).write(to: kept(url), options: .atomic)
        } catch { throw Told(text: "what you type can't be kept: the disk may be full. copy it somewhere safe.") }
    }
    func began(of url: URL) -> String? { (try? Data(contentsOf: began(url))).map { String(decoding: $0, as: UTF8.self) } }
    /// puts a text beside a program under a name nobody has, like `moon 2`
    func beside(_ url: URL, _ text: String) throws -> URL {
        for n in 2...999 {                                             // more than anyone has of one program
            let to = url.deletingLastPathComponent().appendingPathComponent("\(Files.name(url)) \(n).tell")
            if exists(to) || exists(kept(to)) { continue }
            do { try Data(text.utf8).write(to: to, options: .withoutOverwriting); return to } catch { if exists(to) { continue }; break }
        }
        throw Told(text: "`\(Files.name(url))` was changed by something else too, so it isn't saved. your text is kept here in the window.")
    }
    func unsavedText(of url: URL) -> String? { (try? Data(contentsOf: kept(url))).map { String(decoding: $0, as: UTF8.self) } }
    func forget(_ url: URL) { try? disk.removeItem(at: kept(url)); try? disk.removeItem(at: began(url)) }
}
