// Random sums, conversions and near misses, with the answers Vorssaint's calculator gives. See oracle/run.sh.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 47)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func one(_ n: UInt64) -> Bool { g.next() % n == 0 }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
let units = CommandBarUnitCatalog.all
let common = ["km", "mi", "ft", "in", "m", "cm", "kg", "lb", "oz", "g", "h", "min", "s", "d", "c", "f", "k", "gb", "mb", "GiB", "Mb", "mph", "km/h", "l", "ml", "cup", "gal", "m2", "sqft", "acre", "kwh", "w", "mW", "MW", "deg", "rad", "°", "°C", "'", "\"", "l/100km", "mpg", "km/l", "psi", "bar", "hz", "rpm", "v", "a", "ohm", "ft3", "m³", "light years", "square feet", "fl oz", "°F", "yr", "mo", "wk", "ms"]
func unit() -> String { if one(3) { let u = pick(units); return pick(u.names + u.exactNames) }; return pick(common) }
/// Another unit of the same kind, so most conversions work out.
func partner(_ s: String) -> String { guard let u = CommandBarUnitCatalog.unit(named: CommandBarSearch.normalized(s), exact: s) else { return unit() }; let v = pick(units.filter { $0.dimensions == u.dimensions }); return pick(v.names) }
func num() -> String {
    let n = Int(g.next() % 1000)
    switch g.next() % 16 {
    case 0, 1, 2, 3: return "\(n % 10)"
    case 4, 5, 6: return "\(n)"
    case 7: return "\(n).\(g.next() % 100)"
    case 8: return "0.\(g.next() % 1000)"
    case 9: return pick(["1,234", "12,345.5", "1.234,5", "1,23", "1'000", "1 000", "1,2,3", "1.2.3", "0,5", "1\u{202f}234", "1234567", ".5", "5.", "100000000", "1,234,567"])
    case 10: return pick(["1e3", "2e-3", "1.5e10", "3e15", "1e-9", "5e", "1e+2"])
    case 11: return pick(["1/2", "3/4", "1 1/2", "5 3/8", "2 / 3"])
    case 12: return "\(n % 100)k"
    case 13: return "\(n % 100)%"
    case 14: return pick(["pi", "\u{3c0}", "e", "0", "1", "100"])
    default: return "\(n % 13)"
    }
}
let ops = [" + ", " - ", "*", " * ", "/", " / ", "+", "-", " x ", " \u{d7} ", " \u{f7} ", " plus ", " minus ", " times ", " divided by ", " multiplied by ", " mod ", "^", " per ", " to the power of ", " raised to ", " of ", " off ", " "]
func atom(_ d: Int) -> String {
    switch g.next() % 14 {
    case 0 where d > 0, 1 where d > 0: return "(" + sum(d - 1) + (one(8) ? "" : ")")
    case 2 where d > 0: return pick(["sqrt", "cbrt", "abs", "round", "floor", "ceil", "sin", "cos", "tan", "asin", "acos", "atan", "ln", "log", "exp", "log10", "log2"]) + pick(["(", "(", "(", " ", ""]) + sum(d - 1) + pick([")", ")", ")", ""])
    case 3 where d > 0: return pick(["min", "max", "log"]) + "(" + atom(d - 1) + pick([", ", ",", "; "]) + atom(d - 1) + ")"
    case 4: return "-" + num()
    case 5, 6: return num() + pick(["", " "]) + unit()
    case 7: return pick(["square root of ", "3 root of ", "log 8 base ", "cube root of "]) + num()
    case 8: return num() + pick([" squared", " cubed", " million", " thousand", " billion", "%", " percent"])
    default: return num()
    }
}
func sum(_ d: Int) -> String { var s = atom(d); for _ in 0..<Int(pick([0, 0, 1, 1, 1, 2])) { s += pick(ops) + atom(d) }; return s }
func mixed() -> String { pick(["5ft3 in cm", "5ft3in to cm", "5'6\"", "5'6\" to cm", "6'2 in cm", "5ft 3 to cm", "5ft3/4in to cm", "5ft3", "5ft3 to m3", "5 lb 3 oz to kg", "2 h 30 min", "2h 15min to s", "\(g.next() % 9)ft\(g.next() % 14) \(pick(["to", "in", "as", "->"])) \(pick(["cm", "m", "in", "l"]))", "\(g.next() % 90) \(pick(["ft", "lb", "h", "min", "wk", "kg"])) \(g.next() % 70) \(pick(["in", "oz", "min", "s", "d", "g", "to s", "in m"]))"]) }
func line() -> String {
    var s: String
    switch g.next() % 10 {
    case 0, 1, 2: let u = unit(); s = pick(["", "", "", "convert ", "what is "]) + num() + pick([" ", ""]) + u + pick([" to ", " in ", " as ", " -> ", " a ", ">", " into "]) + partner(u) + (one(6) ? pick([" and ", " "]) + unit() : "")
    case 3: s = "\(num()) \(pick(["m", "km", "ft", "h", "min", "d", "lb", "s", "yr"])) \(pick(["to", "in"])) \(pick(["feet and inches", "ft in", "timespan", "lb oz", "h min", "h and min", "duration", "wk d", "yr mo", "km/h"]))"
    case 4: let u = unit(), v = unit(); s = num() + " " + u + pick([" * ", " / ", "/", " per "]) + (one(3) ? num() + " " : "") + v + (one(2) ? " to " + partner(u) + "/" + (one(4) ? "100 " : "") + partner(v) : "")
    case 5: s = mixed()
    case 6: s = pick(["\(unit()) in \(num()) \(unit())", "a \(unit()) in \(unit())", "how many \(unit()) in a \(unit())", "\(num())% of \(num())", "\(num())% off \(num())", "\(num()) \(unit()) + \(num()) \(unit())", "sqrt(\(num()) \(unit()))", "(\(num()) \(pick(["m", "ft", "s", "km"])))^\(g.next() % 4)", "round(\(num()) \(unit()))"])
    default: s = sum(2)
    }
    if one(20) { s += "=" }
    if one(25), !s.isEmpty { var c = Array(s); c.remove(at: Int(g.next() % UInt64(c.count))); s = String(c) }
    if one(40) { s = pick(["12:30", "2024-05-06", "10/2", "1/2/3", "3 : 4", "\u{ff11}\u{ff0b}\u{ff12}", "\u{200b}2+2", "hello", "", "=", "2=2", "5-6 ft", "--5 km", "5 ft - 3 in", "1234,567 + 1", "0,123 + 1", "12345'678 + 1", "5ft3/4 cm", "5ft3/4 to cm", "5ft3/4 in to cm", "5ft3 / 4 cm", "5'123", "5'123 to cm", "5'1234 to cm", "5'12 to cm", "A mile in km", "a mile in km", "A in km", "A km to mi", "an inch to cm", "max(km, mi) to m", "min(ft) in m", "abs(km) in mi", "5.99999 ft to ft", "5.9999 ft to ft", "3.99995 m to ft", "11.9999 ft + 0 ft", "mi in max(km, mi)", "1234567890123 * 1", "1e6 ft + 0.5 ft"]) }
    return s
}
let marks = [(".", ","), (".", ","), (",", "."), (",", "\u{202f}"), (".", "\u{2019}"), (".", "'")]
var out = ""
for _ in 0..<Int(CommandLine.arguments[1])! {
    let s = line(), m = pick(marks)
    let r = CommandBarCalculator.evaluate(s, locale: Locale(identifier: "en_US"), decimalSeparator: m.0, groupingSeparator: m.1)
    out += "\(hex(s)) \(hex(m.0)) \(hex(m.1)) \(hex(r?.formatted ?? "-")) \(hex(r?.closingBrackets ?? "")) \(hex(r?.reusableExpression ?? ""))\n"
}
print(out, terminator: "")
