#!/bin/zsh
# Reads the same random Markdown notes here and in Vorssaint, and compares every heading, item, tick box and quote found.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/reading.sh [NOTES]
set -euo pipefail
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint/Services/QuickTools"
root="$PWD/build/oracle/reading"
rm -rf "$root"; mkdir -p "$root"
swiftc -O oracle/reading/main.swift "$src"/ScratchpadSupport.swift -o "$root/theirs"
there=$("$root/theirs" "${1:-20000}" "$root/notes" "$root/theirs.txt")
here=$(build/bloodissant --work "pad|pieces|$root/notes|$root/ours.txt")
python3 -I - "$root" "$there" "$here" <<'P'
import sys
root, there, here = sys.argv[1:]
read = lambda n: open(f"{root}/{n}", encoding="utf-8", newline="").read().split("\x02")
notes, a, b = read("notes"), read("theirs.txt"), read("ours.txt")
bad = [i for i in range(len(notes)) if i >= len(b) or a[i] != b[i]]
for i in bad[:6]: print(repr(notes[i]), "\n  was", repr(a[i]), "\n  now", repr(b[i]) if i < len(b) else None)
print(f"{len(notes)} notes, {len(bad)} differ, {float(there):.2f} s there, {float(here):.2f} s here")
sys.exit(bool(bad))
P
