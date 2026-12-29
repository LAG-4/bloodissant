// Random colors as text, with how Vorssaint reads and rewrites them. See oracle/run.sh.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 53)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
func n(_ top: Int) -> String { pick(["\(g.next() % UInt64(top + 1))", "\(g.next() % UInt64(top + 1))", "\(g.next() % UInt64(top + 20))", "\(g.next() % UInt64(top)).\(g.next() % 100)", "0", "\(top)", "-5"]) }
func alpha() -> String { pick(["", "", "", ", 0.5", " / 50%", ", 1", ", 0", ",0.333", ", 1.2", " / 100%", ", 0.0004"]) }
func color() -> String {
    switch g.next() % 5 {
    case 0, 1: return "#" + (0..<pick([3, 6, 6, 6, 8, 4, 5])).map { _ in String(pick(Array("0123456789abcdefABCDEF" + (g.next() % 90 == 0 ? "g" : "")))) }.joined()
    case 2: let s = pick([", ", " ", ","]); return pick(["rgb(", "rgba(", "RGB("]) + [n(255), n(255), g.next() % 8 == 0 ? n(100) + "%" : n(255)].joined(separator: s) + alpha() + ")"
    case 3: let s = pick([", ", " "]); return pick(["hsl(", "hsla("]) + [n(360) + pick(["", "", "deg"]), n(100) + "%", n(100) + pick(["%", "%", "%", ""])].joined(separator: s) + alpha() + ")"
    default: return "Color(red: 0.\(g.next() % 1000), green: 0.\(g.next() % 1000), blue: \(pick(["0", "1", "0.5", "1.0", "1.5"]))\(pick(["", ", opacity: 0.25", ", opacity: 1"])))"
    }
}
var out = ""
for _ in 0..<Int(CommandLine.arguments[1])! {
    let s = color() + (g.next() % 3 > 0 ? pick([" to ", " in ", " as ", " -> ", " of "]) + pick(["hex", "rgb", "rgba", "hsl", "hsla", "swift", "swiftui", "HEX", "cmyk"]) : pick(["", " ", ")"]))
    let c = CommandBarColors.convert(s)
    let p = ColorValue(text: s).map { ColorValue.string(red: $0.red, green: $0.green, blue: $0.blue, alpha: $0.alpha, format: .hex) + ColorValue.string(red: $0.red, green: $0.green, blue: $0.blue, format: .hsl) }
    out += "\(hex(s)) \(hex(c?.formatted ?? "-")) \(hex(p ?? "-"))\n"
}
print(out, terminator: "")
