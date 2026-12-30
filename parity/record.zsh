#!/bin/zsh
# Records only the trial process's own settings window, with both audio sources off.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d "$PWD/build/record-XXXXXX")
domain="bloodissant-recorder-${work:t}"
cp build/bloodissant "$work/$domain"
trap 'defaults delete "$domain" 2>/dev/null || true' EXIT
run_take() {
    local name=$1 turns=$2
    "$work/$domain" --settings 14 "$turns" "$work/$name.mov" >"$work/$name.log" 2>&1
    if [[ $name == cancel ]]; then
        grep -q 'takeTick:' "$work/$name.log"
        [[ ! -e "$work/$name.mov" ]]
        return
    fi
    grep -q 'takeFinished:' "$work/$name.log"
    ! grep -q 'takeFailed:' "$work/$name.log" || return 1
    ffprobe -v error -show_entries stream=codec_type,codec_name,width,height,nb_frames -show_entries frame=pts -of json "$work/$name.mov" > "$work/$name.json"
    python3 - "$work/$name.json" "$name" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
track, = data['streams']
assert track['codec_name'] == 'h264'
assert track['width'] % 2 == track['height'] % 2 == 0
if sys.argv[2] == 'stop':
    assert track['height'] <= 720
pts = [f['pts'] for f in data['frames']]
assert len(pts) == int(track['nb_frames']) > 1
assert all(a < b for a, b in zip(pts, pts[1:]))
print(sys.argv[2], track)
PY
}
run_take cancel '.5;record|trial;1.3;record|toggle;2.6;quit'
run_take quit '.5;record|trial;4.3;tab|1;1.2;quit'
defaults write "$domain" recorderCountdown -int 0
defaults write "$domain" recorderFrameRate -int 30
defaults write "$domain" recordSize -int 720
run_take stop '.5;record|trial;1.2;tab|1;1.2;record|toggle;1.5;quit'
echo "Recordings and logs in $work"
