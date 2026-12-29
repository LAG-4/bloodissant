// Prints random cases for the window switcher's rules, with what Vorssaint's own code makes of each. Text is written as hex.
import AppKit

enum Defaults { static let finderBundleIdentifier = "com.apple.finder", allowedPreviewSizes = ["small", "normal", "large", "xlarge"] }
enum DefaultsKey {
    static let previewSize = "previewSize", switcherPreviewSize = "switcherPreviewSize", switcherAppRules = "switcherAppRules", switcherWindowlessApps = "switcherWindowlessApps", switcherTakeOverSystemShortcuts = "switcherTakeOverSystemShortcuts"
    static let switcherCurrentSpaceOnly = "switcherCurrentSpaceOnly", switcherShowFullscreenWindows = "switcherShowFullscreenWindows", switcherMinimizedPlacement = "switcherMinimizedPlacement", switcherTreatHiddenAppsLikeMinimized = "switcherTreatHiddenAppsLikeMinimized"
    static let switcherMergeTabs = "switcherMergeTabs", switcherSimpleMode = "switcherSimpleMode", switcherMaxColumns = "switcherMaxColumns"
    static let pinchZoomEnabled = "ze", pinchZoomModifier = "zm", scrollInverterEnabled = "v", scrollInverterHorizontalEnabled = "h", scrollHorizontalEnabled = "se", scrollHorizontalModifier = "sm", linearScrollEnabled = "l", linearScrollLines = "ll", scrollSpeedEnabled = "fe", scrollSpeedModifier = "fm", scrollSpeedMultiplier = "ft"
}
enum AppFeature { case scrollInverter, scrollHorizontal, scrollZoom, scrollSpeed; var availabilityKey: String { "a" }; func isAvailable(in d: UserDefaults) -> Bool { true } }
enum WindowServerSupport { static func onScreenWindowInfo() -> [[String: Any]] { [] }; static func bounds(from: [String: Any]) -> CGRect? { nil } }
/// The tracker without its observers: the same two histories, changed the way its callbacks change them.
final class WindowUseTracker {
    static let shared = WindowUseTracker()
    struct FrontToBack { let windows: [CGWindowID]; let apps: [pid_t] }
    var windows: [CGWindowID] = [], apps: [pid_t] = [], h = WindowFocusHistory()
    func order(_ e: [WindowUseOrder.Entry], frontToBack: [CGWindowID]) -> [Int] { h.order(e, baseline: WindowUseOrder.order(e, windowHistory: windows, appHistory: apps, frontToBack: frontToBack)) }
    func clear() { windows = []; apps = []; h = WindowFocusHistory() }
}

