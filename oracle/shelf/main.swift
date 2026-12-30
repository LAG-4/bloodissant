// Prints random cases for the shelf, with what Vorssaint makes of each. Text is written as hex. A second number starts other cases.
import AppKit
import UniformTypeIdentifiers

struct Mix: RandomNumberGenerator { var s: UInt64 = 77; mutating func next() -> UInt64 { s = s &+ 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var g = Mix(s: CommandLine.arguments.count > 2 ? UInt64(CommandLine.arguments[2])! : 77)
func n(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &g) }
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &g)! }
func chance(_ k: Int) -> Bool { n(1...k) == 1 }
func hex(_ s: String) -> String { s.isEmpty ? "-" : "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
func ids(_ k: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-4000-8000-0000000000%02d", k))! }
func short(_ u: UUID) -> String { String(Int(u.uuidString.suffix(2)) ?? 0) }
func list(_ s: [String]) -> String { s.isEmpty ? "-" : s.joined(separator: ",") }
func told(_ i: [Shelf.Item]) -> String { i.map { "\(short($0.id))\($0.title)" + ($0.isBatch ? "(\(told($0.batchItems)))" : "") }.joined(separator: ";").replacingOccurrences(of: " ", with: "_") }
func all(_ s: Set<UUID>) -> String { list(s.map(short).sorted { Int($0)! < Int($1)! }) }
func told(_ s: Shelf) -> String { "\(hex(told(s.items))) \(all(s.selection)) \(all(s.expandedBatches)) \(all(s.pinnedIDs)) \(s.revealTargetID.map(short) ?? "-") \(s.addSerial) \(list(s.visibleItems.map { short($0.id) })) \(list(s.dragItems(for: s.selectionOrEverything).map { short($0.id) }))" }
func dec(_ x: CGFloat) -> String { String(Double(x)) }
func told(_ r: CGRect?) -> String { guard let r else { return "-" }; return [r.minX, r.minY, r.width, r.height].map(dec).joined(separator: "/") }
func real(_ r: ClosedRange<Int>) -> CGFloat { CGFloat(n(r)) / 2 }
func rect() -> CGRect { CGRect(x: real(-3000...3000), y: real(-2000...2000), width: real(0...4000), height: real(0...2400)) }

func leaf(_ k: Int) -> Shelf.Item {
    switch k % 3 { case 0: Shelf.Item(id: ids(k), payload: .file(URL(fileURLWithPath: "/a/f\(k)")), title: "f\(k)"); case 1: Shelf.Item(id: ids(k), payload: .text("t"), title: "t\(k)"); default: Shelf.Item(id: ids(k), payload: .link(URL(string: "https://a.b")!), title: "l\(k)") }
}
/// A session: each line starts from the state the last one left, so nothing has to be written down twice.
func session() {
    let s = Shelf(); var next = 1
    print("new")
    for _ in 0..<n(3...16) {
        let known = Array(s.allIDs(in: s.items)).sorted { $0.uuidString < $1.uuidString }, id = known.isEmpty || chance(12) ? ids(99) : pick(known), step = pick(["add", "add", "add", "pile", "drop", "drop", "move", "move", "remove", "remove", "clear", "pin", "pin", "choose", "choose", "reach", "every", "none", "unfold", "unfold", "drag"])
        var with = "-", answer = "-"
        switch step {
        case "add": with = "\(next)"; answer = "\(s.append(leaf(next)))"; next += 1
        case "pile": let k = n(2...4); with = "\(next)/\(k)"; answer = "\(s.append(s.batchItem(id: ids(next + k), children: (0..<k).map { leaf(next + $0) })))"; next += k + 1
        case "drop": let k = n(1...3); s.fresh = ids(next + k); with = "\(next)/\(k)"; answer = "\(s.mergeExternalItems((0..<k).map { leaf(next + $0) }, into: id))"; next += k + 1
        case "move": let m = known.filter { _ in chance(4) }; s.activeInternalDragIDs = m; s.fresh = ids(next); with = "\(next)/" + list(m.map(short)); let may = s.canMergeInternalDrag(into: id), was = s.items
            let ok = s.mergeInternalDrag(into: id); answer = "\(may)"
            // Vorssaint takes the moved things off before it finds out that their new place went with them.
            if may && !ok { s.items = was; s.cleanSelectionState(); print("lost", id.uuidString); print("new"); next = 1; s.items = []; s.selection = []; s.selectionAnchor = nil; s.expandedBatches = []; s.pinnedIDs = []; s.lastAddedID = nil; s.addSerial = 0; continue }
            next += 1
        case "remove": let m = known.filter { _ in chance(5) }; with = list(m.map(short)); s.removeItems(m)
        case "clear": s.clear()
        case "pin": s.toggleItemPin(id)
        case "choose": if s.item(withID: id) == nil { continue }; s.toggleSelection(id)
        case "reach": s.extendSelection(to: id)
        case "every": s.selectAllVisibleItems()
        case "none": s.clearSelection()
        case "unfold": s.toggleBatchExpansion(id)
        default:
            let ids = s.dragItemsForTile(id).map(\.id), removes = chance(2), closes = chance(2), taken = !chance(4), held = chance(3), packed = chance(4), kept = s.protectedIDs
            let out = ShelfInteractionSupport.removableAfterDrag(ids, protectedIDs: kept), goes = ShelfInteractionSupport.shouldRemoveAfterDrag(dropAccepted: taken, draggedItemCount: out.count, removeAfterDrop: removes) ? out : []
            with = "\(removes)/\(closes)/\(taken)/\(held)/\(packed)"
            answer = list(ids.map(short)) + "|" + list(goes.map(short)) + "|\(ShelfInteractionSupport.shouldCloseAfterDrag(dropAccepted: taken, draggedItemCount: ids.count, closeAfterDrop: closes, pinned: held))|\(ShelfInteractionSupport.offersMoveOutside(removeAfterDrop: removes, dragIncludesPinned: ids.contains(where: kept.contains), dragIncludesPackageContent: packed))"
        }
        print("step", step, short(id), with, answer, told(s))
        if next > 88 { return }
    }
}

let words = ["", " ", "a", "word", "two words", "\n", "\r\n", "é", "👩‍👩‍👧", "\u{2028}", "\t", "https://a.b/c?d", String(repeating: "x", count: 30), "日本", "\u{A0}"]
func text() -> String { (0..<n(0...6)).map { _ in pick(words) }.joined() }
let urls = ["https://example.com/a", "http://a.b", "mailto:x@y.z", "file:///a", "nothing", "", "foo://", "https://日本.jp/x", "data:,x", "a b"]
let paths = ["/here/a.txt", "/here/b", "/gone/c.txt", "/Volumes/Out/d", "/Volumes/In/e", "relative", "", "/", "/here/../here/f"]
var serial = 0
func stored(_ deep: Int) -> [String: Any] {
    let kind = pick(["file", "file", "text", "text", "link", "batch", "batch", "movie"])
    var d: [String: Any] = ["id": { serial += 1; return String(format: "00000000-0000-4000-8000-%012d", serial) }(), "kind": kind, "title": pick(["", "title", "é"])]
    if kind == "text" || chance(12) { d["text"] = text() }
    if kind == "link" || chance(12) { d["url"] = pick(urls) }
    if kind == "file" || chance(12) { d["path"] = pick(paths); if chance(2) { d["bookmark"] = Data(pick(["/here/new", "/gone/x", "", "/here/other"]).utf8).base64EncodedString() } }
    if kind == "batch" || chance(12) { d["children"] = (0..<n(0...3)).map { _ in deep > 5 ? ["kind": "text", "text": "deep"] : stored(deep + 1) } }
    if chance(4) { d["pinned"] = chance(4) ? false : true }
    if chance(14) { let k = pick(["id", "kind", "title", "text", "url", "path", "bookmark", "children", "pinned"]); d[k] = pick([NSNull(), 5, "x", true, ["a"], "!!"] as [Any]) }
    if chance(20) { d.removeValue(forKey: pick(["id", "kind", "title"])) }
    return d
}
func told(_ i: [ShelfPersistedItem]) -> String { i.map { "\($0.kind.rawValue)/\(hex($0.title))/\(hex($0.text ?? ""))/\(hex($0.url ?? ""))/\(hex($0.path ?? ""))/\($0.pinned == true)" + (($0.children?.isEmpty ?? true) ? "" : "(\(told($0.children!)))") }.joined(separator: ";") }

/// What a restored shelf shows: titles are made up where they are missing, and a pile is named after its first thing.
func shown(_ all: [ShelfPersistedItem]) -> [ShelfPersistedItem] {
    all.map { i in
        var title = i.title
        switch i.kind {
        case .file: if title.isEmpty { title = URL(fileURLWithPath: i.path!).lastPathComponent }
        case .text: if title.isEmpty { title = String((i.text!.split(whereSeparator: \.isNewline).first.map(String.init) ?? i.text!).prefix(48)) }
        case .link: if title.isEmpty { let u = URL(string: i.url!)!; title = u.host ?? u.absoluteString }
        case .batch: let c = shown(i.children!); func leaves(_ a: [ShelfPersistedItem]) -> Int { a.reduce(0) { $0 + ($1.kind == .batch ? leaves($1.children!) : 1) } }
            return ShelfPersistedItem(id: i.id, kind: .batch, title: "\(c[0].title) +\(leaves(c) - 1)", children: c, pinned: i.pinned)
        }
        return ShelfPersistedItem(id: i.id, kind: i.kind, title: title, text: i.text, url: i.url, path: i.path, pinned: i.pinned)
    }
}
let types = ["org.chromium.chromium-initiated-drag", "com.apple.pasteboard.promised-file-url", "com.apple.pasteboard.promised-file-content-type", "Apple files promise pasteboard type", "public.file-url", "public.png", "public.jpeg", "org.webmproject.webp", "com.compuserve.gif", "public.tiff"]
let names = ["cat.png", "cat.JPG", "cat.jpe", "a b.webp", "a%20b.gif", "%2Fetc", "cat", "cat.tiff", "cat.svg", ".hidden", "x..y", "naïve.png", "日本.gif", "a*b.png", "a.b.c", "", "end.", String(repeating: "n", count: 201), "a,b@c[1]+(2).jpeg", "%E2%82%AC.png", "cat.png%20", "x.tar.gz"]

for u in urls { let x = URL(string: u), ok = x?.scheme != nil && !x!.isFileURL; print("url", hex(u), ok, hex(ok ? x!.host ?? "" : "")) }
let total = Int(CommandLine.arguments[1]) ?? 20000
for _ in 0..<total {
    switch n(0...11) {
    case 0, 1: session()
    case 2, 3:
        var list: Any = (0..<n(0...4)).map { _ in chance(30) ? 7 as Any : stored(0) }
        if chance(25) { list = pick([["a": 1], "x", 3] as [Any]) }
        let raw = chance(40) ? "[{" : String(decoding: try! JSONSerialization.data(withJSONObject: list, options: [.fragmentsAllowed, .sortedKeys]), as: UTF8.self)
        let load = ShelfPersistenceSupport.load(Data(raw.utf8)); var how = "bad", got: [ShelfPersistedItem] = []
        switch load { case let .items(i): how = "all"; got = i; case let .partial(i): how = "part"; got = i; case .unreadable: break }
        // The disk that is there is made up, and so are the marks that find files again.
        let there = { (p: String) -> Bool in p.hasPrefix("/here") || p == "/" || ShelfPersistenceSupport.unmountedVolumeRoot(of: p) == "/Volumes/Out" }
        let kept = ShelfPersistenceSupport.sanitized(got, fileExists: there, resolveBookmark: { let s = String(decoding: $0, as: UTF8.self); return s.isEmpty ? nil : s })
        print("load", hex(raw), how, hex(told(shown(kept))))
    case 4:
        let s = text(), long = chance(2000) ? String(repeating: s + "ab", count: 30000) : s, b = ShelfPersistenceSupport.boundedLiveText(long)
        let t = b.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }, first = t.map { String(($0.split(whereSeparator: \.isNewline).first.map(String.init) ?? $0).prefix(48)) }
        let tip = (0..<n(1...60)).map { _ in pick(words) }.joined()
        print("text", hex(long), b.map { "\($0.utf8.count)" } ?? "-", hex(first ?? ""), hex(tip), hex(ShelfTooltipSupport.text(forText: tip)))
    case 5:
        let wide = real(0...1600), k = n(0...40), size = CGSize(width: 78, height: 88), a = ShelfTileLayout.columnCount(contentWidth: wide, tileWidth: 78, spacing: 10, inset: 4), d = ShelfTileLayout.rowCount(contentHeight: wide, tileHeight: 88, spacing: 10, inset: 4)
        print("grid", dec(wide), k, a, d, told(ShelfTileLayout.tileFrame(index: k, columns: a, tileSize: size, spacing: 10, inset: 4)))
        let times = n(1...4), pile = chance(3), file = chance(2), flags = pick([[], [], [.shift], [.command], [.shift, .option], [.capsLock], [.function]] as [NSEvent.ModifierFlags])
        print("click", times, pile, file, flags.contains(.shift), !flags.isDisjoint(with: ShelfInteractionSupport.fileClickModifiers), ShelfInteractionSupport.tileClickAction(clickCount: times, isBatch: pile, holdsFile: file, modifiers: flags))
    case 6, 7:
        var all: [ShelfEdgeScreen] = [], x: CGFloat = real(-2000...0)
        for _ in 0..<n(1...3) { let f = CGRect(x: chance(4) ? real(-3000...3000) : x, y: chance(2) ? 0 : real(-1500...1500), width: real(1600...4000), height: real(1200...2400)), dock = chance(2) ? 0 : real(80...200), left = chance(2); x = f.maxX; all.append(ShelfEdgeScreen(frame: f, visibleFrame: CGRect(x: f.minX + (left ? dock : 0), y: f.minY, width: f.width - dock, height: f.height - 30))) }
        let f = pick(all).frame, p = CGPoint(x: pick([f.minX, f.maxX]) + real(-500...500), y: f.minY + real(-300...Int(f.height * 2 + 300))), near = pick([200, 330, 40] as [CGFloat]), m = ShelfEdgeDragSupport.match(at: p, screens: all, distance: near)
        let q = CGPoint(x: p.x + real(-800...800), y: p.y + real(-900...900))
        print("edge", dec(p.x), dec(p.y), dec(near), all.map { told($0.frame) + "+" + told($0.visibleFrame) }.joined(separator: ","), m.map { "\($0.edge == .left)/\(told($0.screen))" } ?? "-", dec(q.x), dec(q.y), m.map { "\(ShelfEdgeDragSupport.stillNear($0, point: q, distance: 330))" } ?? "-")
    case 8:
        let free = CGRect(x: real(-3000...3000), y: real(-2000...2000), width: real(1000...4000), height: real(1000...2400)), icon = chance(4) ? nil : CGRect(x: free.minX + real(-100...Int(free.width * 2 + 100)), y: free.maxY, width: real(0...100), height: 24), size = CGSize(width: real(100...700), height: real(40...600)), safe = free.maxY + real(-40...40), middle = chance(2)
        let small = chance(3) ? nil : CGRect(x: free.midX + real(-400...400), y: free.maxY - 40, width: real(0...300), height: 40), open = chance(2), p = CGPoint(x: (small ?? icon ?? free).midX + real(-300...300), y: (small ?? icon ?? free).midY + real(-140...140))
        print("hung", middle, dec(size.width), dec(size.height), told(free), dec(safe), told(icon), told((middle ? ShelfDockPlacement.topCenter : .menuBar).frame(size: size, visible: free, safeTop: safe, anchor: icon)), told(small), dec(p.x), dec(p.y), open, ShelfDockDragSupport.isPointNearDock(point: p, isProximate: open, panelFrame: small, anchorFrame: icon, screenFrame: nil))
    case 9:
        let mine = (0..<n(0...4)).map { _ in n(0...6) }, promises = (0..<n(0...4)).map { _ in n(0...6) }, came = (0..<n(0...5)).map { _ in n(0...5) }
        print("order", list(mine.map(String.init)), list(came.map(String.init)), list(promises.map(String.init)), list(ShelfPasteboardSupport.mergedItemIndices(companionPositions: mine, receiverIndices: came, promisePositions: promises).map(String.init)))
        let b = ShelfTooltipPileBreakdown(images: n(0...3), files: n(0...3), notes: n(0...3), links: n(0...3))
        let en = ShelfTooltipStrings(itemsFormat: "%d items", itemsFew: "%d items", imageSingular: "%d image", imageFew: "%d images", imagePlural: "%d images", fileSingular: "%d file", fileFew: "%d files", filePlural: "%d files", noteSingular: "%d note", noteFew: "%d notes", notePlural: "%d notes", linkSingular: "%d link", linkFew: "%d links", linkPlural: "%d links", agreement: .oneAndMany)
        print("pile", b.images, b.files, b.notes, b.links, hex(ShelfTooltipSupport.text(forPile: b, strings: en)))
    case 10:
        let have = types.filter { _ in !chance(3) }.filter { !["Apple files promise pasteboard type", "public.file-url"].contains($0) || chance(4) }, promised = (0..<pick([0, 1, 1, 1, 1, 2])).map { _ in pick(Array(types[5...])) }
        print("whole", hex(have.joined(separator: "|")), hex(promised.joined(separator: "|")), ShelfPasteboardSupport.chromiumInlineImageType(itemTypes: have, promisedTypes: promised) ?? "-")
        let raw = pick(names), type = pick(Array(types[5...])), last = URLComponents(string: "https://a.b/x/" + raw).flatMap { $0.percentEncodedPath.split(separator: "/", omittingEmptySubsequences: false).last.flatMap { String($0).removingPercentEncoding } } ?? ""
        print("name", hex(last), type, hex(ShelfPasteboardSupport.inlineImageFileName(sourceURL: URL(string: "https://a.b/x/" + raw), type: type, fallbackBase: "Image") ?? ""))
        let p = pick(paths + ["/Volumes", "/Volumes/A", "/Volumes/A/", "/volumes/A/b", "/Volumes//A/b"])
        print("disk", hex(p), hex(ShelfPersistenceSupport.unmountedVolumeRoot(of: p) ?? ""))
    default:
        // A drag, step by step: its counts, Shift going up and down, and where it moves.
        var d = ShelfDragGesture.idle, base = 0, rest = 0, count = n(0...3), dock = false, out: [String] = [], steps: [String] = []
        for _ in 0..<n(2...12) {
            switch n(0...6) {
            case 0: d = .tracking; base = count; dock = chance(3); steps.append("b\(count)\(dock ? "d" : "")"); out.append("-")
            case 1: d = .idle; base = count; rest = count; steps.append("e\(count)"); out.append("-")
            case 2: count += 1; rest = count; steps.append("o\(count)"); out.append("-")
            case 3: count += 1; steps.append("c\(count)"); out.append("-")
            default: let shift = chance(2), c = ShelfInteractionSupport.isContentDrag(gestureChangeCount: base, restingChangeCount: rest, changeCount: count, beganInDock: dock, hasDroppableContent: { true }); steps.append("s\(shift ? 1 : 0)\(count)"); out.append("\(c)/\(d.shouldOpenWithShift(shiftDown: shift) { c })")
            }
        }
        print("drag", steps.joined(separator: ","), out.joined(separator: ","))
    }
}
