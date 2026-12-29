// Random windows, displays and layouts with Vorssaint's answer. See oracle/run.sh, which cuts the geometry out of
// Vorssaint's WindowLayoutSupport.swift, since the rest of that file needs the whole app.
import Foundation

enum DefaultsKey { static let windowLayoutMarginPercent = "m" }
struct Rng { var s: UInt64 = 5
    mutating func next(_ n: Int) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return Int(x % UInt64(n)) } }
var g = Rng()
func half(_ lo: Int, _ hi: Int) -> CGFloat { CGFloat(lo * 2 + g.next((hi - lo) * 2)) / 2 }
func text(_ r: CGRect) -> String { "\(r.minX) \(r.minY) \(r.width) \(r.height)" }
func screen() -> CGRect { CGRect(x: half(-3000, 3000), y: half(-2000, 2000), width: half(300, 3500), height: half(300, 2200)) }
var out = ""
for _ in 0..<Int(CommandLine.arguments[1])! {
    let a = WindowLayoutAction.allCases[g.next(WindowLayoutAction.allCases.count)]
    let from = screen(), to = screen()
    var now = CGRect(x: from.minX + half(-50, 900), y: from.minY + half(-50, 900), width: half(90, 2400), height: half(90, 1600))
    if g.next(6) == 0 { now = from.insetBy(dx: CGFloat(g.next(12)), dy: CGFloat(g.next(12))) }
    let gap = CGFloat([0, 0, 8, 16, 32, 64, 128][g.next(7)]), edge = CGFloat([0, 0, 8, 16, 32, 64, 128][g.next(7)]), margin = [5.0, 0, 2.5, 10, 25][g.next(5)]
    let want = WindowLayoutGeometry.rect(for: a, current: now, visibleFrame: from, windowGap: gap, screenGap: edge, marginPercent: margin)
    let size = CGSize(width: half(0, 2500), height: half(0, 1800))
    let settled = WindowLayoutGeometry.anchoredRect(for: a, targetRect: want, actualSize: size, visibleFrame: from)
    let moved = WindowLayoutGeometry.rectForDisplay(current: now, sourceVisibleFrame: from, destinationVisibleFrame: to)
    let n = 1 + g.next(4)
    let displays = (0..<n).map { _ in CGRect(x: g.next(4) * 1000, y: g.next(3) * 800, width: 1000 + g.next(2) * 500, height: 800) }
    let at = g.next(n)
    let next = WindowLayoutGeometry.adjacentDisplayIndex(currentIndex: at, frames: displays, movingForward: true) ?? -1
    let last = WindowLayoutGeometry.adjacentDisplayIndex(currentIndex: at, frames: displays, movingForward: false) ?? -1
    let crossing = WindowLayoutGeometry.displayCrossing(for: a, previousAction: a)
    let cross = crossing.flatMap { c in WindowLayoutGeometry.neighbourIndex(currentIndex: at, frames: displays, direction: c.direction).map { "\($0),\(c.action.rawValue)" } } ?? "-"
    out += "\(a.rawValue) \(text(from)) \(text(to)) \(text(now)) \(gap) \(edge) \(margin) \(text(want)) \(size.width) \(size.height) \(text(settled)) \(text(moved)) \(at) \(next) \(last) \(cross) "
        + displays.map { text($0) }.joined(separator: " ") + "\n"
}
print(out, terminator: "")
