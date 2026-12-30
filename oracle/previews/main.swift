// Prints random cases for previews over the Dock, with what Vorssaint's own code makes of each.
import AppKit

enum DefaultsKey { static let dockPreviewAppScope = "scope", dockPreviewSelectedApps = "apps", minimalWindowPreviews = "plain" }
enum Defaults { static func sanitizedBundleIdentifierList(_ a: [String]) -> [String] { a } }
enum PreviewSizing { static let scale: CGFloat = 1 }
struct SwitcherItem { let windowID: CGWindowID? }
enum MouseAppExceptionSupport { struct Window { let processID: pid_t; let layer: Int; let frame: CGRect; let alpha: Double } }

struct Mix: RandomNumberGenerator { var s: UInt64 = 99; mutating func next() -> UInt64 { s = s &+ 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var g = Mix()
typealias P = DockPreviewSupport
func n(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &g) }
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &g)! }
func chance(_ k: Int) -> Bool { n(1...k) == 1 }
func b(_ v: Bool) -> String { v ? "1" : "0" }
func real(_ v: CGFloat) -> String { "\(Double(v))" }
func told(_ r: CGRect) -> String { [r.origin.x, r.origin.y, r.size.width, r.size.height].map { real($0) }.joined(separator: ",") }
func list(_ a: [String]) -> String { a.isEmpty ? "-" : a.joined(separator: ";") }
let screens = [CGRect(x: 0, y: 0, width: 1512, height: 950), CGRect(x: 1512, y: -200, width: 1920, height: 1055), CGRect(x: -800, y: 40, width: 800, height: 560), CGRect(x: 0, y: 70, width: 3840, height: 2020)]
let sides: [DockPreviewOrientation] = [.bottom, .left, .right], sizes: [CGFloat] = [0.75, 1, 1.4, 1.8]
func near(_ r: CGRect, _ by: Int) -> CGPoint { CGPoint(x: r.minX + CGFloat(n(-by...Int(r.width) + by)), y: r.minY + CGFloat(n(-by...Int(r.height) + by))) }
func icon(_ s: CGRect, _ o: DockPreviewOrientation) -> CGRect {
    let t = CGFloat(n(16...128))
    switch o {
    case .bottom: return CGRect(x: s.minX + CGFloat(n(0...Int(s.width))), y: s.minY - CGFloat(n(0...90)), width: t, height: t)
    case .left: return CGRect(x: s.minX - CGFloat(n(0...90)), y: s.minY + CGFloat(n(0...Int(s.height))), width: t, height: t)
    case .right: return CGRect(x: s.maxX - CGFloat(n(0...60)), y: s.minY + CGFloat(n(0...Int(s.height))), width: t, height: t)
    }
}

