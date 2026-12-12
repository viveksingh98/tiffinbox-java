#!/usr/bin/env python3
"""sum08.py TARGETDIR LABEL LOG — Course 11 unit 08: one Maven run summed by command. Per Surefire execution (classes · tests · failures ·
errors · skipped · report files naming TestTiffinBoxApp); the census's bean-count histogram per test class (unit 02's census, 'CENSUS class=…
beans=N' lines: count -> classes), the census lines naming devtime / TestTiffinBoxApp / DevContainers; 'Downloading from' lines; the BUILD line."""
import glob, re, sys, xml.etree.ElementTree as ET
t_dir, label, log = sys.argv[1], sys.argv[2], sys.argv[3]
for d, run in (("surefire-reports", "default-test"), ("surefire-reports-it", "container-tests")):
    fs = sorted(glob.glob(f"{t_dir}/{d}/TEST-*.xml"))
    if not fs: continue
    t = f = e = s = 0
    for x in fs:
        r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors")); s += int(r.get("skipped"))
    print(f"{label}: {run}: {len(fs)} classes · {t} tests · {f} failures · {e} errors · {s} skipped · report files naming TestTiffinBoxApp {len(glob.glob(f'{t_dir}/{d}/*TestTiffinBoxApp*'))}")
L = open(log, encoding="utf-8", errors="replace").read().splitlines()
beans = {}
for l in L:
    m = re.search(r"CENSUS class=(\S+) ctx#(\d+) (NEW|reused) beans=(\d+)", l)
    if m: beans.setdefault(int(m.group(4)), set()).add(m.group(1).split(".")[-1])
print(f"{label}: census bean counts (count: classes): " + (" · ".join(f"{k}: {len(v)}" for k, v in sorted(beans.items())) or "no census line"))
print(f"{label}: census lines naming devtime / TestTiffinBoxApp / DevContainers: {sum(1 for l in L if 'CENSUS' in l and re.search('devtime|TestTiffinBoxApp|DevContainers', l))}")
b = [l for l in L if re.match(r"\[(INFO|ERROR)\] BUILD (SUCCESS|FAILURE)$", l)]
print(f"{label}: 'Downloading from' lines {sum('Downloading from' in l for l in L)} · {b[-1][7:].strip() if b else 'no BUILD line'}")
