// Random trackpad presses, taps, side buttons and protected shortcuts with Vorssaint's answer. See oracle/run.sh.
import CoreGraphics
import Foundation

struct SwitcherNativeSymbolicHotKey { let rawValue: Int32; static let commandTab = Self(rawValue: 1), commandShiftTab = Self(rawValue: 2) }
struct GlobalShortcutModifiers: OptionSet, Equatable { let rawValue: Int; static let control = Self(rawValue: 1), option = Self(rawValue: 2); init(rawValue: Int) { self.rawValue = rawValue }; init(cgFlags: CGEventFlags) { rawValue = 0 } }
struct GlobalShortcut: Equatable { let keyCode: Int64; let modifiers: GlobalShortcutModifiers }
struct LiveSystemShortcut { let id: Int32, enabled: Bool, shortcut: GlobalShortcut, requiresFunctionKey: Bool }
struct Rng { var s: UInt64 = 9
    mutating func next(_ n: Int) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return Int(x % UInt64(n)) } }
var g = Rng()
let ids = ["com.apple.Safari", "com.apple.ScreenSharing", "org.mozilla.firefox", "com.google.Chrome", "com.valvesoftware.steam", "tv.parsec.www", "com.vmware.fusion", "com.example.notes", "org.mozillaish.x"]
var out = ""
for _ in 0..<Int(CommandLine.arguments[1])! {
    switch g.next(5) {
    case 0:
        let f = g.next(6), age = g.next(400), rest = g.next(90), since = g.next(3) == 0 ? -1 : g.next(500), drag = g.next(2)
        let r = MiddleClickSupport.actionForClick(fingerCount: f, frameAge: Double(age) / 1000, settledFor: Double(rest) / 1000, sinceLastTransformEnd: since < 0 ? nil : Double(since) / 1000, systemDragGestureEnabled: drag == 1)
        // Whole milliseconds on a limit round either way in seconds, so those are left out.
        if [250, 300].contains(age) || rest == 40 || since == 300 { continue }
        out += "press \(f) \(age) \(rest) \(since) \(drag) \(r == .transform ? 1 : r == .swallow ? 2 : 0)\n"
    case 1:
        let ms = 1 + g.next(500), move = Double(g.next(60)) / 1000 + 0.0005, pinch = Double(g.next(80)) / 1000 + 0.0005, over = g.next(5) == 0, button = g.next(5) == 0, drag = g.next(2), fingers = 3 + g.next(2)
        if ms == 350 { continue }
        let r = MiddleClickSupport.tapShouldFire(duration: Double(ms) / 1000, maxMovement: Float(move), maxSpreadChange: Float(pinch), exceededFingerCount: over, buttonPressedDuring: button, positionUnavailable: false, systemDragGestureEnabled: drag == 1, tapFingers: fingers)
        out += "tap \(ms) \(move) \(pinch) \(over ? 1 : 0) \(button ? 1 : 0) \(drag) \(fingers) \(r ? 1 : 0)\n"
    case 2:
        let id = ids[g.next(ids.count)], handles = g.next(2) == 1, extra = g.next(2) == 1
        let native = MouseNavigationSupport.shouldPassThrough(bundleIdentifier: id, webURLHandlers: handles ? Set(ids) : [])
        let quit = QuitProtectionSupport.usesNativeQuitRequest(for: .quit, bundleIdentifier: id, confirmedWithExtraModifier: extra)
        out += "app \(id) \(handles ? 1 : 0) \(extra ? 1 : 0) \(native ? 1 : 0) \(quit ? 1 : 0)\n"
    case 3:
        let n = g.next(4), on = g.next(2) == 1, full = g.next(2) == 1
        let r = MouseNavigationSupport.itemToPress(enabled: [on ? 100 : nil], disabled: [Array(0..<n)], searchedInFull: full)
        out += "item \(on ? 1 : 0) \(n) \(full ? 1 : 0) \(r?.item ?? -1)\n"
    default:
        let bits = g.next(16), extra = QuitProtectionExtraModifier.allCases[g.next(3)], scope = QuitProtectionScope.allCases[g.next(3)], listed = g.next(2) == 1, gap = g.next(1800), ms = g.next(1800)
        let c = bits & 8 != 0, o = bits & 4 != 0, k = bits & 2 != 0, s = bits & 1 != 0
        let base = QuitProtectionSupport.isBaseShortcut(keyCharacter: "q", keyCode: 12, commandLabel: "q", command: c, control: k, option: o, shift: s, shortcut: .quit)
        let more = QuitProtectionSupport.isExtraShortcut(keyCharacter: "q", keyCode: 12, commandLabel: "q", command: c, control: k, option: o, shift: s, shortcut: .quit, extraModifier: extra)
        let scoped = QuitProtectionSupport.scopeAllows(scope, bundleIdentifier: "a", exceptions: listed ? ["a"] : [])
        let within = QuitProtectionSupport.isWithinDoublePressInterval(firstTimestamp: 5, secondTimestamp: 5 + UInt64(gap) * 1_000_000, intervalMilliseconds: Double(ms))
        out += "quit \(bits) \(extra.rawValue) \(scope.rawValue) \(listed ? 1 : 0) \(gap) \(ms) \(base ? 1 : 0) \(more ? 1 : 0) \(scoped ? 1 : 0) \(within ? 1 : 0)\n"
    }
}
print(out, terminator: "")
