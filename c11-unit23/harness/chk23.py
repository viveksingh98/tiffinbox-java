"""chk23.py UNIT_DIR OUT_DIR — Course 11 unit 23 (EV23b 2026-12-15). Every check runs on the shipped unit, then on a PLANTED copy (or a planted
input) that it must refuse. Prints one line per check and per plant; exit 0 only if every check is green AND every plant is refused.
OUT_DIR holds this receipt run's outputs (.r-*.out are read from UNIT_DIR). Reads T's gates11.flake_gate and dur11 read-only (C11_BUILDERS)."""
import os, re, sys, shutil, subprocess, tempfile, hashlib
U, OUT = sys.argv[1], sys.argv[2]; H = os.path.join(U, "harness")
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
sys.path.insert(0, B)
from gates11 import flake_gate   # noqa: E402
from dur11 import DUR            # noqa: E402
PLANT = "CHK23-" + "PLANT"       # the marker every plant carries (built at run time: this file does not hold it whole)
ok_all = True; nck = npl = 0
def res(name, good, why=""):
    global ok_all, nck
    nck += 1; ok_all &= good; print(f"CHECK {name}: {'green' if good else 'RED'}" + (f" — {why}" if why else ""))
def plant(name, refused, why=""):
    global ok_all, npl
    npl += 1; ok_all &= refused; print(f"  PLANT {name}: {'refused' if refused else 'NOT REFUSED'}" + (f" — {why}" if why else ""))
def md5(p): return hashlib.md5(open(p, "rb").read()).hexdigest()
def copyunit():
    d = tempfile.mkdtemp(prefix="chk23u."); t = os.path.join(d, "u")
    shutil.copytree(U, t, symlinks=True); return t
def readrec(p):
    d = {}
    for line in open(p):
        if ": " in line:
            k, v = line.rstrip("\n").split(": ", 1); d[k] = v
    return d

# ---- R1 records: every .flake regenerates byte-equal from record/runs.tsv (a typed k / N / interval / a moved batch row = RED)
def r1(u):
    o = tempfile.mkdtemp(prefix="chk23g.")
    r = subprocess.run(["bash", os.path.join(u, "harness", "gen23.sh"), o], capture_output=True, text=True)
    if r.returncode: return False, "gen23.sh failed: " + r.stderr.strip()[:120]
    fr = os.path.join(u, "harness", "flake-records"); names = sorted(os.listdir(fr)); bad = [n for n in names if not os.path.isfile(os.path.join(o, n)) or md5(os.path.join(o, n)) != md5(os.path.join(fr, n))]
    extra = sorted(set(os.listdir(o)) - set(names))
    return (not bad and not extra and len(names) >= 13), f"{len(names)} records regenerated" + (f"; differ: {bad}" if bad else "") + (f"; not shipped: {extra}" if extra else "")
def r1h(u):
    r_ = subprocess.run(["bash", os.path.join(u, "harness", "genhold.sh")], capture_output=True, text=True)
    return r_.stdout == open(os.path.join(u, "harness", "record", "hold.txt")).read(), "hold.txt regenerated from runs.tsv + hold-gate.tsv"
g, why = r1(U); g2, why2 = r1h(U); res("R1 records regenerate from the batch record (and hold.txt from the gate lines)", g and g2, why + "; " + why2)
t = copyunit(); p = os.path.join(t, "harness", "flake-records", "planted-alt.flake"); s = open(p).read().replace("k: 14", "k: 15"); open(p, "w").write(s + f"# {PLANT}\n")
plant("a typed k (planted-alt.flake k 14 -> 15)", not r1(t)[0])
t = copyunit(); p = os.path.join(t, "harness", "record", "runs.tsv"); lines = open(p).readlines()
i = next(j for j, l in enumerate(lines) if l.startswith("ALT-fixed\t")); lines[i] = lines[i].replace("failures=0", "failures=1"); open(p, "w").writelines(lines)
plant("a .flake record that disagrees with its batch record (one ALT-fixed row turned red)", not r1(t)[0])
t = copyunit(); p = os.path.join(t, "harness", "record", "runs.tsv")
open(p, "a").write("CONF-fixed\t60\t14:00:00-14:00:30\trc=1\tBUILD FAILURE\tload0=5 5 5\tload1=5 5 5\ttests=0 failures=0 errors=0 skipped=0 flakes=0\tdl=0\tpulls=0\t\n")
plant("a batch with an excluded run not listed (a tests=0 run appended to CONF)", not r1(t)[0])
t = copyunit(); p = os.path.join(t, "harness", "record", "hold-gate.tsv"); open(p, "w").write(open(p).read().replace("ended: yes", "ended: no", 1))
plant("hold.txt not what its gate lines say (one gate line turned, RED #287)", not r1h(t)[0])

