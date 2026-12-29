#!/bin/zsh
# Compares the Blood port with Vorssaint's own Swift, case by case, on the same random inputs.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/run.sh [CASES]
set -euo pipefail
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint/Services"
blood="${BLOOD:-blood}"
cases="${1:-200000}"
mkdir -p build/oracle

# The areas don't depend on each other, so they compile at the same time.
swiftc -O oracle/scroll/main.swift "$src"/{ScrollWheelSupport,SmoothScrollSupport,EventTimestamp}.swift -o build/oracle/scroll &
scroll=$!
swiftc -O oracle/glide/main.swift "$src"/{ScrollWheelSupport,SmoothScrollSupport,EventTimestamp}.swift -o build/oracle/glide &
glide=$!
swiftc -O oracle/debounce/main.swift "$src"/MouseClickDebounce/MouseClickDebounceSupport.swift "$src"/KeyboardDebounce/KeyboardDebounceSupport.swift -o build/oracle/debounce &
debounce=$!
swiftc -O oracle/links/main.swift "$src"/../Core/URLCleaning.swift -o build/oracle/links &
links=$!
swiftc -O oracle/hands/main.swift "$src"/MiddleClick/MiddleClickSupport.swift "$src"/MouseNavigation/MouseNavigationSupport.swift "$src"/../Core/QuitProtectionSupport.swift -o build/oracle/hands &
hands=$!
{
    echo "import CoreGraphics\nimport Foundation"
    sed -n '/^enum WindowLayoutAction/,/var id/p' "$src"/WindowLayout/WindowLayoutSupport.swift
    echo "}"
    sed -n '/^enum WindowLayoutMargin/,/^}/p;/^enum WindowLayoutGeometry/,/^}/p;/^struct WindowLayoutFrame/,/^}/p;/^struct WindowLayoutSettledFrame/,/^}/p' "$src"/WindowLayout/WindowLayoutSupport.swift
} > build/oracle/geometry.swift
swiftc -O oracle/layout/main.swift build/oracle/geometry.swift -o build/oracle/layout &
layout=$!
"$blood" build parity.main -o build/oracle/parity >/dev/null
wait $scroll
wait $glide
wait $debounce
wait $links
wait $hands
wait $layout

failed=0
for area in scroll glide debounce links hands layout; do
    build/oracle/$area "$cases" > build/oracle/$area.txt
    build/oracle/parity $area build/oracle/$area.txt || failed=1
done
exit $failed
