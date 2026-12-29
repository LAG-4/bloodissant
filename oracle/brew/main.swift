// Prints random cases for the Homebrew rules, with what Vorssaint makes of each.
import Foundation

struct MetricFormat { static let locale = Locale(identifier: "en_US_POSIX") }
var rng = SystemRandomNumberGenerator()
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &rng)! }
func chance(_ n: Int) -> Bool { Int.random(in: 0..<n, using: &rng) == 0 }
func hex(_ s: String) -> String { s.isEmpty ? "-" : "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
func out(_ f: [String]) { print(f.joined(separator: "\t")) }
func list(_ a: [String]) -> String { a.joined(separator: "\u{1}") }

let tokens = ["wget", "git", "node", "python@3.12", "google-chrome", "local.send", "a", "x264", "lib_ab", "gtk+3", "owner/tap/tool", "other/tap/wget", "zed", "b2", "c++"]
let bad = ["", "-x", "a b", "../x", "a..b", "a//b", "é", "/abs", "a;rm", "a\nb", "_x", "a/", "@a"]
func token() -> String { chance(9) ? pick(bad) : pick(tokens) }
let paths = ["/Applications/Zed.app", "/Applications/Google Chrome.app", "/Applications/../Applications/Zed.app", "/Users/x/Applications/Zed.app", "/Applications/Sub/Zed.app/", "Zed.app", "Google Chrome.app", "tool", "/usr/local/bin/tool", "sub/Zed.app", "/Applications//Zed.app"]
func any() -> Any { pick([1 as Any, "s", true, NSNull(), [1], ["a": 1], 2.5]) }
func maybe(_ v: @autoclosure () -> Any, _ odd: Int = 14) -> Any? { chance(odd) ? (chance(2) ? nil : any()) : v() }
func object(_ pairs: [(String, Any?)]) -> [String: Any] {
    var o: [String: Any] = [:]
    for (k, v) in pairs { if let v { o[k] = v } }
    return o
}
func version() -> String { pick(["1.0", "2.3.1", "153.0.8010.53", "", "1.0_2"]) }
func formula() -> [String: Any] {
    let n = token()
    let deps: () -> Any = { (0..<Int.random(in: 0...3, using: &rng)).map { _ in object([("full_name", maybe(token())), ("version", "1")]) } }
    let installs: () -> Any = { (0..<pick([0, 1, 1, 1, 2])).map { _ in object([("version", maybe(version())), ("installed_on_request", maybe(chance(2), 6)), ("runtime_dependencies", maybe(deps()))]) } }
    return object([("name", maybe(n, 30)), ("full_name", maybe(chance(5) ? token() : n)), ("desc", maybe(pick(["A tool", "Ünï \"q\"", ""]))), ("homepage", maybe("https://x.org")),
                   ("versions", maybe(object([("stable", maybe(version()))]))), ("installed", maybe(installs()))])
}
func cask() -> [String: Any] {
    let app: () -> Any = {
        var list: [Any] = [pick(paths)]
        if chance(4) { list.append(object([("target", maybe(pick(paths)))])) }
        if chance(9) { list.append(pick(paths)) }
        return object([("app", maybe(list)), ("target", chance(2) ? pick(paths) : nil)])
    }
    let artifacts: () -> Any = { (0..<Int.random(in: 0...3, using: &rng)).map { _ in chance(3) ? object([("zap", [["trash": "~/x"]])]) : app() as! [String: Any] } as [Any] }
    let names: () -> Any = { (0..<pick([0, 1, 1, 2])).map { _ in pick(["Zed", "Google Chrome", "", "abc"]) } }
    let odd = 60
    return object([("token", maybe(chance(8) ? token() : pick(tokens), odd)), ("name", maybe(names())), ("desc", maybe("App")), ("version", maybe(version())), ("installed", chance(40) ? maybe("") : "1.\(Int.random(in: 0...9, using: &rng))"),
                   ("homepage", maybe("https://y.org")), ("depends_on", maybe(object([("formula", maybe((0..<2).map { _ in token() }))]))), ("artifacts", maybe(artifacts(), odd))])
}
func json(_ o: Any) -> String { String(data: try! JSONSerialization.data(withJSONObject: o, options: chance(2) ? [.prettyPrinted] : []), encoding: .utf8)! }
func wrapped(_ s: String) -> String {
    switch Int.random(in: 0..<8, using: &rng) {
    case 0: return "Warning: something {odd} happened\n" + s
    case 1: return "Warning: {\"a\": \"}\"}\n" + s + "\nmore }"
    case 2: return String(s.dropLast(Int.random(in: 1...20, using: &rng)))
    case 3: return "==> \"quoted\n" + s
    case 4: return "  " + s + "\n"
    default: return s
    }
}
func shown(_ p: HomebrewPackage) -> String {
    [p.kind.rawValue, p.name, p.displayName, p.desc ?? "", p.installedVersion ?? "", p.stableVersion ?? "", p.homepage ?? "", p.installedOnRequest.map { $0 ? "1" : "0" } ?? "?", p.requires.joined(separator: ","), p.update?.currentVersion ?? "", p.update?.isPinned == true ? "1" : "0"].joined(separator: "\u{2}")
}
let lines = ["==> Downloading https://ghcr.io/v2/x", "######                 12.5%", "############ 100.0%", "#=#=#", "$ brew upgrade", "", "   ", "==> -> Pouring wget.bottle.tar.gz", "\u{1b}[34m==>\u{1b}[0m \u{1b}[1mInstalling zed\u{1b}[0m", "Error: It seems there is already an App at '/Applications/Zed.app'.", "sudo: a terminal is required to read the password", "Password:", "a password is required", "PASSWORD IS REQUIRED here", "from untrusted tap /x", "from untrusted tap a/", "==> Caveats", "🍺  /opt/homebrew/Cellar/wget/1.0: 90 files, 4MB", "Already up-to-date.", "Updated 2 taps", "==> Upgrading 1 outdated package:", "zed 1.0 -> 1.1", "==> Uninstalling Cask zed", "==> Purging files", "==> Running `brew cleanup`...", "1234%", "1.2.3%", "99.99999% done", "7%8%", ".5%", "%", "Refusing to load formula x from untrusted tap owner/repo.", "from untrusted tap a/b/c", "from untrusted tap nothing", "from untrusted tap ../x", "Administrator privileges are needed", "==> Moving App 'Zed.app'", "zed was successfully installed!", "\u{1b}[31", "ünïcode → line", "--> odd", "==>==> twice", "1 2 3 a"]
func output() -> String {
    var s = ""
    for _ in 0..<Int.random(in: 0...6, using: &rng) { s += pick(lines) + pick(["\n", "\n", "\r\n", "\r", "\u{2028}", "\u{b}"]) }
    return s
}
func phase(_ p: HomebrewOperationPhase?) -> String {
    switch p { case nil: "-"; case .preparing: "preparing"; case .downloading: "downloading"; case .installing: "installing"; case .uninstalling: "removing"; case .upgrading: "updating"; case .finalizing: "finishing"; case .refreshing: "refreshing" }
}
let shells = ["/bin/zsh", "/bin/bash", "/opt/homebrew/bin/fish", "/bin/tcsh", "/bin/csh", "", "/bin/sh", "/odd path/zsh"]
let brews = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew", "/odd path/it's/brew"]

let total = Int(CommandLine.arguments.dropFirst().first ?? "") ?? 1000
for n in 0..<total {
    switch n % 11 {
    case 10:
        let k: HomebrewPackageKind = chance(2) ? .cask : .formula
        let names = (0..<Int.random(in: 1...4, using: &rng)).map { _ in chance(3) ? pick(["", "-x", "a b", "/x", "../x", "x;y"]) : token() }.filter { !$0.contains(" ") || $0 == "a b" }
        let one = names.first { HomebrewCommandBuilder.isValidToken($0) } ?? "x"
        let p = HomebrewPackage(kind: k, name: one, displayName: one, desc: nil, installedVersion: "1", stableVersion: nil, homepage: nil), b = "/b"
        typealias B = HomebrewCommandBuilder
        let all: [HomebrewCommand] = [B.installed(brewPath: b), B.outdated(brewPath: b), B.outdatedCasksIncludingSelfUpdating(brewPath: b), B.update(brewPath: b), B.upgradeAll(brewPath: b), B.search(brewPath: b, kind: k, query: one), B.details(brewPath: b, package: p), B.trustTap(brewPath: b, tap: one), B.install(brewPath: b, package: p), B.uninstall(brewPath: b, package: p), B.upgrade(brewPath: b, package: p)]
        out(["A", k == .cask ? "1" : "0", hex(one), hex(list(names)), hex(list(all.map { $0.arguments.joined(separator: " ") })), hex((B.upgradeCasks(brewPath: b, tokens: names)?.arguments ?? []).joined(separator: " "))])
    case 0:
        let t = chance(2) ? token() : token() + pick(["", "-", "/", ".", " ", "é"]) + token()
        out(["T", hex(t), HomebrewCommandBuilder.isValidToken(t) ? "1" : "0", hex(HomebrewCommandBuilder.shellQuote(t))])
    case 1:
        let s = wrapped(json(chance(30) ? any2() : object([("formulae", maybe((0..<Int.random(in: 0...3, using: &rng)).map { _ in formula() }, 20)), ("casks", maybe((0..<Int.random(in: 0...3, using: &rng)).map { _ in cask() }, 20))])))
        let r = (try? HomebrewParser.parseInfoCommandOutput(s)).map { list($0.map(shown).sorted()) }
        out(["I", hex(s), r.map(hex) ?? "none"])
    case 2:
        let s = wrapped(json(object([("casks", maybe((0..<Int.random(in: 0...3, using: &rng)).map { _ in cask() }, 40)), ("formulae", [])])))
        let path = pick(paths)
        guard let k = try? HomebrewParser.parseInstalledCaskRecords(s) else { out(["O", hex(s), hex(path), "none"]); continue }
        let o: String
        switch HomebrewOwnershipSupport.packageManagingApplication(atPath: "/Applications/" + (path.hasPrefix("/") ? "../" + path.dropFirst() : path), installed: k) {
        case .success(nil): o = "nobody"
        case let .success(p?): o = "by " + p.name + " " + p.displayName + " " + (p.installedVersion ?? "")
        case .failure: o = "unsure"
        }
        out(["O", hex(s), hex("/Applications/" + (path.hasPrefix("/") ? "../" + path.dropFirst() : path)), hex(list(k.map { [$0.token, $0.displayName, $0.installedVersion ?? "", $0.appFileNames.joined(separator: ","), $0.appPaths.joined(separator: ",")].joined(separator: "\u{2}") })), hex(o)])
    case 3:
        let item: () -> [String: Any] = { object([(pick(["name", "token"]), maybe(token())), ("current_version", maybe(version())), ("installed_versions", maybe((0..<2).map { _ in version() })), ("pinned", maybe(chance(2), 5))]) }
        let s = wrapped(json(object([("formulae", maybe((0..<Int.random(in: 0...2, using: &rng)).map { _ in item() })), ("casks", maybe((0..<Int.random(in: 0...2, using: &rng)).map { _ in item() }))])))
        // The same package twice stops Vorssaint, so those are left out.
        let r = twice(s) ? nil : (try? HomebrewParser.parseOutdatedCommandOutput(s)).map { list($0.values.map { [$0.id, $0.currentVersion, $0.installedText, $0.isPinned ? "1" : "0"].joined(separator: "\u{2}") }.sorted()) }
        if twice(s) { continue }
        out(["N", hex(s), r.map(hex) ?? "none"])
    case 4:
        // Names of plain letters and digits, which every way of sorting puts in the same order.
        let count = Int.random(in: 1...9, using: &rng)
        let names = (0..<count).map { chance(6) ? "tap/x/p\($0)" : "p\($0)" }
        let said = !chance(12)
        let all = (0..<count).map { i -> HomebrewPackage in
            var p = HomebrewPackage(kind: chance(5) ? .cask : .formula, name: names[i], displayName: names[i], desc: nil, installedVersion: "1", stableVersion: nil, homepage: nil)
            p.installedOnRequest = said ? pick([true, false, false, nil]) : nil
            p.requires = (0..<Int.random(in: 0...3, using: &rng)).map { _ in chance(3) ? (pick(names) as NSString).lastPathComponent : pick(names + ["gone"]) }
            if chance(5) { p.update = HomebrewPackageUpdate(kind: p.kind, name: p.name, installedVersions: [], currentVersion: "2", isPinned: false) }
            return p
        }
        let visible = all.filter { _ in !chance(4) }
        let f = HomebrewDependencyGraph.fold(visible, installed: all)
        out(["G", hex(list(all.map(shown))), visible.map(\.name).joined(separator: ","), "=" + f.rows.map(\.name).joined(separator: ","), "=" + f.rows.map { (f.dependencies[$0.id] ?? []).map(\.name).joined(separator: "+") }.joined(separator: ","), "=" + f.orphans.map(\.name).joined(separator: ",")])
    case 5, 6:
        let s = output(), action = pick(["install", "uninstall", "upgrade", "upgrade-all", "update"])
        let a: HomebrewOperation.Action = ["install": .install, "uninstall": .uninstall, "upgrade": .upgrade, "upgrade-all": .upgradeAll, "update": .updateHomebrew][action]!
        out(["P", hex(s), action, HomebrewProgressParser.progressFraction(in: s).map { "\($0.bitPattern)" } ?? "-", phase(HomebrewProgressParser.phase(in: s, action: a)), HomebrewProgressParser.activity(in: s).map(hex) ?? "none", hex(HomebrewProgressParser.visibleError(from: s)), HomebrewCommandBuilder.needsTerminalFallback(output: s) ? "1" : "0", HomebrewCommandBuilder.untrustedTapName(fromOutput: s) ?? "-"])
    case 7:
        let brew = pick(brews), shell = pick(shells), home = pick(["/Users/x", "/Users/it's me"])
        out(["S", hex(brew), hex(shell), hex(home), hex(HomebrewTerminalScript.contents(command: HomebrewCommandBuilder.shellCommand(HomebrewCommand(executable: brew, arguments: ["upgrade", token()])) , shellPath: shell).replacingOccurrences(of: "x", with: "x")), hex(list(HomebrewCommandBuilder.shellProfilePathsToCheck(homeDirectory: home, shellPath: shell))), hex(HomebrewCommandBuilder.shellConfigCommand(brewPath: brew, homeDirectory: home, shellPath: shell))])
    case 8:
        let isCask = chance(2), key = isCask ? "cask" : "formula"
        let amount: () -> Any = { pick(["1,234" as Any, 17, "9", "", 0, "2,000,000", NSNull()]) }
        let o: Any = chance(2)
            ? object([("items", (0..<5).map { _ in object([(key, maybe(token())), ("count", maybe(amount()))]) })])
            : object([("formulae", Dictionary((0..<4).map { _ -> (String, Any) in let t = token(); return (t, (0..<Int.random(in: 0...3, using: &rng)).map { _ in object([(key, maybe(chance(2) ? t : t + " --HEAD")), ("count", maybe(amount()))]) }) }, uniquingKeysWith: { a, _ in a }))])
        let s = json(o)
        let r = (try? HomebrewAnalytics.parse(Data(s.utf8), kind: isCask ? .cask : .formula)) ?? [:]
        let m = pick([0, 999, 1000, 1049, 1050, 9949, 9950, 9999, 10500, 999_499, 999_999, 1_000_000, 1_250_000, 9_999_999, 12_345_678, Int.random(in: 0...3_000_000, using: &rng)])
        out(["C", hex(s), isCask ? "1" : "0", "=" + r.map { "\($0.key):\($0.value.count)" }.sorted().joined(separator: ","), "\(m)", HomebrewAnalytics.compactCount(m)])
    default:
        var s = pick(["Welcome\n", "", "\(HomebrewEnvironment.dumpMarker) echoed\n"]) + (chance(8) ? "" : HomebrewEnvironment.dumpMarker)
        for _ in 0..<5 { s += pick(["HOMEBREW_X", "http_proxy", "HTTP_PROXY", "ALL_PROXY", "PATH", "1BAD", "no_proxy", "", "HOMEBREW_É", "A B"]) + pick(["=", "=", ""]) + pick(["v", "a=b", "", "two\nlines"]) + "\0" }
        let r = HomebrewEnvironment.passthrough(HomebrewEnvironment.parse(nullSeparated: Data(s.utf8)))
        let long = String(repeating: pick(["é", "ab", "→x", "🍺"]), count: Int.random(in: 0...60, using: &rng))
        out(["E", hex(s), hex(list(r.map { "\($0.key)=\($0.value)" }.sorted())), hex(long)])
    }
}
func any2() -> Any { pick([[1, 2] as Any, ["x": 1]]) }
func twice(_ s: String) -> Bool {
    var seen = Set<String>()
    guard let r = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] else {
        return s.contains("current_version")
    }
    for k in ["formulae", "casks"] { for i in r[k] as? [[String: Any]] ?? [] { if let n = (i["name"] as? String) ?? (i["token"] as? String), !seen.insert(k + n).inserted { return true } } }
    return false
}
