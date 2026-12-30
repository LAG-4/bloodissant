# Parity testing

Vorssaint's tests describe chosen examples. To catch the rest, `oracle/` compiles Vorssaint's own Swift files, feeds
them random inputs and prints what they did. `parity/` replays the same inputs through the Blood port.

```sh
VORSSAINT=/path/to/vorssaint-utils ./oracle/run.sh
```

| Area | Cases | Differences |
|---|---:|---:|
| Mouse wheel: direction, sideways redirect, linear lines, held-key speed, pinch zoom | 200,000 events | 0 |
| Smooth scrolling | 200,000 ticks, 1,033,699 frames | 0 ticks |
| Worn button and key filters | 200,000 events | 0 |
| Link cleaning | 200,000 links | 0 |
| Window layouts: frames, gaps, displays | 200,000 windows | 0 |
| Middle click, side buttons and quit protection rules | 199,236 cases | 0 |
| Password check and joining read text | 200,000 texts | 0 |
| Tilting wheel, dragging to change Spaces, Dock clicks | 200,000 cases | 0 |
| Whether an app has a window left, Spaces order | 200,000 cases | 0 |
| Text snippets: matching, dates, deletions, library order | 200,000 cases | 0 |
| Search ranking | 200,000 searches | 0 |
| Calculator, units, time zones | 200,000 sums | 0, but for the faults below |
| Colors: reading and writing them | 200,000 cases | 0 |
| Screen rules | 200,000 cases | 0 |
| Super key | 200,000 cases | 0 |
| Which leftover belongs to which app, what may be cleaned | 220,082 cases | 0 |
| Homebrew: reading its answers, its commands, shell set-up | 192,152 cases | 0 |
| App updates: versions, the App Store's answers, the public catalog, apps' own lists | 199,740 cases | 0 |
| Media tools: sizes, crops, watermark places, names, trims, bit rates, GIF plans | 200,000 cases | 0 |
| Window switcher: what is listed, its order, where the mark goes, keys, the panel's sizes | 200,000 cases | 0 |
| Previews over the Dock: where the panel goes, its size, when it stays, drops, icons to processes | 200,000 cases | 0 |
| Scratchpad: tabs, keeping times, marks, tick boxes, lists that go on, lines that move | 200,000 cases | 0 |
| Radial menu: which action the pointer means, keys, saved wheels, what is playing and in which app | 200,000 cases | 0 |
| Shelf: piles, choosing, pins, limits, shaking, the sides, places, saved lists, names of pictures | 533,430 cases | 0 |

Two more scripts let both apps search this Mac and compare the lists. They remove nothing.

| Search | Found | Differences | Vorssaint | Here |
|---|---:|---:|---:|---:|
| `oracle/disk.sh`, the cleaner | 137 items | 0 | 5.1 s | 0.36 s |
| `oracle/leave.sh`, what 26 installed apps left | 26 lists | 0 | 193.4 s | 23.8 s |

To check that the comparisons can fail, small bugs are put into the port on purpose, one at a time. Three slipped past the
first password and text inputs, which now include real key names, closer lines and the edges of each script. All are
caught now. Two went unnoticed in the search ranking because the lines they changed did nothing, so those lines are gone.

The wheel oracle uses real `CGEvent` objects, so it includes how macOS re-derives scroll fields. The order in which the
rules run is transcribed from `ScrollInverter.handle`, with app and window lookups replaced by random answers. Those
lookups and the live event taps are checked by hand with real events instead.

Smooth scrolling allows one difference. Blood's `exp` and Apple's disagree in the last bit for about 2% of inputs, and
in 71 of those frames that moves a single pixel to the frame before or after. The test fails if the running totals are
ever more than one pixel apart.

## Live checks

Some code only means something against the real system. `build/bench live <pid>` runs 29 checks on it, where `<pid>` is
a `sleep` process it may end. They cover:

- cleaning links on a private clipboard, including HTML, previews, and passwords and pictures it must leave alone
- remembering copies, except private ones and, when asked, what looks like a password
- reading the text in a generated picture
- setting each display to the brightness it already has
- muting the microphones and restoring each one's own level
- ending a process, refusing one whose start time doesn't match, and refusing `launchd`
- holding and releasing the sleep assertions

The list of listening ports was also compared with `lsof` once: 34 rows each, all the same.

Side buttons, quit protection, focus under the pointer and window layouts were also tried on a small test window, with
simulated input. Each did what it should, including handing a side click back to an app that has no Back command.

Removing an app was tried with a made-up one on a disk image: what was ticked went to that disk's Trash and the look-alikes
stayed. Homebrew's install, stop, log, trust and password steps ran against a stand-in `brew` that changes nothing.

`./oracle/convert.sh` converts the same 12 files with both. Pictures (JPEG, PNG, HEIC, PDF, with a watermark, turned), a GIF and
the text read from a page are the same to the byte. Films have the same codec, size and number of frames; the encoder itself
varies a little between runs. A batch of 24 photos of 12 megapixels takes 0.5 s here and 1.6 s there, because four are worked on
at once, and gives the same 24 files.

`./oracle/reading.sh` lets both read 20,000 random Markdown notes into headings, items, tick boxes, quotes and code: 0 differ,
1.39 s here and 2.00 s there.

`./oracle/close.sh` opens every panel, closes it with Escape, and checks that the app lives on. Until this check was added,
Escape or Return in the search panel ended the app.

`./oracle/walls.sh` compares the wallpaper page: the same 13 Apple pictures and the same ones in an added folder, in the same
order. It also lets both change 400 made-up copies of macOS's wallpaper list: 119 changed, 281 refused by both, 0 differ.

