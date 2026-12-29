#!/bin/zsh
# Lets Vorssaint's own cleaner and this one look over this Mac, and compares what they list. Nothing is removed.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/disk.sh   (after ./build.sh)
set -euo pipefail
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint/Services"
mkdir -p build/oracle
swiftc -O oracle/disk/main.swift "$src"/Cleaner/{CleanerSupport,CleanerPolicy,JunkCleaner}.swift "$src"/Uninstall/UninstallerSupport.swift -o build/oracle/disk
time build/oracle/disk | sort > build/oracle/disk.txt
time build/bloodissant --work "sweep|look" | sed '/^$/d' | sort > build/oracle/disk-port.txt
echo "$(wc -l < build/oracle/disk.txt) found, $(diff build/oracle/disk.txt build/oracle/disk-port.txt | grep -c '^[<>]' || true) lines differ"
