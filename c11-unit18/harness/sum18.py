#!/usr/bin/env python3
"""sum17.py XMLDIR LABEL LOG - Surefire default-test: classes / tests / F / E from the XML; the census (ContextCacheReport, the tree's own) - its last
line AND, in order, the class that created each new context; the U17 lines and the U14 guard line as printed (the caller masks); failing tests."""
import glob, sys, re, xml.etree.ElementTree as ET
tgt, lab, log = sys.argv[1:4]
fs = sorted(glob.glob(f"{tgt}/TEST-*.xml")); t = f = e = s = 0; bad = []
for x in fs:
    r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors")); s += int(r.get("skipped"))
    for tc in r.iter("testcase"):
        for k in ("failure", "error"):
            el = tc.find(k)
            if el is not None:
                bad.append(f"{k.upper()} {tc.get('classname').split('.')[-1]}.{tc.get('name')}: {el.get('type')}: {(el.get('message') or '').replace(chr(10), ' ')[:300]}")
print(f"{lab}: default-test {len(fs)} classes · {t} tests · {f} failures · {e} errors · {s} skipped")
txt = open(log, errors="replace").read()
cc = re.findall(r"context cache: (\d+) contexts loaded in this test JVM, (\d+) held, last by (\S+)", txt)
print(f"{lab}: census (ContextCacheReport, the web module's default-test JVM): " + (f"last line 'context cache: {cc[-1][0]} contexts loaded … last by {cc[-1][2]}' · lines {len(cc)}" if cc else "NO census line"))
made, prev = [], 0
for n, _, by in cc:
    if int(n) > prev: made.append(by)
    prev = int(n)
print(f"{lab}: census contexts created, in order, by: {' '.join(made) if made else '-'} · created by CustomerAddedEventsTest: {made.count('CustomerAddedEventsTest')} · by FixedClockStampsTest: {made.count('FixedClockStampsTest')}")
for m in re.findall(r"^(?:U14 GUARD|U17 |U18 ).*$", txt, re.M): print(f"{lab}: {m}")
for b in bad: print(f"{lab}: {b}")
for m in re.findall(r"^\[INFO\] BUILD \w+$", txt, re.M): print(f"{lab}: {m[7:]}")
