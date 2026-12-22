"""sf21.py TREE [--watch] [--blamed] - Course 11 unit 21 (unit 20's sf20.py; changed: the watched classes, ArchUnit's own message lines). Surefire
XML of every module of TREE, per report folder (surefire-reports = default-test, surefire-reports-it = container-tests): classes, tests,
failures, errors, skipped, the class list's md5 (first 8) and the red classes; --watch: for ArchitectureTest, ScanReachTest and StaleListTest
GREEN / RED and what the failure says, ArchUnit's violation lines sorted. --blamed: ONLY the web classes ArchitectureTest's violation lines
start from, one line. Prints only what the XML says."""
import sys, os, glob, hashlib, re, xml.etree.ElementTree as ET
tree = sys.argv[1]; watch = "--watch" in sys.argv; blamed = "--blamed" in sys.argv
WATCH = ("ArchitectureTest", "ScanReachTest", "StaleListTest")
EXE = {"surefire-reports": "default-test", "surefire-reports-it": "container-tests"}
def says(x):
    ls = [re.sub(r"\s+", " ", l.strip()) for l in (x.get("message") or x.text or "").splitlines() if l.strip()]
    return [ls[0].replace("Architecture Violation [Priority: MEDIUM] - ", "")] + sorted(ls[1:]) if ls else ["?"]
B = set(); tot = {}
for mod in sorted(glob.glob(os.path.join(tree, "tiffinbox-*"))):
    for d in ("surefire-reports", "surefire-reports-it"):
        fs = sorted(glob.glob(os.path.join(mod, "target", d, "TEST-*.xml")))
        if not fs: continue
        t = f = e = s = 0; names = []; red = []; lines = []
        for fn in fs:
            r = ET.parse(fn).getroot(); cls = r.get("name"); short = cls.rsplit(".", 1)[-1]
            ct, cf, ce = int(r.get("tests")), int(r.get("failures")), int(r.get("errors"))
            t += ct; f += cf; e += ce; s += int(r.get("skipped", 0)); names.append(cls)
            if cf + ce: red.append(f"{short} {cf + ce}/{ct}")
            if short in WATCH:
                msgs = [m for tc in r.iter("testcase") for k in ("failure", "error") for x in tc.findall(k) for m in says(x)]
                lines.append(f"  {short}: {'RED' if cf + ce else 'GREEN'} ({cf + ce} of {ct})" + "".join(f"\n      {m}" for m in msgs))
                if short == "ArchitectureTest":
                    for m in msgs[1:]:
                        k = re.search(r"com\.tiffinbox\.web\.(\w+)", m)
                        if k: B.add(k.group(1))
        tot[d] = tot.get(d, 0) + t
        if blamed: continue
        md = hashlib.md5(("\n".join(sorted(names)) + "\n").encode()).hexdigest()[:8]
        print(f"{os.path.basename(mod)} {EXE[d]}: classes {len(fs)} tests {t} failures {f} errors {e} skipped {s} list-md5 {md}" + (f" · red classes {len(red)}: {', '.join(red)}" if red else ""))
        if watch:
            for l in lines: print(l)
if blamed: print(" ".join(sorted(B)))
elif len(tot) and "--sum" in sys.argv: print("sum of the modules: " + " · ".join(f"{EXE[d]} {n}" for d, n in sorted(tot.items())) + f" · all {sum(tot.values())}")
