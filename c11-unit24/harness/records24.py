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
    jl = sum(1 for r in rs if not r[7].endswith("=0"))   # BLUE-24 (RED #310): JUnit's own column, read, printed, asserted
    print(f"{name}: runs {len(rs)} · stopped by the fork limit {st} of {len(rs)} · JUnit timeout lines {jl} of {len(rs)} · still running at the watchdog {still} of {len(rs)} · the plant's own frame in the dump {fr} of {len(rs)}")
arm("S1-", "S1 shipped profile (surefire.timeout as shipped, no -D), a test waiting on a latch", 1)
arm("S2-", "S2 shipped profile, a context load waiting on a latch", 1)
arm("J1-", "J1 JUnit's default timeout (a labelled copy, no fork limit), a context load waiting on a latch", 0)
arm("C0-", "C0 no profile named, a test waiting on a latch", 0)
# the bound: ceil(3 x the slowest run across both forks, both pre-registered batches)
fk = [l.split("\t") for l in rd("fork.tsv").splitlines() if re.match(r"\d+\t", l)]
tb = [l.split("\t") for l in rd("timing.tsv").splitlines() if re.match(r"\d+\t", l)]
ct = max(float(r[6]) for r in fk); dt = max([float(r[7]) for r in fk] + [float(r[6]) for r in tb])
bound = math.ceil(3 * max(ct, dt))
pom = open(os.path.join(U, "after", "tiffinbox-web", "pom.xml"), encoding="utf-8").read()
pv = re.search(r"<surefire\.timeout>(\d+)</surefire\.timeout>", pom).group(1)
print(f"the bound: batches fork.tsv ({len(fk)} runs, container-tests and default-test) + timing.tsv ({len(tb)} runs, default-test) · k 3 · derived {bound} · after/'s POM surefire.timeout {pv} · equal: {'yes' if str(bound) == pv else 'no'}")
# BLUE-24 queue T (tag-prereg.txt, pre-registered; RED #306 #309 #311 #316 #318): one run per arm, read from qT.tsv
tp = rd("tag-prereg.md5"); mt = re.search(r"filed (\S+ \S+) \S+ md5 ([0-9a-f]{32})", tp)
QT = {l.split("\t")[0]: l.split("\t") for l in rd("qT.tsv").splitlines() if re.match(r"(B0|H1|T1|T2|T3|JM|PC)\t", l)}
ok_t = mt.group(2) == __import__("hashlib").md5(open(os.path.join(R, "tag-prereg.txt"), "rb").read()).hexdigest()
first_t = min(r[1] for r in QT.values())
print(f"pre-registration tag-prereg.txt: file md5 {mt.group(2)} equal to the file: {'yes' if ok_t else 'no'} · filed {mt.group(1).split()[1]} · first run {first_t} · filed before run 1: {'yes' if mt.group(1).split()[1] <= first_t else 'no'} · arms run {len(QT)} of 7")
QTN = {"B0": "before/, verify", "H1": "after/, verify -Pnightly (the shipped limit, the healthy suite)",
       "T1": "the second execution by the tag alone, package by its name patterns",
       "T2": "the second execution by the tag alone, package by its name patterns, one container class renamed (its tag kept)",
       "T3": "the second execution by the tag alone, package by its name patterns, one container class without its tag (its name kept)",
       "JM": "JUnit's default timeout (a labelled copy, no fork limit), a test method waiting on a latch", "PC": "DOCKER_HOST pointed at a closed port, the Redis container class alone (meant as a positive control: Testcontainers found the local socket instead)"}
for k in ("B0", "H1", "T1", "T2", "T3", "JM", "PC"):
    r = QT[k]
    print(f"recorded {k} {QTN[k]}: {r[4]} · {r[5] or 'no BUILD line'} · fork timeout lines {r[7].split('=')[1]} · JUnit timeout lines {r[8].split('=')[1]} · watchdog {r[6].split('=')[1]} · {re.sub(r' classes-md5 [0-9a-f]{8}', '', r[9])}")
