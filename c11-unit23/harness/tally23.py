"""tally23.py runs.tsv [batch ...] — per batch: N kept (runs whose XML holds the expected test count), excluded runs listed by their test count,
k = red runs (failures + errors > 0), the exact 95 % interval (cp23.py's method), load range (1-min, at start and end of the runs), Flakes total."""
import sys, re, subprocess, os
rows = [l.rstrip("\n").split("\t") for l in open(sys.argv[1]) if l.strip() and not l.startswith("#")]
want = sys.argv[2:]
EXP = {"NEAR-repeated": 5, "NEAR-repeated-xint": 5}
here = os.path.dirname(os.path.abspath(__file__))
batches = []
for r in rows:
    if r[0] not in batches: batches.append(r[0])
for b in batches:
    if want and b not in want: continue
    rs = [r for r in rows if r[0] == b]
    kept, excl, k, loads, fl = [], [], 0, [], 0
    for r in rs:
        m = re.search(r"tests=(\d+) failures=(\d+) errors=(\d+) skipped=\d+ flakes=(\d+)", "\t".join(r))
        if not m: excl.append(f"{b}-{r[1]} (no XML)"); continue
        t, f, e, x = map(int, m.groups())
        exp = EXP.get(b)
        if (exp and t != exp) or (not exp and t == 0) or (b.startswith(("ALT", "CAL", "FORCE", "RERUN", "CONF", "NEAR-longer", "NEAR-limit", "XK", "CAUSE", "HOLD")) and t != 1):
            excl.append(f"{b}-{r[1]} (tests={t})"); continue
        kept.append(r); k += (f + e > 0); fl += x
        for col in (5, 6):
            loads.append(float(r[col].split("=")[1].split()[0]))
    n = len(kept)
    ci = subprocess.run([sys.executable, "-I", os.path.join(here, "cp23.py"), str(k), str(n)], capture_output=True, text=True).stdout.strip() if n else "n/a"
    print(f"{b}: N kept {n} · red {k} · {ci} · load(1-min) {min(loads) if loads else 'n/a'}-{max(loads) if loads else 'n/a'} · flakes {fl} · excluded {len(excl)}" + (": " + ", ".join(excl) if excl else ""))