for _ in 0..<(CommandLine.arguments.count > 1 ? Int(CommandLine.arguments[1])! : 20000) {
    let s = pick(screens), o = pick(sides), scale = pick(sizes)
    switch n(0...7) {
    case 0:
        let raw = pick(["bottom", "left", "right", " Left ", "RIGHT", "", "top"]), hides = chance(2), tile: Double? = chance(5) ? nil : Double(n(0...300)), grows = chance(2), large: Double? = chance(5) ? nil : Double(n(0...300))
        let d = DockPreviewPreferences.sanitized(orientation: raw, autohide: hides, tileSize: tile, magnification: grows, magnifiedTileSize: large), ms = n(0...1200), v = Double(n(0...120)) / 100
        print("dock", raw.isEmpty ? "-" : raw.replacingOccurrences(of: " ", with: "_"), b(hides), tile.map { "\($0)" } ?? "-", b(grows), large.map { "\($0)" } ?? "-", ms, v, d.orientation.rawValue, real(d.hoverTileSize), real(P.dockProximityBand(tileSize: d.hoverTileSize)), P.openDelay(milliseconds: ms), P.prefetchDelay(openDelay: P.openDelay(milliseconds: ms)), P.sanitizedBackgroundOpacity(v))
    case 1:
        let plain = chance(3), c = P.cardSize(scale: scale, minimal: plain), t = P.cardThumbnailSize(scale: scale), pad = (10 * min(scale, 1)).rounded(), gap = (8 * min(scale, 1)).rounded()
        let count = n(0...14), pinned = chance(3), i = icon(s, o), hides = chance(2)
        let z = P.panelSize(itemCount: count, screenVisibleFrame: s, isPinned: pinned, orientation: o, padding: pad, cardWidth: c.width, cardHeight: c.height, spacing: gap)
        let k = P.visibleCardCount(itemCount: count, screenVisibleFrame: s, orientation: o, isPinned: pinned, padding: pad, cardWidth: c.width, cardHeight: c.height, spacing: gap)
        let f = P.panelFrame(anchor: i, panelSize: z, screenVisibleFrame: s, orientation: o, gap: hides ? P.autohidePanelGap : P.panelGap)
        let p = near(i.union(f), 40), near = P.hoverCorridor(iconFrame: i, panelFrame: f, orientation: o).contains(p)
        print("panel", real(scale), b(plain), count, b(pinned), o.rawValue, told(s), told(i), b(hides), real(p.x), real(p.y), real(c.width), real(c.height), real(t.width), real(t.height), real(P.cardFallbackIconSize(scale: scale)), k, real(z.width), real(z.height), told(f), b(near))
    case 2:
        let ids = (0..<n(0...6)).map { _ in CGWindowID(n(1...9)) }.reduce(into: [CGWindowID]()) { if !$0.contains($1) { $0.append($1) } }, at: CGWindowID? = chance(4) ? nil : CGWindowID(n(1...9)), by = pick([-1, 1])
        print("steps", at ?? 0, list(ids.map { "\($0)" }), by, P.windowPositionText(selectedWindowID: at, windowIDs: ids) ?? "-", P.adjacentWindowID(selectedWindowID: at, windowIDs: ids, offset: by) ?? 0)
    case 3:
        let p = near(s, 80), z = CGSize(width: n(0...2200), height: n(0...1300)), d = P.dragOrigin(pointer: p, windowSize: z, visibleFrame: s)
        print("drop", real(p.x), real(p.y), real(z.width), real(z.height), told(s), real(d.x), real(d.y))
    case 4:
        let was = CGRect(x: s.minX + CGFloat(n(-60...600)), y: s.minY + CGFloat(n(-80...500)), width: CGFloat(n(0...1700)), height: CGFloat(n(0...1100)))
        var now = pick([was, was.intersection(s), CGRect(x: min(max(was.minX, s.minX), s.maxX - min(was.width, s.width)), y: min(max(was.minY, s.minY), s.maxY - min(was.height, s.height)), width: min(was.width, s.width), height: min(was.height, s.height))])
        if now.isNull { now = was }
        if chance(2) { now.origin.x += CGFloat(n(-3...3)); now.size.height = max(0, now.size.height + CGFloat(n(-3...3))) }
        print("fit", told(now), told(was), told(s), b(DockPreviewFrameSupport.wasConstrained(now, original: was, visibleFrame: s)))
    case 5:
        let p = CGPoint(x: n(0...400), y: n(0...400))
        let all = (0..<n(0...6)).map { _ in MouseAppExceptionSupport.Window(processID: pid_t(n(1...4)), layer: pick([0, 20, 20, 25]), frame: CGRect(x: n(0...300), y: n(0...300), width: n(0...300), height: n(0...300)), alpha: chance(6) ? 0 : 1) }
        var asked = false
        let yes = DockClickSupport.dockOwnsPoint(p, windows: all, dockProcessID: 1, dockLayer: 20, ownProcessID: 2) { asked = true; return 1 }
        print("over", real(p.x), real(p.y), list(all.map { "\($0.processID),\($0.layer),\(told($0.frame)),\(b($0.alpha > 0))" }), asked ? "covered" : yes ? "dock" : "other")
    case 6:
        let tiles = Array(1...6).shuffled(using: &g).prefix(n(0...5)).map { $0 }
        let all = Array(10...16).shuffled(using: &g).prefix(chance(3) ? n(0...5) : tiles.count).map { DockAppInstance(pid: pid_t($0), launchTime: chance(5) ? nil : Double(n(1...4))) }
        let was = (0..<n(0...4)).map { _ in let i = all.isEmpty || chance(3) ? DockAppInstance(pid: pid_t(n(10...16)), launchTime: Double(n(1...4))) : pick(all); return DockTilePairing(tile: n(1...6), pid: i.pid, launchTime: i.launchTime) }
        let whole = !chance(5), now = DockClickSupport.pairTiles(tiles, instances: all, previous: was, complete: whole)
        func t(_ v: Double?) -> String { v.map { "\($0)" } ?? "?" }
        print("tiles", list(tiles.map { "\($0)" }), list(all.map { "\($0.pid),\(t($0.launchTime))" }), list(was.map { "\($0.tile),\($0.pid),\(t($0.launchTime))" }), b(whole), list(now.map { "\($0.tile),\($0.pid),\(t($0.launchTime))" }))
    default:
        let id = pick(["com.apple.mail", "com..x", "a", "", ".a", "a.", "com.a_b-c.9", "com.é", "com.a b", "/usr/bin/x"])
        let set = pick(["all", "selectedOnly", "allExceptSelected", "odd"]), d = UserDefaults(suiteName: "previews-oracle")!
        d.set(set, forKey: "scope"); d.set([id], forKey: "apps")
        let f = DockPreviewAppFilter(defaults: d)
        print("apps", id.isEmpty ? "-" : id.replacingOccurrences(of: " ", with: "_"), set, b(!DockPreviewAppFilter.sanitizedSelection([id]).isEmpty), b(f.allows(id)))
    }
}
UserDefaults(suiteName: "previews-oracle")!.removePersistentDomain(forName: "previews-oracle")
