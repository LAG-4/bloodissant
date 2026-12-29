#!/bin/zsh
# Lets Vorssaint's own uninstaller and this one look for what belongs to some apps, and compares the lists. Nothing is removed.
# /private/var and /var are one folder, so they are written the same way first.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/leave.sh [APP...]   (after ./build.sh)
set -euo pipefail
zmodload zsh/datetime
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint/Services"
mkdir -p build/oracle
{
    echo "import AppKit\nimport CoreServices\nimport Security\nenum CommandBarService {"
    sed -n '/    static func spotlightApplicationPaths/,/^    }/p' "$src"/CommandBar/CommandBarService.swift
    echo "}\nfinal class AppUninstaller {"
    sed -n '/    enum Category: Int/,/^    }/p;/    struct Leftover: Identifiable/,/^    }/p;/    private struct ScanCandidate/,/^    }/p' "$src"/Uninstall/AppUninstaller.swift
    echo "    static func scan(_ selectedURL: URL, _ bundleID: String) -> [Leftover] {\n        let trashMove: Int? = nil, cancellation = UninstallerSupport.ScanCancellation()"
    sed -n '/let ownedBundleIDs = Self.allBundleIDs/,/cancellation: cancellation)$/p' "$src"/Uninstall/AppUninstaller.swift | sed 's/else { return }/else { return [] }/'
    echo "        return found\n    }"
    sed -n '/MARK: - Scanning/,$p' "$src"/Uninstall/AppUninstaller.swift
} > build/oracle/leave.swift
swiftc -O oracle/leave/main.swift build/oracle/leave.swift "$src"/InstalledApps.swift "$src"/Cleaner/Cleaner{Support,Policy}.swift "$src"/Uninstall/UninstallerSupport.swift -o build/oracle/leave
(( $# )) || set -- /Applications/*.app
different=0
for app in "$@"; do
    build/oracle/leave "$app" 2>build/oracle/took | sed 's|	/private/var/|	/var/|' | sort > build/oracle/leave.txt
    a=$(<build/oracle/took); began=$EPOCHREALTIME
    build/bloodissant --work "leave|about|$app" | sed '/^$/d;s|	/private/var/|	/var/|' | sort > build/oracle/leave-port.txt
    b=$(( EPOCHREALTIME - began ))
    [[ $(<build/oracle/leave.txt) == refused && $(<build/oracle/leave-port.txt) != *$'\t'* ]] && { echo "${app:t} is refused by both"; continue; }
    n=$(diff build/oracle/leave.txt build/oracle/leave-port.txt | grep -c '^[<>]' || true)
    printf '%-40s %4d found, %d lines differ, %.2f s and %.2f s here\n' "${app:t}" $(wc -l < build/oracle/leave.txt) $n ${a% s} $b
    (( n == 0 )) || { different=1; diff build/oracle/leave.txt build/oracle/leave-port.txt | grep '^[<>]' | head -${SHOW:-0} || true; }
done
exit $different
