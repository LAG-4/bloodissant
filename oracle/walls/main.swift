import Foundation
// list APPLE-FOLDER FOLDER… : what the wallpaper page would show.  change PICTURE FOLDER : changes every *.plist there into *.theirs.
let a = CommandLine.arguments
if a[1] == "list" {
    let began = Date()
    var own: [URL] = []
    for f in a.dropFirst(3) { own += WallpaperSupport.images(inFolder: URL(fileURLWithPath: f, isDirectory: true)) }
    let all = WallpaperSupport.merge(apple: WallpaperSupport.enumerateAppleEntries(at: URL(fileURLWithPath: a[2], isDirectory: true)), own: WallpaperSupport.ownEntries(from: own))
    FileHandle.standardError.write(String(format: "%.3f", Date().timeIntervalSince(began)).data(using: .utf8)!)
    for e in all { print([e.id, e.imageURL.path, e.previewURL.path, e.title, e.source.rawValue].joined(separator: "\t")) }
} else {
    for n in try FileManager.default.contentsOfDirectory(atPath: a[3]).sorted() where n.hasSuffix(".plist") {
        let u = URL(fileURLWithPath: a[3]).appendingPathComponent(n)
        guard var root = try PropertyListSerialization.propertyList(from: Data(contentsOf: u), options: [.mutableContainers], format: nil) as? [String: Any],
              WallpaperSupport.patchStoreRoot(&root, imageURL: URL(fileURLWithPath: a[2])) else { continue }
        try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0).write(to: u.deletingPathExtension().appendingPathExtension("theirs"))
    }
}
