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
./oracle/cut.sh "$src"
swiftc -O oracle/layout/main.swift build/oracle/geometry.swift -o build/oracle/layout &
layout=$!
swiftc -O oracle/text/main.swift build/oracle/text.swift -o build/oracle/text &
text=$!
swiftc -O oracle/buttons/main.swift build/oracle/buttons.swift "$src"/MouseButtons/MouseSpacesGestureSupport.swift "$src"/DockClick/DockClickSupport.swift -o build/oracle/buttons &
buttons=$!
swiftc -O oracle/windows/main.swift build/oracle/windows.swift -o build/oracle/windows &
windows=$!
swiftc -O oracle/snippets/main.swift build/oracle/snippets.swift -o build/oracle/snippets &
snippets=$!
swiftc -O oracle/search/main.swift build/oracle/search.swift -o build/oracle/search &
search=$!
swiftc -O oracle/calc/main.swift build/oracle/search.swift "$src"/CommandBar/CommandBar{Calculator,Expressions,UnitCatalog}.swift -o build/oracle/calc &
calc=$!
swiftc -O oracle/colors/main.swift "$src"/../Core/ColorValue.swift "$src"/CommandBar/CommandBar{Colors,Expressions,UnitCatalog}.swift build/oracle/search.swift -o build/oracle/colors &
colors=$!
swiftc -O oracle/screen/main.swift build/oracle/screen.swift "$src"/Display/ExtraBrightnessSupport.swift "$src"/Audio/MusicLaunchSupport.swift -o build/oracle/screen &
screen=$!
swiftc -O oracle/hyper/main.swift build/oracle/hyper.swift "$src"/SuperKey/SuperKeySupport.swift -o build/oracle/hyper &
hyper=$!
swiftc -O oracle/trace/main.swift "$src"/Cleaner/Cleaner{Support,Policy}.swift "$src"/Uninstall/UninstallerSupport.swift -o build/oracle/trace &
trace=$!
swiftc -O oracle/brew/main.swift "$src"/Homebrew/Homebrew{Support,Environment}.swift "$src"/BoundedProcessRunner.swift -o build/oracle/brew &
brew=$!
swiftc -O oracle/releases/main.swift "$src"/AppUpdates/AppUpdate{sSupport,FeedSupport}.swift "$src"/Homebrew/Homebrew{Support,Environment}.swift "$src"/BoundedProcessRunner.swift -o build/oracle/releases &
releases=$!
# The service's own drawing rules, without the rest of it.
{ print "import AppKit\nenum Cut {"; for f in imageDrawRect watermarkOrigin avconvertPreset; do sed -n "/    private func $f(/,/^    }/p" "$src"/Media/MediaService.swift | sed 's/private func/static func/'; done; print "}"; } > build/oracle/media.swift
swiftc -O oracle/media/main.swift build/oracle/media.swift "$src"/Media/MediaSupport.swift -o build/oracle/media &
media=$!
swiftc -O oracle/notes/main.swift "$src"/QuickTools/ScratchpadSupport.swift "$src"/../UI/PlainTextLineMover.swift -o build/oracle/notes &
notes=$!
swiftc -O oracle/switcher/main.swift build/oracle/switcher.swift build/oracle/switcher-rules.swift "$src"/{ScrollWheelSupport,SmoothScrollSupport,EventTimestamp}.swift "$src"/Switcher/{WindowUseOrder,SwitcherWindowSelection}.swift -o build/oracle/switcher &
switcher=$!
swiftc -O oracle/previews/main.swift "$src"/DockPreview/DockPreviewSupport.swift "$src"/DockClick/DockClickSupport.swift -o build/oracle/previews &
previews=$!
swiftc -O oracle/radial/main.swift build/oracle/radial.swift "$src"/RadialMenu/RadialMenuSupport.swift -o build/oracle/radial &
radial=$!
swiftc -O oracle/shelf/main.swift build/oracle/shelf.swift "$src"/Shelf/ShelfSupport.swift -o build/oracle/shelf &
shelf=$!
swiftc -O oracle/timer/main.swift build/oracle/timer.swift -o build/oracle/timer &
timer=$!
swiftc -O oracle/swipe/main.swift build/oracle/swipe.swift -o build/oracle/swipe &
swipe=$!
"$blood" build parity.main -o build/oracle/parity >/dev/null
wait $scroll
wait $glide
wait $debounce
wait $links
wait $hands
wait $layout
wait $text
wait $buttons
wait $windows
wait $snippets
wait $search
wait $calc
wait $colors
wait $screen
wait $hyper
wait $trace
wait $brew
wait $releases
wait $media
wait $notes
wait $switcher
wait $previews
wait $radial
wait $shelf
wait $timer
wait $swipe

failed=0
for area in scroll glide debounce links hands layout text buttons windows snippets search calc colors screen hyper trace brew releases media notes switcher previews radial shelf timer swipe; do
    # The update rules are worked out for a home folder called /Users/x.
    CFFIXED_USER_HOME=/Users/x build/oracle/$area "$cases" > build/oracle/$area.txt
    build/oracle/parity $area build/oracle/$area.txt || failed=1
done
exit $failed
