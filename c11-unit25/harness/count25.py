"""count25.py TREE [--write FILE | --check FILE [--only EXECUTION]] - Course 11 unit 25, the lesson's check: it reads Surefire's own XML reports in TREE.
It prints, per module and execution id: classes, tests, failures, errors, skipped, the class list's md5 (first 8) and the red classes; then the totals.
--write files one row per test class: "module execution class tests". --check compares what ran with a filed list, class by class, and names every class
that is missing, not filed, or has another count. An execution that did not run is missing, never skipped in silence; --only default-test is for a package-only
build. Exit 0 only when every class and every count is equal and nothing is red. Python 3 alone, no path of any machine."""
import sys, os, glob, hashlib, xml.etree.ElementTree as ET
EXE = {"surefire-reports": "default-test", "surefire-reports-it": "container-tests"}
tree = sys.argv[1]; mode = sys.argv[2] if len(sys.argv) > 2 else ""; ref = sys.argv[3] if len(sys.argv) > 3 else ""
rows = {}; bad = 0; tot = {}
for d in EXE:
    for mod in sorted(glob.glob(os.path.join(glob.escape(tree), "tiffinbox-*"))):
        fs = glob.glob(os.path.join(glob.escape(mod), "target", d, "TEST-*.xml"))
        if not fs: continue
        t = f = e = s = 0; red = []; m = os.path.basename(mod)
        for fn in fs:
            r = ET.parse(fn).getroot(); n = int(r.get("tests")); a, b = int(r.get("failures")), int(r.get("errors"))
            rows[(m, EXE[d], r.get("name"))] = n; t += n; f += a; e += b; s += int(r.get("skipped") or 0)
            if a + b: red.append(f"{r.get('name').rsplit('.', 1)[-1]} {a + b}/{n}")
        names = sorted(k[2] for k in rows if k[:2] == (m, EXE[d])); md = hashlib.md5(("\n".join(names) + "\n").encode()).hexdigest()[:8]
        print(f"{m} {EXE[d]}: classes {len(fs)} tests {t} failures {f} errors {e} skipped {s} list-md5 {md}" + (f" - red: {', '.join(sorted(red))}" if red else ""))
        tot[EXE[d]] = tot.get(EXE[d], 0) + t; bad += f + e
print("total: " + "".join(f"{k} {v} - " for k, v in tot.items()) + f"all {sum(tot.values())}")
if mode == "--write": open(ref, "w", encoding="utf-8").write("".join(f"{' '.join(k)} {v}\n" for k, v in sorted(rows.items())))
if mode == "--check":
    want = {tuple(l.split()[:3]): int(l.split()[3]) for l in open(ref, encoding="utf-8") if l.strip()}
    if len(sys.argv) > 5 and sys.argv[4] == "--only": want = {k: v for k, v in want.items() if k[1] == sys.argv[5]}
    diff = [f"missing: {' '.join(k)} (filed {v})" for k, v in sorted(want.items()) if k not in rows]
    diff += [f"not filed: {' '.join(k)} ({v})" for k, v in sorted(rows.items()) if k not in want]
    diff += [f"another count: {' '.join(k)} filed {want[k]}, ran {v}" for k, v in sorted(rows.items()) if k in want and want[k] != v]
    print(f"against the filed list: classes filed {len(want)}, ran {len(rows)} - tests filed {sum(want.values())}, ran {sum(rows.values())} - differences {len(diff)}")
    for x in diff: print("  " + x)
    print("COUNTS " + ("DIFFER" if diff or not rows else "EQUAL, BUT RED TESTS" if bad else "EQUAL")); sys.exit(1 if diff or not rows or bad else 0)
