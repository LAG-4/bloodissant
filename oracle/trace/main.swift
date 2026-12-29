// Random names, identifiers and lists of installed apps, put to the cleaner's and the uninstaller's rules.
import Foundation

struct Strings { // Only named by code this check never runs.
    let uninstallerRefusedNotApp = "", uninstallerRefusedSystemFormat = "", uninstallerRefusedSharedFormat = "", uninstallerRefusedNestedFormat = "", uninstallerRefusedSelfFormat = "", uninstallerRefusedLinkFormat = "", uninstallerRefusedUnidentifiedFormat = "", uninstallerTrashUnavailable = "", tabAdvanced = ""
}
enum InstalledApps {
    struct InstalledApp { let id: String; let url: URL; let isSystem: Bool }
    static func isSystemApplication(at url: URL) -> Bool { false }
    static func installedApplications() -> [InstalledApp] { [] }
}
struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 91)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func one(_ n: UInt64) -> Bool { g.next() % n == 0 }
func flag(_ b: Bool) -> String { b ? "1" : "0" }

let tops = ["com", "org", "io", "net", "me", "Com", "co"], makers = ["maker", "Maker", "apple", "vorssaint", "github", "sourceforge", "segment", "segmentfault", "google", "sparkle-project", "battle", "a1", "7"]
let things = ["Editor", "Arcsine", "editor", "editor2", "App", "app", "helper", "keystone", "Photo Tool", "Service", "Sound_Kit", "log", "plist", "3", "pro", "ab", "Wörks", "データ", "agent-x", "developer", "is", "workflow"]
let teams = ["ABCDE12345", "9XY8ZW7VU6", "abcde12345", "ABCDE1234", "AAAAAAAAAA"], uuids = ["0A1B2C3D-0000-4000-8000-ABCDEFabcdef", "0A1B2C3D-0000-4000-8000-ABCDEFabcde", "0a1b2c3d-1111-2222-3333-444455556666"]
let ends = [".plist", ".log", ".savedState", ".SAVEDSTATE", ".binarycookies", ".app", ".vst3", ".vst", ".sfl2", ".bundle", ".localized", ".component", ".bom", ".service", ".txt", ".framework"]
let titles = ["Editor", "Arcs", "Photo Tool", "Photo Tool 3", "Photo Tool 3.2.1", "Sound Kit Beta", "Sound Kit developer edition", "Sound Kit technology preview", "Editor.app", " Editor 2.app ", "Mac", "Wörks CANARY", "データ", "ab", "A/B", "cash$app", "x..y", "Editor 2 beta", "Editor beta 2", "Editor2", "Beta", "3.1", "Tool  1.2 ", "Tool 1.", "Tool .5", "Release RC", "Dev Kit", "Editor  LTS", "Editor-X 11", "Editor 1..2"]
let plain = ["Homebrew", "pip", "google", "ms-playwright", "ms-playwright-go", "CloudKit", "coreaudiod", "com.apple.dock", "com.apple.Maps", "com.spotify.client", "com.spotify.clientx", "com.paceap.eden", "Battle.net", "a1.io", "net.battle", "yarn", "x.localized", "Crash Reporter", "..", ".hidden", "a/b", "", ".", "a..b", "com.", "MCXTools.log"]
func id() -> String {
    if one(12) { return pick(["com.apple", "com.apple.TextEdit", "vorss.thing", "com.google.softwareupdate", "org.cups.printer", "io.sentry", "com.vorssaint.app"]) }
    var p = [pick(tops), pick(makers)]
    for _ in 0..<Int(g.next() % 3) { p.append(pick(things).replacingOccurrences(of: " ", with: "")) }
    return p.joined(separator: ".")
}
func entry(_ ids: [String], _ names: [String]) -> String {
    var s: String
    switch g.next() % 8 {
    case 0: s = pick(plain)
    case 1: s = pick(names.isEmpty ? titles : names)
    case 2: s = pick(things) + pick(["", " Data", "2", "_2026-01-31-101010", "-2026-01-31", "_host", "-x"])
    case 3, 4: s = pick(ids.isEmpty ? [id()] : ids) + pick(["", ".helper", ".Updater", "2", "_2026-01-31", "." + pick(uuids)])
    case 5: s = pick(teams) + "." + pick(ids.isEmpty ? [id()] : ids)
    case 6: s = pick(["group.", "systemgroup.", "Group."]) + pick([id(), pick(teams) + "." + id()])
    default: s = id()
    }
    if one(3) { s += pick(ends) }
    if one(10) { s = s.uppercased() }
    if one(14) { s = s.lowercased() }
    return s
}
func some(_ n: UInt64, _ make: () -> String) -> [String] { (0..<g.next() % (n + 1)).map { _ in make() } }
func list(_ a: [String]) -> String { a.isEmpty ? "-" : a.joined(separator: "|") }
func show(_ m: UninstallerSupport.LeftoverMatch) -> String { switch m { case .none: "no"; case .exact: "exact"; case .related: "related" } }
var out = ""
func line(_ f: [String]) { out += f.joined(separator: "\t") + "\n" }

