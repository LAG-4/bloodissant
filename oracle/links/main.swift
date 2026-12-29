// Random links and rules with Vorssaint's answer. See oracle/run.sh. Fields: hex of link, names, sites, off, host, result, removed.
import Foundation

struct Rng: RandomNumberGenerator { var s: UInt64
    mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; var x = s; x ^= x >> 33; x = x &* 0xff51afd7ed558ccd; x ^= x >> 33; return x } }
var g = Rng(s: 11)
func pick<T>(_ a: [T]) -> T { a[Int(g.next() % UInt64(a.count))] }
func hex(_ s: String) -> String { "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
let hosts = ["youtube.com", "www.YouTube.com", "youtu.be", "x.com", "notx.com", "open.spotify.com", "reddit.com", "a.example.com", "instagram.com", "tiktok.com", "m.bilibili.com", "xiaohongshu.com", "example.com:8080", "me@example.com", "localhost", "b\u{fc}cher.de", "[::1]"]
let names = ["utm_source", "UTM_Medium", "%75tm_x", "utm_%ff", "fbclid", "gclid", "si", "t", "s", "pp", "feature", "ref", "%24deep_link", "$3p", "ts", "timestamp", "q", "id", "igsh", "igshid", "share_id", "vd_source", "", "caf\u{e9}", "%C3%A9", "%zz", "xsec_source", "ref_src", "a%20b", "K\u{130}"]
let globals = ["", "ref", " Ref , q\nid", "\u{a0}ref\u{3000},q", ",,", "utm_source, caf\u{e9}"], sites = ["", "example.com|q", "Example.com|Q,youtube.com|v,|t", "bad,a|", "com|s"]
let offs = ["", "|utm_*", "youtube.com|si,|fbclid", "|ref,example.com|q", "x.com|t,reddit.com|$3p"]
var out = ""
for _ in 0..<Int(CommandLine.arguments[1])! {
    var link = pick(["https://", "http://", "HTTPS://", "https://", "ftp://", "mailto:", ""]) + pick(hosts) + pick(["", "/", "/a/b", "/w\u{e4}tch", "/%41;x=1", "/a b"])
    let n = Int(g.next() % 6)
    if n > 0 { link += "?" + (0..<n).map { _ in pick(names) + pick(["", "=", "=1", "=a%26b", "=x=y", "=\u{65e5}", "=e\u{301}", "=%"]) }.joined(separator: pick(["&", "&", "&", "&&", ";"])) }
    link += pick(["", "", "#top", "#a?utm_source=1&b", "#"])
    if g.next() % 20 == 0 { link = pick([" ", "\u{a0}", "\u{2003}"]) + link + pick(["\n", "\u{3000}"]) }
    let a = pick(globals), b = pick(sites), c = pick(offs)
    let r = URLCleaning.clean(link, rules: URLCleaning.rules(globalNames: a, siteNames: b, disabledNames: c))
    let host = URLComponents(string: link.trimmingCharacters(in: .whitespacesAndNewlines))?.host ?? ""
    out += [link, a, b, c, host, r?.url ?? "-", (r?.removed ?? []).joined(separator: ",")].map(hex).joined(separator: " ") + "\n"
}
print(out, terminator: "")
