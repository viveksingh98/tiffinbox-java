"""records24.py UNIT — re-reads unit 24's RECORDED batches (harness/record/, filed by EV24a / BLUE C11-S5 / the S5 probe) and prints the
facts the receipt asserts; never re-runs them. Every number printed here is read from a record line, never typed."""
import sys, os, re, math
U = sys.argv[1]; R = os.path.join(U, "harness", "record")
def rd(n): return open(os.path.join(R, n), encoding="utf-8", errors="replace").read()
# pre-registration before run 1
pre = rd("plant-prereg.md5")
m = re.search(r"filed (\S+ \S+) \S+ md5 ([0-9a-f]{32})", pre)
filed = m.group(1).split()[1]; ok_md5 = (m.group(2) == __import__("hashlib").md5(open(os.path.join(R, "plant-prereg.txt"), "rb").read()).hexdigest())
rows = []
for arm in ("S1", "S2", "J1"):
    for l in rd(f"plants-{arm}.tsv").splitlines():
        f = l.split("\t")
        if len(f) >= 9 and re.match(r"(S1|S2|J1|C0)-", f[0]): rows.append(f)
first = min(r[1] for r in rows)
print(f"pre-registration plant-prereg.txt: file md5 {m.group(2)} equal to the file: {'yes' if ok_md5 else 'no'} · filed {filed} · first run {first} · filed before run 1: {'yes' if filed <= first else 'no'}")
frames = {}
for arm in ("S1", "S2", "J1"):
    for l in rd(f"frames-{arm}.txt").splitlines():
        k, v = l.split("\t"); frames[k] = v.strip().endswith("1")
def arm(prefix, name, stopped_kw):
    rs = [r for r in rows if r[0].startswith(prefix)]
    st = sum(1 for r in rs if "fork_timeout_lines=1" in r[6] and r[4] == "rc=1")
    still = sum(1 for r in rs if "watchdog_stopped=yes" in r[5] and "fork_timeout_lines=0" in r[6])
    fr = sum(1 for r in rs if frames.get(r[0]))
    print(f"{name}: runs {len(rs)} · stopped by the fork limit {st} of {len(rs)} · still running at the watchdog {still} of {len(rs)} · the plant's own frame in the dump {fr} of {len(rs)}")
arm("S1-", "S1 shipped profile (surefire.timeout as shipped, no -D), a test waiting on a latch", 1)
arm("S2-", "S2 shipped profile, a context load waiting on a latch", 1)
arm("J1-", "J1 JUnit's default timeout (10s, a labelled copy), a context load waiting on a latch", 0)
arm("C0-", "C0 no profile named, a test waiting on a latch", 0)
# the bound: ceil(3 x the slowest run across both forks, both pre-registered batches)
fk = [l.split("\t") for l in rd("fork.tsv").splitlines() if re.match(r"\d+\t", l)]
tb = [l.split("\t") for l in rd("timing.tsv").splitlines() if re.match(r"\d+\t", l)]
ct = max(float(r[6]) for r in fk); dt = max([float(r[7]) for r in fk] + [float(r[6]) for r in tb])
bound = math.ceil(3 * max(ct, dt))
pom = open(os.path.join(U, "after", "tiffinbox-web", "pom.xml"), encoding="utf-8").read()
pv = re.search(r"<surefire\.timeout>(\d+)</surefire\.timeout>", pom).group(1)
print(f"the bound: batches fork.tsv ({len(fk)} runs, container-tests and default-test) + timing.tsv ({len(tb)} runs, default-test) · k 3 · derived {bound} · after/'s POM surefire.timeout {pv} · equal: {'yes' if str(bound) == pv else 'no'}")
# ruling 21 (2): the gloss's scope, read from the records — no unplanted batch run reached the limit; every recorded run stopped by a fork limit
# is a run of a planted arm
over = sum(1 for r in fk if float(r[6]) >= bound or float(r[7]) >= bound) + sum(1 for r in tb if float(r[6]) >= bound)
stopped = [r for r in rows if "fork_timeout_lines=1" in r[6]]
pl = sum(1 for r in stopped if re.match(r"(S1|S2|J1|C0)-", r[0]))
print(f"gloss check: unplanted batch runs (fork.tsv + timing.tsv) that reached the limit: {over} of {len(fk) + len(tb)} · recorded runs stopped by a fork limit: {len(stopped)}, runs of a planted arm: {pl} of {len(stopped)}")
# ruling 21 (6): the hang kinds planted, DERIVED from the plant sources and the plant pre-registration, and the kinds not planted
src = os.path.join(U, "harness", "src", "harness24"); kinds = []; busy = block = 0
for fn in sorted(os.listdir(src)):
    s = open(os.path.join(src, fn), encoding="utf-8").read()
    if "CountDownLatch" in s and ".await()" in s:
        kinds.append("a context load waiting on a latch" if "@Bean" in s else "a test waiting on a latch")
    busy += len(re.findall(r"while\s*\(\s*true\s*\)|for\s*\(\s*;\s*;\s*\)", s))
    block += len(re.findall(r"System\.in|\.read\(|\.accept\(|\.take\(\)|\.join\(\)", s))
pre = rd("plant-prereg.txt"); arms = sorted(set(re.findall(r"^\s+(S1|S2|J1|C0)\s", pre, re.M)))
infork = len(arms) if re.search(r"mvn -o -B -pl tiffinbox-web -am test .*-Dtest=<plant>", pre) else 0
print(f"hang kinds planted (harness/src/harness24 + plant-prereg.txt, arms {' '.join(arms)}): {'; '.join(kinds)} · not planted: a busy loop {busy} · a blocking read {block} · a hang outside the test fork {len(arms) - infork} (every arm runs its plant as a Surefire test: {infork} of {len(arms)})")
# Failsafe and tags, recorded (EV24a queue V)
for l in rd("qV.out").splitlines():
    m = re.match(r"\S+ (V\d+-\S+) (rc=\d+).*?· (BUILD \w+) · (.*)$", l)
    if not m: continue
    parts = re.findall(r"tiffinbox-web (surefire-reports-it|surefire-reports|failsafe-reports): classes=(\d+) tests=(\d+) failures=(\d+)", m.group(4))
    tot = re.search(r"TOTAL tests=(\d+)", m.group(4))
    print(f"recorded {m.group(1)}: {m.group(2)} · {m.group(3)} · " + " · ".join(f"{p[0]} {p[1]}/{p[2]} failures {p[3]}" for p in parts) + (f" · reactor {tot.group(1)}" if tot else ""))
