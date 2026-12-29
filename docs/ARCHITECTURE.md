# Architecture

| Package | Role |
|---|---|
| `core` | Every decision, as plain functions over plain values. No host access, so it can be tested without a Mac session. |
| `mac` | Raw bindings to the Objective-C runtime, AppKit and other system frameworks. The only package that calls C. |
| `app` | The program. |
| `parity` | Replays the cases printed by `oracle/` and reports differences from Vorssaint. |

Objective-C methods are bound as typed entries over `objc_msgSend`, one per signature. Classes that AppKit calls
back into are created at run time, and their methods are Blood functions marked `@c_fn`.

Blood's own `objc` package can't be used as a downloaded dependency in 0.0.23: the checker refuses
`std.Unsafe` in external packages. That is why `mac` is a local package.

## Input

Wheel events are handled on their own thread, so scrolling never waits for the interface. When a setting changes, the
main thread packs all of them into one 64-bit word and stores it atomically. The tap loads that word once per event and
reads no preferences, takes no lock and allocates nothing in the rules. Vorssaint reads its preferences on every event.

A second tap notes what arrives at the hardware stage. Scrolling that enters later comes from Screen Sharing or VNC and
is left as it is.
