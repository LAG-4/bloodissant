// Runs Vorssaint's own check for newer versions, updating nothing, and prints what it found.
import AppKit
import Combine

enum DefaultsKey { static let appUpdatesRules = "r", appUpdatesIncludeHomebrewApps = "h", appUpdatesIncludeAppStore = "s", appUpdatesIncludeOnlineCatalog = "o", appUpdatesLastCheck = "l", appUpdatesLastCount = "c", appUpdatesNotifiedIDs = "n", appUpdatesNotify = "t", appUpdatesCheckFrequency = "f" }
struct MetricFormat { static let locale = Locale(identifier: "en_US_POSIX") }
enum MouseAppExceptionSupport {
    static func isExecutablePathIdentity(_ s: String) -> Bool { s.hasPrefix("/") }
    static func identity(bundleID: String?, executablePath: String?) -> String? { bundleID ?? executablePath }
}
struct Strings { let uninstallerRefusedNotApp = "", uninstallerRefusedSystemFormat = "", uninstallerRefusedSharedFormat = "", uninstallerRefusedNestedFormat = "", uninstallerRefusedSelfFormat = "", uninstallerRefusedLinkFormat = "", uninstallerRefusedUnidentifiedFormat = "", uninstallerTrashUnavailable = "", tabAdvanced = "" }
// Named by the service; this check never notifies or updates.
enum AppFeature { case appUpdates; var isAvailable: Bool { true } }
final class L10n { static let shared = L10n(); let language = 0 }
enum FeatureStrings { struct S { let pageTitle = "", notificationBodyOne = "", notificationBodyFormat = "" }; static func appUpdates(_ l: Int) -> S { S() } }
enum Notifier { static func post(title: String, body: String) {} }
final class HomebrewManager {
    enum Result { case running, succeeded, failed }
    struct Status { let result: Result }
    static let shared = HomebrewManager()
    @Published var operationStatus: Status?
    func upgradeCasks(_ t: [String]) { fatalError("this check never updates") }
}
UserDefaults.standard.register(defaults: ["h": true, "s": true, "o": true])
let start = Date(), s = AppUpdatesService.shared
s.check()
while s.isChecking { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
for i in s.items { print("new", i.id, i.name, i.installedVersion, i.latestVersion, i.token ?? "", i.storePage ?? "", separator: "\t") }
print("unasked", s.uncheckedAppNames.joined(separator: ", "), separator: "\t")
print("beyond", s.uncomparableAppNames.joined(separator: ", "), separator: "\t")
print("sources", s.packageManagerAvailable, s.appStoreAvailable, s.onlineCatalogAvailable, separator: "\t")
FileHandle.standardError.write("\(Date().timeIntervalSince(start))\n".data(using: .utf8)!)
