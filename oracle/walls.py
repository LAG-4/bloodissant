"""Made-up versions of macOS's wallpaper list, and a comparison of what each app made of them.
walls.py make FOLDER COUNT | walls.py compare FOLDER"""
import datetime, pathlib, plistlib, random, sys
folder = pathlib.Path(sys.argv[2])
R = random.Random(7)
def slot(): return {"Content": {"Choices": [{"Provider": "x", "Files": [], "Configuration": b"old"}], "Shuffle": "$null"}, "LastSet": datetime.datetime(2026, 1, 2)}
def desk():
    if R.random() < .04: return R.choice(["odd", 3, []])
    d = {}
    if R.random() < .9: d["Type"] = R.choice(["linked", "linked", "individual", "idle", "new", 5])
    for k in ("Linked", "Desktop", "Idle"):
        if R.random() < .45: d[k] = slot() if R.random() < .93 else "odd"
    return d
def some(make, n): return {f"{R.getrandbits(64):016X}": make() for _ in range(R.randint(0, n))}
def space():
    if R.random() < .02: return "odd"
    s = {}
    if R.random() < .8: s["Default"] = desk()
    if R.random() < .8: s["Displays"] = some(desk, 2) if R.random() < .97 else []
    return s
if sys.argv[1] == "make":
    for i in range(int(sys.argv[3])):
        root = {"AllSpacesAndDisplays": desk(), "Other": 1}
        if R.random() < .03: del root["AllSpacesAndDisplays"]
        if R.random() < .8: root["Displays"] = some(desk, 2) if R.random() < .97 else "odd"
        if R.random() < .8: root["Spaces"] = some(space, 3) if R.random() < .97 else 4
        if R.random() < .8: root["SystemDefault"] = desk()
        (folder / f"{i}.plist").write_bytes(plistlib.dumps(root, fmt=plistlib.FMT_BINARY))
else:
    def read(p):
        if not p.exists(): return None
        def plain(v):
            if isinstance(v, dict): return {k: "now" if isinstance(x, datetime.datetime) and x.year > 2026 or isinstance(x, datetime.datetime) and x.month > 1 else plain(x) for k, x in v.items()}
            if isinstance(v, list): return [plain(x) for x in v]
            return plistlib.loads(v) if isinstance(v, bytes) and v.startswith(b"bplist") else v
        return plain(plistlib.loads(p.read_bytes()))
    all_ = sorted(folder.glob("*.plist")); bad = 0; done = 0
    for p in all_:
        a, b = read(p.with_suffix(".theirs")), read(p.with_suffix(".ours"))
        done += a is not None
        if a != b:
            bad += 1
            if bad < 4: print(p.name, "\n  there", a, "\n  here ", b)
    print(f"{len(all_)} lists, {done} changed, {len(all_) - done} refused, {bad} differ"); sys.exit(bad > 0)
