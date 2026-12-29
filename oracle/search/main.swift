// Random rows and slightly wrong queries, with the order Vorssaint's command bar gives. See oracle/run.sh.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 31)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
let words = ["Safari", "System", "Settings", "Calendar", "Calculator", "Caf\u{e9}", "Notes", "note", "Terminal", "Text", "TextEdit", "\u{c9}diteur", "2024", "12", "Xcode", "Mail", "\u{65e5}\u{672c}\u{8a9e}", "\u{ff21}\u{ff22}", "stra\u{df}e", "a\u{200b}b", "i", "\u{130}stanbul", "Photo", "Booth", "Final", "Cut", "Pro", "\u{1f600}", "o\u{302}", "  gap\t"]
func title() -> String { (0..<Int(1 + g.next() % 3)).map { _ in pick(words) }.joined(separator: pick([" ", " ", "-"])) }
func query(_ t: String) -> String {
    var q = Array(g.next() % 3 == 0 ? pick(words) : t)
    if g.next() % 2 == 0, !q.isEmpty { q = Array(q.prefix(Int(1 + g.next() % UInt64(q.count)))) }
    switch g.next() % 6 {
    case 0 where q.count > 1: let i = Int(g.next() % UInt64(q.count - 1)); q.swapAt(i, i + 1)
    case 1 where !q.isEmpty: q.remove(at: Int(g.next() % UInt64(q.count)))
    case 2: q.insert(pick(["x", "e", " ", "1"]), at: Int(g.next() % UInt64(q.count + 1)))
    case 3 where q.count > 2: q = q.enumerated().filter { $0.offset % 2 == 0 }.map(\.element)
    default: break
    }
    return String(q)
}
var out = ""
for _ in 0..<Int(CommandLine.arguments[1])! {
    let rows = (0..<Int(1 + g.next() % 7)).map { CommandBarCandidate(index: $0, title: title(), keywords: g.next() % 3 == 0 ? title() : "", priority: Int(g.next() % 8) == 0 ? 1 : 0, boost: Int(g.next() % 4) == 0 ? Int(g.next() % 200) : 0) }
    let q = query(title())
    let raw = pick(words) + pick([" ", "\u{a0}", "\n", ""]) + pick(words)
    out += "\(hex(raw)) \(hex(CommandBarSearch.normalized(raw))) \(hex(CommandBarSearch.normalized(q))) \(hex(CommandBarSearch.rankedIndexes(candidates: rows, matching: q).map(String.init).joined(separator: ",")))"
    out += rows.map { " \(hex($0.normalizedTitle)),\(hex($0.normalizedKeywords)),\($0.priority),\($0.boost)" }.joined() + "\n"
}
print(out, terminator: "")
