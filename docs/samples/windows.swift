// Draws made-up windows for the window switcher's pictures, and the list that names them. windows.swift OUT_FOLDER
import AppKit
let out = CommandLine.arguments[1]
let ink = NSColor(white: 0.16, alpha: 1), dim = NSColor(white: 0.55, alpha: 1)
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: NSColor, _ r: CGFloat = 0) { c.setFill(); NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r).fill() }
func say(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ c: NSColor = ink, _ weight: NSFont.Weight = .regular, serif: Bool = false) {
    let f = serif ? NSFont(name: "NewYork-Bold", size: size) ?? NSFont(name: "Georgia-Bold", size: size)! : NSFont.systemFont(ofSize: size, weight: weight)
    (s as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [.font: f, .foregroundColor: c])
}
func window(_ name: String, _ w: Int, _ h: Int, _ paper: NSColor, _ draw: (CGFloat, CGFloat) -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform(); t.translateX(by: 0, yBy: CGFloat(h)); t.scaleX(by: 1, yBy: -1); t.concat()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: NSGraphicsContext.current!.cgContext, flipped: true)
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: w, height: h), xRadius: 18, yRadius: 18).addClip()
    box(0, 0, CGFloat(w), CGFloat(h), paper); draw(CGFloat(w), CGFloat(h))
    for (i, c) in [NSColor(red: 1, green: 0.37, blue: 0.34, alpha: 1), NSColor(red: 1, green: 0.74, blue: 0.18, alpha: 1), NSColor(red: 0.16, green: 0.79, blue: 0.25, alpha: 1)].enumerated() { box(18 + CGFloat(i) * 24, 18, 15, 15, c, 7.5) }
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}
func hills(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hue: CGFloat) {
    NSGraphicsContext.saveGraphicsState(); NSBezierPath(rect: NSRect(x: x, y: y, width: w, height: h)).addClip()
    NSGradient(starting: NSColor(hue: hue, saturation: 0.35, brightness: 0.98, alpha: 1), ending: NSColor(hue: hue + 0.42, saturation: 0.35, brightness: 0.95, alpha: 1))!.draw(in: NSRect(x: x, y: y, width: w, height: h), angle: 90)
    box(x + w * 0.68, y + h * 0.18, h * 0.16, h * 0.16, .white, h * 0.08)
    for k in 0..<4 { let p = NSBezierPath(); p.move(to: NSPoint(x: x, y: y + h)); let base = y + h * (0.45 + 0.14 * CGFloat(k))
        for i in stride(from: 0, through: w, by: 6) { p.line(to: NSPoint(x: x + i, y: base + sin(i / w * 7 + CGFloat(k) * 1.9) * h * 0.09)) }
        p.line(to: NSPoint(x: x + w, y: y + h)); NSColor(hue: hue + 0.45, saturation: 0.35 + 0.12 * CGFloat(k), brightness: 0.75 - 0.15 * CGFloat(k), alpha: 1).setFill(); p.fill() }
    NSGraphicsContext.restoreGraphicsState()
}
let cream = NSColor(red: 0.99, green: 0.98, blue: 0.95, alpha: 1), side = NSColor(white: 0.94, alpha: 1)
window("regatta", 1100, 740, .white) { w, h in
    box(0, 0, w, 52, side); box(w * 0.28, 12, w * 0.44, 28, .white, 9); say("harbour.example/regatta", w * 0.39, 17, 14, dim)
    hills(0, 52, w, 330, 0.08); say("Harbour Regatta", 60, 420, 58, ink, .bold, serif: true); say("Saturday 14 June, first start at 9:40", 62, 500, 24, dim)
    for i in 0..<3 { box(62 + CGFloat(i) * 330, 560, 300, 140, cream, 14); say(["Course A", "Course B", "Juniors"][i], 84 + CGFloat(i) * 330, 584, 24, ink, .semibold); say(["14 boats", "9 boats", "22 boats"][i], 84 + CGFloat(i) * 330, 620, 19, dim) } }
window("note", 820, 700, cream) { w, h in
    say("Packing list", 60, 90, 44, ink, .bold); for (i, s) in ["Life jackets, four", "Radio and spare battery", "Sandwiches", "Sun cream", "The blue rope", "Flags for the finish"].enumerated() { let y = 180 + CGFloat(i) * 66
        box(62, y, 26, 26, i < 3 ? NSColor(red: 0.95, green: 0.72, blue: 0.1, alpha: 1) : NSColor(white: 0.86, alpha: 1), 13); say(s, 108, y - 3, 26, i < 3 ? dim : ink) } }
