# Feature status

The target is parity with the 81 features in Vorssaint's feature catalog.

**Done** means every part of the original feature is ported and tried in the running app. **0 of 81 are done.**
**Working** means you can use it from the menu, with the gaps listed. **27 of 81 work.** No feature has its settings
window yet, and the app is in English only. **Untried** marks what is written but hasn't been run for real.

## Windows and Dock

| Feature | Status |
|---|---|
| `switcher` | Not started |
| `dockPreview` | Not started |
| `dockClick` | Not started |
| `windowMaximizer` | Not started |
| `windowLayout` | Not started |
| `autoQuit` | Not started |
| `spacesOrder` | Not started |

## Mouse and keyboard

| Feature | Status |
|---|---|
| `scrollInverter` | Working |
| `scrollHorizontal` | Working |
| `scrollZoom` | Working |
| `focusFollowsMouse` | Not started |
| `smoothScroll` | Working |
| `linearScroll` | Working |
| `scrollSpeed` | Working |
| `mouseAcceleration` | Not started |
| `mouseNavigation` | Not started |
| `mouseButtonShortcuts` | Not started |
| `middleClick` | Not started |
| `mouseClickDebounce` | Working |
| `keyboardDebounce` | Working. Per-key windows are read but have no editor |
| `textSnippets` | Not started |
| `superKey` | Not started |
| `quitWindowProtection` | Not started |

## Clipboard and files

| Feature | Status |
|---|---|
| `clipboardHistory` | Not started |
| `pastePlain` | Working. Expects V where a QWERTY keyboard has it. Untried in a real app |
| `finderCutPaste` | Not started |
| `finderRename` | Not started |
| `finderNewFile` | Not started |
| `shelf` | Not started |
| `urlCleaner` | Working. No editor for sites and extra trackers, but saved ones are used |
| `diskImageInstaller` | Not started |

## Sound

| Feature | Status |
|---|---|
| `mixer` | Not started |
| `soundOutputSwitcher` | Working. Untried: the shortcut |
| `audioPriority` | Working. Off until you turn it on (on in Vorssaint). The order can't be edited. Untried on a real device change |
| `micMute` | Working. Mutes every input. No call app following and no on-screen notice |
| `musicBlock` | Not started |

## Energy and display

| Feature | Status |
|---|---|
| `keepAwake` | Working. No closed-lid mode, "until a time" picker, end notice or icon choice. Untried: pointer nudge; the power, lock and display rules |
| `brightness` | Not started |
| `extraBrightness` | Not started |
| `bluetoothSleep` | Working. Untried across a real sleep |

## Tools

| Feature | Status |
|---|---|
| `quickLauncher` | Not started |
| `quickToggles` | Working. Untried: every action (dark mode, Finder options, lock, display off, screen saver, Trash, eject) |
| `quitApps` | Working. No panel; the choices are in the menu. Untried |
| `colorPicker` | Working. Uses the system picker, without a color history. Untried |
| `screenOCR` | Not started |
| `cleaningMode` | Not started |
| `mediaTools` | Not started |
| `cleaner` | Not started |
| `uninstaller` | Not started |
| `homebrew` | Not started |
| `appUpdates` | Not started |
| `screenshot` | Not started |
| `cameraPreview` | Not started |
| `radialMenu` | Not started |
| `scratchpad` | Not started |
| `commandBar` | Not started |
| `screenRecorder` | Not started |
| `wallpaper` | Not started |
| `killProcess` | Working. Lists the 25 largest. Can't end processes owned by other users |
| `portManager` | Working. Can't end processes owned by other users |

## Dynamic Island

| Feature | Status |
|---|---|
| `notch` | Not started |
| `notchCalendar` | Not started |
| `notchNotifications` | Not started |
| `notchGestures` | Not started |
| `notchTimer` | Not started |
| `notchAccessories` | Not started |
| `notchLyrics` | Not started |
| `notchQueue` | Not started |
| `notchLiveEqualizer` | Not started |
| `notchDownloads` | Not started |
| `notchAgents` | Not started |
| `notchWatch` | Not started |
| `notchMascot` | Not started |

## System monitor

| Feature | Status |
|---|---|
| `monitorCPU` | Working. No per-core load, top processes, graph or alerts |
| `monitorGPU` | Working. No graph or alerts |
| `monitorMemory` | Working. No top processes, graph or alerts |
| `monitorNetwork` | Working. No per-app traffic, graph or alerts |
| `monitorDisk` | Working. One total. No separate volumes or drive health |
| `monitorPower` | Working. No accessory batteries or alerts |
| `connectedDevices` | Working. USB devices only |
| `fanControl` | Not started |
