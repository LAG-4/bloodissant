#!/bin/zsh
# Cuts the pure rules out of Vorssaint files whose other parts need the whole app. Usage: oracle/cut.sh SERVICES_FOLDER
set -euo pipefail
src="$1"
mkdir -p build/oracle
{
    echo "import CoreGraphics\nimport Foundation"
    sed -n '/^enum WindowLayoutAction/,/var id/p' "$src"/WindowLayout/WindowLayoutSupport.swift
    echo "}"
    sed -n '/^enum WindowLayoutMargin/,/^}/p;/^enum WindowLayoutGeometry/,/^}/p;/^struct WindowLayoutFrame/,/^}/p;/^struct WindowLayoutSettledFrame/,/^}/p' "$src"/WindowLayout/WindowLayoutSupport.swift
} > build/oracle/geometry.swift
{
    echo "import Foundation"
    sed -n '/^enum ClipboardHistorySensitiveText/,/^}/p' "$src"/Clipboard/ClipboardHistorySupport.swift
    sed -n '/    struct RecognizedLine/,/MARK: - QR codes/p' "$src"/QuickTools/QuickToolsSupport.swift | sed 's/private static func/func/;s/static func/func/'
} > build/oracle/text.swift
{
    echo "import Foundation\nenum MouseButtonShortcutSupport {"
    sed -n '/static let buttonRange/p;/static let sideWheel/p;/    struct SideWheelGestureGate/,/^    }/p;/static func sideWheelInput/,/^    }/p' "$src"/MouseButtons/MouseButtonShortcutSupport.swift
    echo "}"
} > build/oracle/buttons.swift
{
    echo "import ApplicationServices\nimport Foundation"
    sed -n '/^enum AutoQuitWindowEvent/,$p' "$src"/AutoQuit/AutoQuitSupport.swift
    sed -n '/^enum SpacesRearrangeSetting/,/^}/p;/^enum SpacesOrderSupport/,/^}/p' "$src"/SpacesOrder/SpacesOrderHold.swift
} > build/oracle/windows.swift
{
    # Dates come out as marks that name their pattern and zone, so both sides can be compared at any moment.
    sed -e 's/result += formatter.string(from: date)$/result += "<\\(match.pattern)|\\(match.timeZoneIdentifier ?? "")>"/' -e 's/dateFormatter.string(from: date)/"D"/;s/timeFormatter.string(from: date)/"T"/' -e 's/Defaults.defaultSnippetSoundName/"Tink"/' "$src"/Snippets/TextSnippetSupport.swift
} > build/oracle/snippets.swift
{
    echo "import Foundation"
    sed -n '/^struct CommandBarCandidate/,/^}/p;/^enum CommandBarSearch/,/^}/p' "$src"/CommandBar/CommandBarSupport.swift
} > build/oracle/search.swift
{
    echo "import Foundation"
    sed -n '/^struct CleaningUnlockCounter/,/^}/p' "$src"/CleaningMode/CleaningUnlockCounter.swift
    # Titles in other languages aren't needed to check names.
    sed -n '/^enum FinderNewFileKind/,/static let defaultSelection/p;/    var itemID: UUID/,/^    }/p' "$src"/../Core/FinderNewFileSupport.swift
    echo "}"
    sed -n '/^struct FinderNewFileItem/,/static let maximum /p;/    var normalized: Self/,/    var outputName/p' "$src"/../Core/FinderNewFileSupport.swift | sed '/func displayName/,/^    }/d;/func menuTitle/,/^    }/d;/var symbol: String/d'
    echo "}"
} > build/oracle/screen.swift
{
    echo "import AppKit\nimport Carbon.HIToolbox"
    sed -n '/^struct GlobalShortcutModifiers/,/^}/p' "$src"/../Core/GlobalShortcut.swift
} > build/oracle/hyper.swift
{
    echo "import AppKit\nimport Carbon.HIToolbox"
    sed -n '/^struct GlobalShortcutModifiers/,/^}/p;/^struct GlobalShortcut:/,/^}/p' "$src"/../Core/GlobalShortcut.swift
    sed -n '/^enum PreviewSizing/,/^}/p' "$src"/../Core/Defaults.swift
    sed -n '/^enum WindowSwitchMinimizedPlacement/,/^}/p;/^struct SwitcherItem/,/^}/p' "$src"/Switcher/SwitcherModels.swift | sed '/var appIcon: NSImage?/,/^    }/d'
    echo "enum WindowEnumerator {"
    sed -n '/    struct WindowList/,/^    }/p;/    struct DisplayScope/,/^    }/p;/    static func selectWindows(/,/^    }/p;/    private static func orderByUse(/,/^    }/p' "$src"/Switcher/WindowEnumerator.swift
    echo "}"
    # Sizes come from a rectangle instead of a real screen.
    sed -n '/^struct SwitcherGrid: /,/^}/p' "$src"/Switcher/AppSwitcher.swift | sed 's/on screen: NSScreen/on visible: CGRect/;s/screen\.visibleFrame/visible/'
} > build/oracle/switcher.swift
# Without the four rules that need other parts of the app.
sed '/    static func screenIsInView(/,/^    }/d;/    static func shouldPausePreviewCapture(/,/^    }/d;/    static func nativeHotkeyIDs(/,/^    }/d;/    static func frontmostAppRaisesFullscreen(/,/^    }/d' "$src"/Switcher/SwitcherSupport.swift > build/oracle/switcher-rules.swift
{
    echo "import AppKit\nimport Carbon.HIToolbox"
    sed -n '/^struct GlobalShortcutModifiers/,/^}/p;/^struct GlobalShortcut:/,/^}/p' "$src"/../Core/GlobalShortcut.swift
    sed -n '/^enum WindowLayoutAction/,/var id/p' "$src"/WindowLayout/WindowLayoutSupport.swift
    sed -n '/    var symbolName: String {/,/^    }/p' "$src"/WindowLayout/WindowLayoutSupport.swift
    echo "}\nenum MouseButtonShortcutSupport {"
    grep -hE "static let (buttonRange|backButtonNumber|forwardButtonNumber)" "$src"/MouseButtons/MouseButtonShortcutSupport.swift
    echo "}\nstruct RadialMenuFeatureStrings {"
    sed -n '/^struct RadialMenuFeatureStrings/,/^}/p' "$src"/../Core/RadialMenuStrings.swift | grep -E "let (preset|color)"
    echo "}"
    echo 'enum DefaultsKey { static let radialMenuEnabled = "a", radialMenuProfiles = "b", radialMenuItems = "items", radialMenuShortcut = "keys", radialMenuMouseButton = "button", shelfEnabled = "f" }'
    echo 'enum AppFeature { case screenshot, screenRecorder, colorPicker, screenOCR, micMute, clipboardHistory, quickLauncher, cameraPreview, scratchpad, shelf, cleaner, uninstaller, appUpdates, cleaningMode, keepAwake, quitApps, quickToggles, windowLayout, radialMenu; var isAvailable: Bool { true }; var symbolName: String { "x" }; var availabilityKey: String { "g" } }'
    echo "enum MixerRoutingSupport {"
    sed -n '/static let owningAppSearchDepth/p;/    static func owningRegularAppPid(/,/^    }/p;/    static func regularAppOwnerPid(/,/^    }/p' "$src"/Audio/MixerRoutingSupport.swift
    echo "}"
} > build/oracle/radial.swift
# The shelf's own changes to its things, with plain items in place of the ones that carry pictures. Vorssaint names a new pile
# after the thing it lands on, so both answer to one name; here the pile gets a name of its own, which `mend` takes over.
{
    echo "import AppKit\nimport ImageIO\nimport UniformTypeIdentifiers"
    echo 'enum PrivateFileStore { static let containerURL: URL? = nil; static func createDirectory(at: URL, container: URL? = nil) -> Bool { false }; static func write(_ d: Data, to: URL) -> Bool { false } }'
    echo 'enum NotchSupport { static func isEnabled(in d: UserDefaults) -> Bool { false } }\nenum DefaultsKey { static let shelfDockPlacement = "x" }'
    echo 'enum CountAgreement { case oneAndMany, byWholeNumber, byLastDigits }'
    echo 'final class Shelf {'
    echo '    struct Item: Equatable { let id: UUID; indirect enum Payload: Equatable { case file(URL), text(String), link(URL), batch([Item]) }; let payload: Payload; let title: String; var isBatch: Bool { if case .batch = payload { return true }; return false }'
    sed -n '/        var batchItems: \[Item\]/,/^        }/p;/        var leafCount: Int/,/^        }/p;/        var holdsFile: Bool/,/^        }/p' "$src"/Shelf/ShelfService.swift
    echo '    }'
    echo '    var items: [Item] = [], selection: Set<UUID> = [], selectionAnchor: UUID?, expandedBatches: Set<UUID> = [], pinnedIDs: Set<UUID> = [], lastAddedID: UUID?, addSerial = 0, activeInternalDragIDs: [UUID] = [], internalDragWasMerged = false, fresh = UUID()'
    echo '    var itemCount: Int { items.reduce(0) { $0 + $1.leafCount } }; var visibleItems: [Item] { visibleItems(in: items) }'
    echo '    func noteInteraction() {}; func cancelRemovedPromiseTargets() {}; func retireOwnedPayloads(in: [Item]) {}; func startContentThumbnails(for: [Item]) {}; func discardOwnedPayloads(in: [Item]) {}; func cancelPendingPromiseDeliveries() {}'
    echo '    func mend(_ id: UUID) { func swap(_ s: inout Set<UUID>) { if s.remove(id) != nil { s.insert(fresh) } }; swap(&selection); swap(&pinnedIDs); if selectionAnchor == id { selectionAnchor = fresh } }'
    echo '    func batchItem(id: UUID = UUID(), children: [Item]) -> Item { let total = children.reduce(0) { $0 + $1.leafCount }; return Item(id: id, payload: .batch(children), title: children.first.map { "\($0.title) +\(max(0, total - 1))" } ?? "") }'
    for f in 'var revealTargetID' 'private func revealNodes' 'func removeItems(_ ids: \[UUID\])' 'func clear()' 'func toggleItemPin' 'private var protectedIDs' 'func toggleSelection' 'func extendSelection' 'func selectAllVisibleItems' 'func clearSelection' 'func toggleBatchExpansion' 'func selectedItems()' 'func dragItemsForTile' 'func dragItems(for item:' 'func dragItems(for items:' 'private var selectionOrEverything' 'private func mergeExternalItems' 'private func append(' 'private func canMergeInternalDrag' 'private func mergeInternalDrag' 'private func merge(_ additions: \[Item\], into targetID: UUID) ' 'private func merge(_ additions: \[Item\], into targetID: UUID, in' 'private func removeItems(_ ids: Set' 'private func visibleItems' 'private func selectedItems(in' 'private func appendDragLeaves' 'private func item(withID id: UUID) ' 'private func item(withID id: UUID, in' 'private func items(withIDs' 'private func allIDs' 'private func batchIDs' 'private func cleanSelectionState' 'private func leafIDs'; do
        sed -n "/^    $f/,/^    }/p" "$src"/Shelf/ShelfService.swift
    done | sed -e '/shortcutSelectionRequests/d;/ShelfTooltipPopover/d;s/^    private /    /' -e 's/items\[index\] = batchItem(id: items\[index\].id, children: \[items\[index\]\] + additions)/mend(targetID); items[index] = batchItem(id: fresh, children: [items[index]] + additions)/'
    echo '}'
} > build/oracle/shelf.swift
{
    echo "import Foundation"
    timer="$src/Notch/NotchTimerSupport.swift"
    sed -n '/^enum NotchTimerMode:/p;/^enum NotchTimerPhase:/p;/^struct NotchPomodoroConfiguration:/,/    static func load(/p' "$timer" | sed '/    static func load(/d'
    echo "}"
    sed -n '/^struct NotchTimerSession:/,/^}/p' "$timer"
    echo "enum NotchTimerSupport {"
    sed -n '/    static let timerLimit:/,/    static func hoursText(/p' "$timer" | sed '/    static func hoursText(/d;/    static func savedMode(/,/^    }/d'
    echo "}"
} >build/oracle/timer.swift
sed '/    static func nativeInteraction(/,/^    }/d;/    static func isEnabled(/,/^    }/d' "$src/Notch/NotchGestureSupport.swift" >build/oracle/swipe.swift
