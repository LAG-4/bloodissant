# Bloodissant

A port of the [Vorssaint](https://github.com/vorssaint/vorssaint-utils) macOS menu bar toolkit to the
[Blood](https://github.com/anomalyco/blood) language. AppKit is called directly from Blood: the app contains no Swift
or Objective-C, and only [four C files](docs/ARCHITECTURE.md). The Swift here is for [testing](docs/PARITY.md) and
[timing](docs/BENCHMARKS.md) the port against Vorssaint's own code.

> **Early work in progress.** 70 of the original's 81 features work today, most with gaps.
> For a complete app, use Vorssaint.

[Feature status](docs/STATUS.md) · [Architecture](docs/ARCHITECTURE.md) · [Parity testing](docs/PARITY.md) · [Benchmarks](docs/BENCHMARKS.md) · [Credits and license](NOTICE.md)

## What works

Things to do are in the menu bar item, and everything is set in one window. [Feature status](docs/STATUS.md) lists what each one still lacks.

- **Mouse wheel**: smooth, inverted, linear, sideways and faster scrolling, and pinch zoom. The trackpad is left alone,
  and most can skip apps you choose
- **Worn mice and keyboards**: ignores accidental double clicks and repeated keys
- **Buttons and pointer**: middle click with three fingers, Back and Forward from side buttons, focus under the pointer, and no
  acceleration for mice
- **Extra buttons**: a shortcut for each spare button or wheel tilt, and changing Spaces by dragging
- **Finder**: cut and paste files with ⌘X and ⌘V, rename with F2, and paste a copied picture as a file
- **Windows and Dock**: apps quit with their last window, the green button fills the screen, a Dock click can minimize,
  hide or go through windows, and Spaces keep their order
- **Quit protection**: hold ⌘Q or ⌘W, press it twice, or add a key
- **Window layout**: 41 layouts by shortcut or menu, with gaps and undo
- **Keep awake**: for a set time, or while chosen apps, power, a display or an unlocked screen call for it
- **System monitor**: CPU, GPU, memory, network, disk, battery and temperatures, with live graphs in the System menu. Blue shows downloads and disk reads, orange shows uploads and writes
- **Clipboard**: removes trackers from copied links, pastes without formatting, and lets you search, pin and remove copied text until you quit
- **Screen**: copies text out of anything on screen, sets the brightness, takes simple screenshots and records a window, app or display
- **Sound**: mixes app volumes, routes apps to outputs, switches devices, mutes the microphones, and can keep your best device selected
- **Search panel**: finds apps, tools, layouts and settings from a few typed letters, even with a slip
- **Text snippets**: type a short word and a longer text takes its place, with dates and the clipboard filled in
- **Shelf**: a place to drop files, pictures, links and text on the way from one app to another
- **Tools**: a panel of tools under one shortcut, quick toggles, a color picker, quitting all apps, and ending a process by name or by port

The mouse and keyboard features and plain paste need Accessibility permission, which the menu asks for. Quit Vorssaint
first, or both apps will change the same events.

| Menu | System monitor | Keep awake | Screen |
|---|---|---|---|
| ![The main menu](docs/images/menu.png) | ![Live system readings](docs/images/system.png) | ![Keep awake choices](docs/images/awake.png) | ![Brightness, text and pictures](docs/images/screen.png) |

The tools open under one shortcut:

<img src="docs/images/tools.png" width="480" alt="A panel of tools">

Everything is set in one window:

| | |
|---|---|
| ![Mouse wheel settings](docs/images/wheel.png) | ![Button settings](docs/images/pointer.png) |
| ![Window and Dock settings](docs/images/windows.png) | ![Window layout shortcuts](docs/images/layouts.png) |
| ![Text snippet settings](docs/images/snippets.png) | ![Per-app volume and output](docs/images/mixer.png) |

Open **System → Top Processes** to see the five busiest processes and the five largest memory footprints. CPU shares use the capacity of all cores combined. Sampling stops when this submenu closes.

### Dynamic Island

Turn on **Dynamic Island** in Settings. Hover over the centre of the menu bar or click the capsule.
The music note opens playback controls. The timer supports countdowns, a stopwatch and Pomodoro sessions.
A break starts only when you choose it. Pin the panel to keep it open.

The gauge shows how much of your Claude and Codex plans is left and when each limit renews. The mark on a bar is where
even use would be by now. With nothing running, the closed island hides behind the camera; it can show the tightest limit there instead. The numbers come from the `claude` and `codex`
tools on your Mac, which use their own sign-in; no message is sent. Turn it off in Settings → Dynamic Island.

While Claude Code or Codex works on something, a clock beside the camera counts how long. When it finishes, the island says
how long it took and what the same work would cost through the API; a plan pays its own price. The gauge's page lists what is
running and what finished last. Each tool shows its own logo when its maker's app is on your Mac. This is read from the logs both tools keep on your Mac. A model without a known price
shows no cost.

| Pomodoro | Completed timer |
|---|---|
| ![Pomodoro](docs/images/isle-pomo.png) | ![Completed countdown](docs/images/isle-done.png) |

The calendar opens without permission. Choose **Allow access** to list events, then use
the arrow beside an event to open it in Calendar. Use **Calendars to show** to choose which calendars appear. Enable countdowns in Dynamic Island settings
to see the time until the next event or the time left in the current one.

<img src="docs/images/isle-calendar.png" width="440" alt="Island calendar with sample events">

### Record a window, app or display

Choose **Screen → Record screen…** and select what to share in the macOS picker.
Stop from the menu bar. The movie goes to the desktop or the folder set in Screen.
System audio and microphone capture are opt-in. The last recording can be opened in Media to trim or convert it.

<img src="docs/images/recorder.png" width="600" alt="Screen recording options">

### Quit protection

Holding ⌘Q too briefly shows a reminder:

![Keep holding Command Q to quit](docs/images/notice.png)

### Switch windows

Hold ⌘⇥, type to search, let go to switch.

![Open windows with pictures](docs/images/switcher.png)

| One entry per app | Settings |
|---|---|
| ![A row of apps with the chosen one's windows above](docs/images/switcher-apps.png) | ![Window switcher settings](docs/images/switcher-settings.png) |

### See windows from the Dock

Rest the pointer on an app's icon. Click a window to go there, close or minimize it, drag it somewhere else, or pin the panel.

![An app's windows over its Dock icon](docs/images/previews.png)

### Put things on a shelf

Shake what you are dragging and the shelf opens under it. Drop it there, go where you need it, drag it out.

| Dark | Light |
|---|---|
| ![Files, a note and a link on the shelf](docs/images/shelf-dark.png) | ![The same shelf in light mode](docs/images/shelf-light.png) |

### Open a wheel of actions

Press a shortcut, a mouse button or tap with four fingers, then point. Fill each wheel with apps, links, layouts, media keys and more wheels.

| Dark | Light |
|---|---|
| ![A wheel of actions](docs/images/radial-dark.png) | ![The same wheel in light mode](docs/images/radial-light.png) |

<img src="docs/images/radial-settings.png" width="600" alt="Arranging a wheel in settings">

## Build

You need an Apple Silicon Mac with macOS 15 or newer, Clang 16+ (Xcode Command Line Tools) and Blood 0.0.23.

```sh
git clone https://github.com/LAG-4/bloodissant.git
cd bloodissant
./build.sh
open build/Bloodissant.app
```

`blood test` runs the tests, and [parity testing](docs/PARITY.md) compares the port with Vorssaint's own code.

## License

GPL-3.0-or-later, the same as the original. Not affiliated with Vorssaint; see [NOTICE.md](NOTICE.md).
