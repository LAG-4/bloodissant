// Random runs of the brightness steps, the unlock count, media keys and new file names, as Vorssaint works them out.
import CoreGraphics
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 61)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
func b(_ d: Double) -> UInt64 { d.bitPattern }
var out = ""
let models = ["Mac16,12", "Mac16,1", "MacBookPro18,3", "Mac14,10", "Mac15,3", "Mac17,9", "Mac99,1", "", "Mac14,1"]
let names = ["Built-in Retina Display", "Liquid Retina XDR", "xdr", "Studio Display"]
var shown = 1.0, dark = 0
var unlock = CleaningUnlockCounter(requiredKeyCode: 53, threshold: 5, pressWindow: 6)
var now: UInt64 = 1_000_000_000
var model = models[0], level = 1.0, potential = 16.0, granted = 1.0
for i in 0..<Int(CommandLine.arguments[1])! {
    switch i % 4 {
    case 0:
        if g.next() % 60 == 0 { shown = 1; dark = 0; model = pick(models); level = pick([0, 0.1, 0.5, 1, 1.3, -0.2, Double(g.next() % 101) / 100]); potential = pick([1, 1.05, 2, 16, 16]); out += "R\n" }
        if g.next() % 4 == 0 { granted = pick([1, 1, 1.04, 1.05, 1.06, 1.2, 2.5, 3.3, 1 + Double(g.next() % 3000) / 1000]) }
        let jump = g.next() % 40 == 0
        let p = ExtraBrightnessSupport.panelReference(model: model)
        let engaged = granted > ExtraBrightnessSupport.headroomThreshold
        dark = engaged ? 0 : dark + 1
        let f = ExtraBrightnessSupport.renderFactor(level: level, currentEDR: granted, potentialEDR: potential, reference: p)
        if jump { shown = f } else { shown = ExtraBrightnessSupport.rampedFactor(previous: shown, target: ExtraBrightnessSupport.gracedTarget(instantaneous: f, previous: shown, engaged: engaged, disengagedTicks: dark)) }
        let name = pick(names), most = pick([2.0, 2.05, 2.06, 1])
        out += "B \(hex(model)) \(b(level)) \(b(granted)) \(b(potential)) \(jump ? 1 : 0) \(b(f)) \(b(shown)) \(hex(name)) \(b(most)) \(ExtraBrightnessSupport.isSupportedPanel(model: model, localizedName: name, potentialEDR: most) ? 1 : 0)\n"
    case 1:
        now += pick([200_000_000, 200_000_000, 200_000_000, 5_999_999_000, 6_000_001_000, 7_000_000_000, 1])
        let code: Int64 = g.next() % 12 == 0 ? 12 : 53, again = g.next() % 10 == 0
        let done = unlock.registerKeyDown(code: code, time: Double(now) / 1e9, isRepeat: again)
        out += "U \(now) \(code) \(again ? 1 : 0) \(unlock.progress) \(done ? 1 : 0)\n"
        if done { unlock.reset(); out += "F\n" }
    case 2:
        let sub = pick([8, 8, 8, 1, 7]), data = Int(pick([15, 16, 17, 18, 19, 20, 21, 0]) << 16 | pick([10, 10, 11, 0]) << 8 | Int(g.next() % 4 == 0 ? 1 : 0))
        let hit = MusicLaunchSupport.isMusicLaunchTrigger(subtype: sub, data1: data)
        let since = pick([0, 0.5, 2, 2.001, 5, -1, Double(g.next() % 4000) / 1000]), idle = pick([0, 0.5, 1, 2, 9, Double(g.next() % 4000) / 1000])
        out += "M \(sub) \(data) \(hit ? Int(MusicLaunchSupport.keyCode(data1: data)) : -1) \(b(since)) \(b(idle)) \(MusicLaunchSupport.shouldBlockLaunch(now: 1000 + since, lastTriggerAt: 1000, secondsSinceUserGesture: idle) == (since >= 0 && since <= 2 && idle > since) ? (MusicLaunchSupport.shouldBlockLaunch(now: since, lastTriggerAt: 0, secondsSinceUserGesture: idle) ? 1 : 0) : 2)\n"
    default:
        func part(_ n: Int) -> String { (0..<Int(g.next() % UInt64(n))).map { _ in pick(["a", "b", "é", "文", " ", ".", ".", "/", ":", "\u{7}", "\u{85}", "\u{a0}", "\u{200b}", "\u{3000}", "\u{feff}", "\u{2029}", "x1"]) }.joined() }
        let kind = g.next() % 3 == 0 ? pick(["txt", "docx", "key"]) : nil
        var item = FinderNewFileItem(title: g.next() % 9 == 0 ? String(repeating: "é", count: pick([60, 61])) : part(5), filename: g.next() % 9 == 0 ? String(repeating: "n", count: pick([216, 217, 220, 221])) : pick(["Untitled", part(5), part(3)]), suffix: pick(["txt", ".log", part(4), "", "..a", "a."]))
        item.builtIn = kind.flatMap(FinderNewFileKind.init)
        out += "N \(hex(item.title)) \(hex(item.filename)) \(hex(item.suffix)) \(kind ?? "-") \(item.normalized.map { "\($0.canDelete ? "own" : $0.id.uuidString) \(hex($0.title)) \(hex($0.outputName))" } ?? "-")\n"
    }
}
print(out, terminator: "")
