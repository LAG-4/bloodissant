#!/bin/zsh
# Opens each panel in a made-up home, closes it with Escape, and checks that the app lives on.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD/build/oracle/close"; rm -rf "$root"; mkdir -p "$root/home/Library"
swiftc -O oracle/close/main.swift -o "$root/press"
cp build/bloodissant "$root/bloodissant-close"
failed=0
for how in "--pick tools" "--pick snippets" "--pick emoji" "--pick bar" "--show Scratchpad"; do
  CFFIXED_USER_HOME="$root/home" HOME="$root/home" "$root/bloodissant-close" ${=how} 2>"$root/log" & app=$!
  sleep 1.5
  if "$root/press" $app; then echo "$how: closed"; else echo "$how: ended"; head -3 "$root/log"; failed=1; fi
  kill $app 2>/dev/null || true; wait $app 2>/dev/null || true
done
exit $failed