window("mail", 1200, 760, .white) { w, h in
    box(0, 0, 380, h, side); for i in 0..<7 { let y = 74 + CGFloat(i) * 96; if i == 1 { box(12, y - 10, 356, 88, NSColor(red: 0.2, green: 0.5, blue: 0.98, alpha: 1), 12) }
        say(["Ines", "Harbour Office", "Tomek", "Print shop", "Ada", "Marina café", "Lena"][i], 32, y, 21, i == 1 ? .white : ink, .semibold); say(["Boat trailer", "Berths for Saturday", "Re: start times", "Your flags are ready", "Photos from May", "Lunch for 40", "Tide table"][i], 32, y + 30, 18, i == 1 ? .white : dim) }
    say("Berths for Saturday", 430, 84, 34, ink, .bold); say("Harbour Office", 430, 134, 19, dim)
    for i in 0..<9 { box(430, 200 + CGFloat(i) * 38, [690, 640, 700, 420, 0, 670, 610, 690, 280][i], 12, NSColor(white: 0.86, alpha: 1), 6) } }
window("photo", 1000, 720, NSColor(white: 0.1, alpha: 1)) { w, h in hills(40, 60, w - 80, h - 100, 0.55) }
window("sheet", 1100, 700, .white) { w, h in
    box(0, 0, w, 52, side); for r in 0..<14 { for c in 0..<6 { let x = 20 + CGFloat(c) * 178, y = 76 + CGFloat(r) * 44; box(x, y, 172, 38, r == 0 ? NSColor(red: 0.16, green: 0.62, blue: 0.42, alpha: 1) : r % 2 == 0 ? NSColor(white: 0.97, alpha: 1) : .white, 4)
        say(r == 0 ? ["Boat", "Class", "Crew", "Sail", "Start", "Finish"][c] : c == 0 ? ["Kestrel", "Merle", "Puffin", "Otter", "Tern", "Gannet", "Skua", "Plover", "Egret", "Heron", "Curlew", "Dunlin", "Knot"][r - 1] : ["", "Laser", "\(r % 3 + 1)", "\(140 + r * 7)", "9:4\(r % 10)", "10:\(10 + r * 3)"][c], x + 12, y + 9, 17, r == 0 ? .white : ink, r == 0 ? .semibold : .regular) } } }
window("map", 1000, 760, NSColor(red: 0.67, green: 0.85, blue: 0.93, alpha: 1)) { w, h in
    let p = NSBezierPath(); p.move(to: NSPoint(x: 0, y: 260)); p.curve(to: NSPoint(x: 560, y: h), controlPoint1: NSPoint(x: 420, y: 200), controlPoint2: NSPoint(x: 330, y: 560)); p.line(to: NSPoint(x: 0, y: h)); NSColor(red: 0.93, green: 0.92, blue: 0.86, alpha: 1).setFill(); p.fill()
    let q = NSBezierPath(); q.move(to: NSPoint(x: 0, y: 420)); q.curve(to: NSPoint(x: 330, y: h), controlPoint1: NSPoint(x: 260, y: 430), controlPoint2: NSPoint(x: 230, y: 600)); q.lineWidth = 16; NSColor.white.setStroke(); q.stroke()
    for (x, y, s) in [(470.0, 250.0, "Start"), (700.0, 420.0, "Buoy 2"), (560.0, 560.0, "Finish")] { box(x, y, 30, 30, NSColor(red: 0.93, green: 0.26, blue: 0.21, alpha: 1), 15); say(s, x + 40, y + 2, 22, ink, .semibold) } }
let A = "/System/Applications"
try! """
/System/Cryptexes/App/System/Applications/Safari.app|Harbour Regatta|\(out)/regatta.png|
\(A)/Notes.app|Packing list|\(out)/note.png|
\(A)/Mail.app|Berths for Saturday|\(out)/mail.png|
\(A)/Preview.app|Finish line.jpg|\(out)/photo.png|
/System/Cryptexes/App/System/Applications/Safari.app|Tide table, June||small
\(A)/Maps.app|Course B|\(out)/map.png|full
\(A)/TextEdit.app|Boats and times|\(out)/sheet.png|
/System/Library/CoreServices/Finder.app|||
\(A)/Music.app|Music||veiled
""".write(toFile: "\(out)/windows.txt", atomically: true, encoding: .utf8)
