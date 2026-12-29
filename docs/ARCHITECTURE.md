# Architecture

| Package | Role |
|---|---|
| `mac` | Raw bindings to the Objective-C runtime, AppKit and other system frameworks. The only package that calls C. |
| `app` | The program. |

Objective-C methods are bound as typed entries over `objc_msgSend`, one per signature. Classes that AppKit calls
back into are created at run time, and their methods are Blood functions marked `@c_fn`.

Blood's own `objc` package can't be used as a downloaded dependency in 0.0.23: the checker refuses
`std.Unsafe` in external packages. That is why `mac` is a local package.
