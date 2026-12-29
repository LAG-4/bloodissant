// Prints random cases for the scratchpad, with what Vorssaint makes of each. Text is written as hex.
import Foundation

struct Mix: RandomNumberGenerator { var s: UInt64 = 31; mutating func next() -> UInt64 { s = s &+ 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var g = Mix()
typealias S = ScratchpadSupport
func n(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &g) }
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &g)! }
func chance(_ k: Int) -> Bool { n(1...k) == 1 }
func hex(_ s: String) -> String { s.isEmpty ? "-" : "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
let marks = ["*", "*", "**", "***", "****", "~~", "`", "``", "a", "word", " ", "  ", "[", "]", "(", ")", "](", "!", "\\", "[a](b)", "![p](q)", "[x [y] z](u(v)w)", "**bold**", "*it*", "é", "👩‍👩‍👧", "日", "\n"]
let heads = ["# ", "## ", "### ", "#### ", "####### ", "#", "- ", "* ", "+ ", "> ", ">", "> > ", "1. ", "12. ", "3) ", "9223372036854775807. ", "99999999999999999999. ", "-", "  ", "\t", " ", "[ ] ", "[x] ", "[X]", "[] ", "[]", "[", "]", "word", "two words", "é", "🇵🇹", "日本", "", "\u{A0}"]
let ends = ["\n", "\n", "\n", "\n", "\n\n"], odd = ["\n", "\r\n", "\r", "\u{2028}", "\u{2029}", "\u{85}", "\n"]
func inline() -> String { (0..<n(0...9)).map { _ in pick(marks) }.joined() }
func lines(_ e: [String]) -> String { (0..<n(1...5)).map { _ in (0..<n(0...4)).map { _ in pick(heads) }.joined() + pick(e) }.joined() + (chance(2) ? pick(heads) : "") }
/// A place between two characters, never inside one, as a text view gives.
func spot(_ s: String) -> Int { let i = s.index(s.startIndex, offsetBy: n(0...s.count)); return NSRange(s.startIndex..<i, in: s).length }
func range(_ s: String) -> NSRange { let a = spot(s), b = chance(3) ? a : spot(s); return NSRange(location: min(a, b), length: abs(a - b)) }
func told(_ r: NSRange) -> String { "\(r.location),\(r.length)" }
func ids(_ k: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-4000-8000-0000000000%02d", k))! }
func told(_ d: ScratchpadDocument?) -> String { guard let d else { return "-" }; return "\(d.selectedID.uuidString)/" + d.pads.map { "\($0.id.uuidString),\(hex($0.name)),\(hex($0.text)),\($0.modifiedAt.map { "\($0.timeIntervalSinceReferenceDate)" } ?? "-")" }.joined(separator: "/") }

for _ in 0..<(Int(CommandLine.arguments[1]) ?? 20000) {
    switch n(0...8) {
    case 0, 1:
        let s = inline(), r = range(s), m = pick([ScratchpadMark.bold, .italic, .italic, .strikethrough, .code, .link]), e = S.edit(applying: m, to: s, selection: r)
        print("mark", m.rawValue, hex(s), told(r), told(e.range), hex(e.replacement), told(e.selection))
    case 2, 3:
        let s = lines(ends), r = range(s), m = pick([ScratchpadMark.heading, .bullet, .numbered, .quote]), e = S.edit(applying: m, to: s, selection: r)
        print("mark", m.rawValue, hex(s), told(r), told(e.range), hex(e.replacement), told(e.selection))
    case 4:
        let s = lines(chance(4) ? ["\n", "\r\n", "\r"] : ends), r = chance(8) ? range(s) : NSRange(location: spot(s), length: 0), e = S.lineBreakEdit(in: s, selection: r)
        print("break", hex(s), told(r), told(e.range), hex(e.replacement), e.caret)
    case 5:
        let s = lines(odd), r = range(s), up = chance(2), e = PlainTextLineMover.moving(up ? .up : .down, in: s, selection: r)
        print("move", hex(s), up, told(r), e.map { "\(hex($0.text)) \(told($0.selection))" } ?? "- -")
    case 6:
        let s = lines(ends), at = spot(s), box = chance(2) ? at : (s as NSString).range(of: "[", range: NSRange(location: at, length: (s as NSString).length - at)).location, e = box == NSNotFound ? nil : S.taskToggleEdit(box: box, in: s)
        let whole = s as NSString, line = whole.lineRange(for: NSRange(location: at, length: 0)), before = whole.substring(with: NSRange(location: line.location, length: at - line.location)) + pick(["", "["])
        print("tick", hex(s), box == NSNotFound ? 999999 : box, e.map { "\(told($0.range)) \(hex($0.replacement))" } ?? "- -", hex(before), S.completesEmptyTaskBox(before: before))
    case 7:
        let c = pick(["t", "T", "w", "g", "F", "x", ""]), only = chance(2), shift = chance(2), tabs = pick([1, 2, 11, 12])
        let a = ScratchpadFocusedShortcut.action(charactersIgnoringModifiers: c, commandOnly: true, shift: shift, canCreatePad: tabs < 12, canClosePad: tabs > 1)
        let v = pick([Double(n(0...400)) / 10, .nan, .infinity]); _ = only
        print("key", hex(c), shift, tabs, a.map { "\($0)" } ?? "none", v, S.sanitizedTextSize(v), S.sanitizedBackgroundOpacity(v / 20))
    default:
        let names = ["Scratchpad", "text", "Scratchpad 1", "Scratchpad 2", "Scratchpad 3", " a  b\n", "", " ", String(repeating: "é", count: 45), "x/y:z", "👩‍👩‍👧"]
        let pads = (0..<n(0...14)).map { _ in let t = pick(["", "text", "a\nb"]); return ScratchpadPad(id: ids(n(1...16)), name: pick(names), text: t, modifiedAt: chance(4) ? nil : Date(timeIntervalSinceReferenceDate: Double(n(0...5_000_000)))) }
        var raw = String(decoding: ScratchpadDocument(pads: pads, selectedID: ids(n(1...16))).encoded()!, as: UTF8.self)
        if chance(5) { let (a, b) = pick([("\"text\"", "\"words\""), ("-4000-", "-40-"), ("\"modifiedAt\"", "\"new\""), ("]", ""), ("-8000-", "-80zz-"), ("\"selectedID\"", "\"selected\""), ("\"pads\"", "\"extra\":1,\"pads\"")]); raw = raw.replacingOccurrences(of: a, with: b) }
        var d = ScratchpadDocument.decoded(Data(raw.utf8), defaultName: "Scratchpad")
        // An empty list gets a new id each time.
        if d?.pads.count == 1, let p = d?.pads[0], !(1...16).contains(where: { ids($0) == p.id }) { d = ScratchpadDocument(pads: [ScratchpadPad(id: ids(99), name: p.name, text: p.text, modifiedAt: p.modifiedAt)], selectedID: ids(99)) }
        let start = told(d), to = ids(n(1...16)), step = pick(["add", "pick", "rename", "remove", "put", "expire"]), name = pick(names), keep = pick(ScratchpadRetention.allCases), now = Date(timeIntervalSinceReferenceDate: Double(n(0...9_000_000)))
        var next = d
        switch step {
        case "add": next = d?.addingPad(defaultName: "Scratchpad", id: ids(50))
        case "pick": next = d?.selecting(to)
        case "rename": next = d?.renaming(to, to: name)
        case "remove": next = d?.removing(to)
        case "put": next?.updateSelectedText(name, modifiedAt: now)
        default: next?.applyRetention(keep, now: now)
        }
        print("tabs", hex(raw), start, step, to, hex(name), keep.rawValue, now.timeIntervalSinceReferenceDate, told(next), hex(S.exportFileName(title: name, date: Date(timeIntervalSince1970: 1_800_000_000))))
    }
}
