# Feature status

The target is parity with the 81 features in Vorssaint's feature catalog.

**Done** means every part of the original feature is ported and tried in the running app. **0 of 81 are done.**
**Working** means you can use it, with the gaps listed. **70 of 81 work.**
**Basic** means it covers only a small part of the original: 2 more. The app is in English only. **Untried** marks what is written but hasn't been run for real.

## Windows and Dock

| Feature | Status |
|---|---|
| `switcher` | Working. Not here: shortcuts while a password is typed, taking over ⌘⇥ from the Dock for good, straightening slanted pictures. Untried: real ⌘⇥ presses, a second display, trips to other Spaces by shortcut |
| `dockPreview` | Working. **Untried**: a real pointer on the real Dock, the right-click menu, keeping a hiding Dock on show, a second display |
| `dockClick` | Working. Minimize, hide or go through windows. Minimized windows come back in the order the app lists them |
| `windowMaximizer` | Working. A second click puts the window back. No margins of its own |
| `windowLayout` | Working. All 41 layouts, from the menu or by shortcut, on one or more displays. No snapping by dragging, pointer gestures or Stage Manager allowance. Untried with a second display |
| `autoQuit` | Working. Asks apps on its own thread. No editor for the list of menu bar apps that may quit |
| `spacesOrder` | Working. Checked with a preference file of its own. Untried: the real Dock, which has to restart |

## Mouse and keyboard

| Feature | Status |
|---|---|
| `scrollInverter` | Working |
| `scrollHorizontal` | Working |
| `scrollZoom` | Working |
| `focusFollowsMouse` | Working. Always raises the window. Doesn't move focus off the desktop |
| `smoothScroll` | Working |
| `linearScroll` | Working |
| `scrollSpeed` | Working |
| `mouseAcceleration` | Working. Puts every mouse back even if the app is killed. Untried with a real mouse |
| `mouseNavigation` | Working. Doesn't drive Open and Save dialogs, or keyboards where macOS moves ⌘[ to another key |
| `mouseButtonShortcuts` | Working. Shortcuts for extra buttons and a tilting wheel, and changing Spaces by dragging. Untried: the drag and the wheel |
| `middleClick` | Working. Untried with real fingers. A trackpad connected later needs the feature turned off and on |
| `mouseClickDebounce` | Working |
| `keyboardDebounce` | Working. Per-key windows are read but have no editor |
| `textSnippets` | Working. Typed shortcuts with dates, clipboard and cursor position, folders, and a search panel. No import or export |
| `superKey` | Working. Any of five keys, four things to do when pressed alone. The mapping is undone even if the app is killed. Untried: a real key press |
| `quitWindowProtection` | Working. No countdown while holding |

## Clipboard and files

| Feature | Status |
|---|---|
| `clipboardHistory` | Basic. Search, pin and remove copied text until you quit. Can filter sensitive text and clear recent entries separately. Tested with synthetic text. No images, files, notes or saving |
| `pastePlain` | Working. Untried in a real app |
| `finderCutPaste` | Working. Also saves a copied picture as a file. Moving files is checked in a test folder. Untried in the Finder itself |
| `finderRename` | Working. F2 only; no way to pick another key. Untried in the Finder itself |
| `finderNewFile` | Working. From the menu and the search panel, with your own kinds and templates. Not in the right-click menu |
| `shelf` | Working. Files, pictures, links, text and promised files, piles, pins, opening by shaking, Shift, the side of the screen, the menu bar or a shortcut, following moved files, saving. Untried: a drag with a real pointer, sharing, a second display |
| `urlCleaner` | Working. No editor for sites and extra trackers, but saved ones are used |
| `diskImageInstaller` | Working. Checks the app as macOS would before it goes in |

## Sound

| Feature | Status |
|---|---|
| `mixer` | Working. Per-app mute, 0–200% volume, saved levels and output selection in Sound. Tested with a quiet player on the default output. Stereo tap with linked peak limiting. No lookahead, direct multichannel path, AirPlay chooser or screen sharing rules. Untried with another output, device changes and permission denial |
| `soundOutputSwitcher` | Working. Untried: the shortcut |
| `audioPriority` | Working. Off until you turn it on (on in Vorssaint). The order can't be edited. Untried on a real device change |
| `micMute` | Working. Mutes every input. No call app following |
| `musicBlock` | Working. Can open and start another player instead. Untried |

## Energy and display

| Feature | Status |
|---|---|
| `keepAwake` | Working. No closed-lid mode, "until a time" picker, end notice or icon choice. Untried: pointer nudge; the power, lock and display rules |
| `brightness` | Working. Steps of 10% in the menu, for displays macOS can dim. No keys, slider or control of other monitors |
| `extraBrightness` | Working. Needs a MacBook Pro with a mini LED screen, so it is untried |
| `bluetoothSleep` | Working. Untried across a real sleep |

## Tools

