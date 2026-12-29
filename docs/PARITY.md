# Parity testing

Vorssaint's tests describe chosen examples. To catch the rest, `oracle/` compiles Vorssaint's own Swift files, feeds
them random inputs and prints what they did. `parity/` replays the same inputs through the Blood port.

```sh
VORSSAINT=/path/to/vorssaint-utils ./oracle/run.sh
```

| Area | Cases | Differences |
|---|---:|---:|
| Mouse wheel: direction, sideways redirect, linear lines, held-key speed, pinch zoom | 200,000 | 0 |

The wheel oracle uses real `CGEvent` objects, so it includes how macOS re-derives scroll fields. The order in which the
rules run is transcribed from `ScrollInverter.handle`, with app and window lookups replaced by random answers. Those
lookups, the live event tap and smooth scrolling are not covered yet.
