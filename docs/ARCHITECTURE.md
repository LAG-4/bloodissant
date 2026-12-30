# Architecture

| Package | Role |
|---|---|
| `core` | Every decision, as plain functions over plain values. No host access, so it can be tested without a Mac session. |
| `mac` | Raw bindings to the Objective-C runtime, AppKit and other system frameworks. The only package that calls C. |
| `app` | The program. |
| `tune` | A small library that Apple's own `perl` loads to ask what is playing. |
| `parity` | Replays the cases printed by `oracle/` and reports differences from Vorssaint. |
| `bench` | Times the port beside Vorssaint's own code. |

Objective-C methods are bound as typed entries over `objc_msgSend`, one per signature. Classes that AppKit calls
back into are created at run time, and their methods are Blood functions marked `@c_fn`.

Four C files cover what the bindings can't express. `mac/call.c` calls functions found at run time, writes an
untyped CoreAudio property and wraps blocks. `mac/outside.c` runs other programs, fetches from the web and reads the agents' session logs.
`mac/mix.c` handles the allocation-free CoreAudio callback and stream format checks. `tune/wait.c` waits for the system's answer about what is playing.

Blood's own `objc` package can't be used as a downloaded dependency in 0.0.23: the checker refuses
`std.Unsafe` in external packages. That is why `mac` is a local package.

## Messages

Menu choices, timers and notifications all arrive at one function, `message` in `app/app.blood`, named by their selector.
It takes the app's state, handles the message and puts the state back, so nothing else can touch the state meanwhile.

Slow work, such as cleaning a link or changing a Finder option, runs on another thread without access to that state and
sends its result back as a message. Submenus are filled when they open, so opening the menu asks only for what it shows.

## Search panel

The tools, copied text, snippets and the command bar share one panel. Each only lists what it offers: a title, a picture
and a message. Choosing a row closes the panel and sends its message like a menu choice.

## Radial menu

The input thread keeps the mouse button that opens a wheel and tells the main thread, which draws it and follows the
pointer once a frame while it is open. Nothing runs while it is closed. The settings page draws the same wheel, so what
you arrange is what you get.

macOS tells only Apple's own programs what is playing. As in Vorssaint, `/usr/bin/perl` loads a small library that asks
and prints one line. That happens only when an open wheel shows the song.

## Clicks that mean something else

The green button and the Finder's ⌘X need an answer from another app first. The input thread keeps the click or key,
a background job asks the app, and the event is handed back if the feature doesn't apply. A slow app can't hold up
the mouse or the keyboard that way.

## Auto quit

Accessibility observers for every app live on a thread of their own. Asking a busy app about its windows can take a third
of a second, and only that thread waits. Vorssaint asks on its main thread.

## Input

Every event tap lives on one thread, so scrolling and typing never wait for the interface and the taps share state
without locks. When a setting or the list of running apps changes, the main thread boxes a new `Config` and waits for
the input thread to copy it in. Handling an event reads no preferences and takes no lock. Vorssaint reads its
preferences on every wheel event and guards shared state with locks.

| Tap | Stage | Job |
|---|---|---|
| Scroll | Annotated | Wheel rules and smooth scrolling |
| Scroll note | Hardware | Remembers what came from hardware. Scrolling that enters later comes from Screen Sharing or VNC and is left as it is |
| Clicks and keys | Hardware | Filters worn buttons and keys |
| Buttons and shortcuts | Annotated | Middle click, side buttons and protected ⌘Q and ⌘W |
| Pointer | Annotated, only watching | Remembers where the pointer rests, for focus under the pointer |

Taps exist only while a feature needs them, and the thread only while a tap does.

At the annotated stage macOS has already decided which app gets a scroll event. The port reads that answer to apply
app exceptions and to skip its own windows. Vorssaint reads it for smooth scrolling and otherwise searches the window
list, which its own comments put at about 190 µs, caching the result for half a second.

The same answer gives quit protection the app a key is going to, and focus under the pointer the window it is over.
Vorssaint watches which app is in front and asks the window server on each check.

Smooth scrolling runs on the same thread: the run loop sleeps until the next frame is due on the display under the
pointer. Vorssaint uses a display link on the main thread, which follows the display's refresh exactly but waits
whenever the interface is busy.
