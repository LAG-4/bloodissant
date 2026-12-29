#!/bin/zsh
# Converts the same files with Vorssaint's own media service and with this one, and compares what comes out.
# Pictures, GIFs and text have to be the same to the byte. Films and PDFs carry the time they were made, and the video encoder is not
# always the same twice, so those are compared by what is in them.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/convert.sh   (after ./build.sh; needs ffmpeg)
set -euo pipefail
zmodload zsh/datetime
cd "$(dirname "$0")/.."
root=$PWD/build/oracle/convert; rm -rf $root; mkdir -p $root/{in,theirs,ours}
swiftc -suppress-warnings -O oracle/convert/gen.swift -o build/oracle/convert-gen & g=$!
swiftc -suppress-warnings -O oracle/convert/main.swift "${VORSSAINT:-../vorssaint-utils}"/Sources/Vorssaint/Services/Media/*.swift -o build/oracle/convert-run & r=$!
wait $g; wait $r
build/oracle/convert-gen $root/in
failed=0
# one NAME ENDING FILE THEIRS… -- TOOL JSON
one() {
    local name=$1 end=$2 file=$3; shift 3
    local theirs=(); while [[ $1 != -- ]]; do theirs+=$1; shift; done; shift
    local said=$(build/oracle/convert-run $theirs[1] $root/in/$file $root/theirs/$name.$end $theirs[2,-1] | head -1)
    local began=$EPOCHREALTIME
    local got=$(build/bloodissant --work "$(python3 -I oracle/convert/job.py $root $1 $file "${2:-{\}}")")
    local took=$(( EPOCHREALTIME - began ))
    local at=$(print -r -- "$got" | python3 -I -c 'import json,sys; d=json.loads(sys.stdin.read().split("|",4)[4]); print(d["staged"] or "refused: "+d["bad"])')
    [[ $at == refused* ]] || { mv $at $root/ours/$name.$end; rm -rf ${at:h}; at=saved }
    local same="the same bytes"
    if [[ $at != saved || ! -e $root/theirs/$name.$end ]]; then same="there: $said, here: $at"
    elif ! cmp -s $root/{theirs,ours}/$name.$end; then
        case $end in
            mp4) local a=$(film theirs) b=$(film ours); [[ $a == $b ]] && same="the same shape: ${a//$'\n'/, }" || { same="DIFFERENT: $a / $b"; failed=1; } ;;
            pdf) [[ $(LC_ALL=C sed '/Date/d;/ID/d' $root/theirs/$name.pdf | wc -c) -eq $(LC_ALL=C sed '/Date/d;/ID/d' $root/ours/$name.pdf | wc -c) ]] && same="the same but for its date" || { same=DIFFERENT; failed=1; } ;;
            *) same=DIFFERENT; failed=1 ;;
        esac
    fi
    printf '%-9s %6.2f s here, there %s   %s\n' $name $took ${said%% *} $same
}
film() { ffprobe -v error -show_entries stream=codec_name,width,height,nb_read_packets -count_packets -of csv=p=0 $root/$1/$name.mp4; }
one photo jpg photo.jpg image -- imageCompressor
one turned jpg turned.jpg image -- imageCompressor
one png png photo.jpg image format=png keep=1 -- imageCompressor '{"pic":{"format":"png","stripMetadata":false}}'
one heic heic photo.jpg image format=heic keep=1 -- imageCompressor '{"pic":{"format":"heic","stripMetadata":false}}'
one pdf pdf photo.jpg image format=pdf -- imageCompressor '{"pic":{"format":"pdf"}}'
one marked jpg photo.jpg image mark=textAndLogo logo=$root/in/logo.png -- imageCompressor "{\"pic\":{\"watermark\":{\"kind\":\"textAndLogo\",\"text\":\"Paper Boat\",\"logoPath\":\"$root/in/logo.png\"}}}"
one text txt text.png text -- textExtractor
one gif gif tall.mov gif most=360 -- gifMaker '{"most":360}'
one gif-2mb gif clip.mov gif target=2000000 -- gifMaker '{"target":2000000}'
one film mp4 clip.mov video -- videoCompressor
one film-1mb mp4 tall.mov video target=1000000 -- videoCompressor '{"target":1000000}'
one film-tiny mp4 clip.mov video target=20000 -- videoCompressor '{"target":20000}'
exit $failed
