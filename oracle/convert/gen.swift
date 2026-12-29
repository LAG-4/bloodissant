// Makes test files: a moving video with a tone, a portrait one, pictures with and without transparency, a rotated one and a page of text.
import AVFoundation; import AppKit
let dir = URL(fileURLWithPath: CommandLine.arguments[1])
func pic(_ w: Int, _ h: Int, alpha: Bool, _ draw: (CGContext) -> Void) -> CGImage {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: (alpha ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast).rawValue)!
    draw(c); return c.makeImage()!
}
func scene(_ c: CGContext, _ w: Int, _ h: Int, _ t: Double) {
    for i in 0..<24 { c.setFillColor(NSColor(hue: CGFloat(i) / 24, saturation: 0.7, brightness: 0.9, alpha: 1).cgColor); c.fill(CGRect(x: i * w / 24, y: 0, width: w / 24 + 1, height: h)) }
    c.setFillColor(NSColor.white.cgColor); let r = Double(min(w, h)) / 5
    c.fillEllipse(in: CGRect(x: (Double(w) - 2 * r) * (0.5 + 0.5 * sin(t * 2)), y: Double(h) / 2 - r + r * cos(t * 3), width: 2 * r, height: 2 * r))
}
func save(_ i: CGImage, _ name: String, _ type: String, _ p: [CFString: Any] = [:]) { let d = CGImageDestinationCreateWithURL(dir.appendingPathComponent(name) as CFURL, type as CFString, 1, nil)!; CGImageDestinationAddImage(d, i, p as CFDictionary); CGImageDestinationFinalize(d) }
save(pic(4032, 3024, alpha: false) { scene($0, 4032, 3024, 0.4) }, "photo.jpg", "public.jpeg", [kCGImagePropertyExifDictionary: [kCGImagePropertyExifISOSpeedRatings: [200]], kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 12.5, kCGImagePropertyGPSLatitudeRef: "N"]])
save(pic(1200, 800, alpha: false) { scene($0, 1200, 800, 1.4) }, "turned.jpg", "public.jpeg", [kCGImagePropertyOrientation: 6])
save(pic(900, 900, alpha: true) { c in c.setFillColor(NSColor.systemPurple.cgColor); c.fillEllipse(in: CGRect(x: 100, y: 100, width: 700, height: 700)) }, "logo.png", "public.png")
save(pic(640, 400, alpha: false) { scene($0, 640, 400, 2.1) }, "small.heic", "public.heic")
let page = NSImage(size: NSSize(width: 1000, height: 500)); page.lockFocus(); NSColor.white.setFill(); NSRect(x: 0, y: 0, width: 1000, height: 500).fill()
("Paper boats float\nfor about nine minutes.\nThen they sink." as NSString).draw(at: NSPoint(x: 60, y: 120), withAttributes: [.font: NSFont.systemFont(ofSize: 60)]); page.unlockFocus()
save(page.cgImage(forProposedRect: nil, context: nil, hints: nil)!, "text.png", "public.png")
func film(_ name: String, _ w: Int, _ h: Int, _ secs: Double, turn: Bool, sound: Bool) {
    let url = dir.appendingPathComponent(name); try? FileManager.default.removeItem(at: url)
    let wr = try! AVAssetWriter(outputURL: url, fileType: .mov)
    let vi = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h, AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 12_000_000]])
    if turn { vi.transform = CGAffineTransform(rotationAngle: .pi / 2) }
    let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: vi, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h])
    wr.add(vi); var ai: AVAssetWriterInput?
    if sound { ai = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 128000]); wr.add(ai!) }
    wr.startWriting(); wr.startSession(atSourceTime: .zero)
    let g = DispatchGroup(); g.enter(); var n = 0
    vi.requestMediaDataWhenReady(on: DispatchQueue(label: "v")) { while vi.isReadyForMoreMediaData {
        if n >= Int(secs * 30) { vi.markAsFinished(); g.leave(); return }
        var b: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &b); CVPixelBufferLockBaseAddress(b!, [])
        let c = CGContext(data: CVPixelBufferGetBaseAddress(b!), width: w, height: h, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(b!), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        scene(c, w, h, Double(n) / 30); CVPixelBufferUnlockBaseAddress(b!, []); ad.append(b!, withPresentationTime: CMTime(value: CMTimeValue(n), timescale: 30)); n += 1 } }
    if let ai { g.enter(); var k = 0; var d = AudioStreamBasicDescription(mSampleRate: 48000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: 8, mFramesPerPacket: 1, mBytesPerFrame: 8, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0); var f: CMAudioFormatDescription?; CMAudioFormatDescriptionCreate(allocator: nil, asbd: &d, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &f)
        ai.requestMediaDataWhenReady(on: DispatchQueue(label: "a")) { while ai.isReadyForMoreMediaData {
            if k >= Int(secs * 48000) { ai.markAsFinished(); g.leave(); return }
            var s = [Float](repeating: 0, count: 2048); for i in 0..<1024 { let v = Float(sin(Double(k + i) * 2 * .pi * 440 / 48000) * 0.2); s[2 * i] = v; s[2 * i + 1] = v }
            var bb: CMBlockBuffer?; CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: 8192, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: 8192, flags: 0, blockBufferOut: &bb); CMBlockBufferReplaceDataBytes(with: s, blockBuffer: bb!, offsetIntoDestination: 0, dataLength: 8192)
            var sb: CMSampleBuffer?; CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: bb!, formatDescription: f!, sampleCount: 1024, presentationTimeStamp: CMTime(value: CMTimeValue(k), timescale: 48000), packetDescriptions: nil, sampleBufferOut: &sb); ai.append(sb!); k += 1024 } } }
    g.wait(); let s = DispatchSemaphore(value: 0); wr.finishWriting { s.signal() }; s.wait(); print(name, wr.status.rawValue)
}
film("clip.mov", 1920, 1080, 12, turn: false, sound: true); film("tall.mov", 1280, 720, 6, turn: true, sound: false)