| Feature | Status |
|---|---|
| `quickLauncher` | Working. A panel of twelve tools by shortcut, picked by key, digit or search. Tiles can't be reordered or hidden, and there are fewer than in the original |
| `quickToggles` | Working. Untried: every action (dark mode, Finder options, lock, display off, screen saver, Trash, eject) |
| `quitApps` | Working. No panel; the choices are in the menu. Untried |
| `colorPicker` | Working. Uses the system picker, without a color history. Untried |
| `screenOCR` | Working. No QR codes. Untried: picking the area by hand |
| `cleaningMode` | Working. Escape five times or a button gives the keyboard back. Locking is untried |
| `mediaTools` | Working. Shrinking videos and making GIFs by picture size or file size, converting pictures (sizes, formats, watermark, names, sets of settings, batches), reading text. Drops, progress and stopping tried. Missing: the button that opens a video in the recorder's editor |
| `cleaner` | Working. The same finds as Vorssaint on this Mac, in 0.4 s instead of 5. Goes only to the Trash, and checks everything again first. Cleans by itself on a schedule. |
| `uninstaller` | Working. Same finds as the original on 26 installed apps, 8 times faster; removal tried on a made-up app |
| `homebrew` | Working. Install, stop, log, trust and removal tried with a stand-in `brew`; list, updates and search with the real one |
| `appUpdates` | Working. Homebrew, the App Store, apps' own lists and the public catalog, skipped versions, left-out apps, checks by schedule. Updating tried with a stand-in `brew`. Untried: the scheduled check, its notification, handing over to the App Store |
| `screenshot` | Basic. Takes an area, a window or everything with the macOS tool. No editor, scrolling capture, pins or upload. Untried |
| `cameraPreview` | Working. A small mirror with a choice of camera. Untried |
| `radialMenu` | Working. Wheels, wheels inside wheels, what is playing, and a page to arrange them. The websites' icons come from the site itself. **Untried**: a real mouse button, four real fingers, running the actions for real, a second display |
| `scratchpad` | Working. Tabs, saving by itself, formatting, tick boxes, find, a formatted reading with real tables, renaming, saving as a file. Untried: closing by a click in another app |
| `commandBar` | Working. Sums, units, colors, dates, files, emoji, links, menus of the front app, settings pages and processes. No windows or pinned rows yet |
| `screenRecorder` | Working. Window, app or display through the system picker, countdown, shortcut, output folder, click and cursor options, QuickTime recording and Media conversion. Tested recording the settings window, cancellation, stop and quit. Untried with real picker selection, system audio or microphone. No area selection, pause, zoom and annotation editor, camera overlay, per-app sound or sharing |
| `wallpaper` | Working. Apple's pictures and your own, folders, filters, every display and Space, iCloud pictures, and an undo the original lacks. The changed list compared on copies. Untried: putting a picture up for real, undo, fetching from iCloud |
| `killProcess` | Working. Lists the 25 largest. Can't end processes owned by other users |
| `portManager` | Working. Can't end processes owned by other users |

## Dynamic Island

| Feature | Status |
|---|---|
| `notch` | Working. Animated primary display panel that hugs the camera and respects Reduce Motion, hover, pin, Liquid Glass option, music, calendar, timer and AI limit pages. Play, pause and skip go to the player itself and need no permission; tried with a test player. No layout editor, lock screen or display selection. Untried with a second screen |
| `notchCalendar` | Working. Month grid, week numbers, event list, Calendar links and countdowns. Tested with synthetic events only. Choose calendars for events and countdowns in Settings. No meeting join or individual countdowns |
| `notchNotifications` | Not started |
| `notchGestures` | Working. Wheel and trackpad movement opens, closes, changes panels and skips tracks. Optional haptic feedback when opening, closing or switching pages. Tested with synthetic events. Physical feedback unverified |
| `notchTimer` | Working. Countdown, stopwatch and Pomodoro, pause, resume, manual breaks and completion. No ruler or mascot. Untried with sound and sleep |
| `notchAccessories` | Not started |
| `notchLyrics` | Not started |
| `notchQueue` | Not started |
| `notchLiveEqualizer` | Not started |
| `notchDownloads` | Not started |
| `notchAgents` | Working. Claude Code and Codex session and weekly limits, on a page and, if chosen, beside the camera. Running tasks with their clock and cost, and a notice when one finishes. Prices come with the app and are not refreshed. No spending history, token counts, limit alerts, extra accounts, OpenCode, Copilot or Cursor |
| `notchWatch` | Not started |
| `notchMascot` | Not started |

## System monitor

| Feature | Status |
|---|---|
| `monitorCPU` | Working. Live graph, per-core load and top five processes. No app grouping, reconciliation or alerts |
| `monitorGPU` | Working. Live graph. No alerts |
| `monitorMemory` | Working. Live graph, app and compressed memory, top five processes by footprint. No app grouping or alerts |
| `monitorNetwork` | Working. Download and upload graph. No per-app traffic or alerts |
| `monitorDisk` | Working. Read and write graph. No separate volumes or drive health |
| `monitorPower` | Working. Battery and power graphs. No accessory batteries or alerts |
| `connectedDevices` | Working. USB devices only |
| `fanControl` | Not started |
