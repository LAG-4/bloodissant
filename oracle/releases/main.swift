// Prints random cases for the update rules, with what Vorssaint makes of each. The home folder has to be /Users/x.
import Foundation

struct MetricFormat { static let locale = Locale(identifier: "en_US_POSIX") }
enum DefaultsKey { static let appUpdatesRules = "r", appUpdatesIncludeHomebrewApps = "h", appUpdatesIncludeAppStore = "s", appUpdatesIncludeOnlineCatalog = "o" }
typealias S = AppUpdatesSupport
typealias F = AppUpdateFeedSupport
struct Mix: RandomNumberGenerator { var s: UInt64 = 11; mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var rng = Mix()
func pick<T>(_ a: [T]) -> T { a[Int.random(in: 0..<a.count, using: &rng)] }
func chance(_ n: Int) -> Bool { Int.random(in: 0..<n, using: &rng) == 0 }
func count(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &rng) }
func hex(_ s: String) -> String { s.isEmpty ? "-" : "x" + s.precomposedStringWithCanonicalMapping.utf8.map { String(format: "%02x", $0) }.joined() }
func list(_ a: [String]) -> String { a.joined(separator: "\u{1}") }
func row(_ a: [String]) -> String { a.joined(separator: "\u{2}") }
func out(_ f: [String]) { print(f.joined(separator: "\t")) }
func json(_ o: Any) -> String { String(decoding: try! JSONSerialization.data(withJSONObject: o, options: .fragmentsAllowed), as: UTF8.self) }

