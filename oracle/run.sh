#!/bin/zsh
# Compares the Blood port with Vorssaint's own Swift, case by case, on the same random inputs.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/run.sh [CASES]
set -euo pipefail
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint"
blood="${BLOOD:-blood}"
mkdir -p build/oracle
swiftc -O oracle/scroll/main.swift "$src"/Services/{ScrollWheelSupport,SmoothScrollSupport,EventTimestamp}.swift -o build/oracle/scroll
build/oracle/scroll "${1:-200000}" > build/oracle/scroll.txt
"$blood" build parity.main -o build/oracle/parity >/dev/null
build/oracle/parity scroll build/oracle/scroll.txt
