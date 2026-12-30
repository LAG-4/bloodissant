// Random wheels, links, pointer places and openings, with what Vorssaint makes of them.
import AppKit
import Foundation
struct Rng: RandomNumberGenerator { var s: UInt64 = 77; mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; let x = s ^ (s >> 33); return x &* 0xff51afd7ed558ccd ^ (x >> 29) } }
var g = Rng()
func n(_ k: Int) -> Int { Int.random(in: 0..<k, using: &g) }
func one<T>(_ a: [T]) -> T { a[n(a.count)] }
func hit(_ of: Int) -> Bool { n(of) == 0 }
let known = ["11111111-1111-4111-8111-111111111111", "22222222-2222-4222-8222-22222222abcd", "33333333-3333-4333-8333-33333333ABCD", "44444444-4444-4444-8444-444444444444"]
func hex(_ s: String) -> String { s.isEmpty ? "-" : s.utf8.map { String(format: "%02x", $0) }.joined() }
let words = ["", "Mail", "  Trip \n", "Name \u{00A0}", "👨‍👩‍👧 family", "é", "日本語", String(repeating: "long 👍🏽 ", count: 12), "a|b", "x\"y\\z"]
let links = ["example.com", "example.com/page?q=1#z", "https://example.com", "HTTPS://Example.com/A", "http://", "https:///x", "http:x", "mailto:me@example.com", "tel:5551234", "example.com:8080", "localhost:3000", "localhost", "a b.com", " spaced.com ", "", "://", "x://", "app://[::1", "ftp://h/x", "app.link:go", "app:9", "app:", ":80", "9app:x", "é.com", "日本.jp/ü", "https://[::1]/", "https://[::1", "https://a%zz", "%", "a%b", "user:pw@host.com", "user@host.com", "http://user@/x", "file:///tmp", "/tmp/x", "?q", "#x", "https://exa<mple.com", "a\\b", "javascript:1", "x-y+z.1:q", "http://a:b", "http://a:99999", "host:80/path", "http://a..b", "a\u{00A0}b", "tab\tx", "^x^", "https://x.y/{a}", "|", "v:½", "k:٣"]
let cuts = ["control+option+command:49", "command:0", "shift:0", ":122", "option:200", "bad", "", "command+:4", "control:12", " command:3 ", "fn:3"]
let payloads: [String: [String]] = ["app": ["/Applications/Mail.app", "", " ", " /x "], "file": ["~/Downloads", "\n", "/a b"], "url": links, "shortcut": cuts, "tool": ["screenshot", "shelf", "keepAwake", "nothing", ""], "quickToggle": ["darkMode", "screenSaver", "x"], "windowLayout": ["leftHalf", "maximize", "topCenterSixth", "none"], "media": ["playPause", "nowPlaying", "stop"], "submenu": ["", "x"]]
func item(_ deep: Int) -> [String: Any] {
    let kind = one(["app", "file", "url", "shortcut", "tool", "quickToggle", "windowLayout", "media", "submenu", "submenu"])
    var o: [String: Any] = ["kind": kind, "payload": one(payloads[kind]!)]
    if !hit(3) { o["id"] = hit(4) ? one(known).lowercased() : one(known) } else if hit(9) { o["id"] = one(["", "zz", "11111111-1111-4111-8111-11111111111g"]) }
    if hit(2) { o["name"] = one(words) }
    if hit(3) { o["symbolName"] = one(["star.fill", "", "zz"]) }
    if hit(8) { o["customIconData"] = one(["", "AAAA", "A", "AA==", "!!!!", "AAA"]) }
    if kind == "submenu" || hit(12) { o["children"] = deep > 2 ? [] : (0..<(hit(9) ? 15 : n(4))).map { _ in item(deep + 1) } }
    if hit(40) { o["kind"] = one(["later", 5] as [Any]) }
    if hit(40) { o[one(["name", "payload", "symbolName", "children", "id"])] = one([5, true, NSNull(), ["a"], ["b": 1]] as [Any]) }
    if hit(9) { o["later"] = 1 }
    return o
}
func wheel() -> [String: Any] {
    var o: [String: Any] = ["items": (0..<(hit(9) ? 16 : n(6))).map { _ in item(0) }]
    if hit(20) { o["items"] = (0..<(11 + n(4))).map { ["kind": "file", "payload": "/\($0)"] } }
    if !hit(3) { o["id"] = one(known) }
    if hit(2) { o["name"] = one(words) }
    if hit(2) { o["color"] = one(["accent", "mint", "graphite", "cyan"]) }
    if hit(2) { o["shortcut"] = one(cuts) }
    if hit(2) { o["mouseButton"] = one(["off", "back", "forward", "button:3", "button:7", "button:31", "button:32", "button:2", "button:", "button:+5", "x"]) }
    if hit(3) { o["preset"] = one(["general", "blank", "zz"]) }
    if hit(3) { o["trackpadTap"] = one([true, false]) }
    if hit(30) { o[one(["name", "color", "items", "trackpadTap", "id", "preset", "mouseButton"])] = one([5, NSNull(), "teal", ["a"]] as [Any]) }
    return o
}
let upper = Set(known.map { $0.uppercased() })
func name(_ id: UUID) -> String { upper.contains(id.uuidString) ? String(id.uuidString.prefix(1)) : "new" }
func told(_ i: RadialMenuItem) -> String { "(\(name(i.id)) \(i.kind.rawValue) \(hex(i.name)) \(hex(i.symbolName)) \(hex(i.payload)) \(i.customIconData.map { "\($0.count)" } ?? "0") \(i.children.map(told).joined()))" }
func told(_ w: RadialMenuProfile) -> String { "{\(name(w.id)) \(hex(w.name)) \(w.color.rawValue) \(w.shortcut.isEmpty ? "-" : w.shortcut) \(w.mouseButton) \(w.preset ?? "-") \(w.trackpadTap) \(w.items.map(told).joined())}" }
func json(_ x: Any) -> String { String(decoding: try! JSONSerialization.data(withJSONObject: x, options: .fragmentsAllowed), as: UTF8.self) }
func f(_ x: CGFloat) -> String { "\(Double(x))" }
func tell(_ p: RadialNowPlayingSnapshot?) -> String { p.map { "\(hex($0.title ?? "")) \(hex($0.artist ?? "")) \(hex($0.album ?? "")) \($0.artworkData?.count ?? 0) \(hex($0.appBundleIdentifier ?? "")) \($0.appPID ?? 0) \(hex($0.radialLabel ?? ""))" } ?? "none" }
/// The same answer in the words each side's own script uses.
func playing() {
    var mine: [String: Any] = [:], theirs: [String: Any] = [:]
    func both(_ a: String, _ b: String, _ v: Any) { mine[a] = v; theirs[b] = v }
    let said = ["Song", " Song\n", "", "a\nb", "tab\there", "é\u{200B}x\u{202E}y", String(repeating: "long 👍🏽 ", count: 70), "\u{7}", "\u{2028}z", "日本"]
    if !hit(4) { both("title", RadialNowPlayingSupport.titleKey, hit(12) ? 5 as Any : one(said) as Any) }
    if !hit(3) { both("artist", RadialNowPlayingSupport.artistKey, one(said)) }
    if !hit(3) { both("album", RadialNowPlayingSupport.albumKey, one(said)) }
    if !hit(3) { both("art", "artworkBase64", one(["", "AAAA", "AA==", "!!", "AAAAAAA="])) }
    if !hit(3) { both("app", "displayID", one(["com.apple.Music", "", " ", " a.b ", "a\u{1}b", String(repeating: "x", count: 256), String(repeating: "x", count: 255)])) }
    if !hit(3) { both("pid", "pid", one([0, 5, -1, 70000])) }
    if !hit(3) { both("playing", "isPlaying", one([true, true, false])) }
    if hit(2) { both("rate", RadialNowPlayingSupport.playbackRateKey, one([0, 1, 0.5, -1] as [Double])) }
    let reply = RadialNowPlayingSupport.adapterReply(from: Data(json(theirs).utf8))
    let on = reply.map { RadialNowPlayingSupport.playbackIsActive(remoteIsPlaying: $0.isPlaying, info: $0.info) } ?? false
    out += "playing\t\(hex(json(mine)))\t\(tell(reply.flatMap { RadialNowPlayingSupport.snapshot(info: $0.info, isPlaying: on, appBundleIdentifier: $0.displayID, appPID: $0.pid) }))\n"
    let match: pid_t? = hit(2) ? 10 : nil, reading: pid_t? = hit(2) ? 20 : nil, a = hit(2), b = hit(2), owner: pid_t? = hit(2) ? 30 : nil
    let got = RadialNowPlayingSupport.playerPID(bundleMatch: match, readingPID: reading, isRegularApp: { $0 == 10 ? a : b }, regularOwner: { _ in owner })
    out += "player\t\(match ?? 0)\t\(reading ?? 0)\t\(a)\t\(b)\t\(owner ?? 0)\t\(got ?? 0)\n"
    // A few made-up processes: who started each, and which are apps.
    let up = (0...9).map { hit(6) ? n(10) : max($0 - 1, 0) }, apps = (0...9).map { _ in hit(7) }
    let pid = n(11) - 1, answers = hit(3) ? pid : n(11) - 1, itself = hit(2)
    let owns = MixerRoutingSupport.regularAppOwnerPid(of: pid_t(pid), responsiblePid: pid_t(answers), preferProcessItself: itself, isRegularApp: { (0...9).contains($0) && apps[Int($0)] }, parentPid: { (0...9).contains($0) ? pid_t(up[Int($0)]) : 0 })
    out += "owner\t\(pid)\t\(answers)\t\(itself)\t\(up.map(String.init).joined())\t\(apps.map { $0 ? "1" : "0" }.joined())\t\(owns ?? 0)\n"
}
let box = UserDefaults(suiteName: "bloodissant-oracle-radial")!
let cases = Int(CommandLine.arguments[1])!
var out = ""
/// macOS's reading of a link, which both sides use. The port asks NSURL for it.
func web(_ raw: String) {
    let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    for s in [t, "https://" + t] {
        // NSURL also takes nothing at all, a first part with a colon that is no scheme, and a space in the host.
        // Swift's URL doesn't.
        let n = NSURL(string: s)
        let first = s.prefix { !"/?#".contains($0) }
        let u = s.isEmpty || (n?.scheme == nil && first.contains(":") && !first.prefix { $0 != ":" }.contains("@")) || (n?.host?.contains(" ") ?? false) ? nil : n
        out += "url\t\(hex(s))\t\(u == nil ? 0 : 1)\t\(u?.host.map { "h" + hex($0) } ?? "none")\n"
        if (u == nil) != (URL(string: s) == nil) || (u?.host == nil) != (URL(string: s)?.host == nil) { FileHandle.standardError.write(Data("NSURL reads \(s) differently\n".utf8)) }
    }
}
links.forEach(web)
for k in 0..<cases {
    if k % 8 == 7 { playing() }
    switch k % 8 {
    case 0, 1:
        // Pictures aren't judged here: whether one can be drawn is macOS's own answer on both sides.
        for key in ["items", "keys", "button"] { box.removeObject(forKey: key) }
        var text = json((0..<n(4)).map { _ in hit(20) ? 5 : wheel() as Any })
        if hit(25) { text = one(["", "{}", "[", "5", "null", "[null]"]) }
        var old = "-", keys = "-", button = "-"
        if hit(2) { old = json((0..<n(5)).map { _ in item(0) }); if hit(9) { old = one(["[", "{}"]) }; box.set(Data(old.utf8), forKey: "items") }
        if hit(2) { keys = one(cuts); box.set(keys, forKey: "keys") }
        if hit(2) { button = one(["off", "back", "button:9", "zz"]); box.set(button, forKey: "button") }
        let all = RadialMenuSupport.decodeProfiles(text.isEmpty ? nil : Data(text.utf8), defaults: box)
        let fell = all.count == 1 && all[0].preset == "general" && upper.contains(all[0].id.uuidString) == false
        out += "wheels\t\(hex(text))\t\(hex(old))\t\(keys == "" ? "~" : keys)\t\(button)\t\(all.map(told).joined())\t\(all.map { RadialMenuSupport.needsAccessibility($0.items) ? "1" : "0" }.joined())\(all.map { RadialMenuSupport.hasTrigger($0) ? "1" : "0" }.joined())\(all.map { RadialMenuSupport.containsNowPlaying($0.items) ? "1" : "0" }.joined())\(fell ? "" : "")\n"
    case 2:
        let s = hit(3) ? one(links) + one(["/", "x", ":1", "?a=b", "é", "//", "@"]) : one(links)
        web(s)
        out += "link\t\(hex(s))\t\(RadialMenuSupport.normalizedURL(s).map(hex) ?? "none")\n"
    case 3, 4, 5:
        let c = n(13), x = CGFloat(Double.random(in: -210...210, using: &g)), y = CGFloat(Double.random(in: -210...210, using: &g))
        let i = n(max(1, c)), p = RadialMenuGeometry.unitPosition(index: i, itemCount: c)
        out += "slice\t\(f(x))\t\(f(y))\t\(c)\t\(i)\t\(RadialMenuGeometry.highlightedIndex(dx: x, dyUp: y, deadZoneRadius: RadialMenuLayout.deadZoneRadius, itemCount: c).map(String.init) ?? "none")\t\(f(p.dx))\t\(f(p.dyUp))\n"
    case 6:
        let m = one(["pressOrHold", "press", "hold", "zz"]), mode = RadialMenuActivationMode.sanitized(m), a = hit(2), b = hit(2), c = hit(2), d = hit(2)
        let act = mode.releaseAction(hasSelection: d)
        out += "open\t\(m)\t\(a)\t\(b)\t\(c)\t\(d)\t\(mode.startsHeld(requestedHold: a, hasHeldButton: b, shortcutHasModifiers: c))\t\(act)\n"
    default:
        let all = (0..<3).map { i in RadialMenuProfile(id: UUID(uuidString: known[i])!, name: one(["General", "MEDIA", "quickToggles", "x"]), mouseButton: one(["off", "back", "button:9", "button:3"])) }
        let b = one(["off", "back", "button:9", "zz", "button:3"]), at = n(3)
        let after = RadialMenuSupport.assigning(mouseButton: b, to: all[at].id, in: all)
        out += "assign\t\(all.map(\.mouseButton).joined(separator: ","))\t\(b)\t\(at)\t\(after.map(\.mouseButton).joined(separator: ","))\n"
    }
}
print(out, terminator: "")
UserDefaults.standard.removePersistentDomain(forName: "bloodissant-oracle-radial")
