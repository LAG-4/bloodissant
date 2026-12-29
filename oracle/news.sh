#!/bin/zsh
# Lets Vorssaint's own check for newer versions and this one look at this Mac, and compares what they list. Nothing is updated.
# Both ask Homebrew, the App Store and the apps' own lists, so a version published in between shows up as a difference.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/news.sh   (after ./build.sh)
set -euo pipefail
zmodload zsh/datetime
cd "$(dirname "$0")/.."
src="${VORSSAINT:-../vorssaint-utils}/Sources/Vorssaint/Services"
mkdir -p build/oracle
swiftc -O oracle/news/main.swift "$src"/AppUpdates/*.swift "$src"/InstalledApps.swift "$src"/Homebrew/Homebrew{Support,Environment}.swift "$src"/BoundedProcessRunner.swift "$src"/Cleaner/Cleaner{Support,Policy}.swift "$src"/Uninstall/UninstallerSupport.swift -o build/oracle/news
build/oracle/news 2>build/oracle/took | sort > build/oracle/news.txt
began=$EPOCHREALTIME
build/bloodissant --work 'news|check|{"brew":true,"store":true,"online":true,"leftOut":[]}' > build/oracle/news.json
took=$(( EPOCHREALTIME - began ))
python3 -I - > build/oracle/news-port.txt <<'P'
import json
d = json.loads(open('build/oracle/news.json').read().split('|', 2)[2])
out = ['\t'.join(['new'] + [u[k] for k in ('id', 'name', 'here', 'next', 'token', 'page')]) for u in d['news']]
for k in ('unasked', 'beyond'): out.append(k + '\t' + ', '.join(a['name'] for a in d[k]))
out.append('\t'.join(['sources'] + [str(d[k]).lower() for k in ('hasBrew', 'store', 'online')]))
print('\n'.join(sorted(out)))
P
n=$(diff <(LC_ALL=C sort build/oracle/news.txt) <(LC_ALL=C sort build/oracle/news-port.txt) | grep -c '^[<>]' || true)
printf '%d updates listed, %d lines differ, %.2f s and %.2f s here\n' $(grep -c '^new' build/oracle/news.txt) $n $(<build/oracle/took) $took
(( n == 0 )) || { [[ -n "${SHOW:-}" ]] && diff <(LC_ALL=C sort build/oracle/news.txt) <(LC_ALL=C sort build/oracle/news-port.txt) || true; exit 1; }