`./oracle/news.sh` lets both check this Mac for newer versions: 11 updates listed, 0 lines differ, 2.9 to 3.6 s against 2.1
to 2.2 s here. An update was only carried through with the stand-in.

### Window switcher

`oracle/winlist.sh` lists the open windows with Vorssaint's own code and with this app, one after the other, and compares them. With a test app of 19 odd windows (minimized, hidden, dialogs, floating, borderless, tiny, see-through, closed) all 31 entries were the same in every round. The first pass is slower here: 0.31 s against 0.09 s. After that only apps that changed are asked, and it takes 0.02 s.

Tried on the test app's windows: choosing, going back, windows of one app, every window, bringing back a minimized window, typing, scrolling, closing with W, quitting with Q, Esc and a click outside. The key tap was given made-up key events directly. Titles are read again when the panel opens, so nothing listens to other apps in between.

### Previews over the Dock

Tried on a test app's windows with a made-up icon and pointer: waiting, passing by without opening, crossing to the panel, leaving, going to a window, closing (button and middle click), minimizing, bringing back, dragging a window out, and pinned panels that follow what changes. Asked which icon is where along the whole Dock, the port and the Dock's own list agree on every running app. Nobody has rested a real pointer on it yet. The right-click menu and keeping a hiding Dock on show are untried.

Two things differ on purpose. It works without the screen recording permission, with icons in place of pictures. And one question at a time goes to the Dock, on a thread of its own, so a busy Dock can't hold up the pointer or the menus.

### Shelf

`oracle/kept.sh` moves, renames, replaces and deletes files that are on the shelf, and asks Vorssaint's code and this app where each one went. 832 answers were the same, on an APFS disk and an exFAT one.

Drops, drags and gestures were tried inside the app with made-up events: files, words, a link, a picture, two promised files (one failing), moving a tile onto another, dragging out, shaking, the side of the screen and the menu bar. A file moved after a restart was found again, and a deleted one left the shelf. **No real pointer has dragged anything yet**, and macOS hands out promised files only then, so its own part of that was replaced.

It differs on purpose here:

- a pile has a name of its own. In Vorssaint it shares its first item's, so dragging that item out takes the whole pile
- an open pile can't be dropped on something inside it, which loses files there
- a full shelf refuses a drag at once
- a saved list that can't be read whole is put aside, not overwritten
- text files show their first words

## Faults left behind

The comparison also turned up mistakes in Vorssaint 3.4.7. The port does these right:

- pints, quarts, fluid ounces and tablespoons say US units where the imperial ones were asked for
- carats show as `CD` and cups as `c`; very large and very small amounts are written badly
- "beijing" and cities missing from the list give no time, and the Russian word for days never matches
- the battery page points at settings under a name macOS doesn't use
- a joined emoji is refused in the name of a new file
- the cleaner opens every app's container, which can make macOS ask about each
- a first scheduled clean that falls while the Mac sleeps is lost
- A GIF or video with a size limit that comes out too big at first never succeeds: macOS keeps handing back the first file's size,
  so every later try is judged by it. Making a 2 MB GIF of the 12-second test film fails there after four tries. Here it works.
- The bar while a video shrinks shows a guess from the clock. Here it is what the converter reports.
- App updates gives the 20 MB public catalog 20 seconds, too short on a slow connection. Here it gets a minute
- Homebrew's newer `shellenv zsh` line isn't recognised, so it says Terminal can't find `brew`
- the same outdated package listed twice would crash it
- a `]` typed late in a task that already has its box gets a space put before it
- a table in a note reads as a loose paragraph for every cell

What hasn't been run for real is marked **Untried** in [the status list](STATUS.md).

### App volume

Run the callback against synthetic buffers with
`clang -O2 -fsanitize=address,undefined -framework CoreAudio parity/mixer/render.c -o build/render && build/render`.
It checks channel layout, linked limiting, silence and loss of the tap on a device with microphone input.

The live trial used a separate player looping a quiet 200 Hz test tone on the default output.
A temporary build measured peaks inside the callback. At 50% the input was 0.000348086
and output 0.0000870214. At 200% after relaunch they were 0.000362595 and 0.00145038.
Mute gave zero with a nonzero input. Reset removed the saved setting and stopped the tap.
These are digital sample levels before the hardware output.

### Screen recording

After building, run `parity/record.zsh` with ffprobe and Python 3 installed.
It records only its own Settings window, with audio disabled and isolated preferences.
It checks that cancellation produces no file and that Stop and Quit both finish a decodable
H.264 track with increasing presentation times. Run one at a time. In simultaneous trials,
ScreenCaptureKit interrupted one stream with error -3805.

### Dynamic Island timer

The timer replay compares 200,000 consecutive operations with the Swift session extracted
from NotchTimerSupport.swift. It checks the phase, running state, completed focuses,
remaining time to an eighth of a second and the displayed digits. The live test clicked
through Pomodoro start and pause, then ran a one-minute countdown to completion with sound off.

### Island gestures

The gesture replay uses 200,000 wheel and trackpad events against NotchGestureSupport,
including out-of-order timestamps, diagonal input, momentum and changing page targets.
All six actions occur. For the panel trial, enable Dynamic Island in a test copy and run
`--settings 21 '.6;isle|roll|0|-40;.65;isle|roll|0|40;.6;isle|timer;.55;isle|roll|60|0;.6;quit'`.
The event goes to the panel's scroll selector alone. The actions are open, close and nextPanel.
