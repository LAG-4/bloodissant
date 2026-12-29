// Random window lists and Spaces settings with Vorssaint's answers about quitting an app and keeping the order. See oracle/run.sh.
import ApplicationServices
import Foundation

enum SwitcherSupport { static func describesWindow(role: String?, bundleIdentifier: String?) -> Bool { role == "AXWindow" } }
enum Defaults { static let mandatoryAutoQuitExceptionBundleIDs = ["com.apple.finder", "com.apple.mobilephone"], phoneBundleIdentifier = "com.apple.mobilephone" }
enum SpaceHopSupport { static func isParkedOnHiddenSpace(windowSpaces: [UInt64], visibleSpaces: Set<UInt64>) -> Bool {
    guard !windowSpaces.isEmpty, !visibleSpaces.isEmpty else { return false }
    return !windowSpaces.contains { visibleSpaces.contains($0) } } }
struct Rng { var s: UInt64 = 77
    mutating func next(_ n: Int) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return Int(x % UInt64(n)) } }
var g = Rng(), out = ""
func one(_ b: Bool) -> String { b ? "1" : "0" }
func maybe(_ b: Bool?) -> String { b == nil ? "-" : one(b!) }
func list(_ v: [UInt64]?) -> String { v == nil ? "-" : v!.isEmpty ? "." : v!.map(String.init).joined(separator: ",") }
let reads: [SpacesRearrangeSetting] = [.absent, .on, .off, .unsupported, .unreadable], words = ["absent", "on", "off", "foreign", "unread"]
for i in 0..<Int(CommandLine.arguments[1])! {
    switch i % 5 {
    case 0, 1:
        var rows: [[String: Any]] = [], text = "", mini: [UInt32: Bool?] = [:], on: [UInt32: [UInt64]?] = [:]
        let owner: [pid_t: Bool] = [2: g.next(2) == 1, 3: g.next(2) == 1]
        for k in 0..<g.next(4) {
            let pid = [1, 1, 1, 2, 3][g.next(5)], id = g.next(12) == 0 ? 0 : k + 1, layer = [0, 0, 0, 3, 25, -1][g.next(6)], alpha = [1, 1, 1, 0, 0.5][g.next(5)], w = [79, 80, 300, 300][g.next(4)], h = [79, 80, 300, 300][g.next(4)], shown = g.next(3) == 0
            let m: Bool? = [false, false, false, true, nil][g.next(5)]
            let sp: [UInt64]? = [[], [1], [2], [3], [1, 2], nil][g.next(6)]
            mini[UInt32(id)] = .some(m); on[UInt32(id)] = .some(sp)
            rows.append([kCGWindowOwnerPID as String: NSNumber(value: pid), kCGWindowNumber as String: NSNumber(value: id), kCGWindowLayer as String: NSNumber(value: layer), kCGWindowAlpha as String: NSNumber(value: alpha), kCGWindowBounds as String: ["Width": NSNumber(value: w), "Height": NSNumber(value: h)], kCGWindowIsOnscreen as String: NSNumber(value: shown)])
            text += " \(pid)/\(id)/\(layer)/\(alpha)/\(w)/\(h)/\(one(shown))/\(maybe(m))/\(list(sp))"
        }
        let all = g.next(2) == 1, visible: [UInt64]? = [[1], [2], [1, 3], [], nil][g.next(5)]
        let r = AutoQuitSupport.windowListHasUserWindow(rows, pid: 1, countsEverythingShown: all, processDrawsForApp: { owner[$0] ?? false }, windowIsMinimized: { mini[$0] ?? nil }, visibleSpaces: { visible.map(Set.init) }, windowSpaces: { on[$0] ?? nil })
        out += "rows \(one(all)) \(one(owner[2]!)) \(one(owner[3]!)) \(list(visible)) \(one(r))\(text)\n"
    case 2:
        let m: Bool? = [false, true, nil][g.next(3)], role: String? = ["AXWindow", "AXGroup", nil][g.next(3)], sub: String? = ["AXStandardWindow", "AXDialog", "AXFullScreenWindow", nil][g.next(4)]
        out += "kind \(maybe(m)) \(role ?? "-") \(sub ?? "-") \(maybe(AutoQuitSupport.isStandardWindow(minimized: m, role: role, subrole: sub, ownerPID: 1, appPID: 1, bundleIdentifier: "a.b")))\n"
    case 3:
        let names = ["com.apple.finder", "com.apple.mobilephone", "a.b", "a.c", "com.parallels.winapp.x"], id = names[g.next(5)], listed = ["a.b", "com.parallels.desktop.console"].filter { _ in g.next(2) == 1 }
        out += "except \(id) \(listed.isEmpty ? "-" : listed.joined(separator: ",")) \(one(AutoQuitSupport.isExcepted(bundleIdentifier: id, bundleURL: nil, exceptions: Defaults.mandatoryAutoQuitExceptionBundleIDs + listed)))\n"
    default:
        let wanted = g.next(2) == 1, c = g.next(5), mark: String? = [nil, "absent", "on", "off"][g.next(4)]
        let wrote = (0..<(1 + g.next(3))).map { _ in reads[g.next(3)] }
        let j = SpacesOrderSupport.RestartJournal(dockPID: Int32(g.next(3)), dockRuns: g.next(2) == 1 ? .fixed : .rearranging, wrote: wrote), pid = Int32(g.next(3))
        let back = SpacesOrderSupport.RestartJournal(encoded: j.encoded)!, held = g.next(2) == 1 && back.holds(dockPID: pid, reads: reads[c])
        let s: String
        switch SpacesOrderSupport.step(wanted: wanted, current: reads[c], marker: mark, dockRuns: held ? back.dockRuns : nil) {
        case .none: s = "nothing"
        case .hold(let m): s = "hold-\(m)"
        case .remember: s = "remember"
        case .release(let r): s = "release-\(one(r))"
        case .forget: s = "forget"
        case .letGo: s = "let-go"
        case .restart: s = "restart"
        }
        out += "order \(one(wanted)) \(words[c]) \(mark ?? "-") \(pid) \(one(back.holds(dockPID: pid, reads: reads[c]))) \(one(held)) \(s) \(j.encoded)\n"
    }
}
print(out, terminator: "")
