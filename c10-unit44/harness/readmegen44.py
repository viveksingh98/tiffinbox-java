#!/usr/bin/env python3
"""readmegen44.py — Course 10 unit 44 (unit 43's readme43.py, unchanged): generates README.md from README.tmpl (harness/) and the unit's captures. A cite is written in the template
as {{CAPTURE|REGEX}} and becomes `.r-CAPTURE.out:LINE` (the FIRST line matching REGEX); a cite whose regex matches no line STOPS the build
(exit 1, the cite named) - no cite is typed by hand. {{CAPTURE|REGEX|line}} prints the matched line's text instead (for a quoted number).
usage: readmegen44.py UNITDIR   (writes UNITDIR/README.md; prints each cite and the line it points at, for the lane's check)"""
import re, sys
u = sys.argv[1]
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
cache = {}
def lines(c):
    if c not in cache: cache[c] = open(f"{u}/.r-{c}.out", encoding="utf-8").read().split("\n")
    return cache[c]
bad = []
def rep(m):
    parts = m.group(1).split("|"); c, rx = parts[0], parts[1]; mode = parts[2] if len(parts) > 2 else "cite"
    r = re.compile(rx)
    for i, l in enumerate(lines(c), 1):
        if r.search(l):
            print(f"  .r-{c}.out:{i}  {l[:150]}")
            return f".r-{c}.out:{i}" if mode == "cite" else r.search(l).group(1)
    bad.append(m.group(1)); return "<<NO LINE>>"
out = re.sub(r"\{\{([^}]+)\}\}", rep, t)
if bad:
    print("STOP: cites with no line:", *bad, sep="\n  "); sys.exit(1)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print(f"README.md written: {len(out.splitlines())} lines")
