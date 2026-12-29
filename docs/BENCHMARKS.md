# Benchmarks

`./bench/run.sh` compiles Vorssaint's own Swift samplers with `-O`, builds the port with `--release`, and times both on
the same Mac, one after the other. `./bench/run.sh check` prints both sets of values so you can see they agree.

Median time per call, Apple M4, macOS 27.4:

| Work | Vorssaint (µs) | Port (µs) | Port is |
|---|---:|---:|---|
| CPU load | 0.58 | 0.38 | 1.5× faster |
| Memory, swap and pressure | 2.42 | 1.79 | 1.4× faster |
| GPU load | 18.88 | 16.75 | 1.1× faster |
| Network counters | 462.04 | 27.25 | 17× faster |
| Disk counters | 755.92 | 44.29 | 17× faster |
| Battery | 168.42 | 101.04 | 1.7× faster |
| CPU temperature | 2,176.71 | 2,208.38 | 1% slower |
| Finding the sensors (once) | 8,378.67 | 7,275.25 | 1.2× faster |
| Wheel rules, 1,000 events | 2,463.17 | 38.63 | 64× faster |

What the large gaps are made of:

- **Network and disk**: the port keeps interface names, routes and registry entries between readings. Vorssaint looks
  them up every time.
- **Wheel rules**: Vorssaint reads its preferences on every event, and that is included. Neither side includes app
  exceptions or event posting.

These time the work, not whole apps. The port has far fewer features, so comparing the two apps' memory or idle CPU
says little.
