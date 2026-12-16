"""sf24.py TREE — Surefire / Failsafe XML per module and report folder: 'module folder: classes N tests N failures N errors N'."""
import sys, os, glob, xml.etree.ElementTree as ET
tree = sys.argv[1]; tot = [0, 0, 0]
for mod in sorted(glob.glob(os.path.join(tree, "tiffinbox-*"))):
    for d in ("surefire-reports", "surefire-reports-it", "failsafe-reports"):
        fs = sorted(glob.glob(os.path.join(mod, "target", d, "TEST-*.xml")))
        if not fs: continue
        t = f = e = 0
        for fn in fs:
            r = ET.parse(fn).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors"))
        print(f"{os.path.basename(mod)} {d}: classes {len(fs)} tests {t} failures {f} errors {e}")
        tot = [tot[0] + t, tot[1] + f, tot[2] + e]
print(f"total tests {tot[0]} failures {tot[1]} errors {tot[2]}")
