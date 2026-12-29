#!/bin/zsh
# Compares the wallpaper page with Vorssaint's: which pictures it finds, and what it writes into copies of macOS's own list.
# The real list and the real wallpaper are never touched.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/walls.sh [FOLDER…]   (after ./build.sh)
set -euo pipefail
zmodload zsh/datetime
cd "$(dirname "$0")/.."
root=$PWD/build/oracle/walls; rm -rf $root; mkdir -p $root
swiftc -O oracle/walls/main.swift "${VORSSAINT:-../vorssaint-utils}"/Sources/Vorssaint/Services/Wallpaper/WallpaperSupport.swift -o build/oracle/walls-run
apple="/System/Library/Desktop Pictures"; failed=0
for f in "" "$@"; do
    more=(); [[ -n $f ]] && more=($f)
    build/oracle/walls-run list $apple $more 2>$root/took > $root/theirs
    began=$EPOCHREALTIME
    build/bloodissant --work "wall|list|$apple${f:+|$f}" > $root/ours.json
    took=$(( EPOCHREALTIME - began ))
    python3 -I -c 'import json,sys
for p in json.load(open(sys.argv[1]))["pictures"]: print("\t".join([p["id"],p["path"],p["small"],p["title"],"own" if p["own"] else "apple"]))' $root/ours.json > $root/ours
    # Accents can be stored in one piece or in two, and both name the same file.
    for w in theirs ours; do python3 -I -c 'import sys,unicodedata; t=open(sys.argv[1]).read(); open(sys.argv[1],"w").write(unicodedata.normalize("NFC",t))' $root/$w; done
    n=$(diff $root/theirs $root/ours | grep -c '^[<>]' || true); (( n == 0 )) || failed=1
    printf '%d pictures, %d lines differ, %.3f s there, %.3f s here with its start\n' $(wc -l < $root/theirs) $n $(<$root/took) $took
done
print -r -- "" > "$root/a picture é.png"
python3 -I oracle/walls.py make $root 400
build/oracle/walls-run change "$root/a picture é.png" $root
print -rl -- $root/*.plist(:r) | xargs -P 6 -I{} build/bloodissant --work "wall|change|{}.plist|{}.ours|$root/a picture é.png" >/dev/null
python3 -I oracle/walls.py compare $root || failed=1
exit $failed
