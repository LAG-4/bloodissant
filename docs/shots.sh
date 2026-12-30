#!/bin/zsh
# Retakes the README pictures. Opens each menu by name and captures that window alone, never the desktop.
set -euo pipefail
cd "$(dirname "$0")/.."
work=build/shots
mkdir -p "$work" docs/images
# A copy under another name keeps its own settings, so yours stay as they are.
cp build/bloodissant "$work/bloodissant-shots"
swiftc -O docs/window.swift -o "$work/window"
for k in smoothScrollEnabled scrollInverterEnabled mouseButtonShortcutsEnabled windowLayoutShortcutsEnabled dockClickMinimize windowMaximizeEnabled radialMenuEnabled clipboardHistoryEnabled; do defaults write bloodissant-shots $k -bool true; done
trap 'defaults delete bloodissant-shots 2>/dev/null; rm -f ~/Library/Preferences/bloodissant-shots.plist' EXIT
settings() {
  "$work/bloodissant-shots" --settings "$1" & local app=$!
  sleep 2
  screencapture -x -o -l"$("$work/window" $app)" "docs/images/$2.png"
  kill $app; wait $app 2>/dev/null || true
}
take() {
  "$work/bloodissant-shots" --show "$1" & local app=$!
  if [[ "$1" == System ]]; then sleep 24; else sleep 3; fi
  screencapture -x -o -l"$("$work/window" $app)" "docs/images/$2.png"
  [[ "$1" == Notice ]] && { kill $app; wait $app 2>/dev/null || true; return; }
  # macOS draws the menu's shadow inside its window: 75 points of margin at 2x scale.
  local w=$(sips -g pixelWidth "docs/images/$2.png" | awk '/pixelWidth/{print $2}') h=$(sips -g pixelHeight "docs/images/$2.png" | awk '/pixelHeight/{print $2}')
  sips -c $((h - 288)) $((w - 288)) "docs/images/$2.png" >/dev/null
  kill $app; wait $app 2>/dev/null || true
}
take "" menu
take System system
take "Keep awake" awake
take Screen screen
take Notice notice
settings 2 wheel &
settings 3 pointer &
settings 5 super-key &
settings 8 windows &
settings 9 switcher-settings &
settings 10 layouts &
settings 11 radial-settings &
wait
J='[{"id":"00000000-0000-0000-0000-000000000001","name":"Mail","trigger":";em","replacement":"hello@example.com","expansion":"immediate","enabled":true},{"id":"00000000-0000-0000-0000-000000000002","name":"","trigger":"brb","replacement":"Be right back, in about ten minutes","expansion":"afterDelimiter","enabled":true},{"id":"00000000-0000-0000-0000-000000000004","name":"Today","trigger":";d","replacement":"{{date:d MMMM yyyy}}","expansion":"immediate","enabled":true}]'
defaults write bloodissant-shots textSnippets -data "$(printf %s "$J" | xxd -p | tr -d '\n')"
defaults write bloodissant-shots textSnippetsEnabled -bool true
settings 15 snippets
"$work/bloodissant-shots" --pick tools & app=$!
sleep 2
screencapture -x -o -l"$("$work/window" $app)" docs/images/tools.png
kill $app; wait $app 2>/dev/null || true
wait
# The wheel, held open by a made-up pointer over its second action.
wheel() {
  local look=$1
  "$work/bloodissant-shots" --dials 0 "dial|look|$look;.3;dial|sample|general|purple;.5;dial|aim|70|60;9" & local app=$!
  sleep 2.5
  screencapture -x -o -l"$("$work/window" $app)" docs/images/radial-$look.png
  kill $app; wait $app 2>/dev/null || true
}
wheel dark & wheel light & wait
# The shelf with made-up things on it.
shelf() {
  local app at=$PWD/docs/samples copy="$work/bloodissant-shelf-$1"
  cp build/bloodissant "$copy"
  local d=bloodissant-shelf-$1
  for k in shelfEnabled NSRequiresAquaSystemAppearance; do defaults write $d $k -bool true; done
  [[ $1 == light ]] || defaults delete $d NSRequiresAquaSystemAppearance
  for k in shelfShakeToOpen shelfShortcutEnabled switcherEnabled; do defaults write $d $k -bool false; done
  "$copy" --shelf 0 "shelf|try|$at/regatta.png
Bring the spare sails and the blue rope
$at/map.png+$at/photo.png
https://example.com/tides;1;shelf|show" & app=$!
  sleep 5
  screencapture -x -o -l"$("$work/window" $app)" docs/images/shelf-$1.png
  kill $app; wait $app 2>/dev/null || true
  defaults delete $d; rm -f ~/Library/Preferences/$d.plist "$copy"
}
shelf dark & shelf light & wait
