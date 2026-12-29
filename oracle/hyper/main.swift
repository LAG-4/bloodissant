// Random runs of the super key: the hold, what a press alone does, keyboards' tables, stored modifiers and input sources.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 73)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
var out = ""
var hold = SuperKeySupport.State()
var now: UInt64 = 1_000_000_000
let trigger = SuperKeySupport.triggerUsage
func text(_ t: [SuperKeyMapping]) -> String { t.isEmpty ? "-" : t.map { "\($0.source)>\($0.destination)" }.joined(separator: ",") }
for i in 0..<Int(CommandLine.arguments[1])! {
    switch i % 5 {
    case 0, 1, 2:
        now += pick([1_000_000, 90_000_000, 250_000_000, 499_999_999, 500_000_000, 500_000_001, 2_000_000_000])
        if g.next() % 50 == 0 { hold.reset(); out += "R\n" }
        let (name, e): (String, SuperKeySupport.Event)
        switch g.next() % 10 {
        case 0...2: let again = g.next() % 3 == 0, others = g.next() % 4 == 0
            (name, e) = ("D \(again ? 1 : 0) \(others ? 1 : 0)", .triggerDown(isRepeat: again, hasPrimaryModifiers: others, timestamp: now))
        case 3...6: (name, e) = ("U 0 0", .triggerUp(timestamp: now))
        case 7: (name, e) = ("O 0 0", .otherKey)
        case 8: (name, e) = ("M 0 0", .otherModifier)
        default: (name, e) = ("S 0 0", .sourceKey)
        }
        let act: String
        switch hold.decide(e) {
        case .swallow: act = "swallow"
        case .addModifiers: act = "add"
        case .pass: act = "pass"
        case .soloTap(let r): act = "alone00".dropLast(2) + "0\(r ? 1 : 0)"
        case .soloHold(let r): act = "alone1\(r ? 1 : 0)"
        case .interceptAndRemap: act = "fix"
        }
        let solo = pick(SuperKeySoloAction.allCases), long = g.next() % 2 == 0, again = g.next() % 2 == 0
        out += "H \(name) \(now) \(act) \(hold.isHeld ? 1 : 0) \(solo.rawValue) \(long ? 1 : 0) \(again ? 1 : 0) \(SuperKeySupport.soloEffect(action: solo, longHold: long, repeated: again).rawValue)\n"
    case 3:
        let source = pick(SuperKeySource.allCases)
        var table: [SuperKeyMapping] = []
        for _ in 0..<(g.next() % 4) {
            let m = SuperKeyMapping(source: pick(SuperKeySource.allCases.map(\.usage) + [0x700000029, source.usage]), destination: pick([trigger, trigger, 0x700000029, 0x7000000E0]))
            if !table.contains(m) { table.append(m) }
        }
        let again = g.next() % 2 == 0
        let plan: String
        switch SuperKeySupport.planPerKeyboardMappings(tables: [table], source: source, rechecking: again) {
        case .noKeyboard: plan = "none"
        case .foreignMapping: plan = "taken"
        // Vorssaint only writes a table that lacks the mapping.
        case .apply(let p): plan = p[0].needsWrite ? text(p[0].wanted) : "same"
        }
        out += "T \(source.rawValue) \(again ? 1 : 0) \(text(table)) \(plan) \(text(SuperKeySupport.mappings(enablingSuperKey: false, existing: table, source: source, ownedSource: source)))\n"
    default:
        let stored = pick(["control", "option", "shift", "command", "shift+command", "command+shift", "control+option+shift+command", "", "Shift", "shift+shift", "control+", "fn", "option+control"])
        let m = SuperKeySupport.modifiers(from: stored)
        let ids = (0..<(g.next() % 5)).map { _ in pick(["a", "b", "c", "d"]) }, current = pick(["a", "b", "c", "x"])
        out += "S \(stored.isEmpty ? "-" : stored) \(m.cgFlags.rawValue) \(SuperKeySupport.storageValue(for: m)) \(current) \(ids.isEmpty ? "-" : ids.joined(separator: ",")) \(SuperKeySupport.nextInputSourceID(currentID: current, enabledIDs: ids) ?? "-") \(SuperKeySource.sanitized(stored).rawValue)\n"
    }
}
print(out, terminator: "")