# ---- R2 pre-registration order (ruling 13): in record/ledger23.log a FILED line precedes every RUN line of its batch; stamps filed <= run 1
def r2(u):
    rec = os.path.join(u, "harness", "record"); led = open(os.path.join(rec, "ledger23.log")).read().splitlines()
    filed_at = None; bad = []
    for l in led:
        if l.startswith("FILED "): filed_at = l.split(" ")[1] + " " + l.split(" ")[2]
        elif l.startswith("RUN "):
            if filed_at is None: bad.append("run before any FILED line: " + l.split("\t")[0] + "-" + l.split("\t")[1])
            elif "2026-12-15 " + l.split("\t")[2][:8] < filed_at: bad.append("stamp earlier than FILED: " + l.split("\t")[1])
    # EV23a's batches: the .filed stamps against each batch's first run start in runs.tsv (<=, ruling 13)
    filed = {}
    for l in open(os.path.join(rec, "prereg23.filed")):
        m = re.match(r"(\S+) md5 ([0-9a-f]{32}) filed (\S+ \S+)", l)
        if m:
            filed[m.group(1)] = m.group(3)
            if md5(os.path.join(rec, m.group(1))) != m.group(2): bad.append("hash differs: " + m.group(1))
    need = {"CAL": "prereg23.txt", "ALT": "prereg23-K.txt", "FORCE": "prereg23-K.txt", "NEAR": "prereg23-K.txt", "CONF": "prereg23-K.txt",
            "C1": "prereg23.txt", "C3": "prereg23.txt", "C6": "prereg23.txt", "XK": "prereg23-addendum1.txt", "RERUN": "prereg23-K.txt"}
    first = {}
    for l in open(os.path.join(rec, "runs.tsv")):
        c = l.split("\t"); key = c[0].split("-")[0]
        if key in need: first[key] = min(first.get(key, "99"), c[2][:8])
    for k, f in need.items():
        if k in first and "2026-12-15 " + first[k] < filed.get(f, "9999"): bad.append(f"{k} run 1 {first[k]} before {f} filed {filed.get(f)}")
    r4 = min((l.split("\t")[2][:8] for l in open(os.path.join(rec, "runs.tsv")) if l.startswith("RERUN\t") and int(l.split("\t")[1]) >= 4), default="99")
    if "2026-12-15 " + r4 < filed.get("prereg23-addendum2.txt", "9999"): bad.append(f"RERUN run 4 {r4} before prereg23-addendum2.txt filed")
    return not bad, "; ".join(bad) if bad else f"ledger order kept; {len(need)} batch kinds: filed <= run 1"
g, why = r2(U); res("R2 pre-registration recorded before run 1 (order + stamps)", g, why)
t = copyunit(); p = os.path.join(t, "harness", "record", "ledger23.log"); led = open(p).read().splitlines()
fi = next(j for j, l in enumerate(led) if l.startswith("FILED")); ri = next(j for j, l in enumerate(led) if l.startswith("RUN"))
led.insert(fi, led.pop(ri)); open(p, "w").write("\n".join(led) + "\n")
plant("a record whose run line precedes the hash line", not r2(t)[0])
t = copyunit(); p = os.path.join(t, "harness", "record", "prereg23.filed"); s = open(p).read().replace("filed 2026-12-15 12:38:35", "filed 2026-12-15 12:39:35"); open(p, "w").write(s)
plant("a pre-registration stamped later than its batch's run 1", not r2(t)[0])