if CommandLine.arguments[1] == "read" {
    let d = try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]))
    for _ in 0..<5 { let t = Date(); let n = S.parseOnlineCatalog(d)!.count; print(n, "apps in", Int(Date().timeIntervalSince(t) * 1000), "ms") }
    exit(0)
}
let real = CommandLine.arguments.count > 2 ? S.parseOnlineCatalog(try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]))) ?? [] : []
let bases = ["1.2.3", "26.218.1108", "2026.1", "4.0.4", "3.8", "1.0.0", "0.0.0", "5.17", "17.2.5", "2.19.0", "130", "1", "10.0", "2026.5.1"]
func version() -> String {
    if !real.isEmpty, chance(4) { return pick(real).version }
    var v = chance(3) ? (0..<count(1...4)).map { _ in pick(["0", "1", "2", "9", "10", "05", "130", "2026", "08539", "4926"]) }.joined(separator: ".") : pick(bases)
    if chance(3) { v += pick(["-4926", "-4900", "-7", "-12", "-dbc92f97", "-abcdefa", "-1234567", "+105", "+next.727501f", ",260717d", "-beta", "beta10", "beta9", "a", ".2258", ".0006", ".4900", ".0", " ", "-", ".", "é", " (12)", "RC1"]) }
    if chance(20) { v = pick(["v", "V", " ", "latest", "", "??.??", "lazer", "v" + v, "Latest,1"]) + (chance(2) ? v : "") }
    return v
}
/// A version near another, so that ties and small steps come up.
func near(_ v: String) -> String {
    switch count(0...6) {
    case 0: return v
    case 1: return v + pick([".0", ".1", "-4926", ".2258", ",9", "-8", "+12", ".1.2", ".123"])
    case 2: return S.versionCore(v)
    case 3:
        var p = v.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        let i = count(0...p.count - 1)
        if let n = Int(p[i]) { p[i] = "\(max(0, n + pick([-1, 1, 10])))" } else { p.remove(at: i) }
        return p.joined(separator: ".")
    case 4: return String(v.prefix(while: { $0 != "-" }))
    case 5: return v.replacingOccurrences(of: ".", with: "")
    default: return version()
    }
}
let names = ["Zed", "Paper Boat", "Karabiner-Elements", "Karabiner Elements", "café", "zebra", "Alpha", "alpha", "Big App"]
let ids = ["dev.zed.Zed", "com.a.paper", "org.pqrs.Karabiner-Elements.Settings", "com.b.cafe", "com.c.d", "com.c.e", "", " "]
let dirs = ["/Applications", "/Users/x/Applications", "/Applications/Utilities", "/Users/x/Downloads"]
func odd() -> String { chance(12) ? "??.??" : version() }
func app(_ like: String? = nil) -> S.InstalledApp {
    let n = pick(names), v = like.map(near) ?? odd()
    return S.InstalledApp(name: n, bundleID: pick(ids), path: pick(dirs) + pick(["/", "/", "/", "//", "/./"]) + n + ".app", version: v, isFromAppStore: chance(4),
                          buildVersion: chance(3) ? pick(["", "1", "4900", "4926", "08538", "26218.1108.0006", "2257", "2.19.0.2257", "21"]) : near(v), storeID: chance(2) ? "\(count(1...99))" : nil, isExcluded: chance(9))
}
func shown(_ a: S.InstalledApp) -> String { row([a.name, a.bundleID, a.path, a.version, a.isFromAppStore ? "1" : "0", a.buildVersion, a.storeID ?? "", a.isExcluded ? "1" : "0"]) }
func shown(_ i: S.Item) -> String { row([i.id, ["packageManager": "brew", "appStore": "store", "onlineCatalog": "online"][i.source.rawValue]!, i.name, i.installedVersion, i.latestVersion, i.token ?? "", i.bundlePath ?? "", i.storePage ?? "", i.bundleID ?? ""]) }
func shown(_ e: S.CatalogEntry) -> String { row([e.token, e.version, e.appNames.joined(separator: "|"), e.bundleIDs.joined(separator: "|"), e.minimumOSVersions.joined(separator: "|"), e.exactOSVersions.joined(separator: "|"), e.hasUnsupportedOSConstraint ? "1" : "0"]) }
func cask() -> HomebrewCaskRecord {
    let n = pick(names)
    return HomebrewCaskRecord(token: pick(["zed", "paper", "karabiner-elements", "cafe", "vorssaint"]), displayName: chance(9) ? "" : n, installedVersion: "1", appFileNames: chance(2) ? [] : [(chance(2) ? n : pick(names)) + ".app"], appPaths: chance(3) ? [pick(dirs) + "/" + n + ".app"] : [])
}
func shown(_ c: HomebrewCaskRecord) -> String { row([c.token, c.displayName, c.installedVersion ?? "", c.appFileNames.joined(separator: "|"), c.appPaths.joined(separator: "|")]) }
/// Cuts, doubles or swaps a little of a text.
func hurt(_ s: String) -> String {
    guard chance(5), s.count > 3 else { return s }
    var c = Array(s)
    switch count(0...3) {
    case 0: c.removeLast(count(1...min(30, c.count - 1)))
    case 1: c.remove(at: count(0...c.count - 1))
    case 2: c.insert(pick(Array("<>&\"'/[]{},: x")), at: count(0...c.count - 1))
    default: c.swapAt(count(0...c.count - 1), count(0...c.count - 1))
    }
    return String(c)
}
let oses = ["26.1.0", "15.6.1", "14.0.0", "11.7.10"]
func maybe<T>(_ v: T, _ n: Int = 9) -> Any { chance(n) ? pick([NSNull(), 5, "odd\(count(0...9999))", [String](), [String: Any]()] as [Any]) : v }
func catalogText() -> String {
    let all = (0..<count(0...4)).map { _ -> [String: Any] in
        var o: [String: Any] = ["token": maybe(pick(["zed", "paper", "b\"q", "vorssaint"]), 90), "version": maybe(version(), 90), "name": ["x", "y"], "desc": NSNull(), "n": 1.5e3, "auto_updates": true]
        var arts: [Any] = []
        for _ in 0..<count(0...3) {
            var a: [String: Any] = [:]
            if chance(2) { a["app"] = maybe((0..<count(0...2)).map { _ -> Any in chance(4) ? ["target": pick(names) + ".app"] : pick(["", "Sub/", "/Applications/"]) + pick(names) + ".app" }, 60) }
            if chance(6) { a["target"] = maybe(pick(["/Applications/Zed.app", "x", "Other.app"]), 9) }
            if chance(2) { a["uninstall"] = maybe((0..<count(0...2)).map { _ -> Any in ["quit": maybe(chance(2) ? pick(ids) as Any : [pick(ids), pick(ids)]), "delete": maybe(chance(2) ? pick(dirs) + "/" + pick(names) + ".app" as Any : ["~/Applications/Zed.app", "/Applications/*.app", "/Library/x", "/Applications/Big App.app/"]), "pkgutil": "x"] }, 60) }
            if chance(5) { a["zap"] = [["trash": ["~/x"]]] }
            arts.append(a)
        }
        o["artifacts"] = maybe(arts, 90)
        if !chance(3) { o["depends_on"] = maybe(chance(3) ? [String: Any]() : ["macos": maybe([pick([">=", "==", "<=", ">="]): [pick(["11", "14", "15.6", "26"])]], 60), "arch": [1]], 90) }
        if chance(90) { o["version"] = nil }
        return o
    }
    return hurt(json(all))
}
let feeds = ["https://example.com/app.xml", "https://a.b.co/x?y=1", "http://example.com/a", "https://localhost/a", "https://me@example.com/a", "https://example.com/a#b", "https://10.0.0.1/x", "https://x.local/a", "HTTPS://Example.COM/a b", "https://example.com:8080/x", "https://exa_mple.com/", "", "x", "https://a..b/c", "https://é.com/a", "https://example.com/é", "https://[::1]/a", "https://x.localhost", "https://a.com?q", "https://a.com:x/", "https://a.com\\b", "https://a.com./x", "https://:p@a.com/", "https://a.com/%zz"]
func yaml() -> String {
    var l = ["provider: " + pick(["generic", "github", "github", "'generic'", "\"github\"", "s3", "generic # x"]), "url: " + pick((feeds + ["https://.a.b/"]).filter { $0.allSatisfy { $0.isASCII && $0 != " " && $0 != "%" } } + ["https://dl.example.com/mac", "https://dl.example.com/mac/", "'https://dl.example.com/it''s'"]), "owner: " + pick(["acme", "a b", "..", "&x"]), "repo: " + pick(["boat", "boat.app", "\"boat\""])]
    if chance(3) { l.append(pick(["channel: latest", "channel: beta", "private: true", "token: x", "host: github.com", "host: git.example.com", "requestHeaders:", "  nested: 1", "  token: x", "  provider: s3", "\ttoken: y", "# note", "updaterCacheDirName: x", "owner: twice", "bad", "x: \"open", "y: 'open", "z: |", "z: |", "\tq: 1"])) }
    l.shuffle(using: &rng)
    return l.joined(separator: pick(["\n", "\r\n", "\n\n"]))
}
func manifest() -> String {
    let v = version()
    return hurt("version: \(pick([v, "'\(v)'", "\"\(v)\""]))\n" + pick(["files:\n  - url: a.zip\n    sha512: x\n", "path: a.zip\n", ""]) + pick(["", "minimumSystemVersion: \(pick(["24.0.0", "22.1", "'26.0'"]))\n"]) + "releaseDate: '2026-01-01'\n")
}
func xml() -> String {
    func esc(_ s: String) -> String { s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;") }
    let p = pick(["sparkle", "sparkle", "sparkle", "s"])
    let items = (0..<count(0...4)).map { _ -> String in
        let v = version()
        var i = "<item><title>\(pick(["Version", chance(9) ? "a ]]> b" : "ab", "A &amp; B", "&#233;&#x41;", "<![CDATA[<b>x</b>]]>"]))</title>\n"
        if chance(2) { i += "<\(p):version>\(pick(["", " ", "\n"]))\(chance(6) ? "<![CDATA[\(v)]]>" : esc(v))\(pick(["", "\n"]))</\(p):version>" }
        if chance(2) { i += "<\(p):shortVersionString>\(esc(near(v)))</\(p):shortVersionString>" }
        if chance(3) { i += "<\(p):minimumSystemVersion>\(pick(["11.0", "15.0", "27", "26.1.0"]))</\(p):minimumSystemVersion>" }
        if chance(9) { i += "<\(p):maximumSystemVersion>\(pick(["11.0", "15.9", "27"]))</\(p):maximumSystemVersion>" }
        if chance(9) { i += "<\(p):minimumUpdateVersion>\(pick(["1", "2026", "4"]))</\(p):minimumUpdateVersion>" }
        if chance(9) { i += "<\(p):channel>\(pick(["beta", " ", ""]))</\(p):channel>" }
        if chance(9) { i += "<\(p):hardwareRequirements>\(pick(["arm64", "x86_64"]))</\(p):hardwareRequirements>" }
        if chance(5) { i += "<link>\(pick(feeds.map(esc)))</link>" }
        if chance(9) { i += "<\(p):deltas><enclosure url=\"https://a.com/d\" \(p):deltaFrom=\"1\"/></\(p):deltas>" }
        if chance(20) { i += "<version>9</version><x:version xmlns:x='http://www.andymatuschak.org/xml-namespaces/sparkle'>8</x:version>" }
        if !chance(6) { i += "<enclosure url=\(pick(["\"", "'"]).first.map { "\($0)\(esc(chance(3) ? pick(feeds) : "https://dl.example.com/a.zip?x=1&y=2").replacingOccurrences(of: "'", with: ""))\($0)" }!) length=\"12\" \(chance(2) ? "\(p):version=\"\(esc(v).replacingOccurrences(of: "\"", with: ""))\"" : "") \(chance(2) ? "\(p):shortVersionString='\(esc(near(v)))'" : "") \(chance(9) ? "\(p):os=\"\(pick(["macos", "windows", ""]))\"" : "") \(chance(20) ? "\(p):deltaFrom=\"3\"" : "") type = \"a/b\" \(chance(30) ? "length='3'" : "")/>" }
        return i + "</item>\n"
    }.joined()
    let head = pick(["<?xml version=\"1.0\" encoding=\"utf-8\"?>\n", "", "<?xml version=\"1.0\"?><!-- a note -->", "<?xml version=\"1.0\"?>\n<!DOCTYPE rss>\n", "\u{feff}<?xml version=\"1.0\"?>", chance(5) ? "<!DOCTYPE rss [<!ENTITY a \"b\">]>" : ""])
    return hurt(head + "<rss version=\"2.0\" xmlns:\(p)=\"\(chance(20) ? "http://other" : "http://www.andymatuschak.org/xml-namespaces/sparkle")\" xmlns:dc=\"http://d\"><channel><title>x</title>\(chance(9) ? "<!-- <item> -->" : "")\(items)</channel></rss>\(pick(["", "\n", " <!-- end -->"]))")
}
func loose(_ s: String) -> Bool { s.range(of: #"\\[^"\\/bfnrtu]|,\s*[\]}]|\[\s*,|[:\[,]0[0-9]"#, options: .regularExpression) != nil }
func shown(_ r: F.Release) -> String { row([r.version, r.displayVersion, r.minimumOS, r.maximumOS, r.minimumInstalledVersion, r.channel, r.hardware, r.platform, r.hasDownload ? "1" : "0"]) }
func order(_ c: ComparisonResult) -> String { ["-1", "0", "1"][c.rawValue + 1] }

let total = Int(CommandLine.arguments.dropFirst().first ?? "") ?? 1000
for n in 0..<total {
    switch n % 12 {
    case 0:
        let a = version(), b = near(a)
        out(["V", hex(a), hex(b), order(S.compare(a, b)), S.isNewer(a, than: b) ? "1" : "0", hex(S.versionCore(a)), S.isUncomparable(a) ? "1" : "0"])
    case 1:
        let l = version(), a = app(l)
        out(["R", hex(shown(a)), hex(l), hex(S.catalogRelease(l, installedVersion: a.version, installedBuild: a.buildVersion)), hex(S.installedNumber(a, against: l)), hex(S.installedNumber(a, against: l, allowCatalogHeuristics: false)), S.buildMatchesCatalog(a, catalogVersion: l) ? "1" : "0", S.cannotCompare(a, with: l) ? "1" : "0"])
    case 2:
        let apps = (0..<count(1...5)).map { _ in app() }, all = (0..<count(1...4)).map { _ in cask() }
        let news = Array(Set(all.map(\.token))).sorted().filter { _ in !chance(4) }.map { HomebrewPackageUpdate(kind: chance(9) ? .formula : .cask, name: $0, installedVersions: [], currentVersion: chance(5) ? "latest" : near(pick(apps).version), isPinned: chance(9)) }
        let i = S.PackageInventory(installed: all, apps: apps)
        let home = all.map { c in S.packageBundle(for: c, apps: apps, homeDirectory: "/Users/x").flatMap { a in apps.firstIndex(of: a) }.map(String.init) ?? "-" }
        out(["B", hex(list(apps.map(shown))), hex(list(all.map(shown))), hex(list(news.map { row([$0.id, $0.currentVersion, $0.isPinned ? "1" : "0"]) })), hex(home.joined(separator: " ")), hex(list(i.updates(outdated: news, ignoredTokens: ["vorssaint"]).map(shown)))])
    case 3:
        let apps = (0..<count(0...5)).map { _ in app() }, covered = apps.filter { _ in chance(4) }.map(\.path)
        let b = (0..<count(0...3)).map { _ in pick(["com.a.b", "com.a-b.c", "x_y"]) }, k = (0..<count(0...3)).map { _ in pick(["12", "345", chance(9) ? "x" : "6"]) }, c = pick([nil, "US", "", "DE"])
        out(["Q", hex(list(apps.map(shown))), hex(list(covered)), hex(list(b)), hex(list(k)), hex(c ?? ""), hex(list(S.appStoreCandidates(apps: apps, coveredPaths: Set(covered)).map(shown))), hex(list(S.onlineCatalogCandidates(apps: apps, coveredPaths: Set(covered)).map(shown))), hex(S.storeLookupURL(bundleIDs: b, country: c)?.absoluteString ?? ""), hex(S.storeIDLookupURL(ids: k, country: c)?.absoluteString ?? "")])
    case 4:
        let apps = (0..<count(1...3)).map { _ in app() }, os = pick(oses), byName = chance(2)
        var one: [String: Any] = [:]
        // One answer per app, since a dictionary gives twins in no fixed order.
        for (i, id) in ids.dropLast().enumerated() where !chance(3) { one["\(i)"] = maybe(["deviceFamilies": maybe(pick([["mac"], ["iphone", "mac"], ["iphone"]])), "bundleId": maybe(id), "minimumOSVersion": maybe(pick(["11.0", "26.5"])), "url": maybe("https://apps.apple.com/\(i)"), "offers": maybe((0..<count(0...3)).map { _ in ["assets": maybe([["flavor": pick(["macSoftware", "iosSoftware"])]]), "version": maybe(["display": maybe(near(pick(apps).version))])] })] as [String: Any], 60) }
        let many = (0..<count(0...4)).map { _ in ["kind": maybe(pick(["mac-software", "mac-software", "software"])), "bundleId": maybe(pick(ids)), "version": maybe(near(pick(apps).version)), "minimumOsVersion": maybe(pick(["11.0", "26.5"])), "trackViewUrl": maybe("https://apps.apple.com/x")] }
        let s = hurt(json(["results": maybe(byName ? many as Any : one, 60)]))
        if loose(s) { continue }
        let r = byName ? S.storeLookupResponse(Data(s.utf8), statusCode: 200) : S.storeMetadataResponse(Data(s.utf8), statusCode: 200)
        out(["L", byName ? "1" : "0", hex(s), hex(os), hex(list(apps.map(shown))), hex(list(r.values.map { row([$0.bundleID, $0.version, $0.minimumOSVersion ?? "", $0.page ?? ""]) }.sorted())), hex(list(S.appStoreUpdates(apps: apps, storeVersions: r, operatingSystemVersion: os).map(shown)))])
    case 5:
        let s = catalogText()
        // Escapes that JSON does not have and commas before a bracket, which Foundation lets through.
        if loose(s) { continue }
        out(["C", hex(s), S.parseOnlineCatalog(Data(s.utf8)).map { hex(list($0.map(shown))) } ?? "none"])
    case 6:
        var all: [S.CatalogEntry] = (0..<count(1...5)).map { _ in S.CatalogEntry(token: pick(["zed", "paper", "vorssaint", "x"]), version: version(), appNames: (0..<count(0...2)).map { _ in pick(names) + ".app" }.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }, bundleIDs: Array(Set((0..<count(0...2)).map { _ in pick(Array(ids.prefix(6))) })).sorted(), minimumOSVersions: chance(3) ? [pick(["11", "15.6", "26"])] : [], exactOSVersions: chance(6) ? [pick(["15", "26", "15.6.1"])] : [], hasUnsupportedOSConstraint: chance(20)) }
        if !real.isEmpty { all += (0..<2).map { _ in pick(real) } }
        var apps = (0..<count(1...5)).map { _ in app(pick(all).version) }
        for i in apps.indices where chance(2) { let e = pick(all); apps[i] = S.InstalledApp(name: apps[i].name, bundleID: e.bundleIDs.first ?? apps[i].bundleID, path: "/Applications/" + (e.appNames.first ?? "q.app") , version: near(e.version), isFromAppStore: false, buildVersion: near(e.version)) }
        let os = pick(oses), f = S.onlineCatalogFindings(apps: apps, catalog: all, operatingSystemVersion: os, ignoredTokens: ["vorssaint"])
        out(["F", hex(list(apps.map(shown))), hex(list(all.map(shown))), hex(os), hex(list(f.items.map(shown))), hex(list(f.checkedPaths.sorted())), hex(list(f.uncomparableApps.map(shown)))])
    case 7:
        let u = pick(feeds), y = chance(9) ? "" : yaml()
        let f = F.feed(info: chance(2) ? ["SUFeedURL": u] : [:], configuration: nil), g = F.feed(info: [:], configuration: y)
        _ = f
        out(["U", hex(u), hex(y), F.publicURL(u) == nil ? "0" : "1", g.map { hex($0.url.absoluteString) + ($0.format == .manifest ? " flat" : "") } ?? "none"])
    case 8, 9:
        let flat = n % 12 == 9 && chance(2), s = flat ? manifest() : xml()
        let r = F.releases(data: Data(s.utf8), format: flat ? .manifest : .appcast)
        let a = app(r?.randomElement(using: &rng)?.version), os = pick(oses), kernel = pick(["25.1.0", "24.6.0"]), chip = pick(["arm64", "x86_64"])
        out(["X", flat ? "1" : "0", hex(s), hex(shown(a)), os, kernel, chip, r.map { hex(list($0.map(shown))) } ?? "none", r.flatMap { F.update(app: a, releases: $0, format: flat ? .manifest : .appcast, operatingSystemVersion: os, kernelVersion: kernel, architecture: chip) }.map { hex(shown($0)) } ?? "none", hex(F.comparableInstalledVersion(a, format: flat ? .manifest : .appcast) ?? "")])
    case 10:
        let one: () -> [String: Any] = { var o: [String: Any] = ["bundleID": maybe(pick(ids + ["a/b", "a b"]), 40), "name": maybe(pick(names + ["", " "]), 40)]; if chance(2) { o["version"] = maybe(version(), 20) }; if chance(20) { o["name"] = nil }; return o }
        let raw = hurt(json((0..<count(0...3)).map { _ in one() })), rules = S.decodedRules(raw)
        if loose(raw) { continue }
        let items = (0..<count(0...4)).map { _ in let v = version(); return S.Item(id: "i\(count(0...9))", source: pick([.packageManager, .appStore, .onlineCatalog]), name: pick(names), installedVersion: v, latestVersion: rules.compactMap(\.version).randomElement(using: &rng) ?? near(v), token: chance(2) ? "zed" : nil, bundlePath: "/a", storePage: chance(2) ? "https://apps.apple.com/1" : nil, bundleID: pick(ids)) }
        let saved = S.decodedRules(S.encodedRules(rules))
        out(["K", hex(raw), hex(list(items.map(shown))), hex(list(rules.map { row([$0.bundleID, $0.name, $0.version ?? "none"]) })), saved == rules ? "1" : "0", hex(S.excludedBundleIDs(in: rules).sorted().joined(separator: ",")), hex(list(S.visibleItems(items, rules: rules).map(shown)))])
    default:
        // Names that every way of sorting agrees on, once each, since equal ones keep no fixed order.
        let items = (0..<count(0...6)).map { i in S.Item(id: "i\(count(0...9))", source: pick([.packageManager, .appStore, .onlineCatalog]), name: pick(["alpha", "Beta", "gamma", "Delta"]) + "\(i)", installedVersion: "1", latestVersion: "2", token: chance(2) ? "t\(i)" : nil, bundlePath: "/a", storePage: chance(2) ? "https://apps.apple.com/\(i)" : nil, bundleID: "b") }
        let m = S.merged(items), before = Set((0..<count(0...6)).map { _ in "i\(count(0...9))" }), known = Set((0..<count(0...9)).map { _ in "i\(count(0...9))" })
        let t = S.reconciledSelection(previous: before, knownIDs: known, items: m)
        let last = chance(5) ? 0 : Double(count(1_000_000...3_000_000)), often = pick(["off", "daily", "weekly", "x"]), now = 2_000_000.0, sent = chance(5), asked = !chance(5)
        out(["M", hex(list(items.map(shown))), hex(before.sorted().joined(separator: ",")), hex(known.sorted().joined(separator: ",")), "\(last)", often, sent ? "1" : "0", asked ? "1" : "0", hex(list(m.map(shown))), hex(m.map(\.id).filter(t.contains).joined(separator: ",")), hex(S.tokens(in: m, selection: t).joined(separator: ",")), hex(S.singleStorePage(in: m, selection: t) ?? (S.hasStoreSelection(in: m, selection: t) ? "macappstore://showUpdatesPage" : "")),
             S.nextCheckDate(lastCheck: last > 0 ? Date(timeIntervalSince1970: last) : nil, frequency: .sanitized(often), now: Date(timeIntervalSince1970: now)).map { "\(Int($0.timeIntervalSince1970))" } ?? "0", S.shouldRecheck(hasCheckedThisSession: asked, handoffPending: sent, lastCheck: last > 0 ? Date(timeIntervalSince1970: last) : nil, now: Date(timeIntervalSince1970: now)) ? "1" : "0"])
    }
}
