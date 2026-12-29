// Random typing against random snippets, date tags, and library lists, with Vorssaint's answers. See oracle/run.sh.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 29)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
let letters = [";", "a", "b", "A", "B", "\u{e9}", "\u{c9}", "\u{65e5}", "\u{1f44d}\u{1f3fd}", ":"]
let typing = letters + letters + [" ", "\t", "\r", "ab", "<del>", "<esc>"]
let tags = ["{{", "}}", "{{date}}", "{{time}}", "{{datetime}}", "{{clipboard}}", "{{date:", "{{time:", "{{datetime:", "{{date-tz(", "{{time-tz(", "{{datetime-tz(", ")", ":", "Europe/Paris", "Asia/Tokyo", "No/Where", "yyyy", "HH:mm", "d MMM", "}", "{", "-tz(", "x", " ", "\u{e9}", "\n"]
func tag() -> String { "{{" + pick(["date", "time", "datetime", "dat"]) + pick(["", "-tz(Asia/Tokyo)", "-tz(No/Where)", "-tz()", "-tz(Europe/Paris"]) + pick([":", "", "::"]) + pick(["yyyy", "HH:mm", ""]) + pick(["}}", "}", "}}}"]) }
func snippet(_ i: Int) -> TextSnippet {
    TextSnippet(id: UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(i))), name: pick(["", "Zed", "alpha", "Item 10", "item 9", "\u{c9}cole"]), trigger: g.next() % 12 == 0 ? "" : (0..<Int(1 + g.next() % 4)).map { _ in pick(letters) }.joined(),
                replacement: pick(["one", "two\nlines", "t\u{e9}l"]), expansion: g.next() % 2 == 0 ? .immediate : .afterDelimiter, enabled: g.next() % 6 != 0, ignoresCase: g.next() % 2 == 0, folder: pick(["", "Work", "home", "\u{c5}ngstr\u{f6}m"]), showsInLibrary: g.next() % 6 != 0)
}
let clip = "c{{date}}"
var out = ""
for i in 0..<Int(CommandLine.arguments[1])! {
    let list = (0..<Int(g.next() % 6)).map(snippet)
    let json = hex(String(decoding: TextSnippetSupport.encode(list)!, as: UTF8.self))
    switch i % 4 {
    case 0, 1:
        // The service's own steps for each key, kept to what decides an expansion.
        var buffer = "", keys = "", got = "none"
        for _ in 0..<Int(1 + g.next() % 14) {
            var k = pick(typing)
            if let s = list.randomElement(using: &g), g.next() % 3 == 0, let last = s.trigger.last { buffer = TextSnippetSupport.bufferAppending(buffer, typed: String(s.trigger.dropLast())); keys += hex("+" + s.trigger.dropLast()) + ","; k = String(last) }
            keys += hex(k) + ","
            if k == "<del>" { if !buffer.isEmpty { buffer.removeLast() }; continue }
            if k == "<esc>" { buffer = ""; continue }
            var m: (snippet: TextSnippet, deleteCount: Int, typedTrigger: String)?
            if let f = k.first, TextSnippetSupport.delimiters.contains(f) {
                m = TextSnippetSupport.expansionMatch(buffer: buffer, expansion: .afterDelimiter, snippets: list, swallowed: "")
                buffer = ""
            } else {
                buffer = TextSnippetSupport.bufferAppending(buffer, typed: k)
                m = TextSnippetSupport.expansionMatch(buffer: buffer, expansion: .immediate, snippets: list, swallowed: k)
            }
            if let m { got = "\(list.firstIndex { $0.id == m.snippet.id }!)/\(m.deleteCount)/\(hex(m.typedTrigger))"; break }
        }
        out += "type \(json) \(keys) \(got)\n"
    case 2:
        let s = (0..<Int(g.next() % 7)).map { _ in g.next() % 3 == 0 ? tag() : pick(tags) }.joined()
        let raw = (0..<Int(g.next() % 60)).map { _ in pick(typing + ["\u{a0}", "\n"]) }.joined()
        out += "fill \(hex(s)) \(hex(TextSnippetSupport.expand(s, date: Date(), clipboard: clip))) \(TextSnippetSupport.requiresPaste(s)) \(hex(raw)) \(hex(TextSnippetSupport.sanitizedTrigger(raw)))\n"
    default:
        let typed = pick(["ab", "aB", "\u{e9}", ""]), n = Int(g.next() % 4), at = Int(g.next() % 5), len = Int(g.next() % 4), total = Int(g.next() % 8), before = pick(["ab", "\u{c9}", "zz"])
        let d = TextSnippetSupport.triggerDeleteCount(n, typed: typed, focusedSelection: (NSRange(location: at, length: len), total)) { $0.location < 0 ? nil : before }
        out += "deletes \(n) \(hex(typed)) \(at) \(len) \(total) \(hex(before)) \(d) \(json) \(hex(TextSnippetSupport.librarySections(list, query: "").map { $0.folder + "=" + $0.snippets.map { s in String(list.firstIndex { $0.id == s.id }!) }.joined(separator: ",") }.joined(separator: ";"))) \(Set(list.map(\.folder) + list.map { $0.name.isEmpty ? $0.trigger : $0.name }).sorted { $0.localizedStandardCompare($1) == .orderedAscending }.map(hex).joined(separator: ","))\n"
    }
}
print(out, terminator: "")
