// Runs Vorssaint's own cleaner over this Mac without removing anything, and prints what it lists. The parts of the app it
// leans on are stood in for; none of them take part in a search.
import AppKit
import Combine

enum AppFeature { case screenshot, cleaner; var isAvailable: Bool { true } }
enum DefaultsKey { static let cleanerScreenshotAgeDays = "days", screenshotSaveFolder = "folder" }
enum AppleScriptRunner {
    static func consentToAutomate(bundleID: String) -> Bool { false }
    static func literal(_ s: String) -> String { s }
    static func run(_ s: String) -> (ok: Bool, out: String) { (false, "") }
}
final class CleanerScheduler { static let shared = CleanerScheduler(); var isRunning: Bool { false } }
struct Strings {
    let uninstallerRefusedNotApp = "", uninstallerRefusedSystemFormat = "", uninstallerRefusedSharedFormat = "", uninstallerRefusedNestedFormat = "", uninstallerRefusedSelfFormat = "", uninstallerRefusedLinkFormat = "", uninstallerRefusedUnidentifiedFormat = "", uninstallerTrashUnavailable = "", tabAdvanced = ""
}
enum InstalledApps {
    struct InstalledApp { let id: String; let url: URL; let isSystem: Bool }
    static func isSystemApplication(at url: URL) -> Bool { false }
    static func installedApplications() -> [InstalledApp] { [] }
}
UserDefaults.standard.register(defaults: ["days": 30])
let start = Date()
let names = ["leftovers", "startup", "caches", "logs", "developer", "trash", "backups", "shots"]
let watch = JunkCleaner.shared.$phase.dropFirst().receive(on: DispatchQueue.main).sink { phase in
    guard phase == .results else { return }
    for i in JunkCleaner.shared.items { print("\(names[i.category.rawValue])\t\(i.size)\t\(i.recommended ? 1 : 0)\t\(i.url.path)") }
    FileHandle.standardError.write("\(Date().timeIntervalSince(start)) s\n".data(using: .utf8)!)
    exit(0)
}
JunkCleaner.shared.scan(attended: true)
RunLoop.main.run()
