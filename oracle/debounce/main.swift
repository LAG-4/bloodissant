// Random click and key sequences with Vorssaint's answer for each event. See oracle/run.sh.
import CoreGraphics
import Foundation

enum Defaults {
    // Same body as Vorssaint's Defaults.sanitizedKeyboardDebounceWindow.
    static func sanitizedKeyboardDebounceWindow(_ ms: Int) -> Int { (0...500).contains(ms) ? ms : 5 } }

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 7)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
var out = "", now: UInt64 = 9_000_000_000
var clicks = MouseClickDebounceState(), keys = KeyboardDebounceState()
let raws = ["", "0:0,49:80", "0:30,1:9999,2:-4,bad,3:7:8,300:5,4: 6", "2:500,2:10"]
for i in 0..<Int(CommandLine.arguments[1])! {
    // Mostly quick gaps, sometimes a long pause and, rarely, a clock that steps back.
    let gap = pick([0, 1, 4, 5, 6, 12, 24, 25, 26, 60, 140, 499, 500, 5000, 5001, 7000]) * 1_000_000 + UInt64.random(in: 0...2, using: &g)
    if g.next() % 200 == 0 { now -= 3_000_000_000 } else { now += gap }
    if i % 4000 == 0 { now += 100_000_000_000 }
    if g.next() % 2 == 0 {
        let button = Int64(pick([0, 0, 0, 1, 2, 3])), kind = Int(g.next() % 3), ms = pick([5, 25, 100])
        let drop = clicks.shouldSuppress(button: button, event: [.down, .dragged, .up][kind], timestampNanoseconds: now, config: .init(enabled: true, windowMilliseconds: ms))
        out += "C \(button) \(kind) \(now) \(ms) \(drop ? 1 : 0)\n"
    } else {
        let code = Int64(pick([0, 0, 1, 2, 3, 4, 49])), down = g.next() % 2 == 0, rep = g.next() % 12 == 0
        let raw = Int(g.next() % UInt64(raws.count)), all = pick([0, 5, 20, 500, 900])
        let config = KeyboardDebounceConfig(enabled: true, globalWindowMs: Defaults.sanitizedKeyboardDebounceWindow(all), keyWindows: KeyboardDebounceConfig.decodeKeyWindows(raws[raw]))
        let drop = keys.shouldSuppress(keyCode: code, isAutoRepeat: rep, event: down ? .keyDown : .keyUp, timestampNanoseconds: now, config: config)
        out += "K \(code) \(down ? 1 : 0) \(rep ? 1 : 0) \(now) \(all) \(raw) \(drop ? 1 : 0)\n"
    }
}
print(out, terminator: "")
