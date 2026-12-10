"""perclass02.py BEFORE-REPORTS AFTER-REPORTS — Surefire's XML per class: classes, tests, failures, errors, skipped per tree; every class's
test count and test names compared (S11.2 / S11.25: counts read from the reports, per runner). Exit 0 only if the two trees' per-class
counts and names are equal and nothing failed. PLANT=1 drops one testcase from the AFTER side in memory (must exit 1)."""
import glob, os, sys, xml.etree.ElementTree as ET
def read(d):
    out = {}
    for f in glob.glob(os.path.join(d, "TEST-*.xml")):
        r = ET.parse(f).getroot()
        names = sorted(c.get("name") for c in r.iter("testcase"))
        bad = int(r.get("failures")) + int(r.get("errors"))
        out[r.get("name")] = (names, bad, int(r.get("skipped")))
    return out
b, a = read(sys.argv[1]), read(sys.argv[2])
if os.environ.get("PLANT") == "1":
    k = sorted(a)[0]; a[k] = (a[k][0][1:], a[k][1], a[k][2])
for lab, t in (("before", b), ("after", a)):
    print(f"{lab}: {len(t)} classes · {sum(len(v[0]) for v in t.values())} tests · {sum(v[1] for v in t.values())} failures+errors · {sum(v[2] for v in t.values())} skipped")
diff = [k for k in sorted(set(a) | set(b)) if a.get(k, ([], 0, 0))[0] != b.get(k, ([], 0, 0))[0]]
print(f"classes whose test names or count differ: {len(diff)}" + (" · " + ", ".join(x.split('.')[-1] for x in diff) if diff else ""))
ok = not diff and all(v[1] == 0 for v in list(a.values()) + list(b.values()))
print("PER-CLASS", "EQUAL" if ok else "DIFFER")
sys.exit(0 if ok else 1)