# BLUE-24b queue T2 (tag2-prereg.txt, pre-registered; RED2 #323, ruling 37): BOTH executions select by the tag only, one include for every class
tp2 = rd("tag2-prereg.md5"); mt2 = re.search(r"filed (\S+ \S+) \S+ md5 ([0-9a-f]{32})", tp2)
Q2 = {l.split("\t")[0]: l.split("\t") for l in rd("qT2.tsv").splitlines() if re.match(r"(T4|T5|T6)\t", l)}
ok_t2 = mt2.group(2) == __import__("hashlib").md5(open(os.path.join(R, "tag2-prereg.txt"), "rb").read()).hexdigest()
first_t2 = min(r[1] for r in Q2.values())
print(f"pre-registration tag2-prereg.txt: file md5 {mt2.group(2)} equal to the file: {'yes' if ok_t2 else 'no'} · filed {mt2.group(1).split()[1]} · first run {first_t2} · filed before run 1: {'yes' if mt2.group(1).split()[1] <= first_t2 else 'no'} · arms run {len(Q2)} of 3")
Q2N = {"T4": "both executions by the tag alone (one include for every class)", "T5": "both executions by the tag alone, one container class without its tag (its name kept)",
       "T6": "both executions by the tag alone, one container class renamed (its tag kept)"}
for k in ("T4", "T5", "T6"):
    r = Q2[k]
    print(f"recorded {k} {Q2N[k]}: {r[4]} · {r[5] or 'no BUILD line'} · fork timeout lines {r[7].split('=')[1]} · JUnit timeout lines {r[8].split('=')[1]} · watchdog {r[6].split('=')[1]} · {re.sub(r' classes-md5 [0-9a-f]{8}', '', r[9])}")
# BLUE-24b (RED2 #323, #329 b): the CLASS LISTS themselves, filed per arm and execution (record/classes/), read and compared
def cls(a, d): return open(os.path.join(R, "classes", f"{a}-{d}.classes"), encoding="utf-8").read().split()
DT, IT = "surefire-reports", "surefire-reports-it"
names = {a: (cls(a, DT), cls(a, IT)) for a in ("B0", "H1", "T1", "T2", "T3", "T4", "T5", "T6")}
nontest = sum(1 for a in names for l in names[a] for c in l if not re.search(r"(Test|IT|Tests|TestCase)$", c))
same = all(names[a] == names["B0"] for a in ("H1", "T1", "T4"))
print(f"class lists per execution (tiffinbox-web, default-test · container-tests), read from record/classes/: before/ = after/ = the second execution by tag = both by tag: {'yes' if same else 'no'} ({len(names['B0'][0])} · {len(names['B0'][1])} classes) · "
      f"reports for a class not named like a test, every arm: {nontest} · "
      f"T2 renamed class in container-tests: {'yes' if 'com.tiffinbox.web.RedisDatastoreTest' in names['T2'][1] else 'no'} · "
      f"T3 untagged class in no list: {'yes' if all('com.tiffinbox.web.RedisDatastoreIT' not in l for l in names['T3']) else 'no'} · "
      f"T5 untagged class in package: {'yes' if 'com.tiffinbox.web.RedisDatastoreIT' in names['T5'][0] else 'no'} · "
      f"T6 renamed class in container-tests: {'yes' if 'com.tiffinbox.web.RedisDatastoreTest' in names['T6'][1] else 'no'}")
