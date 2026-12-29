// Writes random Markdown notes, then the pieces Vorssaint reads in each. Usage: reading COUNT NOTES PIECES
import Foundation

struct Mix: RandomNumberGenerator { var s: UInt64 = 47; mutating func next() -> UInt64 { s = s &+ 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var g = Mix()
func n(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &g) }
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &g)! }
let heads = ["", "", "", "# ", "## ", "###### ", "- ", "- ", "* ", "+ ", "- [ ] ", "- [x] ", "* [X] ", "- [] ", "  - [ ] ", "    - [x] ", "\t- ", "1. ", "7) ", "  2. ", "> ", "> - [ ] ", ">> ", "- > ", "- - [ ] ", "1. [ ] ", "```", "---", "    ", "| a | b |", "|---|---|", "| 1 | [ ] |", "- \\[ ] ", "- &#91; ] ", "- `[ ]` ", "- *[ ]* ", "- [ ](x) "]
let words = ["word", "two words", "**bold**", "*it*", "~~gone~~", "`code`", "[link](https://e.org)", "é", "👩‍👩‍👧 family", "日本", "[ ] ", "[x]", "&amp;", "a\\*b", "<b>x</b>", "***both***", "", "  ", "https://e.org/x"]
let ends = ["\n", "\n", "\n", "\n\n", "\r\n", "\r", "  \n"]
func note() -> String { (0..<n(1...8)).map { _ in pick(heads) + (0..<n(0...3)).map { _ in pick(words) }.joined(separator: pick([" ", ""])) + pick(ends) }.joined() }
func told(_ b: ScratchpadMarkdownBlock) -> String {
    var kind = "words", number = 0, deep = 0, task = "-"
    switch b.kind {
    case .paragraph: break
    case .heading(let v): kind = "heading"; number = v
    case .unorderedListItem(let d): kind = "item"; deep = d
    case .taskListItem(let d, let done, let at): kind = "item"; deep = d; task = "\(done),\(at)"
    case .orderedListItem(let o, let d): kind = "number"; number = o; deep = d
    case .quote(let d): kind = "quote"; deep = d
    case .code: kind = "code"
    case .thematicBreak: kind = "line"
    }
    return "\(kind),\(number),\(deep),\(b.quoteDepth),\(task),\(String(b.text.characters))\u{1}"
}
let a = CommandLine.arguments, notes = (0..<Int(a[1])!).map { _ in note() }
try! notes.joined(separator: "\u{2}").write(toFile: a[2], atomically: true, encoding: .utf8)
let start = Date()
let out = notes.map { ScratchpadSupport.markdownPreview($0).map(told).joined() }
print(-start.timeIntervalSinceNow)
try! out.joined(separator: "\u{2}").write(toFile: a[3], atomically: true, encoding: .utf8)
