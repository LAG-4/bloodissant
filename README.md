# Bloodissant

A port of the [Vorssaint](https://github.com/vorssaint/vorssaint-utils) macOS menu bar toolkit to the
[Blood](https://github.com/anomalyco/blood) language. AppKit is called directly from Blood: there is no Swift or
Objective-C source in this repository.

> **Early work in progress.** The foundation is being built and no Vorssaint feature is finished yet.
> For a working app today, use the original.

[Feature status](docs/STATUS.md) · [Architecture](docs/ARCHITECTURE.md) · [Credits and license](NOTICE.md)

## Build

You need an Apple Silicon Mac with macOS 15 or newer, Clang 16+ (Xcode Command Line Tools) and Blood 0.0.23.

```sh
git clone https://github.com/LAG-4/bloodissant.git
cd bloodissant
blood check
blood build app.main -o build/bloodissant
./build/bloodissant
```

At this stage the program shows a menu bar item for two seconds and quits. It exists to prove the AppKit layer.

## License

GPL-3.0-or-later, the same as the original. Not affiliated with Vorssaint; see [NOTICE.md](NOTICE.md).
