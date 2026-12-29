# Benchmarks

`./bench/run.sh` compiles Vorssaint's own Swift samplers with `-O`, builds the port with `--release`, and times both on
the same Mac, one after the other. `./bench/run.sh check` prints both sets of values so you can see they agree.

Median time per call, Apple M4, macOS 27.4:

| Work | Vorssaint (µs) | Port (µs) | Port is |
|---|---:|---:|---|
| CPU load | 0.62 | 0.33 | 1.9× faster |
| Memory, swap and pressure | 2.62 | 1.79 | 1.5× faster |
| GPU load | 19.42 | 17.38 | 1.1× faster |
| Network counters | 487.38 | 25.96 | 19× faster |
| Disk counters | 736.00 | 43.83 | 17× faster |
| Battery | 165.79 | 99.96 | 1.7× faster |
| CPU temperature | 2,212.38 | 2,209.13 | the same |
| Finding the sensors (once) | 10,363.58 | 7,500.92 | 1.4× faster |
| USB devices | 9.54 | 2.21 | 4.3× faster |
| Listening ports | 104,452.92 | 1,051.75 | 99× faster |
| Wheel rules, 1,000 events | 2,454.29 | 37.71 | 65× faster |
| Cleaning 1,000 links | 6,299.12 | 4,314.63 | 1.5× faster |

What the large gaps are made of:

- **Network and disk**: the port keeps interface names, routes and registry entries between readings. Vorssaint looks
  them up every time.
- **Listening ports**: Vorssaint runs `lsof` and reads its output. The port asks the kernel directly.
- **Wheel rules**: Vorssaint reads its preferences on every event, and that is included. Neither side includes app
  exceptions or event posting.

These time the work, not whole apps. The port has far fewer features, so comparing the two apps' memory or idle CPU
says little.
