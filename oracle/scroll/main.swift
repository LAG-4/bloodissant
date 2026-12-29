// Prints random scroll events with what Vorssaint's own code does to them. See oracle/run.sh.
import CoreGraphics
import Foundation

enum AppFeature { case scrollInverter, scrollHorizontal, scrollZoom, scrollSpeed
    var availabilityKey: String { "a" }
    func isAvailable(in d: UserDefaults) -> Bool { true } }
enum WindowServerSupport {
    static func onScreenWindowInfo() -> [[String: Any]] { [] }
    static func bounds(from: [String: Any]) -> CGRect? { nil } }
enum DefaultsKey {
    static let pinchZoomEnabled = "ze", pinchZoomModifier = "zm", scrollInverterEnabled = "v", scrollInverterHorizontalEnabled = "h",
        scrollHorizontalEnabled = "se", scrollHorizontalModifier = "sm", linearScrollEnabled = "l", linearScrollLines = "ll",
        scrollSpeedEnabled = "fe", scrollSpeedModifier = "fm", scrollSpeedMultiplier = "ft" }

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 42)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func bits(_ d: Double) -> String { String(d.bitPattern) }
let keys: [ScrollHorizontalModifier] = [.shift, .option, .control, .command]
func num(_ k: ScrollHorizontalModifier?) -> Int { k.map { keys.firstIndex(of: $0)! } ?? -1 }
var out = ""
var carryV = 0.0, carryH = 0.0
let I = CGEventField.self

for _ in 0..<Int(CommandLine.arguments[1])! {
    let cont = g.next() % 2 == 0
    let e = CGEvent(scrollWheelEvent2Source: nil, units: cont ? .pixel : .line, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0)!
    let small: [Int64] = [0, 0, 1, -1, 2, -3, 7, -12, 40, -2000, 32767, -32768]
    let shape = g.next() % 8
    if shape < 6 { e.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: pick(small)) }
    if shape > 4 { e.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: pick(small)) }
    if g.next() % 3 == 0 && shape < 6 {
        e.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: pick([0, 1, -1, 5, -37, 400]))
        e.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: pick([0, 0.1, -0.1, 0.25, -3.7, 40])) }
    if g.next() % 3 == 0 && shape > 4 {
        e.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: pick([0, 1, -1, 5, -37, 400]))
        e.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: pick([0, 0.1, -0.1, 0.25, -3.7, 40])) }
    var flags: CGEventFlags = []
    let held = g.next() % 8
    if held < 4 { flags = keys[Int(held)].flag } else if held == 4 { flags = [.maskShift, .maskCommand] }
    e.flags = flags
    let vert = g.next() % 2 == 0, horiz = g.next() % 2 == 0
    let side: ScrollHorizontalModifier? = g.next() % 2 == 0 ? pick(keys) : nil
    let zoomKey: ScrollHorizontalModifier? = g.next() % 4 == 0 ? pick([.option, .control, .command]) : nil
    let fast: ScrollHorizontalModifier? = g.next() % 2 == 0 ? pick(keys) : nil
    let times = pick([0, 1, 2, 3, 15, 99]), perNotch = pick([0, 0, 1, 3, 10, 400, -4])
    let linearOn = g.next() % 2 == 0
    let noDir = g.next() % 6 == 0, noLin = g.next() % 6 == 0, noSpeed = g.next() % 6 == 0, own = g.next() % 5 == 0
    func state() -> String {
        let v = ScrollWheelAxisDelta(e, axis: .vertical), h = ScrollWheelAxisDelta(e, axis: .horizontal)
        return "\(v.line) \(v.point) \(bits(v.fixedPoint)) \(h.line) \(h.point) \(bits(h.fixedPoint)) \(e.flags.rawValue & 0x1E0000)" }
    let input = "\(cont ? 1 : 0) \(state()) \(vert ? 1 : 0) \(horiz ? 1 : 0) \(num(side)) \(num(zoomKey)) \(num(fast)) \(times) \(linearOn ? 1 : 0) \(perNotch) \(noDir ? 1 : 0) \(noLin ? 1 : 0) \(noSpeed ? 1 : 0) \(own ? 1 : 0)"
    let bools = ["ze": zoomKey != nil, "v": vert, "h": horiz, "se": side != nil, "fe": fast != nil]
    let strings = ["zm": zoomKey?.rawValue, "sm": side?.rawValue, "fm": fast?.rawValue]
    let direction = ScrollDirectionPreferences(isAvailable: { _ in true }, boolFor: { bools[$0] ?? false }, stringFor: { strings[$0] ?? nil })
    let speed = ScrollSpeedPreferences(isAvailable: true, boolFor: { bools[$0] ?? false }, stringFor: { strings[$0] ?? nil }, intFor: { _ in times })

    // From here the order is ScrollInverter.handle's, with the app lookups replaced by the random answers above.
    var verdict = "P"
    let directionApplies = direction.isEnabled && !noDir
    var done = false
    if directionApplies, let action = direction.zoom.action(for: e), !own {
        let d = ScrollWheelSupport.zoomDelta(action.delta, axis: action.axis, invertVertical: direction.invertVertical, invertHorizontal: direction.invertHorizontal)
        verdict = "Z\(bits(d))"; done = true
    }
    if !done {
        let horizontalModifier = directionApplies ? direction.horizontalModifier : nil
        let speedKey = speed.matchingModifier(for: e, horizontalModifier: horizontalModifier, isExcepted: noSpeed, targetsOwnWindow: own)
        let speedMultiplier = speedKey == nil ? 1 : speed.multiplier
        if let speedKey { e.flags.remove(speedKey.flag) }
        let controlRedirects = horizontalModifier == .control && ScrollHorizontalModifier.control.isHeldAlone(in: e.flags)
            && ScrollWheelSupport.isVerticalOnly(e) && !own
        let nativeZoom = e.flags.contains(.maskControl) && !controlRedirects
        let lines: Int? = nativeZoom || !linearOn || noLin ? nil : ScrollWheelSupport.sanitizedLinesPerNotch(perNotch)
        if let lines {
            let rv = ScrollWheelAxisDelta(e, axis: .vertical), rh = ScrollWheelAxisDelta(e, axis: .horizontal)
            let lv = ScrollWheelSupport.linearDelta(rv, isContinuous: cont, linesPerNotch: lines, speedMultiplier: speedMultiplier, carry: carryV)
            let lh = ScrollWheelSupport.linearDelta(rh, isContinuous: cont, linesPerNotch: lines, speedMultiplier: speedMultiplier, carry: carryH)
            carryV = lv.carry; carryH = lh.carry
            if rv.hasMovement || rh.hasMovement, !lv.delta.hasMovement, !lh.delta.hasMovement { verdict = "D"; done = true }
            else { ScrollWheelSupport.writeLinear(vertical: rv.hasMovement ? lv.delta : nil, horizontal: rh.hasMovement ? lh.delta : nil, to: e, isContinuous: cont) }
        } else { carryV = 0; carryH = 0 }
        let raw = lines == nil ? speedMultiplier : 1
        if !done, directionApplies || raw != 1 {
            ScrollWheelSupport.applyDirection(to: e, isContinuous: cont, invertVertical: directionApplies && direction.invertVertical,
                invertHorizontal: directionApplies && direction.invertHorizontal, horizontalModifier: horizontalModifier, speedMultiplier: raw, targetsOwnWindow: own)
        }
    }
    out += "\(input) \(verdict) \(state()) \(bits(carryV)) \(bits(carryH))\n"
}
print(out, terminator: "")
