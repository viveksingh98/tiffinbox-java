"""sum14.py XMLDIR LABEL LOG — the stable lines of one Surefire run: classes / tests / F / E from the XML, the census's last line (the tree's
own ContextCacheReport), each failing method with its type and message (from the XML, per method), Maven's exit, 'Downloading from'.
The guard's order-dependent counts are masked by receipts.sh (lib14.sh mask), never here."""
import glob, re, sys, xml.etree.ElementTree as ET
d, lab, log = sys.argv[1:4]
fs = sorted(glob.glob(f"{d}/TEST-*.xml")); t = f = e = s = 0; bad = []
for x in fs:
    r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors")); s += int(r.get("skipped"))
    for tc in r.iter("testcase"):
        for k in ("failure", "error"):
            el = tc.find(k)
            if el is not None:
                msg = re.sub(r"\s+", " ", el.get("message") or "").strip()
                bad.append(f"{lab}: {k.upper()} {tc.get('classname')}.{tc.get('name')}: {el.get('type')}: {msg[:240]}")
txt = open(log, errors="replace").read()
ex = re.findall(r"^MAVEN-EXIT (\d+)", txt, re.M); ex = ex[-1] if ex else "none"
print(f"{lab}: maven exit {ex} · Downloading from {txt.count('Downloading from')}")
print(f"{lab}: default-test {len(fs)} classes · {t} tests · {f} failures · {e} errors · {s} skipped")
cc = re.findall(r"context cache: (\d+) contexts loaded in this test JVM, (\d+) held, last by (\S+)", txt)
print(f"{lab}: census (ContextCacheReport): " + (f"last line 'context cache: {cc[-1][0]} contexts loaded'" if cc else "no census line"))
for m in re.findall(r"^U14 GUARD.*$", txt, re.M): print(f"{lab}: {m}")
for b in sorted(bad): print(b)
