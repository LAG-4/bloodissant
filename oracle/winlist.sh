#!/bin/zsh
# Lets Vorssaint's own code and this app list the open windows of this Mac at the same moment, and compares them.
# Titles are never printed, only their lengths. Usage: VORSSAINT=... ./oracle/winlist.sh [ROUNDS]   (after ./build.sh)
set -euo pipefail
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint/Services"
s="$src/Switcher"
mkdir -p build/oracle
# The front app's own reading follows how windows were used, which this program doesn't.
sed '/    static func readFrontAppSelection(/,/^    }/d' "$s"/WindowEnumerator.swift > build/oracle/winenum.swift
zsh oracle/cut.sh "$src"
sed '/^enum WindowEnumerator {/,/^}/d' build/oracle/switcher.swift > build/oracle/switcher-types.swift
{
    echo "enum DefaultsKey {"
    grep -oh "DefaultsKey\.[a-zA-Z]*" "$s"/{WindowEnumerator,SwitcherSupport,WindowUseTracker,SwitcherModels,SpaceWindowBridge}.swift "$src"/{ScrollWheelSupport,SmoothScrollSupport}.swift build/oracle/switcher-types.swift | sort -u | cut -d. -f2 | while read k; do echo "static let $k = \"$k\""; done
    echo "}"
} > build/oracle/winkeys.swift
[[ -x build/oracle/winlist && build/oracle/winlist -nt oracle/winlist/main.swift ]] || swiftc -O oracle/winlist/main.swift build/oracle/{winkeys,winenum,switcher-rules}.swift "$s"/{WindowEnumeratorAccessibilityPrefetch,SpaceWindowBridge,SpaceHopSupport,AXWindowResolver,WindowUseOrder}.swift "$src"/{ScrollWheelSupport,SmoothScrollSupport,EventTimestamp}.swift build/oracle/switcher-types.swift -o build/oracle/winlist
bad=0
for i in {1..${1:-3}}; do
    build/oracle/winlist > build/oracle/win.txt
    build/bloodissant --windows > build/oracle/win-port.txt
    n=$(diff <(grep -v '^#' build/oracle/win.txt | sort) <(sed '/^#/d;/^$/d' build/oracle/win-port.txt | sort) | grep -c '^[<>]' || true)
    echo "$(grep '^#' build/oracle/win.txt) there; $(grep -m1 '^#' build/oracle/win-port.txt) here, then $(grep '^#' build/oracle/win-port.txt | tail -1); $n lines differ"
    (( n == 0 )) || bad=1
done
exit $bad