# BLUE-24 (RED #309): the gloss's scope, made able to fail: every recorded run that is NOT planted is compared with the POM's OWN limit
# (pv), and every row that carries a fork-timeout line is counted, whatever its label, then asked whether its arm is a planted one
pvi = int(pv)
unpl = [float(r[6]) for r in fk] + [float(r[7]) for r in fk] + [float(r[6]) for r in tb]
VW = [int(m.group(1)) for m in re.finditer(r"wall_s=(\d+)", rd("qV.out"))]   # BLUE-24b (RED2 #329 a): the ten V builds, none with a planted hang
reach = (sum(1 for w in unpl if w >= pvi) + sum(1 for k in ("B0", "H1", "T1", "T2", "T3") if int(QT[k][3]) >= pvi or not QT[k][7].endswith("=0"))
         + sum(1 for k in ("T4", "T5", "T6") if int(Q2[k][3]) >= pvi or not Q2[k][7].endswith("=0")) + sum(1 for w in VW if w >= pvi))
PLANTED_ARMS = ("S1-", "S2-", "J1-", "C0-", "JM")
allrows = [l.split("\t") for a_ in ("S1", "S2", "J1") for l in rd(f"plants-{a_}.tsv").splitlines() if len(l.split("\t")) >= 9] + list(QT.values()) + list(Q2.values())
fto = [r for r in allrows if re.search(r"fork_timeout_lines=([1-9]\d*)", "\t".join(r))]
print(f"gloss check: unplanted fork walls and builds that reached the POM's own limit: {reach} of {len(unpl) + 8 + len(VW)} (the fork walls of fork.tsv and timing.tsv, the eight unplanted builds of the tag queues, the healthy nightly verify among them, the {len(VW)} V builds) · rows with a fork-timeout line, any label: {len(fto)} · of them a planted arm's: {sum(1 for r in fto if r[0].startswith(PLANTED_ARMS))}")
# BLUE-24 (RED #319): the hang kinds, a CLOSED list — every plant source must be a known kind, else it is counted unclassified
src = os.path.join(U, "harness", "src", "harness24"); kinds = []; busy = block = unk = 0
for fn in sorted(os.listdir(src)):
    s_ = open(os.path.join(src, fn), encoding="utf-8").read()
    b_ = len(re.findall(r"while\s*\(|for\s*\(\s*;\s*;|onSpinWait|Thread\.sleep|LockSupport\.park", s_))
    k_ = len(re.findall(r"System\.in|\.read\w*\(|\.accept\(|\.take\(\)|\.join\(\)|\.wait\(", s_))
    busy += b_; block += k_
    if "CountDownLatch" in s_ and ".await()" in s_ and not (b_ or k_):
        kinds.append("a context load waiting on a latch" if "@Bean" in s_ else "a test waiting on a latch")
    else:
        unk += 1
pre = rd("plant-prereg.txt"); arms = sorted(set(re.findall(r"^\s+(S1|S2|J1|C0)\s", pre, re.M)))
infork = len(arms) if re.search(r"mvn -o -B -pl tiffinbox-web -am test .*-Dtest=<plant>", pre) else 0
print(f"hang kinds planted (harness/src/harness24 + plant-prereg.txt, arms {' '.join(arms)}): {'; '.join(kinds)} · not planted: a busy loop {busy} · a blocking read {block} · a hang outside the test fork {len(arms) - infork} (every arm runs its plant as a Surefire test: {infork} of {len(arms)}) · plant sources of no known kind {unk}")
# Failsafe and tags, recorded (EV24a queue V)
for l in rd("qV.out").splitlines():
    m = re.match(r"\S+ (V\d+-\S+) (rc=\d+).*?· (BUILD \w+) · (.*)$", l)
    if not m: continue
    parts = re.findall(r"tiffinbox-web (surefire-reports-it|surefire-reports|failsafe-reports): classes=(\d+) tests=(\d+) failures=(\d+)", m.group(4))
    tot = re.search(r"TOTAL tests=(\d+)", m.group(4))
    print(f"recorded {m.group(1)}: {m.group(2)} · {m.group(3)} · " + " · ".join(f"{p[0]} {p[1]}/{p[2]} failures {p[3]}" for p in parts) + (f" · reactor {tot.group(1)}" if tot else ""))