struct Mix: RandomNumberGenerator { var s: UInt64 = 77; mutating func next() -> UInt64 { s = s &+ 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
var g = Mix()
typealias S = SwitcherSupport
func n(_ r: ClosedRange<Int>) -> Int { Int.random(in: r, using: &g) }
func pick<T>(_ a: [T]) -> T { a.randomElement(using: &g)! }
func chance(_ k: Int) -> Bool { n(1...k) == 1 }
func hex(_ s: String) -> String { s.isEmpty ? "-" : "x" + s.utf8.map { String(format: "%02x", $0) }.joined() }
func b(_ v: Bool) -> String { v ? "1" : "0" }
func list<T>(_ a: [T]) -> String { a.isEmpty ? "-" : a.map { "\($0)" }.joined(separator: ",") }
/// A window by its number, an app without one by its process, negative.
func key(_ i: SwitcherItem) -> Int { i.windowID.map(Int.init) ?? -Int(i.pid) }
func real(_ v: CGFloat) -> String { "\(Double(v).bitPattern)" }

let bundles = ["com.apple.finder", "com.a", "com.b", "com.c", nil, "com.e", "com.f", "com.g"], names = ["Finder", "Notes", "Café", "Mail", "wine", "É Editor", "日本", "Notes"]
let titles = ["", "Notes", "notes ", "Trip to Çeşme", "two words", "日本語 text", "a", "Straße", "İstanbul", "e\u{301}lan"]
let screens = [CGRect(x: 0, y: 0, width: 1512, height: 982), CGRect(x: 1512, y: -200, width: 1920, height: 1080), CGRect(x: -1000, y: 0, width: 1000, height: 1400)]
func frame() -> CGRect { chance(9) ? .zero : CGRect(x: n(-1100...3400), y: n(-300...1300), width: n(0...1600), height: n(0...1100)) }
func item(_ id: Int, _ k: Int) -> SwitcherItem {
    let pid = pid_t(100 + k), owner = chance(8) ? pid_t(900 + k) : pid, small = chance(6), app = id == 0
    return SwitcherItem(id: app ? "a:\(pid)" : "w:\(id)", title: app ? names[k % 8] : pick(titles), appName: names[k % 8], pid: pid, windowOwnerPID: app ? pid : owner, windowID: app ? nil : CGWindowID(id),
                        isOnScreen: !app && (small ? chance(5) : !chance(3)), isAppHidden: chance(8), isMinimized: small && !app, isFullscreen: !app && chance(9), isOnHiddenSpace: !app && chance(4), frame: app ? .zero : frame())
}
func items(_ most: Int, _ apps: Int = 8) -> [SwitcherItem] {
    var ids = Array(1...max(60, most + 1)).shuffled(using: &g), out: [SwitcherItem] = [], bare = Set<Int>()
    for _ in 0..<n(most > 60 ? 49...most : 0...most) { let k = n(0...apps - 1); if chance(6) { if bare.insert(k).inserted { out.append(item(0, k)) } } else { out.append(item(ids.removeLast(), k)) } }
    return out
}
func told(_ i: SwitcherItem, _ native: Set<CGWindowID>) -> String {
    [ "\(i.windowID ?? 0)", "\(i.pid)", "\(i.windowOwnerPID)", hex(i.title), hex(i.appName), hex(i.pid < 108 ? bundles[Int(i.pid) - 100] ?? "" : ""), b(i.isOnScreen) + b(i.isAppHidden) + b(i.isMinimized) + b(i.isFullscreen) + b(i.windowID.map(native.contains) ?? false) + b(i.isOnHiddenSpace),
      "\(Int(i.frame.minX))", "\(Int(i.frame.minY))", "\(Int(i.frame.width))", "\(Int(i.frame.height))"].joined(separator: ",")
}
func told(_ all: [SwitcherItem], _ native: Set<CGWindowID> = []) -> String { all.isEmpty ? "-" : all.map { told($0, native) }.joined(separator: ";") }
func mouse(_ e: CGEvent, _ gap: Double?) -> Bool { ScrollWheelSupport.isMouseWheel(ScrollWheelEventTraits(isContinuous: e.getIntegerValueField(.scrollWheelEventIsContinuous) != 0, momentumPhase: e.getIntegerValueField(.scrollWheelEventMomentumPhase), scrollPhase: e.getIntegerValueField(.scrollWheelEventScrollPhase), scrollCount: e.getIntegerValueField(.scrollWheelEventScrollCount)), secondsSinceLastGesturePhase: gap) }

/// Random days of use, told as steps.
func use(_ all: [SwitcherItem]) -> String {
    let t = WindowUseTracker.shared; t.clear()
    var told: [String] = [], turns: [WindowFocusHistory.Request] = [], stamp = t.h.revision, marks: [UUID] = [stamp]
    func window() -> Int { all.compactMap { $0.windowID }.randomElement(using: &g).map(Int.init) ?? n(1...60) }
    for _ in 0..<n(0...14) {
        let pid = pid_t(chance(6) ? 900 + n(0...7) : 100 + n(0...7)), id = chance(6) ? n(1...60) : window()
        switch n(0...9) {
        case 0, 1, 2:
            let ours = chance(7)
            if !ours { t.apps = WindowUseOrder.promoting(pid, in: t.apps) }
            let r = t.h.activate(pid, recording: !ours); if let r { turns.append(r) }
            told.append("a:\(pid):\(b(ours))")
        case 3, 4, 5:
            guard !turns.isEmpty else { continue }
            let k = chance(3) ? n(0...turns.count - 1) : turns.count - 1
            if t.h.focus(CGWindowID(id), for: turns[k]) { t.windows = WindowUseOrder.promoting(CGWindowID(id), in: t.windows) }
            told.append("f:\(id):\(k)")
        case 6, 7:
            let to = chance(5) ? 0 : id, from = chance(4) ? 0 : window(), focus = chance(5) ? pid_t(100 + n(0...7)) : pid
            t.h.switched(to: to == 0 ? nil : CGWindowID(to), pid: pid, previous: from == 0 ? nil : CGWindowID(from), focusPID: focus)
            t.windows = WindowUseOrder.promoting(target: to == 0 ? nil : CGWindowID(to), previous: from == 0 ? nil : CGWindowID(from), in: t.windows)
            turns.append(t.h.current!)
            told.append("s:\(to):\(pid):\(from):\(focus)")
        case 8:
            if chance(2) { let at = t.windows.firstIndex(of: CGWindowID(id)); if let at { t.windows.remove(at: at) }; t.h.destroyed(CGWindowID(id), wasRanked: at != nil); told.append("c:\(id)") }
            else { t.apps.removeAll { $0 == pid }; t.h.terminated(pid); told.append("e:\(pid)") }
        default:
            let ids = Set(all.compactMap(\.windowID).filter { _ in !chance(4) }), pids = Set(all.map(\.pid).filter { _ in !chance(5) }), old = chance(4)
            let front = all.compactMap(\.windowID).shuffled(using: &g), apps = Array(Set(all.map(\.pid))).sorted().shuffled(using: &g)
            stamp = old ? pick(marks) : t.h.revision
            let same = stamp == t.h.revision
            if same { t.windows = WindowUseOrder.reconciled(t.windows, existing: ids, frontToBack: front); t.apps = WindowUseOrder.reconciled(t.apps, running: pids, frontToBack: apps) }
            t.h.reconcile(windows: ids, revision: stamp)
            told.append("r:\(list(ids.sorted())):\(list(pids.sorted())):\(list(front)):\(list(apps)):\(marks.firstIndex(of: stamp)!)")
        }
        marks.append(t.h.revision)
    }
    return told.isEmpty ? "-" : told.joined(separator: "/")
}

let d = UserDefaults.standard
for _ in 0..<(Int(CommandLine.arguments[1]) ?? 20000) {
    switch n(0...11) {
    case 0, 1, 2, 3:
        let many = chance(12), all = many ? items(90, pick([1, 8, 150])) : items(14), native = Set(all.filter { $0.isFullscreen && chance(2) }.compactMap(\.windowID)), used = use(all)
        let bare = pick(["off", "finder", "finder", "all"]), low = pick(["normal", "normal", "end", "hidden"]), scope = pick([SwitcherSessionScope.allApps, .allApps, .frontmostApp, .allWindows])
        var rules: [String: String] = [:]; for x in bundles { if let x, chance(7) { rules[x] = pick(["showWithoutWindows", "windowsOnly", "hidden"]) } }
        let v = (hidden: chance(2), full: many || !chance(3), merge: chance(2), simple: chance(3), icons: chance(3), here: !many && chance(3)), display: Int? = !many && chance(5) ? n(0...3) : nil
        let front = pid_t(chance(6) ? 900 + n(0...7) : 100 + n(0...7)), focused = chance(3) ? 0 : (all.filter { $0.pid == front }.randomElement(using: &g)?.windowID).map(Int.init) ?? n(1...60)
        d.setVolatileDomain(["switcherAppRules": rules, "switcherWindowlessApps": bare, "switcherTakeOverSystemShortcuts": false, "switcherCurrentSpaceOnly": v.here, "switcherShowFullscreenWindows": v.full, "switcherMinimizedPlacement": low, "switcherTreatHiddenAppsLikeMinimized": v.hidden, "switcherMergeTabs": v.merge, "switcherSimpleMode": v.simple], forName: UserDefaults.argumentDomain)
        var had = WindowEnumerator.WindowList(items: all, sourceItems: [])
        had.bundleIdentifiers = Dictionary(uniqueKeysWithValues: (0..<8).compactMap { k in bundles[k].map { (pid_t(100 + k), $0) } }); had.nativeFullscreenWindowIDs = native
        let out = SwitcherWindowSelection.select(remembered: had, scope: scope, frontmostPID: front, focusedWindowID: focused == 0 ? nil : CGWindowID(focused), displayScope: display.map { .init(bounds: screens, targetIndex: $0) })
        let source = S.sessionSourceItem(frontmostPID: front, focusedWindowID: focused == 0 ? nil : CGWindowID(focused), items: out.sourceItems)
        let inside = source.map { s in out.items.contains { $0.id == s.id } } ?? false, app = S.appPID(forFrontmost: front, items: out.items)
        func start(_ back: Bool) -> Int {
            if out.items.isEmpty { return 0 }
            if scope != .allApps { return S.initialWindowScopedSelectionIndex(itemCount: out.items.count, hasForegroundItem: inside, reversed: back) }
            guard S.usesAppGroupsForMainShortcut(iconRowLayout: S.usesIconRowLayout(iconRowMode: v.icons, simpleMode: v.simple), windowRow: S.usesWindowRow(simpleMode: v.simple, mergeWindowsByApp: v.merge, sessionScope: scope)) else { return S.initialSelectionPosition(pids: out.items.map(\.pid), hasForegroundEntry: inside, frontmostPID: app, reversed: back) }
            let gs = S.appGroups(items: out.items, currentSpaceOnly: v.here)
            return gs[S.initialSelectionPosition(pids: gs.map(\.pid), hasForegroundEntry: inside, frontmostPID: app, reversed: back)].representativeIndex
        }
        let ruled = rules.keys.sorted().map { "\($0)=\(rules[$0]!)" }.joined(separator: ",")
        print("choose", told(all, native), used, bare, low, scope, b(v.hidden) + b(v.full) + b(v.merge) + b(v.simple) + b(v.icons) + b(v.here), ruled.isEmpty ? "-" : ruled, display ?? -1, front, focused, list(out.items.map(key)), source.map(key) ?? 0, start(false), start(true), list(S.windowlessAppDividerPIDs(items: out.items).sorted()))
    case 4, 5:
        let all = items(14, pick([2, 4, 8])), at = n(0...max(0, all.count)), by = pick([1, -1]), round = chance(2), here = chance(2), columns = n(0...6), rows = chance(2), down = chance(2), gone = all.isEmpty ? 0 : n(0...all.count - 1)
        let going = all.filter { _ in chance(3) }.map(\.id), ids = all.map(\.id), after = all.isEmpty || at >= all.count ? 0 : S.closeState(afterRemoving: ids[gone], itemIDs: ids, selectedIndex: at).selectedIndex, end = S.commitTargetID(itemIDs: ids, selectedIndex: at, closingItemIDs: Set(going))
        let q = pick(["", "no", "NOTES", "ca fe", "cafe", "é", "日", "strasse", "i", "  two  ", "words two", "çes"]), left = S.filteredSearchIDs(records: all.map { .init(id: $0.id, title: $0.title, appName: $0.appName) }, query: q)
        print("move", told(all), at, by, b(round) + b(here) + b(rows) + b(down), columns, gone, list(all.filter { going.contains($0.id) }.map(key)), S.nextAppSelectionIndex(items: all, selectedIndex: at, delta: by, wrapping: round, currentSpaceOnly: here), S.nextWindowSelectionIndexWithinApp(items: all, selectedIndex: at, delta: by),
              S.gridSelectionIndex(after: at, itemCount: all.count, columns: columns, movingDown: down), S.iconRowSelectionIndex(after: at, items: all, windowRow: rows, columns: columns, movingDown: down, currentSpaceOnly: here) ?? -1, after, end.flatMap { ids.firstIndex(of: $0) } ?? -1, hex(q), list(all.filter { left.contains($0.id) }.map(key)),
              list(S.appGroups(items: all, currentSpaceOnly: here).map { "\($0.pid):\($0.representativeIndex):\($0.windowCount)" }), all.isEmpty ? "-" : all.map { hex($0.displayTitle) + ":" + hex($0.displaySubtitle ?? "") }.joined(separator: ","))
    case 6, 7:
        let k = n(0...90), seen = CGRect(x: 0, y: 0, width: n(300...5200), height: n(200...2200)), size = pick(["small", "normal", "large", "xlarge", "huge"]), cap = pick([0, 0, 1, 2, 3, 5, 8, 10, 40, -2]), search = pick([0.0, 28, 31.5]), one = chance(3), hints = chance(2), words = chance(3), mine = n(0...12), other = max(mine, n(0...14)), at = n(0...95)
        d.setVolatileDomain(["switcherPreviewSize": size], forName: UserDefaults.argumentDomain)
        let most = S.sanitizedMaxColumns(cap), a = SwitcherGrid.compute(count: k, on: seen, maxColumns: most, searchTopInset: search)
        let r = SwitcherIconRowLayout.compute(appCount: k, selectedWindowCount: mine, maximumWindowCount: other, sessionScope: one ? .frontmostApp : .allApps, screenVisibleFrame: seen, showsShortcutHints: hints, tileWidth: words ? SwitcherIconRowLayout.windowTileWidth : SwitcherIconRowLayout.appTileWidth, maxColumns: most, searchTopInset: search)
        let p = S.selectedPreviewPlacement(appCount: k, selectedAppIndex: at, selectedWindowIndex: 0, selectedWindowCount: mine, visibleIconCount: r.visibleIconCount, appRowContentWidth: r.appRowContentWidth, appRowSurfaceWidth: r.appRowSurfaceWidth, previewContentWidth: r.previewContentWidth, previewSurfaceWidth: r.previewSurfaceWidth, columns: r.isWrapped ? r.columns : nil)
        print("size", k, Int(seen.width), Int(seen.height), size, cap, search, b(one) + b(hints) + b(words), mine, other, at, a.columns, a.rows, a.visibleRows, a.panelSize.width, a.panelSize.height,
              r.visibleIconCount, r.columns, r.rows, r.visibleRows, r.appRowContentWidth, r.appRowSurfaceWidth, r.previewContentWidth, r.previewSurfaceWidth, r.simpleTitleSurfaceWidth, r.panelSize.width, r.panelSize.height, r.simplePanelSize.width, r.simplePanelSize.height, r.simpleWindowPanelSize.width, r.simpleWindowPanelSize.height, p.contentWidth, p.leading)
    case 8:
        let grid = (0..<64).map { _ in chance(6) ? 0.0 : 1.0 }, w = n(0...2000), h = n(0...1500), size = CGSize(width: pick([0, 1, Double(w) / 2, Double(n(1...1500)), .infinity]), height: pick([Double(h) / 2, Double(n(0...900))]))
        let ids = (0..<n(0...60)).map { CGWindowID($0 + 1) }, sizes = Dictionary(uniqueKeysWithValues: ids.map { ($0, n(1...4_000_000)) }), times = Array(1...100).shuffled(using: &g), when = Dictionary(uniqueKeysWithValues: ids.map { ($0, Double(times[Int($0)])) }), active = Set(ids.filter { _ in chance(5) }), budget = n(1...90) * 1_000_000
        let first = Set(S.staleCacheVictims(ids: Set(ids), active: active, lastTouched: when, limit: 48)), left = sizes.filter { !first.contains($0.key) }
        let gone = first.union(S.cacheByteBudgetVictims(sizes: left, active: active, lastTouched: when, budget: budget))
        print("shot", grid.map { $0 == 0 ? "0" : "1" }.joined(), w, h, size.width, size.height, ids.isEmpty ? "-" : ids.map { "\($0):\(sizes[$0]!):\(Int(when[$0]!))" }.joined(separator: ","), list(active.sorted()), budget, b(S.captureLooksTransformed(alphaGrid: grid, gridSize: 8)), b(S.captureCoversWindow(imageWidth: w, imageHeight: h, windowSize: size)), list(gone.sorted()))
    case 9:
        let at = n(0...30), k = n(0...30), seen = n(0...12), first = n(0...30), typed = pick(["w", "W", "q", "s", "S", "ß", "Í", "ц", "a", "é", "w ", "", "ŵ", "1", "ы"]), code = pick([12, 13, 1, 6, 0]), pins = chance(2)
        let act = S.letterAction(typedCharacter: typed.isEmpty ? nil : typed, keyCode: Int64(code), pinSearchEnabled: pins), role = pick(["AXWindow", "AXWindow", "AXLayoutArea"]), kind = pick(["AXUnknown", "AXDialog", "AXFloatingWindow", "AXSystemDialog"]), f = (0..<6).map { _ in chance(2) }, ordered: Bool? = pick([nil, true, false])
        let bundle = pick([nil, "com.Adobe.Audition.12", "com.adobe.photoshop", "com.a"]), path = pick(["", "/usr/bin/wine64", "/x/winetemp-1/app.exe", "/Applications/A.app/Contents/MacOS/wineless/b", "/a/b"]), name = pick(["wine", "Wine", "wineserver", "x"])
        let helper = pick(["/Applications/A.app/Contents/H.app", "/Applications/AB.app/Contents/H.app", "/Applications/A.app", "/x/H.app"]), hosts: [pid_t: String] = [1: "/Applications/A.app", 2: "/Applications", 3: "/Applications/A.app/Contents"].filter { _ in !chance(3) }
        print("rule", at, k, seen, first, hex(typed), code, b(pins), role, kind, f.map(b).joined(), ordered.map(b) ?? "-", hex(bundle ?? ""), hex(path), hex(name), hex(helper), list(hosts.keys.sorted()),
              S.iconRowFirstVisibleIndex(revealing: at, itemCount: k, visibleCount: seen, currentFirstVisibleIndex: first), S.iconRowEdgeHoverDelta(hoveredIndex: at, firstVisibleIndex: first, visibleCount: seen, itemCount: k) ?? 0, act.map { "\($0)" } ?? "none",
              b(S.isSwitchableNonstandardWindow(role: role, subrole: kind, fillsScreen: f[0], hasNormalWindowLevel: f[1], acceptsUndescribedSubroles: f[2], canMinimize: f[3], isExcludedFromWindowCycle: f[4])), b(S.keepsUnmatchedWindow(isOnHiddenSpace: f[0], isConfirmedHiddenAppWindow: f[1], isExcludedFromWindowCycle: f[2], isOrderedIn: ordered, allowsUnverifiedHiddenSpace: f[3])),
              b(S.isCompatibilityLayerApp(bundleIdentifier: bundle, executablePath: path, localizedName: name)), b(S.isSupportedMediaApp(bundle)), S.embeddedHostPID(helperBundlePath: helper, regularBundlePaths: hosts) ?? 0)
    case 10:
        var nav = SwitcherScrollNavigation(), at: UInt64 = 1_000_000_000, gesture: UInt64?, steps: [String] = [], outs: [Int] = []
        let kind = n(0...2)
        for _ in 0..<n(1...12) {
            let cont = chance(8) ? chance(2) : kind != 0, e = CGEvent(scrollWheelEvent2Source: nil, units: cont ? .pixel : .line, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0)!
            at += UInt64(pick([5, 16, 90, 240, 260, 900, 1200])) * 1_000_000; e.timestamp = at
            for (l, p, x) in [(CGEventField.scrollWheelEventDeltaAxis1, CGEventField.scrollWheelEventPointDeltaAxis1, CGEventField.scrollWheelEventFixedPtDeltaAxis1), (.scrollWheelEventDeltaAxis2, .scrollWheelEventPointDeltaAxis2, .scrollWheelEventFixedPtDeltaAxis2)] where !chance(3) {
                e.setIntegerValueField(l, value: Int64(pick([0, 0, 1, -1, 3]))); e.setIntegerValueField(p, value: Int64(pick([0, 4, -4, 11, 33, -17, 80]))); e.setDoubleValueField(x, value: pick([0, 0.25, -0.5, 0.75, 1.5]))
            }
            if kind == 2, !chance(5) { e.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(pick([1, 2, 2, 2, 4, 8, 128]))) }
            if kind == 2, chance(6) { e.setIntegerValueField(.scrollWheelEventMomentumPhase, value: Int64(pick([1, 2, 3]))) }
            e.setIntegerValueField(.scrollWheelEventScrollCount, value: Int64(pick([0, 1])))
            if chance(12) { e.setIntegerValueField(.eventSourceUserData, value: ScrollWheelSupport.syntheticTag) }
            let m = mouse(e, gesture.map { Double(at - $0) / 1e9 }), I = { (f: CGEventField) in "\(e.getIntegerValueField(f))" }, D = { (f: CGEventField) in "\(e.getDoubleValueField(f))" }, ours = e.getIntegerValueField(.eventSourceUserData) != 0
            steps.append([b(e.getIntegerValueField(.scrollWheelEventIsContinuous) != 0), I(.scrollWheelEventDeltaAxis1), I(.scrollWheelEventPointDeltaAxis1), D(.scrollWheelEventFixedPtDeltaAxis1), I(.scrollWheelEventDeltaAxis2), I(.scrollWheelEventPointDeltaAxis2), D(.scrollWheelEventFixedPtDeltaAxis2), I(.scrollWheelEventScrollPhase), I(.scrollWheelEventMomentumPhase), "\(at)", b(m), b(ours)].joined(separator: ","))
            outs.append(nav.selectionDelta(for: e))
            if !ours, e.getIntegerValueField(.scrollWheelEventScrollPhase) != 0 || e.getIntegerValueField(.scrollWheelEventMomentumPhase) != 0 { gesture = at }
        }
        print("roll", steps.joined(separator: ";"), list(outs))
    default:
        let all = ["command:48", "option:48", "command:50", "shift+command:48", "control+option+command:5", "command:12"].map { GlobalShortcut(storageValue: $0)! }
        let s = pick(all), held = pick(all), code = chance(3) ? n(0...60) : Int(s.keyCode), e = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(code), keyDown: true)!, text = pick(["`", "g", "G", "q", "é", "", " q", "ab"])
        var flags: CGEventFlags = []; for (f, k) in [(CGEventFlags.maskCommand, 2), (.maskShift, 3), (.maskAlternate, 4), (.maskControl, 5), (.maskAlphaShift, 7)] where chance(k) { flags.insert(f) }
        if chance(2) { flags.formUnion(s.modifiers.contains(.command) ? .maskCommand : .maskAlternate) }
        e.flags = flags; let u = Array(text.utf16); e.keyboardSetUnicodeString(stringLength: u.count, unicodeString: u)
        let extra: GlobalShortcutModifiers = chance(2) ? held.modifiers : []
        print("press", s.storageValue, held.storageValue, b(!extra.isEmpty), code, flags.rawValue, hex(text), b(s.matches(event: e, allowingExtraShift: true, tolerating: extra)), b(!text.isEmpty && s.matchesByCharacter(event: e, tolerating: extra)), b(s.requiredModifiersHeld(in: flags)))
    }
}
