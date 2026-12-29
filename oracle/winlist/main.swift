// Vorssaint's own list of open windows, one line each, without titles.
import AppKit
enum AppInfo { static let name = "Bloodissant" }
final class Permissions { static let shared = Permissions(); var accessibility: Bool { AXIsProcessTrusted() } }
enum Defaults { static let standard = UserDefaults.standard; static let finderBundleIdentifier = "com.apple.finder", allowedPreviewSizes = ["normal"] }
enum AppFeature { case scrollInverter, scrollHorizontal, scrollZoom, scrollSpeed; var availabilityKey: String { "a" }; func isAvailable(in d: UserDefaults) -> Bool { true } }
enum WindowActivator {
    static func readFocusWindows(for ownerPID: pid_t, completion: @escaping (CGWindowID?, Set<CGWindowID>) -> Void) {}
    static func focusedWindowID(for pid: pid_t) -> CGWindowID? { nil }
}
enum WindowServerSupport { static func onScreenWindowInfo() -> [[String: Any]] { [] }; static func bounds(from: [String: Any]) -> CGRect? { nil } }
enum FocusFollowsMouseSupport { static func shouldRestoreFocus(to: CGWindowID, reportedFocusedWindowID: CGWindowID?, appIsFrontmost: Bool) -> Bool { false } }
final class WindowUseTracker {
    static let shared = WindowUseTracker()
    struct FrontToBack { var windows: [CGWindowID]; var apps: [pid_t] }
    static func frontToBack() -> FrontToBack { .init(windows: [], apps: []) }
    let historyRevision = UUID()
    func reconcile(existingWindows: Set<CGWindowID>, frontToBack: FrontToBack, running: Set<pid_t>, revision: UUID?) {}
    func rank(of pid: pid_t) -> Int { 0 }
    func order(_ entries: [WindowUseOrder.Entry], frontToBack: [CGWindowID]) -> [Int] { Array(entries.indices) }
}
_ = NSApplication.shared
let snapshot = WindowEnumerator.snapshot()
let from = ProcessInfo.processInfo.systemUptime
let list = WindowEnumerator.rememberSwitcherWindows(snapshot: snapshot, isCancelled: { false })
let took = ProcessInfo.processInfo.systemUptime - from
for i in list.items {
    let f = i.frame ?? .zero
    print(i.windowID ?? 0, i.pid, i.windowOwnerPID, i.isOnScreen, i.isAppHidden, i.isMinimized, i.isFullscreen, i.isOnHiddenSpace, Int(f.minX), Int(f.minY), Int(f.width), Int(f.height), (i.isAppEntry ? "" : i.title).utf8.count)
}
print("# \(list.items.count) listed, \(took * 1000) ms")
