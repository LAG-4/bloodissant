#!/bin/zsh
# Compares how the shelf finds its files again, on real files that are moved, replaced, saved over and deleted.
# Usage: VORSSAINT=/path/to/vorssaint-utils ./oracle/kept.sh [FILES] [FOLDER]   (after ./build.sh; the folder is made and removed)
set -euo pipefail
cd "$(dirname "$0")/.."
root=${2:-$PWD/build/oracle}/kept-files; [[ -d $root ]] && chmod -R u+rwx $root && rm -rf $root; mkdir -p $root/marks $root/one $root/new
v="${VORSSAINT:-../vorssaint-utils}"/Sources/Vorssaint/Services/Shelf
sed '/^import UniformTypeIdentifiers/a\
enum PrivateFileStore { static let containerURL: URL? = nil; static func createDirectory(at: URL, container: URL? = nil) -> Bool { false }; static func write(_ d: Data, to: URL) -> Bool { false } }\
enum NotchSupport { static func isEnabled(in d: UserDefaults) -> Bool { false } }\
enum DefaultsKey { static let shelfDockPlacement = "x" }\
enum CountAgreement { case oneAndMany, byWholeNumber, byLastDigits }
' $v/ShelfSupport.swift > build/oracle/kept-rules.swift
swiftc -O oracle/kept/main.swift build/oracle/kept-rules.swift -o build/oracle/kept-run
app=$PWD/build/bloodissant
build/oracle/kept-run make $root ${1:-260} | tr '\t\n' '\0\0' | xargs -0 -n 2 -P 8 zsh -c '"$1" --work "shelf|mark|$4" > "$2/marks/$3"' _ $app $root
build/oracle/kept-run change $root
build/oracle/kept-run answer $root 2>$root/took | sort > $root/theirs
for bind in 0 1; do $app --work "shelf|find|1|x|$bind|0|$(<$root/items.json)" > $root/found$bind; done
ls $root/one | xargs -P 8 -I{} zsh -c '"$1" --work "shelf|new|1|$(<$2/one/$3)" > $2/new/$3; "$1" --work "shelf|find|1|x|0|1|$(<$2/one/$3)" > $2/new/$3p' _ $app $root {}
python3 -I - $root <<'P' | sort > $root/ours
import json,sys
root=sys.argv[1]; items=json.load(open(root+"/items.json"))
for bind in (0,1):
    r=json.loads(open(f"{root}/found{bind}").read().split("|",4)[4]); alive={l["id"]:l for l in r["living"]}
    for i,c in enumerate(items):
        l=alive.get(c["id"]); b="true" if bind else "false"
        if l: print(b,i,"living",l["path"],"true" if l["mark"] else "false","true" if l["ref"] else "false")
        else: print(b,i,"gone" if c["id"] in r["gone"] else "kept")
for i,c in enumerate(items):
    print("new",i,"true" if open(f"{root}/new/{i}").read().strip().split("|",3)[3] else "false")
    print("package",i,"true" if json.loads(open(f"{root}/new/{i}p").read().split("|",4)[4])["packed"] else "false")
P
n=$(diff $root/theirs $root/ours | grep -c '^[<>]' || true)
echo "$(wc -l < $root/theirs) answers, $n lines differ, $(<$root/took) s there"
diff $root/theirs $root/ours | head -${3:-20} || true
chmod -R u+rwx $root
(( n == 0 )) && rm -rf $root
