// Random text for the secret rule, and random lines for joining recognised text, with Vorssaint's answers. See oracle/run.sh.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 23)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
let parts = ["password", "PASSWD", "Secret", "token", "api", "key", "private", "access", "base", "confirmation", "authorization", "_", "-", "_", "--", " ", "\t", "\n", "=", ":", "=", "\"", "'", ",", ";", "{", "}", "[", "`", "1", "42", "777", "s", "max", "x", "caf\u{e9}", "\u{65e5}", "https://a.example/", "?", "abc123", "zz9-", ".", "\u{a0}", "\u{3000}"]
let words = ["hello", " world ", "\u{65e5}\u{672c}", "\u{8a9e}", "\u{3002}", "\u{d55c}\u{ae00}", "\u{20000}", " ", "", "a\nb", "\u{ff71}", "e\u{301}", "\u{a0}x"]
// The first and last characters of each range that is written without spaces, and their neighbours.
let edges = [0x3000, 0x312F, 0x3190, 0x9FFF, 0xF900, 0xFAFF, 0xFF01, 0xFF9F, 0x20000, 0x2FA1F].flatMap { [$0 - 1, $0, $0 + 1] }.compactMap { UnicodeScalar(UInt32($0)) }.map { "a\($0)" }
let turned = edges.map { String($0.reversed()) }
/// A key's name built the way real ones are, now and then slightly wrong.
func name() -> String {
    let core = pick(["password", "PASSWD", "Secret", "token", "authorization", "api_key", "apikey", "private-key", "api", "max"])
    let end = pick(["", "", "_key", "key", "_access_key", "-access-key", "AccessKey", "_accesskey", "_KEY_BASE", "keybase", "_confirmation", "_2", "123", "1234", "_acces_key", "_base", "s"])
    return pick(["", "", "aws_", "--", "--my-", "x "]) + core + end + pick(["=", " = ", "\": \"", ": ", " ", "=\n", "==", ""]) + pick(["x", "1", "", "'v'", "{}", "\u{e9}"])
}
var out = ""
for i in 0..<Int(CommandLine.arguments[1])! {
    if i % 2 == 0 {
        var s = (0..<Int(1 + g.next() % 9)).map { _ in pick(parts) }.joined()
        if g.next() % 3 == 0 { s = name() }
        if g.next() % 25 == 0 { s = pick(["", "{"]) + UUID(uuid: (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, UInt8(g.next() % 256))).uuidString + pick(["", "}", "0"]) }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let u = URL(string: s), web = ["http", "https"].contains(u?.scheme?.lowercased() ?? "") && u?.host != nil
        out += "secret \(hex(s)) \(web) \(ClipboardHistorySensitiveText.looksSensitive(s))\n"
    } else {
        // Rows a fiftieth or more apart, with a wobble too small to split one, which is when the original's order is well defined.
        let lines = (0..<Int(g.next() % 7)).map { n in RecognizedLine(text: g.next() % 3 == 0 ? pick(edges + turned) : pick(words), x: Double(g.next() % 1000) / 1000 + Double(n) / 10000, y: Double(g.next() % 5) * 0.0205 + Double(g.next() % 80) / 10000) }
        let one = g.next() % 2 == 0
        out += "join \(one) \(hex(joinedRecognizedText(lines, removingLineBreaks: one)))" + lines.map { " \(hex($0.text)) \($0.x) \($0.y)" }.joined() + "\n"
    }
}
print(out, terminator: "")
