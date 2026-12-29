# Bloodissant

A port of the [Vorssaint](https://github.com/vorssaint/vorssaint-utils) macOS menu bar toolkit to the
[Blood](https://github.com/anomalyco/blood) language. AppKit is called directly from Blood: the app contains no Swift
or Objective-C. The only Swift here is the [test oracle](docs/PARITY.md), which runs Vorssaint's code to compare results.

> **Early work in progress.** Eight mouse and keyboard features work today, out of 81 in the original. For a complete app, use
> Vorssaint.

[Feature status](docs/STATUS.md) · [Architecture](docs/ARCHITECTURE.md) · [Parity testing](docs/PARITY.md) · [Benchmarks](docs/BENCHMARKS.md) · [Credits and license](NOTICE.md)

## What works

Everything is in the menu bar item. The wheel features leave the trackpad alone, and most can skip apps you choose.

- **Smooth scrolling** with adjustable distance, response and coast
- **Invert scrolling** vertically, horizontally or both
- **Linear scrolling**: the same number of lines per notch, however fast the wheel spins
- **Scroll sideways** while holding a key
- **Scroll faster** while holding a key, 2 to 15 times
- **Pinch Zoom** with a key and the wheel
- **Ignore accidental double clicks and repeated keys** from worn mice and keyboards

They need Accessibility permission, which the menu asks for. Quit Vorssaint first, or both apps will change the same
events.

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