let home = "/Users/someone"
for f in UninstallerSupport.searchFolders(home: URL(fileURLWithPath: home), darwinCache: URL(fileURLWithPath: "/private/var/c"), darwinTemp: URL(fileURLWithPath: "/private/var/t")) {
    line(["F", f.url.path, "\(f.kind)", "\(f.extraChildDepth)", flag(f.crashReporter), flag(f.readsContainerMetadata), flag(f.allowsNameMatches), flag(f.requiresSignedGroup)])
}
for p in CleanerPolicy.developerJunkPaths { line(["X", p, flag(CleanerPolicy.precheckDeveloperPath(p, xcodeRunning: false))]) }
let day = ISO8601DateFormatter().date(from: "2026-03-09T12:00:00Z")!, utc = TimeZone(identifier: "UTC")!
var halves = Set<String>()
for l in Locale.availableIdentifiers { let f = DateFormatter(); f.locale = Locale(identifier: l); for s in [f.amSymbol, f.pmSymbol] { if let s { halves.insert(CleanerSupport.comparableDayPeriod(s)) } } }
halves.remove("")
line(["D"] + halves.sorted())

for i in 0..<Int(CommandLine.arguments[1])! {
    switch i % 8 {
    case 0, 1:
        let plugins = one(2) ? [] : some(3, id).map { $0.lowercased() }, n = entry(plugins, [])
        line(["A", n, list(plugins), flag(CleanerSupport.looksLikeBundleID(n)), flag(CleanerSupport.isProtectedBundleID(n)), flag(CleanerSupport.isTeamIdentifier(n)), CleanerSupport.bundleIDCandidate(fromEntryName: n) ?? "-", flag(CleanerSupport.hasSharedContainerWrapper(n)), flag(CleanerSupport.isAttributableBundleID(n)), flag(CleanerSupport.containsUUIDComponent(n)), flag(CleanerPolicy.isExcludedCacheEntry(n, audioPluginIDs: Set(plugins))), flag(CleanerPolicy.precheckCacheEntry(n, audioPluginIDs: Set(plugins)))])
    case 2:
        let apps = some(4, id).map { $0.lowercased() }, s = Set(apps), c = one(3) ? pick(plain) : entry(apps, [])
        line(["O", c, list(apps), flag(CleanerSupport.isOwned(candidate: c, byInstalled: s)), flag(CleanerSupport.sharesVendorNamespace(candidate: c, withInstalled: s)), flag(CleanerSupport.isOwnedSupportDomain(c, byInstalled: s))])
    case 3, 4, 5:
        let ids = [id()] + some(2, id), names = some(3, { pick(titles) }), t = some(2, { pick(teams) }), groups = some(2, { pick(["group.", ""]) + pick(teams) + "." + pick(ids) })
        let shown = UninstallerSupport.displayNames(localizedName: names.first ?? "", fileName: names.last ?? "", bundleName: nil, bundleDisplayName: names.dropFirst().first)
        let w = UninstallerSupport.identity(primaryBundleID: ids[0], bundleIDs: Set(ids), displayNames: shown, teamIDs: Set(t), groupIDs: Set(groups))
        let n = one(9) && !groups.isEmpty ? pick(groups) + pick(["", ".plist"]) : entry(ids, names), crash = one(3)
        let path = pick(["/Library/Group Containers/", "/Library/Containers/", "/Library/Caches/", "/Library/Extensions/"]) + "x"
        line(["M", n, list(ids), list([names.first ?? "", names.last ?? "", names.dropFirst().first ?? ""]), list(t), list(groups), flag(crash), list(w.nameTokens.sorted()), show(UninstallerSupport.leftoverMatch(n, identity: w, crashReporter: crash)), show(UninstallerSupport.containerMetadataMatches(n, identity: w)), UninstallerSupport.leftoverSpotlightExpression(identity: w) ?? "-", path, show(UninstallerSupport.leftoverMatch(n, identity: UninstallerSupport.spotlightIdentity(for: path, identity: w)))])
    case 6:
        let base = pick(["Screenshot ", "Captura de pantalla ", "shot"]) + pick(["2026-03-09", "2026-03-09", "2026-03-08"]) + pick([" at ", " a las ", ""])
        let half = pick(["", "", " AM", "\u{202F}PM", " p. m.", "\u{00A0}a.m.", " copy", " ui", "!", "a", " 午後"])
        let n = base + pick(["2.13.20", "14.13.20", "12.00.00", "0.01.02", "114.13.20", "4.1.20", "14.13.2", "1.14.13.20"]) + half + pick(["", "", " (2)", "(13)", " (a)", " ()", "  (1)", " (2) (3)"]) + pick([".png", ".png", ".jpg", "", ".heic"])
        let now = 1_800_000_000.0, made = now - Double(g.next() % 60) * 86400, changed = one(3) ? nil : made + Double(g.next() % 20) * 86400, opened = one(2) ? nil : made + Double(g.next() % 40) * 86400, days = pick([0, 7, 14, 30, 60])
        let where_ = pick(["", "~", "~/Shots", "/Volumes/x", "  ~/a b ", "Shots", "~other/x", "\n/t\n", "/"])
        line(["S", n, flag(CleanerSupport.screenshotKeepsDefaultName(n, created: day, timeZone: utc)), "\(Int(made))", "\(Int(changed ?? 0))", "\(Int(opened ?? 0))", "\(days)", flag(CleanerSupport.isForgottenScreenshot(created: Date(timeIntervalSince1970: made), modified: changed.map(Date.init(timeIntervalSince1970:)), lastUsed: opened.map(Date.init(timeIntervalSince1970:)), now: Date(timeIntervalSince1970: now), days: days)), where_.replacingOccurrences(of: "\n", with: "¶"), CleanerSupport.screenshotFolder(location: where_, home: home)])
    default:
        let label = one(4) ? nil : id(), programs = some(3, { pick(["/Volumes/x/y", "/Applications/A.app/x", "/usr/bin/b", "/gone"]) })
        let there = Set(["/usr/bin/b"].filter { _ in one(2) })
        let roots = ["/Users/someone/Library/Caches", "/Users/someone/Library", "/Library"]
        let p = pick(roots + ["/Users/someone/Documents", "/opt"]) + "/" + (0...g.next() % 4).map { _ in pick(["a", "b.plist", "Music", "Documents"]) }.joined(separator: "/")
        line(["L", label ?? "-", list(programs), list(programs.map { flag(!there.contains($0)) }), flag(CleanerSupport.launchPlistIsRemovableOrphan(label: label, executables: programs, executableIsConfirmedAbsent: { !there.contains($0) })), p, flag(UninstallerSupport.leftoverSpotlightPathIsAllowed(p, roots: roots.map { URL(fileURLWithPath: $0) }))])
    }
}
// Whole folders of entries, up to three deep.
func node(_ ids: [String], _ names: [String], _ deeper: Int) -> UninstallerSupport.DirListing {
    var n = entry(ids, names)
    while n.isEmpty || n.contains("/") || n.contains("{") { n = entry(ids, names) }
    let b = one(6) ? pick(ids + [id()]) : nil
    return .init(name: n, children: deeper > 0 && one(2) ? (0..<g.next() % 4).map { _ in node(ids, names, deeper - 1) } : [], bundleIdentifier: b)
}
func text(_ all: [UninstallerSupport.DirListing]) -> String { all.map { "{" + $0.name + ";" + ($0.bundleIdentifier ?? "") + ";" + text($0.children) + "}" }.joined() }
for _ in 0..<Int(CommandLine.arguments[1])! / 10 {
    let ids = [id()] + some(2, id), names = some(2, { pick(titles) }), t = some(1, { pick(teams) }), groups = some(1, { "group." + pick(ids) }), crash = one(4), deeper = Int(g.next() % 3)
    let w = UninstallerSupport.identity(primaryBundleID: ids[0], bundleIDs: Set(ids), displayNames: UninstallerSupport.displayNames(localizedName: names.first ?? "", fileName: "", bundleName: nil, bundleDisplayName: names.last), teamIDs: Set(t), groupIDs: Set(groups))
    let all = (0..<g.next() % 5).map { _ in node(ids, names, deeper) }
    let found = UninstallerSupport.leftoverHitRecords(listings: all, identity: w, extraChildDepth: deeper, crashReporter: crash)
    // Two of the same length have no order of their own in a set.
    let clear = Set(w.bundleIDs.map(\.count)).count == w.bundleIDs.count
    line(["H", list(ids), list([names.first ?? "", "", names.last ?? ""]), list(t), list(groups), flag(crash), "\(deeper)", text(all).isEmpty ? "-" : text(all), found.map { "\($0.path)=\(show($0.confidence))=\($0.bundleIdentifier ?? "")=" + (clear ? UninstallerSupport.ownerBundleID(for: ($0.path as NSString).lastPathComponent, identity: w, crashReporter: crash) ?? "" : "?") + "=" + (UninstallerSupport.matchingGroupID(($0.path as NSString).lastPathComponent, identity: w) ?? "") }.joined(separator: "|")])
}
print(out, terminator: "")
