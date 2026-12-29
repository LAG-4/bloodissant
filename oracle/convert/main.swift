import AppKit
import Combine
// theirs TOOL IN OUT JSON-like key=value…
let a = CommandLine.arguments
var kv: [String: String] = [:]
for x in a.dropFirst(4) { let p = x.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false); kv[String(p[0])] = String(p[1]) }
let s = MediaService()
let i = URL(fileURLWithPath: a[2]), o = URL(fileURLWithPath: a[3])
let target = Int64(kv["target"] ?? "0")!
let began = Date()
var sink: AnyCancellable?
sink = s.$state.sink { st in
    switch st {
    case let .completed(r):
        print(String(format: "%.2fs", Date().timeIntervalSince(began)), r.originalBytes, r.outputBytes, r.text ?? ""); exit(0)
    case let .failed(f): print(String(format: "%.2fs", Date().timeIntervalSince(began)), f); exit(0)
    default: break
    }
}
switch a[1] {
case "video": s.compressVideo(inputURL: i, outputURL: o, options: MediaVideoOptions(start: 0, end: 0, quality: 0.7, maxDimension: 1280, fps: 30, keepAudio: true, codec: .h264, sizing: target > 0 ? .targetSize : .resolution, targetBytes: target))
case "gif": s.makeGIF(inputURL: i, outputURL: o, options: MediaGIFOptions(start: 0, end: 0, quality: 0.7, width: Int(kv["most"] ?? "1280")!, fps: 12, loops: true, sizing: target > 0 ? .targetSize : .resolution, targetBytes: target))
case "text": s.extractText(inputURL: i, outputURL: o, options: MediaTextOptions(accurate: true, languageCorrection: true, recognitionLanguages: ["en-US"]))
default:
    let mark = MediaImageWatermark(kind: MediaImageWatermarkKind(rawValue: kv["mark"] ?? "off")!, text: "Paper Boat", logoPath: kv["logo"] ?? "", position: .bottomRight, opacity: 0.45, margin: 32, scale: 0.18)
    let opt = MediaImageOptions(quality: 0.72, maxDimension: 1600, format: MediaImageFormat(rawValue: kv["format"] ?? "jpeg")!, stripMetadata: kv["keep"] == nil, resizeMode: .maxDimension(1600), watermark: mark)
    if let many = kv["many"] { s.processImages(inputURLs: many.split(separator: ":").map { URL(fileURLWithPath: String($0)) }, outputDirectory: o, options: opt) }
    else { s.compressImage(inputURL: i, outputURL: o, options: opt) }
}
RunLoop.main.run()
