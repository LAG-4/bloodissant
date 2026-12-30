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