# ---- R3 the student-facing lines (README For the script, exercise, say23.tsv): meaning checks + the flake gate with the out-of-band cite
NUM = {w: i for i, w in enumerate("zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split())}
for t_, v in (("twenty", 20), ("thirty", 30), ("forty", 40), ("fifty", 50), ("sixty", 60)):
    NUM[t_] = v
    for o in range(1, 10): NUM[f"{t_}-{list(NUM)[o]}"] = v + o
def num(x): return NUM.get(x.lower())
PAIR = re.compile(r"\b([a-z]+(?:-[a-z]+)?) of ([a-z]+(?:-[a-z]+)?)\b", re.I)
def records(u):
    fr = os.path.join(u, "harness", "flake-records"); return [{**readrec(os.path.join(fr, n)), "_name": n} for n in sorted(os.listdir(fr))]
SUBJ = {"fixed twin": ("fixed-alt.flake", "fixed-conf59.flake", "hold-fixed.flake", "xint-fixed.flake"), "one-line swap": ("hold-swap.flake", "xint-swap.flake"),
        "feed test": ("c1-feed.flake",), "PostgreSQL": ("c3-pgit.flake",), "Elasticsearch": ("c6-esit.flake",), "repeated test": ("near-repeated.flake",),
        "longer sleep": ("near-longer.flake",), "short limit": ("near-limit.flake",),
        "planted": ("planted-alt.flake", "hold-planted.flake", "xint-planted.flake", "rerun.flake", "near-repeated.flake")}
SUBJRX = re.compile(r"fixed twin|one-line swap|feed test|PostgreSQL|Elasticsearch|repeated test|longer sleep|short limit|planted|this test", re.I)
def first_subject(line):
    m = SUBJRX.search(line)
    if not m: return None
    t = m.group(0).lower(); return "planted" if t in ("planted", "this test") else ("PostgreSQL" if t == "postgresql" else ("Elasticsearch" if t == "elasticsearch" else t))
def cond_ok(r, line):
    nm = r.get("_name", "")
    if nm.startswith("hold-"): return bool(re.search(r"\bhold\b|\bgate\b", line, re.I))
    if nm.startswith("xint-"): return bool(re.search(r"interpreter|-Xint", line, re.I))
    if nm == "planted-alt.flake": return not re.search(r"\bhold\b|\bgate\b|interpreter|-Xint", line, re.I)
    return True
def meaning(line, cite, u, recs):
    why = []
    for a, b in PAIR.findall(line):
        x, n = num(a), num(b)
        if x is None or n is None: continue
        # RED-C11-U23 #290 (b): k == x only (never the complement), against the records of the sentence's FIRST-named subject (or its cite),
        # and a record taken under a condition (the hold, -Xint) only when the sentence names that condition
        subj = first_subject(line); pool = [r for r in recs if (cite and cite.endswith(".flake") and r.get("_name") == cite) or (not (cite and cite.endswith(".flake")) and r.get("_name") in SUBJ.get(subj, ()))]
        hits = [r for r in pool if int(r["N"]) == n and int(r["k"]) == x and cond_ok(r, line)]
        if not hits: why.append(f"'{a} of {b}' matches no record of its subject ({subj}) under the sentence's condition")
        if hits and all(r.get("planted") == "yes" for r in hits) and not re.search(r"\bplanted\b", line, re.I): why.append("a planted-test count without 'planted' (ruling 12)")
    if re.search(r"\b(twenty-six|twenty-seven|26|27)\b", line): why.append("the probe's rate (ruling 9)")
    if re.search(r"\b(because|due to|under|when|caused by)\b[^.]{0,30}\b(load|busy|machine)\b|\bload\b[^.]{0,20}\b(caus\w*|makes?|made)\b", line, re.I): why.append("load as a cause")
    if re.search(r"\b(fixed for good|for good|cannot fail|can't fail|never fails?|will never|always pass\w*|cured|safe|healthy|is gone)\b", line, re.I): why.append("a verdict about the future (lesson 39)")
    if re.search(r"just-in-time|\bJIT\b", line, re.I): why.append("-Xint's mechanism said (ruling 16: not measured, never a forcing condition)")
    if re.search(r"\breruns?\b[^.]{0,40}\b(fix\w*|always|goes green|green build)\b|\balways\b[^.]{0,30}\bflake", line, re.I): why.append("the rerun as a fix / always (S11.52, ruling 11)")
    if re.search(r"\b(every time|each time|you will see|you'll see|always)\b[^.]{0,40}\bflakes?\b|\bflakes?\b[^.]{0,40}\b(every time|each time|always)\b", line, re.I): why.append("a Flakes line expected every time (ruling 15)")
    if re.search(r"\b(longer sleep|short limit|awaitility)\b[^.;]{0,60}\b(failed|fails|flak\w*|went red|was red|worse|lost|as good as|works|is enough|fixes)\b", line, re.I): why.append("a near miss claimed red / worse / as good (ruling 10)")
    if re.search(r"\bthirty\b", line) and re.search(r"Elasticsearch|three candidates|every candidate|each candidate", line) and not re.search(r"Elasticsearch test (?:alone )?(?:fourteen|\w+) times", line): why.append("thirty for a batch that did not reach thirty")
    if re.search(r"\d{6,}", line): why.append("a seed number")
    if DUR.search(line): why.append("a duration word")
    if re.search(r"\b(?!PostgreSQL\b)[A-Z]?[a-z]+[A-Z][A-Za-z]*\b", line): why.append("a camel-case name (ruling 8)")
    if re.search(r"(interpreter|-Xint|\bxint)[^.]{0,60}\b(every|always|each|forc\w*|by construction)\b", line, re.I): why.append("-Xint voiced as a forcing condition (ruling 16: a frequency, 17 of 18)")
    if re.search(r"\bkill(ed|s)?\b", line, re.I): why.append("'killed' (ruling 18: under MAY NOT say for this unit, whatever the forcing shows)")
    g, gw = flake_gate(line, os.path.join(u, "harness", "flake-records"), cite=cite or None)
    if not g: why.append("flake gate: " + gw)
    return why
def r3(u):
    recs = records(u); bad = []; may = maynot = 0
    say = [l.rstrip("\n").split("\t") for l in open(os.path.join(u, "harness", "say23.tsv")) if not l.startswith("#")]
    for kind, line, cite in say:
        w = meaning(line, cite, u, recs)
        if kind == "MAY":
            may += 1
            if w: bad.append(f"MAY refused: {line!r}: {w}")
        else:
            maynot += 1
            if not w: bad.append(f"MAYNOT passed: {line!r}")
    for f in ("QUESTION.txt", "SOLUTION.txt"):
        for line in open(os.path.join(u, "exercise", f)).read().split(". "):
            w = meaning(line.strip(), "planted-alt.flake", u, recs)
            if w: bad.append(f"{f}: {line!r}: {w}")
    rd = open(os.path.join(u, "README.md")).read(); sec = rd.split("## For the script — MAY say")[1].split("## MAY NOT say")[0]
    for l in [x[2:] for x in sec.splitlines() if x.startswith("- ")]:
        line, cite = (l.split(" [cite: ") + [""])[:2]; cite = cite.rstrip("]")
        w = meaning(line, cite, u, recs)
        if w: bad.append(f"README MAY: {line!r}: {w}")
    q = open(os.path.join(u, "exercise", "QUESTION.txt")).read().split(); s_ = open(os.path.join(u, "exercise", "SOLUTION.txt")).read().split()
    if len(q) > 25 or len(s_) > 25: bad.append(f"exercise words {len(q)} / {len(s_)} > 25")
    return not bad, "; ".join(bad) if bad else f"{may} MAY lines pass, {maynot} MAY-NOT lines refused (the false-sentence table), exercise {len(q)} / {len(s_)} words"
g, why = r3(U); res("R3 student-facing lines (meaning + flake gate) and the false-sentence table", g, why)
for name, line in [("'planted' missing from a planted-test count", "This test was red in fourteen of thirty fresh test runs here."),
                   ("the probe's twenty-six", "Planted: this test was red in twenty-six of thirty fresh test runs here."),
                   ("load as a cause", "Planted: the test goes red because the machine is busy."),
                   ("a refused sentence of lesson 39", "With the barrier the test cannot fail."),
                   ("'killed' (ruling 18)", "Planted, and killed: the barrier won every held run."),
                   ("'fixed for good' (ruling 18)", "With the barrier the planted test is fixed for good."),
                   ("a seed number", "Seed 8093924464438083 reproduces the red."),
                   ("a sleep length / duration word", "The planted test sleeps for one millisecond."),
                   ("the rerun as a fix", "A rerun fixes the planted test."),
                   ("a near miss claimed red", "The longer sleep went red today.")]:
    t = copyunit(); p = os.path.join(t, "harness", "say23.tsv"); open(p, "a").write(f"MAY\t{line}\t\n")
    plant(f"{name} in a MAY line", not r3(t)[0])
t = copyunit(); p = os.path.join(t, "README.md"); s = open(p).read().replace("## MAY NOT say", f"- Planted: it went red in twenty-seven of thirty runs.\n\n## MAY NOT say"); open(p, "w").write(s)
plant("a probe rate in the README's MAY list", not r3(t)[0])
t = copyunit(); p = os.path.join(t, "harness", "say23.tsv"); s = open(p).read().replace("MAYNOT\tThe fixed twin cannot fail.", "MAYNOT\tThe fixed twin was green today."); open(p, "w").write(s)
plant("a true sentence slipped into the MAY-NOT table (the table must hold only refused lines)", not r3(t)[0])

# ---- R4 the README / say / exercise are what readme23.py makes from the records (a hand edit = RED)
def r4(u):
    t = copyunit(); r = subprocess.run([sys.executable, "-I", os.path.join(t, "harness", "readme23.py"), t], capture_output=True, text=True)
    fs = ["README.md", "harness/say23.tsv", "exercise/QUESTION.txt", "exercise/SOLUTION.txt"]
    d = [f for f in fs if md5(os.path.join(t, f)) != md5(os.path.join(u, f))]
    return (r.returncode == 0 and not d), ("regenerated byte-equal: " + r.stdout.strip()) if not d else f"differ: {d}"
g, why = r4(U); res("R4 README / say / exercise generated from the records", g, why)
t = copyunit(); p = os.path.join(t, "exercise", "QUESTION.txt"); open(p, "w").write("Planted: this test was red in fourteen of thirty runs. Rerun it.\n")
plant("a hand-edited exercise", not r4(t)[0])

# ---- R5 the harness stays out of the app's scan and out of the anchor; identifiers carry no duration word; no plant left
def r5(u):
    bad = []; hs = os.path.join(u, "harness", "src", "harness23")
    app = open(os.path.join(u, "..", "c11-tiffinbox", "tiffinbox-web", "src", "main", "java", "com", "tiffinbox", "web", "TiffinBoxApp.java")).read() if os.path.isdir(os.path.join(u, "..", "c11-tiffinbox")) else '@ComponentScan("com.tiffinbox")'
    roots = re.findall(r'@ComponentScan\("([^"]+)"\)', app) or ["com.tiffinbox.web"]
    for f in sorted(os.listdir(hs)) + ["../../cause/PlantedRailFlakeTest.java"]:
        s = open(os.path.join(hs, f)).read(); pk = re.search(r"^package ([\w.]+);", s, re.M).group(1)
        if any(pk == r or pk.startswith(r + ".") for r in roots): bad.append(f"{f}: package {pk} inside the scan {roots}")
        if re.search(r"@(Component|Configuration|Service|Repository|RestController|Controller|Bean)\b", s): bad.append(f"{f}: a bean annotation")
        for idf in re.findall(r"\b(?:class|void)\s+(\w+)", s):
            if DUR.search(re.sub(r"(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])", " ", idf)): bad.append(f"{f}: identifier {idf} carries a duration word")
    for root, _, files in os.walk(u):
        for f in files:
            if os.path.islink(os.path.join(root, f)): continue
            if PLANT in open(os.path.join(root, f), errors="replace").read(): bad.append("a plant marker left in " + os.path.relpath(os.path.join(root, f), u))
    for l in ("before", "after"):
        if not os.path.islink(os.path.join(u, l)) or os.readlink(os.path.join(u, l)) != "../c11-unit22/after": bad.append(f"{l} does not point at ../c11-unit22/after")
    return not bad, "; ".join(bad) if bad else f"{len(os.listdir(hs)) + 1} harness classes outside {roots}, no bean annotation, identifiers dur11 = 0, no plant marker, before = after = ../c11-unit22/after"
g, why = r5(U); res("R5 harness outside the scan, no duration identifier, no plant left, before/after links", g, why)
t = copyunit(); p = os.path.join(t, "harness", "src", "harness23", "FixedRailTest.java"); s = open(p).read().replace("package harness23;", "package com.tiffinbox.harness23;"); open(p, "w").write(s)
plant("a harness23 class reachable by TiffinBoxApp's scan", not r5(t)[0])
t = copyunit(); p = os.path.join(t, "harness", "src", "harness23", "PlantedRailFlakeTest.java"); s = open(p).read().replace("theRailIsEmptyAfterTheBet", "theRailIsEmptyAfterA" + "Millisecond"); open(p, "w").write(s)
plant("a duration word in an identifier that reaches a slide", not r5(t)[0])
t = copyunit(); open(os.path.join(t, "harness", "left.txt"), "w").write(PLANT + "\n")
plant("a plant left in the unit", not r5(t)[0])
t = copyunit(); os.remove(os.path.join(t, "after")); os.symlink("../c11-unit18/after", os.path.join(t, "after"))
plant("after pointing at another tree", not r5(t)[0])

# ---- R6 this run's outputs: anchor unmoved, the forcing arm 3/3 both ways, the cause swap 3/3, the rerun report, the exercise verdicts
def r6(u):
    bad = []
    tr = open(os.path.join(u, ".r-tree.out")).read()
    hs = re.findall(r"content hash ([0-9a-f]{32})", tr)
    if not re.search(r"^pin c11-unit22/after: re-derived equal: yes$", tr, re.M): bad.append("tree.pin: the frozen tree c11-unit22/after not re-derived equal")
    if not (re.search(r"^pin plant 1 \(a file added to the live anchor\): pins not equal 0 → stays green$", tr, re.M) and re.search(r"^pin plant 2 \(.*\): pins not equal [1-9]\d* → RED$", tr, re.M)): bad.append("the pin plant pair not as expected (extra anchor file green, frozen byte red)")
    if len(hs) < 4 or len(set(hs)) != 1: bad.append(f"anchor / before / after content hashes not all equal ({len(hs)} printed, {len(set(hs))} distinct)")
    lv = open(os.path.join(u, ".r-live.out")).read(); ex0 = open(os.path.join(u, ".r-exercise.out")).read()
    want_runs = sum(int(x) for x in re.findall(r"runs: red \d+ of (\d+)", ex0)) + sum(int(x) for x in re.findall(r"FORCE fixed twin \(the hold\): red \d+ of (\d+)", lv)) + 1
    per = len(re.findall(r"^anchor after run \S+ content hash", tr, re.M))
    if per != want_runs: bad.append(f"the anchor hashed after {per} runs, the live parts ran {want_runs} (the README says after EVERY run)")
    for want in ("FORCE planted (the hold): red 3 of 3 · gate still held when the body ended: 3 of 3", "FORCE fixed twin (the hold): red 0 of 3 · gate still held when the body ended: 0 of 3",
                 "CAUSE one-line swap (the hold): red 0 of 3 · gate still held when the body ended: 0 of 3", "RERUN: the report is consistent with itself"):
        if want not in lv: bad.append("missing: " + want)
    ex = open(os.path.join(u, ".r-exercise.out")).read()
    if not re.search(r"QUESTION file: reading: NOT CLEAN[^\n]*\n[^\n]*runs: red 3 of 3[^\n]*\n[^\n]*verdict: NOT SOLVED", ex): bad.append("the broken exercise is not NOT SOLVED on both lines")
    if not re.search(r"SOLUTION file: reading: clean[^\n]*\n[^\n]*runs: red 0 of 3[^\n]*\n[^\n]*verdict: SOLVED", ex): bad.append("the solution is not SOLVED on both lines")
    if not re.search(r"LONGWAIT file: reading: NOT CLEAN \([^\n]*no barrier before the count[^\n]*\n[^\n]*runs: red 0 of 3[^\n]*\n[^\n]*verdict: NOT SOLVED", ex): bad.append("the long wait: held runs green, reading NOT CLEAN, NOT SOLVED — not shown (ruling 20)")
    return not bad, "; ".join(bad) if bad else "anchor content hash equal before / after every part; forcing 3/3 both ways; swap 3/3 green; rerun report consistent; exercise verdicts true to both lines"
g, why = r6(U); res("R6 this receipt's live parts", g, why)
t = copyunit(); p = os.path.join(t, ".r-tree.out"); s = open(p).read(); hs = re.findall(r"content hash ([0-9a-f]{32})", s); s = s[::-1].replace(hs[-1][::-1], ("0" * 32), 1)[::-1]; open(p, "w").write(s)
plant("an anchor file moved (the last content hash differs)", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-tree.out"); open(p, "w").write(open(p).read().replace("pin c11-unit22/after: re-derived equal: yes", "pin c11-unit22/after: re-derived equal: no"))
plant("the frozen tree no longer equals tree.pin", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-tree.out"); s = open(p).read(); s = re.sub(r"(pin plant 2 \(.*\): pins not equal) \d+ → RED", r"\1 0 → stays green", s); open(p, "w").write(s)
plant("a byte changed in the frozen tree not caught by the pin", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-live.out"); open(p, "w").write(open(p).read().replace("FORCE planted (the hold): red 3 of 3", "FORCE planted (the hold): red 2 of 3"))
plant("a forcing arm red 2 of 3", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-live.out"); open(p, "w").write(open(p).read().replace("red 3 of 3 · gate still held when the body ended: 3 of 3", "red 3 of 3 · gate still held when the body ended: 0 of 3"))
plant("the hold's gate line not seen (the extension never loaded, RED #287)", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-exercise.out"); open(p, "w").write(open(p).read().replace("LONGWAIT file: verdict: NOT SOLVED", "LONGWAIT file: verdict: SOLVED"))
plant("the long wait judged SOLVED (RED #286)", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-tree.out"); tl = open(p).read().splitlines(); k = next(j for j, l in enumerate(tl) if l.startswith("anchor after run ")); tl.pop(k); open(p, "w").write("\n".join(tl) + "\n")
plant("one live run without its anchor hash (the README's 'after every run' then wider than the check)", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-live.out"); s = open(p).read(); s = re.sub(r"RERUN: .*", "RERUN: NOT as expected (failures-0 lines 1, BUILD SUCCESS 1, Flakes 1 vs red first runs 0 / Run 2 PASS 0)", s); open(p, "w").write(s)
plant("a rerun report whose Flakes count is not its red first runs", not r6(t)[0])
t = copyunit(); p = os.path.join(t, ".r-exercise.out"); open(p, "w").write(open(p).read().replace("SOLUTION file: reading: clean", "SOLUTION file: reading: NOT CLEAN (a sleep)"))
plant("a SOLVED verdict whose reading line is not clean", not r6(t)[0])

print(f"CHK23 {'ALL GREEN' if ok_all else 'RED'}: checks {nck} · plants {npl} (each refused: {'yes' if ok_all else 'see above'})")
sys.exit(0 if ok_all else 1)
