// Random wheel tilts, Space drags and Dock clicks with Vorssaint's answers. See oracle/run.sh.
import CoreGraphics
import Foundation

enum MouseAppExceptionSupport { struct Window { let processID: pid_t, layer: Int, alpha: Double, frame: CGRect } }
struct Rng { var s: UInt64 = 31
    mutating func next(_ n: Int) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return Int(x % UInt64(n)) } }
var g = Rng()
func some(_ n: Int) -> Int { g.next(3) == 0 ? 0 : g.next(2 * n) - n }
func one(_ b: Bool) -> Int { b ? 1 : 0 }
var out = ""
var gate = MouseButtonShortcutSupport.SideWheelGestureGate(), at: UInt64 = 0
for i in 0..<Int(CommandLine.arguments[1])! {
    switch i % 4 {
    case 0:
        let v = (line: Double(some(4)), fixedPoint: Double(some(8)) / 2, point: Double(some(40))), h = (line: Double(some(4)), fixedPoint: Double(some(8)) / 2, point: Double(some(40))), c = g.next(2) == 1
        let r = MouseButtonShortcutSupport.sideWheelInput(isContinuous: c, vertical: v, horizontal: h) ?? 0
        out += "tilt \(Int(v.line)) \(v.fixedPoint) \(Int(v.point)) \(Int(h.line)) \(h.fixedPoint) \(Int(h.point)) \(one(c)) \(r)\n"
    case 1:
        at += [0, 1_000_000, 100_000_000, 250_000_000, 250_000_001, 400_000_000][g.next(6)]
        let way = Int64(-1 - g.next(2))
        out += "gate \(at) \(way) \(one(gate.shouldFire(way, at: at)))\n"
    case 2:
        var p = CGPoint(x: g.next(900), y: g.next(700)), now = 100.0
        var t = MouseSpacesGestureSupport.Tracker(origin: p)
        let follow = g.next(2) == 1, wide = 40 + g.next(300), tall = g.next(3) == 0 ? 200 : 25, lean = g.next(3) - 1
        out += "drag \(Int(p.x)) \(Int(p.y)) \(one(follow))"
        for _ in 0..<(3 + g.next(12)) {
            p.x += CGFloat(g.next(wide) - wide / 2 + lean * wide / 3); p.y += CGFloat(g.next(tall) - tall / 2); now += Double(1 + g.next(20)) / 64
            let a = t.advance(to: p, now: now).map { MouseSpacesGestureSupport.resolved($0, followsDrag: follow) }
            out += " \(Int(p.x)) \(Int(p.y)) \(now) \(a == .spaceLeft ? "L" : a == .spaceRight ? "R" : a == .missionControl ? "O" : a == .appExpose ? "W" : "-")"
        }
        out += "\n"
    default:
        let b = (0..<8).map { _ in g.next(2) == 1 }, n = g.next(4)
        let r = DockClickSupport.action(appIsFrontmost: b[0], hasUnminimizedWindows: b[1], hasMinimizedWindows: b[2], hasFullscreenWindows: b[3], hasModifiers: false, minimizeEnabled: b[4], hideEnabled: b[5], cycleWindowsEnabled: b[6], cycleCandidateCount: n, ownsMinimize: b[7])
        out += "dock " + b.map { "\(one($0))" }.joined(separator: " ") + " \(n) \(r)\n"
    }
}
print(out, terminator: "")
