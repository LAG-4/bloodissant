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

The wheel oracle uses real `CGEvent` objects, so it includes how macOS re-derives scroll fields. The order in which the
rules run is transcribed from `ScrollInverter.handle`, with app and window lookups replaced by random answers. Those
lookups and the live event taps are checked by hand with real events instead.

Smooth scrolling allows one difference. Blood's `exp` and Apple's disagree in the last bit for about 2% of inputs, and
in 71 of those frames that moves a single pixel to the frame before or after. The test fails if the running totals are
ever more than one pixel apart.
