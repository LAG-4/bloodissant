# Benchmarks

`./bench/run.sh` compiles Vorssaint's own Swift samplers with `-O`, builds the port with `--release`, and times both on
the same Mac, one after the other. `./bench/run.sh check` prints both sets of values so you can see they agree.

Median time per call, Apple M4, macOS 27.4:

| Work | Vorssaint (µs) | Port (µs) | Port is |
|---|---:|---:|---|
| CPU load | 0.58 | 0.38 | 1.5× faster |
| Memory, swap and pressure | 2.58 | 1.79 | 1.4× faster |
| GPU load | 19.46 | 17.83 | 1.1× faster |
| Network counters | 461.79 | 26.42 | 17× faster |
| Disk counters | 799.25 | 45.79 | 17× faster |
| Battery | 177.00 | 105.71 | 1.7× faster |
| CPU temperature | 1,730.21 | 2,216.63 | 1.3× slower |
| Finding the sensors (once) | 8,490.62 | 7,608.58 | 1.1× faster |
| USB devices | 9.58 | 2.38 | 4.0× faster |
| Listening ports | 99,992.12 | 1,156.92 | 86× faster |
| Wheel rules, 1,000 events | 2,477.17 | 36.50 | 68× faster |
| Cleaning 1,000 links | 6,209.46 | 4,427.88 | 1.4× faster |
| 1,000 window layouts | 26.92 | 4.75 | 5.7× faster |
| Password check, 1,000 texts | 6,505.17 | 576.08 | 11× faster |
| Joining 40 lines of read text | 5.12 | 0.96 | 5.3× faster |

What the large gaps are made of:

- **Network and disk**: the port keeps interface names, routes and registry entries between readings. Vorssaint looks
  them up every time.
- **Listening ports**: Vorssaint runs `lsof` and reads its output. The port asks the kernel directly.
- **Wheel rules**: Vorssaint reads its preferences on every event, and that is included. Neither side includes app
  exceptions or event posting.
- **Password check**: Vorssaint uses a regular expression. The port reads the text once, and asks macOS whether it is a
  web address only when that matters.
- **CPU temperature**: both ask the same sensor chip, which takes most of the time. In six runs, Vorssaint took 1,730
  to 2,216 µs and the port 2,204 to 2,217, so the port is the same or slower.

These time the work, not whole apps. The port has far fewer features, so comparing the two apps' memory or idle CPU
says little.
