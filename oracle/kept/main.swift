// Makes files, marks them as the shelf does, does what people and editors do to files, and prints what Vorssaint makes of each.
import AppKit
import UniformTypeIdentifiers
let a = CommandLine.arguments, root = URL(fileURLWithPath: a[2]), fm = FileManager.default
struct Case: Codable { var id: UUID, path: String, mark: Data?, what: Int, n: Int }
let list = root.appendingPathComponent("cases.json")
func cases() -> [Case] { try! JSONDecoder().decode([Case].self, from: Data(contentsOf: list)) }
func put(_ s: String, _ u: URL) { try! Data(s.utf8).write(to: u) }
switch a[1] {
case "make":
    var all: [Case] = []
    for n in 0..<Int(a[3])! {
        let what = n % 26, dir = root.appendingPathComponent("c\(n)" + (what == 17 ? "/Some.app/Contents" : "")); try! fm.createDirectory(at: dir.appendingPathComponent("sub"), withIntermediateDirectories: true)
        var u = dir.appendingPathComponent(n % 3 == 0 ? "a é.txt" : "note.txt")
        if what == 13 || what == 23 { try! fm.createDirectory(at: u, withIntermediateDirectories: true); put("in", u.appendingPathComponent("x")) } else if what == 14 { put("t", dir.appendingPathComponent("target")); try! fm.createSymbolicLink(at: u, withDestinationURL: dir.appendingPathComponent("target")) } else { put("one \(n)", u) }
        put("other", dir.appendingPathComponent("other.txt"))
        // Gives it a document number, as editors that follow their files do.
        if n / 26 % 2 == 1, what != 13, what != 14, what != 23 { chflags(u.path, UInt32(UF_TRACKED)) }
        if what == 19 { u = URL(fileURLWithPath: "/Volumes/No Such Disk/x\(n)") }
        // Half of the marks are the port's own, taken from its file.
        var mark = what == 18 || what == 19 ? nil : ShelfFileResolution.bookmark(for: u)
        if what == 24 { mark = try! u.bookmarkData() }
        all.append(Case(id: UUID(), path: u.path, mark: mark, what: what, n: n))
    }
    try! JSONEncoder().encode(all).write(to: list)
    for c in all where c.n % 2 == 1 && c.mark != nil && c.what != 24 { print(c.n, c.path, separator: "\t") }
case "change":
    var all = cases()
    for i in all.indices { let f = root.appendingPathComponent("marks/\(all[i].n)"); if let s = try? String(contentsOf: f, encoding: .utf8), let d = Data(base64Encoded: s.trimmingCharacters(in: .whitespacesAndNewlines)) { all[i].mark = d } }
    try! JSONEncoder().encode(all).write(to: list)
    usleep(1_100_000)
    for c in all {
        let u = URL(fileURLWithPath: c.path), dir = u.deletingLastPathComponent(), name = u.lastPathComponent, other = dir.appendingPathComponent("other.txt"), to = dir.appendingPathComponent("new.txt")
        func move(_ x: URL, _ y: URL) { try? fm.moveItem(at: x, to: y) }
        switch c.what {
        case 1, 13, 14, 24: move(u, to)
        case 2, 17: move(u, dir.appendingPathComponent("sub/" + name))
        case 3: try? fm.removeItem(at: u)
        case 4: try? fm.removeItem(at: u); put("another", u)
        case 5: try! Data("saved".utf8).write(to: u, options: .atomic)
        case 6: put("saved", to); _ = try? fm.replaceItemAt(u, withItemAt: to)
        case 7: move(u, dir.appendingPathComponent(name + "~")); put("saved", u)
        case 8: move(u, dir.appendingPathComponent(name + ".bak")); put("saved", u)
        case 9: move(u, to); move(other, u); move(to, other)
        case 10: let h = try! FileHandle(forWritingTo: u); h.write(Data("in place".utf8)); try! h.close()
        case 11: try! fm.setAttributes([.modificationDate: Date(timeIntervalSince1970: 900_000_000)], ofItemAtPath: u.path)
        case 12: try? fm.removeItem(at: dir)
        case 15: try! fm.setAttributes([.posixPermissions: 0], ofItemAtPath: dir.path)
        case 16: move(u, to); put("another", u)
        case 20: move(u, to); try? fm.removeItem(at: to); put("another", to)
        case 21: rename(other.path, u.path)
        case 22: var e: NSError?; NSFileCoordinator().coordinate(writingItemAt: u, options: .forReplacing, error: &e) { x in put("saved", to); rename(to.path, x.path) }
        case 23: try? fm.removeItem(at: u); put("a file now", u)
        case 25: let made = try! u.resourceValues(forKeys: [.creationDateKey]).creationDate!; try? fm.removeItem(at: u); put("same age", u); try! fm.setAttributes([.creationDate: made], ofItemAtPath: u.path)
        default: break
        }
    }
    // The shelf's own list, one with all of them and one for each.
    let items = all.map { ShelfPersistedItem(id: $0.id, kind: .file, title: "t", path: $0.path, bookmark: $0.mark) }
    try! JSONEncoder().encode(items).write(to: root.appendingPathComponent("items.json"))
    for i in items.indices { try! JSONEncoder().encode([items[i]]).write(to: root.appendingPathComponent("one/\(i)")) }
default:
    let all = cases().map { ShelfFileResolution.Candidate(id: $0.id, url: URL(fileURLWithPath: $0.path), bookmark: $0.mark) }
    for bind in [false, true] {
        let began = Date(), r = ShelfFileResolution.resolve(all, bindMenuFiles: bind)
        if !bind { FileHandle.standardError.write(Data(String(format: "%.3f", -began.timeIntervalSinceNow).utf8)) }
        for (i, c) in all.enumerated() {
            if let f = r.file(for: c.id) { print(bind, i, "living", f.url.path, f.healed, c.openingURL(in: r) != nil || f.reference != nil) } else { print(bind, i, r.missingIDs.contains(c.id) ? "gone" : "kept") }
        }
    }
    for (i, c) in all.enumerated() { print("new", i, c.replacementForConfirmation() != nil); print("package", i, ShelfFileResolution.resolve([c], wantsPackageContent: true).containsPackageContent) }
}
