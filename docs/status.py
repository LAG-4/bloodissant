#!/usr/bin/env python3
"""Sets a feature's line in STATUS.md and keeps the counts there and in the README right.
Usage: docs/status.py 'feature=Working. What is missing' ..."""
import re, sys, pathlib
docs = pathlib.Path(__file__).parent
status, readme = docs / "STATUS.md", docs.parent / "README.md"
s = status.read_text()
for change in sys.argv[1:]:
    name, words = change.split("=", 1)
    s, n = re.subn(rf"(\| `{name}` \| ).*? \|\n", lambda m: m.group(1) + words + " |\n", s)
    assert n == 1, name
working, basic = len(re.findall(r"^\| `\w+` \| Working", s, re.M)), len(re.findall(r"^\| `\w+` \| Basic", s, re.M))
s = re.sub(r"\*\*\d+ of 81 work\.\*\*", f"**{working} of 81 work.**", s)
s = re.sub(r"small part of the original: \d+ more", f"small part of the original: {basic} more", s)
status.write_text(s)
readme.write_text(re.sub(r"\d+ of the original's 81", f"{working} of the original's 81", readme.read_text()))
print(f"{working} working, {basic} basic, of {len(re.findall(r'^\| `\w+` \|', s, re.M))}")
