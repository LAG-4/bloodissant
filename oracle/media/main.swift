// Prints random cases for converting media, with what Vorssaint makes of each. Text is written as hex.
import AppKit

struct Mix: RandomNumberGenerator { var s: UInt64 = 23; mutating func next() -> UInt64 { s = s &+ 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var g = Mix()
typealias M = MediaSupport
func n(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &g) }
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &g)! }
func chance(_ k: Int) -> Bool { n(1...k) == 1 }
func hex(_ s: String) -> String { s.isEmpty ? "-" : "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
func f(_ v: Double) -> String { "\(v)" }
func s(_ z: CGSize) -> String { "\(Double(z.width)),\(Double(z.height))" }
func length() -> Double { pick([Double(n(1...30000)), Double(n(1...6000)), Double(n(1...4000)) / 8, 0.4, 1, 1920, 1080, 4032, 3024]) }
let kinds = MediaImageResizeKind.allCases, modes = MediaImageExactResizeMode.allCases, formats = MediaImageFormat.allCases
func resize() -> MediaImageResizeMode { MediaImageResizeMode(kind: pick(kinds), maxDimension: pick([n(-5...25000), 1600, 64]), width: n(-3...22000), height: pick([n(-3...22000), n(1...900)]), exactMode: pick(modes)) }
func told(_ r: MediaImageResizeMode) -> String { "\(r.kind.rawValue),\(r.maxDimension),\(r.width),\(r.height),\(r.exactMode.rawValue)" }
// Without letters macOS spells in two ways, and without the mark it drops from the front of a name.
let bits = ["a", "Boat", " ", "  ", ".", "..", "-", "/", ":", "\\", "\n", "\t", "e\u{301}", "👩‍👩‍👧", "🇵🇹", "日本", "{name}", "{date}", "{time}", "{datetime}", "{index}", "{index:03}", "{index:07}", "{index:06}", "{counter:05}", "\u{110BD}", "{counter:02}", "{counter}", "{width}", "{height}", "{format}", "{ext}", "{x", "\u{200B}", "\u{200E}", "\u{2028}", "a\u{FEFF}", "\u{AD}", "\u{A0}", "\u{3000}", ".jpg", ".tar.gz", "_", "%", String(repeating: "long ", count: 30), String(repeating: "ж", count: 60)]
func words(_ most: Int = 6) -> String { (0..<n(0...most)).map { _ in pick(bits) }.joined() }
func file() -> String { let w = words().replacingOccurrences(of: "/", with: ""); return "/Users/x/" + pick(["", "Pictures/", "A b.c/"]) + (w.isEmpty || w == "." || w == ".." ? "f" : w) + pick(["", ".jpg", ".MOV", ".heic"]) }
final class Shelf: FileManager { var have = Set<String>(); override func fileExists(atPath p: String) -> Bool { have.contains(p) } }

for _ in 0..<(Int(CommandLine.arguments[1]) ?? 20000) {
    switch n(0...9) {
    case 0:
        let from = CGSize(width: length(), height: length()), r = resize(), to = r.targetSize(for: from)
        let rect = Cut.imageDrawRect(sourceSize: from, canvasSize: to, resizeMode: r)
        print("size", s(from), told(r), s(to), M.imageRenderSizeIsSafe(to), M.imageDecodeMaxPixel(sourceSize: from, targetSize: to, resizeMode: r) ?? -1, "\(Double(rect.minX)),\(Double(rect.minY)),\(Double(rect.width)),\(Double(rect.height))")
    case 1:
        let canvas = CGSize(width: length(), height: length()), c = CGSize(width: length() / 8, height: length() / 9), m = CGFloat(n(0...300)), p = pick(MediaImageWatermarkPosition.allCases), o = Cut.watermarkOrigin(position: p, contentSize: c, canvasSize: canvas, margin: m)
        print("mark", p.rawValue, s(c), s(canvas), f(m), "\(Double(o.x)),\(Double(o.y))")
    case 2:
        let target = M.targetBytes(megabytes: n(-3...600)), secs = pick([Double(n(1...90000)) / 10, 30, 0.1]), from = CGSize(width: n(16...7680), height: n(16...4320)), fps = pick([0, 23.976, 24, 29.97, 30, 60, 120, .nan]), sound = chance(2), scale = pick([1, 0.9, 0.41, 1.5])
        let made = Int64(n(0...900_000_000)), p = M.videoSizePlan(targetBytes: target, duration: secs, sourceSize: from, frameRate: fps, hasAudio: sound, scale: scale)
        print("film", target, f(secs), s(from), f(fps), sound, f(scale), p.map { "\(s($0.size)),\($0.videoBitRate),\($0.audioBitRate)" } ?? "-", made, M.targetRetryScale(current: scale, actualBytes: made, targetBytes: target).map(f) ?? "-")
    case 3:
        let w = n(1...2000), fps = pick([Double(n(1...40)), 6, 7.4, 12]), made = Int64(n(0...90_000_000)), target = M.targetBytes(megabytes: n(1...40)), secs = Double(n(0...800)) / 10
        let p = M.gifSizePlan(width: w, fps: fps, actualBytes: made, targetBytes: target)
        print("gif", w, f(fps), made, target, p.map { "\($0.width),\($0.fps)" } ?? "-", f(secs), M.safeGIFFrameCount(duration: secs, fps: fps) ?? -1, M.maximumGIFDuration(fps: fps), f(M.targetGIFStartFPS(duration: secs)), M.targetGIFStartWidth(sourceWidth: CGFloat(w)), f(M.sanitizedFPS(fps, fallback: 12, maxFPS: 30)))
    case 4:
        let a = Double(n(-50...400)) / 10, b = Double(n(-50...400)) / 10, l = Double(n(-5...3000)) / 100
        let t = M.sanitizedTrim(start: a, end: b, assetDuration: l)
        var d = MediaDurationLoading(); let q = d.start(url: URL(fileURLWithPath: "/a"), tool: .gifMaker)!
        print("trim", f(a), f(b), f(l), "\(t.start),\(t.end)", d.finish(q, duration: l).map(f) ?? "-")
    case 5:
        let from = CGSize(width: n(1...7000), height: n(1...7000)), most = n(1...5000), q = pick([0.28, 0.68, 0.88, 0.4, 0.58, 0.82, Double(n(0...100)) / 100]), o = M.scaledVideoSize(source: from, maxDimension: most)
        print("preset", s(from), most, f(q), Cut.avconvertPreset(codec: .h264, maxDimension: max(Int(o.width), Int(o.height)), quality: q))
    case 6, 7:
        let p = file(), pattern = pick([words(), words(), "", "  ", "{name}-{index:03}"]), z = CGSize(width: length(), height: length()), i = n(-1...12000), at = n(0...2_600_000_000), k = pick(formats)
        print("name", hex(p), hex(pattern), i, at, s(z), k.rawValue, hex(M.visibleOutputBaseName(for: URL(fileURLWithPath: p))), hex(MediaImageRenamePattern(pattern).outputBaseName(for: URL(fileURLWithPath: p), index: i, date: Date(timeIntervalSince1970: TimeInterval(at)), size: z, format: k)))
    case 8:
        let dir = pick(["/", "/Users/x", "/a b/c.d"]), name = words(), end = pick(["jpg", "mp4", "heic"]), shelf = Shelf()
        // Marks one free name after another as taken, so that the numbers are reached.
        for _ in 0..<n(0...4) { shelf.have.insert(M.uniqueOutputURL(in: URL(fileURLWithPath: dir), baseName: name, fileExtension: end, fileManager: shelf).path) }
        let out = M.uniqueOutputURL(in: URL(fileURLWithPath: dir), baseName: name, fileExtension: end, fileManager: shelf)
        let other = pick(["jpg", "JPG", "pdf"]), again = M.outputURLByReplacingExtension(out, fileExtension: other, fileManager: shelf)
        print("free", hex(dir), hex(name), end, hex(out.path), other, hex(again.path), shelf.have.sorted().map(hex).joined(separator: ",") + ",")
    default:
        func mark() -> MediaImageWatermark { var m = MediaImageWatermark(kind: pick(MediaImageWatermarkKind.allCases), text: words(2), logoPath: pick(["", " ", "/l.png"]), position: pick(MediaImageWatermarkPosition.allCases), margin: n(0...50)); if chance(6) { m.opacity = 1.5 }; return m }
        let all = (0..<n(0...4)).map { i in MediaImageProfile(id: pick(["", " a ", "a", "b", "c\(i)"]), name: words(2), options: MediaImageOptions(quality: Double(n(1...100)) / 100, maxDimension: n(1...9000), format: pick(formats), stripMetadata: chance(2), resizeMode: resize(), watermark: mark(), renamePattern: MediaImageRenamePattern(words(2)), background: pick(MediaImageBackground.allCases), preserveModificationDate: chance(2))) }
        var raw = String(decoding: try! JSONEncoder().encode(all), as: UTF8.self)
        if chance(3) { let (a, b) = pick([("\"jpeg\"", "\"webp\""), ("\"kind\":\"exact\"", "\"kind\":\"odd\""), ("\"exactMode\":\"fit\",", ""), ("\"opacity\"", "\"opaque\""), ("\"white\"", "\"pink\""), ("\"center\"", "\"middle\""), ("]", ""), ("\"width\":", "\"wide\":"), ("\"maxDimension\":", "\"m\":"), ("\"height\":", "\"new\":true,\"height\":"), ("\"logo\"", "\"picture\"")]); raw = raw.replacingOccurrences(of: a, with: b) }
        let got = (try? JSONDecoder().decode([MediaImageProfile].self, from: Data(raw.utf8))).map(M.sanitizedImageProfiles) ?? []
        print("kept", hex(raw), got.map { p in let o = p.options, w = o.watermark; return hex([p.id.count == 36 ? "new" : p.id, p.name, f(o.quality), "\(o.maxDimension)", o.format.rawValue, "\(o.stripMetadata)", told(o.resizeMode), w.kind.rawValue, w.text, w.logoPath, w.position.rawValue, f(w.opacity), "\(w.margin)", f(w.scale), o.renamePattern.rawValue, o.background.rawValue, "\(o.preserveModificationDate)", "\(w.usesText)", "\(w.usesLogo)"].joined(separator: "\u{1}")) }.joined(separator: ",") + ",")
    }
}
