// Random wheel ticks and frames with the pixels Vorssaint's own smooth scrolling would post. See oracle/run.sh.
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
var g = Rng(s: 99)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func bits(_ d: Double) -> String { String(d.bitPattern) }
let keys: [ScrollHorizontalModifier] = [.shift, .option, .control, .command]
func num(_ k: ScrollHorizontalModifier?) -> Int { k.map { keys.firstIndex(of: $0)! } ?? -1 }
var out = "", mode = false
var carryV = 0.0, carryH = 0.0
var engine = SmoothScrollSupport.Engine(), latch = SmoothScrollSupport.TargetLatch()
var lastFlags: CGEventFlags = [], lastRedirected = false, lastContinuous = false
var place = CGPoint(x: 100, y: 100), pid: Int32 = 10, window = 5
var response = 65, coast = 0
func stop() { engine.reset(); latch.reset(); carryV = 0; carryH = 0 }
let I = CGEventField.self

for _ in 0..<Int(CommandLine.arguments[1])! {
    if g.next() % 6 == 0 { mode = g.next() % 2 == 0 }
    let cont = mode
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
    let held = g.next() % 14
    if held < 4 { flags = keys[Int(held)].flag } else if held == 4 { flags = [.maskShift, .maskCommand] }
    e.flags = flags
    let vert = g.next() % 2 == 0, horiz = g.next() % 2 == 0
    let side: ScrollHorizontalModifier? = g.next() % 2 == 0 ? pick(keys) : nil
    let zoomKey: ScrollHorizontalModifier? = g.next() % 12 == 0 ? pick([.option, .control, .command]) : nil
    let fast: ScrollHorizontalModifier? = g.next() % 2 == 0 ? pick(keys) : nil
    let times = pick([0, 1, 2, 3, 15, 99]), perNotch = pick([0, 0, 1, 3, 10, 400, -4])
    let linearOn = g.next() % 2 == 0
    let noDir = g.next() % 6 == 0, noLin = g.next() % 6 == 0, noSpeed = g.next() % 6 == 0, own = g.next() % 15 == 0
    func state() -> String {
        let v = ScrollWheelAxisDelta(e, axis: .vertical), h = ScrollWheelAxisDelta(e, axis: .horizontal)
        return "\(v.line) \(v.point) \(bits(v.fixedPoint)) \(h.line) \(h.point) \(bits(h.fixedPoint)) \(e.flags.rawValue & 0x1E0000)" }
    let input = "\(cont ? 1 : 0) \(state()) \(vert ? 1 : 0) \(horiz ? 1 : 0) \(num(side)) \(num(zoomKey)) \(num(fast)) \(times) \(linearOn ? 1 : 0) \(perNotch) \(noDir ? 1 : 0) \(noLin ? 1 : 0) \(noSpeed ? 1 : 0) \(own ? 1 : 0)"
    let bools = ["ze": zoomKey != nil, "v": vert, "h": horiz, "se": side != nil, "fe": fast != nil]
    let strings = ["zm": zoomKey?.rawValue, "sm": side?.rawValue, "fm": fast?.rawValue]
    let direction = ScrollDirectionPreferences(isAvailable: { _ in true }, boolFor: { bools[$0] ?? false }, stringFor: { strings[$0] ?? nil })
    let speed = ScrollSpeedPreferences(isAvailable: true, boolFor: { bools[$0] ?? false }, stringFor: { strings[$0] ?? nil }, intFor: { _ in times })

    let step = pick([0, 5, 20, 40, 77, 100, 300])
    if g.next() % 3 == 0 { place = CGPoint(x: Double.random(in: 90...130, using: &g).rounded(), y: 100) }
    if g.next() % 15 == 0 { pid = pick([10, 11]) }
    if g.next() % 15 == 0 { window = pick([5, 6]) }

    // From here the order is SmoothScrollService.handle's, with the app lookups replaced by the random answers.
    var verdict = "G"
    tick: do {
        if own { stop(); verdict = "R"; break tick }
        if !noDir, direction.zoom.action(for: e) != nil { stop(); verdict = "R"; break tick }
        let adjust = !noDir
        let horizontalModifier = adjust ? direction.horizontalModifier : nil
        let speedKey = speed.matchingModifier(for: e, horizontalModifier: horizontalModifier, isExcepted: noSpeed, targetsOwnWindow: own)
        var redirected = false
        if let m = horizontalModifier { redirected = ScrollWheelSupport.redirectVerticalScroll(e, modifier: m, targetsOwnWindow: own) }
        var glideFlags = e.flags
        if let speedKey { glideFlags.remove(speedKey.flag) }
        if glideFlags.contains(.maskControl) { stop(); verdict = "R"; break tick }
        let iv = adjust && direction.invertVertical ? -1.0 : 1.0, ih = adjust && direction.invertHorizontal ? -1.0 : 1.0
        let lines: Int? = !linearOn || noLin ? nil : ScrollWheelSupport.sanitizedLinesPerNotch(perNotch)
        let shift = glideFlags.contains(.maskShift)
        let v = ScrollWheelAxisDelta(e, axis: .vertical), h = ScrollWheelAxisDelta(e, axis: .horizontal)
        let vertical: Double, horizontal: Double, scale: Double
        let user = Double(SmoothScrollSupport.sanitizedStep(step))
        if cont {
            func d(_ a: ScrollWheelAxisDelta) -> Double {
                if let lines { return SmoothScrollSupport.linearContinuousDistance(fixedPointDelta: a.fixedPoint, pointDelta: Double(a.point), step: user, linesPerNotch: lines) }
                return SmoothScrollSupport.continuousDistance(fixedPointDelta: a.fixedPoint, pointDelta: Double(a.point), step: user) }
            vertical = d(v) * iv; horizontal = d(h) * ih; scale = 1
        } else {
            func t(_ a: ScrollWheelAxisDelta) -> Double {
                if let lines { return ScrollWheelSupport.linearLines(ticks: ScrollWheelSupport.discreteTicks(line: a.line, fixedPoint: a.fixedPoint, point: a.point), linesPerNotch: lines) }
                return SmoothScrollSupport.ticks(line: Double(a.line), fixedPoint: a.fixedPoint) }
            let axes = SmoothScrollSupport.axes(vertical: t(v), horizontal: t(h), shiftPressed: shift)
            vertical = axes.vertical * iv; horizontal = axes.horizontal * ih; scale = user
        }
        if vertical == 0 && horizontal == 0 { verdict = "L"; break tick }
        let retargeted = latch.update(.init(point: place, processID: pid, windowNumber: window))
        if lastFlags.contains(.maskShift) != shift || lastRedirected != redirected || lastContinuous != cont || retargeted {
            engine.reset(); carryV = 0; carryH = 0 }
        let by = speedKey == nil ? 1.0 : Double(speed.multiplier)
        let dv = vertical * scale * by, dh = horizontal * scale * by
        carryV = SmoothScrollSupport.carry(carryV, continuing: dv); carryH = SmoothScrollSupport.carry(carryH, continuing: dh)
        engine.add(vertical: dv, horizontal: dh)
        lastFlags = glideFlags; lastRedirected = redirected; lastContinuous = cont
        response = pick([0, 65, 65, 100, 140]); coast = pick([0, 0, 50, 100])
    }
    var frames = ""
    for _ in 0..<pick([0, 1, 2, 6, 30]) where engine.isActive {
        let dt = pick([1 / 120.0, 1 / 60.0, 0.004, 0.0166, 0.3, 0])
        let f = engine.advance(elapsed: dt, response: SmoothScrollSupport.sanitizedResponse(response), coast: SmoothScrollSupport.sanitizedCoast(coast))
        let a = f.finished ? (pixels: SmoothScrollSupport.finalPixels(f.vertical, carry: carryV), carry: 0) : SmoothScrollSupport.wholePixels(f.vertical, carry: carryV)
        let b = f.finished ? (pixels: SmoothScrollSupport.finalPixels(f.horizontal, carry: carryH), carry: 0) : SmoothScrollSupport.wholePixels(f.horizontal, carry: carryH)
        if f.vertical != 0 || f.horizontal != 0 { carryV = a.carry; carryH = b.carry }
        func field(_ x: Double) -> Int { Int(min(max(x, -1_000_000), 1_000_000)) }
        frames += " \(bits(dt)) \(field(a.pixels)) \(field(b.pixels))"
        if f.finished { latch.reset(); carryV = 0; carryH = 0 }
    }
    out += "\(input) \(step) \(Int(place.x)) \(pid) \(window) \(verdict) \(lastFlags.rawValue) \(response) \(coast)\(frames)\n"
}
print(out, terminator: "")
