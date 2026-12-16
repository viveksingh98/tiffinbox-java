"""chk24.py UNIT — unit 24's checks over its captures, each run on the real text (must be green) and on its own PLANT (must be red);
plus the false-sentence table for say24.tsv (every MAY NOT line refused, every MAY line passed, by the gates + the meaning rules here).
Exit 0 only if every check is green on the real text and red on its plant."""
import os, re, sys, shutil, tempfile, pathlib, subprocess
U = sys.argv[1]
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
sys.path.insert(0, B); sys.dont_write_bytecode = True
import dur11, gates11  # noqa: E402  (read-only)
def rd(u, n): return open(os.path.join(u, n), encoding="utf-8", errors="replace").read()
def caps(u): return {k: rd(u, ".r-%s.out" % k) for k in ("tree", "records", "live", "exercise")} | {"say": rd(u, "harness/say24.tsv"), "readme": rd(u, "README.md")}
def has(rx, t): return re.search(rx, t, re.M) is not None
# ---- the S11.56 draft (BLUE C11-S5, gate24b.py): a number that is the VALUE of a limit setting is refused; counts are not
NUM = r"(?:\d+|zero|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety|hundred|thousand)"
NUMS = NUM + r"(?:[\s-]+(?:and\s+)?" + NUM + r")*"
COUNTN = r"(?:runs?|times|tests?|classes|class|modules?|forks?|executions?|propert(?:y|ies)|profiles?|lines?|files?|plants?|hangs?|of|out|more)"
SETTING = re.compile(r"\b(limit|timeout|guard|bound|budget|stops?|stopped|ends?|ended|at)\b", re.I)
def s1156(line):
    t = re.sub(r"\b" + NUMS + r"\s+" + COUNTN + r"\b", " ", line, flags=re.I); t = re.sub(r"\b(?:of|out of)\s+" + NUMS + r"\b", " ", t, flags=re.I)
    return not (re.search(r"\b" + NUM + r"\b", t, re.I) and SETTING.search(line))
SCOPE = re.compile(r"this lesson's tree|\bhere\b|runs out of three|three renamed tests|no profile named|integration-test|under verify|a separate run", re.I)
MEANING_NOT = [(re.compile(r"\bany hang\b", re.I), "a guard called complete (S11.59)"), (re.compile(r"\bhides?\b", re.I), "a runner claim with no phase (S11.58)"),
               (re.compile(r"\bthe (test )?suite has\b", re.I), "a count without its scope (ruling 1)"),
               (re.compile(r"\bcan only fail\b", re.I), "an over-claim of the guard (ruling 21)"),
               (re.compile(r"\btags? (?:lose|loses|drop)\b|\bnames are safer\b", re.I), "tags said to lose tests (BLUE-24, RED #306: the tag alone kept them, T2)"),
               (re.compile(r"\bone thing (?:a person can|to) forget\b", re.I), "each way said to have one thing to forget (BLUE-24b, RED2 #323)"),
               (re.compile(r"\btag alone\b.*\bran nowhere\b", re.I), "the tag alone said to lose an untagged class (BLUE-24b, RED2 #323: it moved to package, T5)")]
HANG = re.compile(r"latch|context load|\bhangs?\b", re.I)
def unplanted_count(line):
    """ruling 21 (1): a count of hangs without the word 'planted' in the same sentence"""
    return bool(re.search(r"\b" + NUM + r"\b", line, re.I) and HANG.search(line) and not re.search(r"\bplanted\b", line, re.I))
def judge(line):
    """returns (passes, reasons) for a candidate SAY line"""
    why = []
    if dur11.DUR.search(line): why.append("dur11: " + dur11.DUR.search(line).group(0))
    ok, w = gates11.timing_gate(line, "/nonexistent")
    if not ok: why.append("timing_gate: " + w)
    if not s1156(line): why.append("S11.56: a limit's value")
    if not gates11.bound_gate(line)[0]: why.append("S11.56 (gates11.bound_gate): a limit's value")
    for rx, w in MEANING_NOT:
        if rx.search(line): why.append(w)
    if re.search(r"\b" + NUM + r"\b", line, re.I) and not SCOPE.search(line): why.append("a count without its scope in the sentence")
    if unplanted_count(line): why.append("a count of hangs without 'planted' (ruling 21)")
    return (not why), why
checks = []
def check(name):
    def deco(f): checks.append((name, f)); return f
    return deco
def rec_plant(mut):
    """BLUE-24 (RED #309 #310 #319): a plant on the RECORD, not on the printed text — a temp copy of the records + plant sources + after/'s
    POM, mutated, then records24.py re-run; returns its output (the records capture as it would read)."""
    t = tempfile.mkdtemp(); u = os.path.join(t, "u")
    shutil.copytree(os.path.join(U, "harness"), os.path.join(u, "harness"), symlinks=True)
    os.makedirs(os.path.join(u, "after", "tiffinbox-web")); shutil.copyfile(os.path.join(U, "after", "tiffinbox-web", "pom.xml"), os.path.join(u, "after", "tiffinbox-web", "pom.xml"))
    mut(u); r = subprocess.run([sys.executable, "-I", os.path.join(u, "harness", "records24.py"), u], capture_output=True, text=True); shutil.rmtree(t)
    return r.stdout
def edit_file(u, rel, a, b, n=1):
    p = os.path.join(u, rel); s = open(p, encoding="utf-8").read(); assert a in s, (rel, a[:40]); open(p, "w", encoding="utf-8").write(s.replace(a, b, n))
@check("pin: its own frozen trees, the plant pair")
def c_pin(C):
    t = C["tree"]
    return (has(r"^pin c11-unit22/after: re-derived equal: yes$", t) and has(r"^pin c11-unit24/after: re-derived equal: yes$", t)
            and has(r"^pin plant 1 \(a file added to the live anchor\): pins not equal 0 → stays green$", t) and has(r"^pin plant 2 \(.*\): pins not equal [1-9]\d* → RED$", t))
@check("the diff of record: the frozen edit set, POM only, no activation")
def c_diff(C):
    t = C["tree"]
    return (has(r"the same bytes as harness/edit/u24-edit-set\.diff: yes$", t) and has(r"^  files: 1 · added lines: 12 · removed lines: 1 · src/main or src/test files in the diff: 0$", t)
            and has(r"<activation> in after/'s five POMs: 0$", t))
ARM = r"^%s .*: runs %d · stopped by the fork limit %d of %d · JUnit timeout lines %d of %d · still running at the watchdog %d of %d · the plant's own frame in the dump %d of %d$"
@check("records: pre-registered before run 1; the shipped limit stops both plants 3 of 3; JUnit's 0 of 3 (its own column); no profile never stopped; frames read")
def c_records(C):
    r = C["records"]
    return (has(r"^pre-registration plant-prereg\.txt: .*equal to the file: yes .*filed before run 1: yes$", r)
            and has(ARM % ("S1", 3, 3, 3, 0, 3, 0, 3, 3, 3), r) and has(ARM % ("S2", 3, 3, 3, 0, 3, 0, 3, 3, 3), r)
            and has(ARM % ("J1", 3, 0, 3, 0, 3, 3, 3, 3, 3), r) and has(ARM % ("C0", 1, 0, 1, 0, 1, 1, 1, 1, 1), r))
@check("the limit: derived from the two pre-registered batches = after/'s POM")
def c_bound(C): return has(r"^the bound: .* derived (\d+) · after/'s POM surefire\.timeout \1 · equal: yes$", C["records"])
@check("Failsafe and tags-with-names as recorded: verify red both, integration-test 1 vs 0, the tag-and-name rename lost")
def c_runners(C):
    r = C["records"]
    return (has(r"^recorded V3-failIT-surefire-verify: rc=1 · BUILD FAILURE", r) and has(r"^recorded V5-failIT-failsafe-verify: rc=1 · BUILD FAILURE", r)
            and has(r"^recorded V4-failIT-surefire-it: rc=1 · BUILD FAILURE", r) and has(r"^recorded V6-failIT-failsafe-it: rc=0 · BUILD SUCCESS", r)
            and has(r"^recorded V9-rename-tags-verify: rc=0 · BUILD SUCCESS · .*surefire-reports-it 5/12 .* · reactor 217$", r)
            and has(r"^recorded V8-rename-names-verify: rc=0 · BUILD SUCCESS · surefire-reports 56/200", r) and has(r"^recorded V10-tags-any: rc=0 · BUILD SUCCESS · surefire-reports-it 6/15", r))
QT = r"^recorded %s [^:]*: %s · %s · fork timeout lines %s · JUnit timeout lines %s · watchdog no · reactor %s"
@check("queue T (pre-registered): the healthy nightly verify, tag alone, the renamed class kept by its tag, the untagged class lost, JUnit's method catch, the class lists")
def c_queue(C):
    r = C["records"]
    return (has(r"^pre-registration tag-prereg\.txt: .*equal to the file: yes .*filed before run 1: yes · arms run 7 of 7$", r)
            and has(QT % ("B0", "rc=0", "BUILD SUCCESS", "0", "0", "220"), r) and has(QT % ("H1", "rc=0", "BUILD SUCCESS", "0", "0", "220"), r)
            and has(QT % ("T1", "rc=0", "BUILD SUCCESS", "0", "0", "220"), r) and has(QT % ("T2", "rc=0", "BUILD SUCCESS", "0", "0", "220") + r" .*surefire-reports-it 6/15 ", r)
            and has(QT % ("T3", "rc=0", "BUILD SUCCESS", "0", "0", "217") + r" .*surefire-reports-it 5/12 ", r)
            and has(QT % ("JM", "rc=1", "BUILD FAILURE", "0", "[1-9]\\d*", "1"), r))
@check("queue T2 (pre-registered, BLUE-24b): both executions by the tag alone; the untagged class moves to package, the renamed class stays; the class lists read")
def c_queue2(C):
    r = C["records"]
    return (has(r"^pre-registration tag2-prereg\.txt: .*equal to the file: yes .*filed before run 1: yes · arms run 3 of 3$", r)
            and has(QT % ("T4", "rc=0", "BUILD SUCCESS", "0", "0", "220") + r" .*surefire-reports 55/197 .*surefire-reports-it 6/15 ", r)
            and has(QT % ("T5", "rc=0", "BUILD SUCCESS", "0", "0", "220") + r" .*surefire-reports 56/200 .*surefire-reports-it 5/12 ", r)
            and has(QT % ("T6", "rc=0", "BUILD SUCCESS", "0", "0", "220") + r" .*surefire-reports-it 6/15 ", r)
            and has(r"^class lists per execution .*both by tag: yes \(55 · 6 classes\) · reports for a class not named like a test, every arm: 0 · T2 renamed class in container-tests: yes · T3 untagged class in no list: yes · T5 untagged class in package: yes · T6 renamed class in container-tests: yes$", r))
@check("live counts: package 205 (web 55 / 197), verify +6 / 15, package starts no container library, the class lists = before/'s")
def c_counts(C):
    l = C["live"]
    return (has(r"^package:\n(?:.*\n)*?tiffinbox-web surefire-reports: classes 55 tests 197 failures 0 errors 0\n(?:.*\n)*?total tests 205 failures 0 errors 0$", l)
            and has(r"^tiffinbox-web surefire-reports-it: classes 6 tests 15 failures 0 errors 0$", l) and has(r"^Testcontainers lines in the Maven log: package 0 · verify [1-9]\d* ", l)
            and has(r"^class lists \(tiffinbox-web\): .* equal to before/'s \(recorded B0\): yes$", l))
@check("the profile (S11.57 whole): no profile active by default, nightly by name, both help runs green, the active model and the absence checks; the held plant stopped and failed the build at the LOWERED limit")
def c_profile(C):
    l = C["live"]
    return (has(r"^active profiles without -P: \[\] · with -Pnightly: \[nightly\] · help runs BUILD SUCCESS 2 of 2$", l)
            and has(r"^effective POM, active model: a fork limit without -P: none · with -Pnightly: set · \.mvn/maven\.config in the tree: absent · settings\.xml in the run's user home: absent$", l)
            and has(r"^held plant \(.*LOWERED to 20 on the command line for this demonstration\): [1-9]\d* 'There was a timeout in the fork' line\(s\) · BUILD FAILURE [1-9]\d* · watchdog stop: 0$", l))
@check("exercise: both halves; the answers SOLVED (stopped AND failed), the question and every refusal NOT SOLVED, the ignored-failure answer refused")
def c_exercise(C):
    e = C["exercise"]
    ok = True
    for a in ("SOLUTION-A", "SOLUTION-B"):
        ok &= has(r"^%s file: reading: clean[^\n]*\n%s file: held run[^\n]*: stopped by the fork limit · BUILD FAILURE yes\n%s file: verdict: SOLVED$" % (a, a, a), e)
    ok &= has(r"^QUESTION file: reading: NOT CLEAN \(no fork limit under -Pnightly\)\nQUESTION file: held run[^\n]*\nQUESTION file: verdict: NOT SOLVED$", e)
    for a, why in (("REFUSED-outside", "a fork limit in the default build"), ("REFUSED-activeByDefault", "a profile active by default"), ("REFUSED-junit", "no fork limit under -Pnightly; JUnit"),
                   ("REFUSED-ignored", "test failures ignored under -Pnightly")):
        ok &= has(r"^%s file: reading: NOT CLEAN \(%s[^\n]*\n%s file: held run[^\n]*\n%s file: verdict: NOT SOLVED$" % (a, re.escape(why), a, a), e)
    ok &= not has(r"verdict: SOLVED$", "\n".join(l for l in e.splitlines() if not l.startswith("SOLUTION-")))
    return bool(ok)
BIND = {"two hundred and five tests": ("live", r"^total tests 205 failures 0 errors 0$"), "needed no Docker": ("live", r"^Testcontainers lines in the Maven log: package 0 "),
        "fifteen more": ("live", r"surefire-reports-it: classes 6 tests 15 "),
        "only a planted hang reached it": ("records", r"^gloss check: .*reached the POM's own limit: 0 of \d+ .* rows with a fork-timeout line, any label: (\d+) · of them a planted arm's: \1$"),
        "was not planted here": ("records", r"^hang kinds planted .* not planted: a busy loop 0 · a blocking read 0 · a hang outside the test fork 0 .* plant sources of no known kind 0$"),
        "did stop a planted test method": ("records", r"^recorded JM .*: rc=1 · BUILD FAILURE · fork timeout lines 0 · JUnit timeout lines [1-9]"),
        "without its tag ran nowhere here": ("records", r"^class lists per execution .* T3 untagged class in no list: yes "),
        "it ran in package here, where it needs Docker": ("records", r"^recorded V8-rename-names-verify: rc=0 · BUILD SUCCESS · surefire-reports 56/200 .* reactor 220$"),
        "was not lost either: it ran in package here": ("records", r"^class lists per execution .* T5 untagged class in package: yes "),
        "kept its tag still ran with the container tests": ("records", r"^class lists per execution .* T6 renamed class in container-tests: yes$"),
        "holding three tests ran nowhere here": ("records", r"^recorded V9-rename-tags-verify: rc=0 · BUILD SUCCESS .* reactor 217$"),
        "The answer:": ("exercise", r"^SOLUTION-A file: verdict: SOLVED$(?:.*\n)*^SOLUTION-B file: verdict: SOLVED$")}
@check("say24.tsv: every MAY line passes the gates and carries its scope; every MAY NOT line is refused; each MAY line bound to its capture line")
def c_say(C):
    rows = [l.split("\t") for l in C["say"].splitlines()[1:] if l.strip()]
    may = [r[1] for r in rows if r[0] == "MAY"]; mnot = [r[1] for r in rows if r[0] == "MAY NOT"]
    if not may or not mnot: return False
    if not all(judge(s)[0] for s in may) or any(judge(s)[0] for s in mnot): return False
    for k, (cap, rx) in BIND.items():
        if any(k in s for s in may) and not has(rx, C[cap]): return False
    return True
@check("say24: every count of hangs says planted (ruling 21)")
def c_planted(C):
    rows = [l.split("\t") for l in C["say"].splitlines()[1:] if l.strip()]
    may = [r[1] for r in rows if r[0] == "MAY"]
    return any(HANG.search(s) and re.search(r"\b" + NUM + r"\b", s, re.I) for s in may) and not any(unplanted_count(s) for s in may)
@check("records: the gloss's scope, able to fail - every unplanted fork wall and build against the POM's OWN limit; every fork-timeout row, any label, a planted arm's")
def c_gloss(C):
    return has(r"^gloss check: unplanted fork walls and builds that reached the POM's own limit: 0 of [1-9]\d* .* rows with a fork-timeout line, any label: ([1-9]\d*) · of them a planted arm's: \1$", C["records"])
@check("records: the hang kinds planted, a CLOSED list (every plant source of a known kind), and the kinds not planted")
def c_kinds(C):
    return has(r"^hang kinds planted \(.*\): a context load waiting on a latch; a test waiting on a latch · not planted: a busy loop 0 · a blocking read 0 · a hang outside the test fork 0 \(every arm runs its plant as a Surefire test: (\d+) of \1\) · plant sources of no known kind 0$", C["records"])
@check("README: generated from the captures (byte-equal), the pin and the scope said")
def c_readme(C):
    r = C["readme"]
    return ("tree.pin" in r and "this lesson's tree" in r and "never reads the live" in r)
def P1(k, a, b): return lambda C: C.__setitem__(k, C[k].replace(a, b, 1))
def PR(k, a, b): return lambda C: C.__setitem__(k, re.sub(a, b, C[k], count=1, flags=re.M))
def RP(mut): return lambda C: C.__setitem__("records", rec_plant(mut))
PLANTS = {   # BLUE-24 (RED #319 b): one plant per clause; RED's record reproductions (#309, #310) and a busy-loop plant source (#319 a) act on the RECORD
    "pin: its own frozen trees, the plant pair": [P1("tree", "pin c11-unit24/after: re-derived equal: yes", "pin c11-unit24/after: re-derived equal: no")],
    "the diff of record: the frozen edit set, POM only, no activation": [P1("tree", "<activation> in after/'s five POMs: 0", "<activation> in after/'s five POMs: 1")],
    "records: pre-registered before run 1; the shipped limit stops both plants 3 of 3; JUnit's 0 of 3 (its own column); no profile never stopped; frames read": [
        PR("records", r"^(pre-registration plant-prereg[^\n]*)filed before run 1: yes$", r"\1filed before run 1: no"),
        PR("records", r"^(S1 [^\n]*stopped by the fork limit) 3 of 3", r"\1 2 of 3"), PR("records", r"^(S2 [^\n]*stopped by the fork limit) 3 of 3", r"\1 2 of 3"),
        RP(lambda u: edit_file(u, "harness/record/plants-J1.tsv", "junit_timeout_lines=0", "junit_timeout_lines=1", 3)),
        PR("records", r"^(C0 [^\n]*still running at the watchdog) 1 of 1", r"\1 0 of 1"), PR("records", r"^(S1 [^\n]*the plant's own frame in the dump) 3 of 3", r"\1 2 of 3")],
    "the limit: derived from the two pre-registered batches = after/'s POM": [PR("records", r"surefire\.timeout (\d+) · equal: yes", "surefire.timeout 270 · equal: yes")],
    "Failsafe and tags-with-names as recorded: verify red both, integration-test 1 vs 0, the tag-and-name rename lost": [P1("records", "V6-failIT-failsafe-it: rc=0 · BUILD SUCCESS", "V6-failIT-failsafe-it: rc=1 · BUILD FAILURE"),
        P1("records", "V3-failIT-surefire-verify: rc=1 · BUILD FAILURE", "V3-failIT-surefire-verify: rc=0 · BUILD SUCCESS")],
    "queue T (pre-registered): the healthy nightly verify, tag alone, the renamed class kept by its tag, the untagged class lost, JUnit's method catch, the class lists": [
        RP(lambda u: edit_file(u, "harness/record/qT.tsv", "H1\t03:03:31", "H1\t03:03:31").__class__ and edit_file(u, "harness/record/qT.tsv", "fork_timeout_lines=0\tjunit_timeout_lines=0\treactor 220 · web surefire-reports 55/197 failures 0 errors 0 classes-md5 57b0447c · web surefire-reports-it 6/15 failures 0 errors 0 classes-md5 60b39fb2\tdownloads=0\nT1", "fork_timeout_lines=1\tjunit_timeout_lines=0\treactor 220 · web surefire-reports 55/197 failures 0 errors 0 classes-md5 57b0447c · web surefire-reports-it 6/15 failures 0 errors 0 classes-md5 60b39fb2\tdownloads=0\nT1")),
        PR("records", r"^(recorded T2 [^\n]*)reactor 220", r"\1reactor 217"), PR("records", r"^(recorded T3 [^\n]*)reactor 217", r"\1reactor 220"),
        PR("records", r"^(recorded JM [^\n]*)JUnit timeout lines \d+", r"\1JUnit timeout lines 0"),
        PR("records", r"^(pre-registration tag-prereg[^\n]*)filed before run 1: yes", r"\1filed before run 1: no")],
    "queue T2 (pre-registered, BLUE-24b): both executions by the tag alone; the untagged class moves to package, the renamed class stays; the class lists read": [
        PR("records", r"^(recorded T5 [^\n]*)surefire-reports 56/200", r"\1surefire-reports 55/197"),
        RP(lambda u: edit_file(u, "harness/record/classes/T2-surefire-reports-it.classes", "RedisDatastoreTest", "RedisDatastoreIT")),
        RP(lambda u: edit_file(u, "harness/record/classes/T5-surefire-reports.classes", "com.tiffinbox.web.RedisDatastoreIT\n", "")),
        RP(lambda u: open(os.path.join(u, "harness/record/classes/T4-surefire-reports.classes"), "a").write("com.tiffinbox.web.TiffinBoxServer\n")),
        PR("records", r"^(pre-registration tag2-prereg[^\n]*)filed before run 1: yes", r"\1filed before run 1: no")],
    "live counts: package 205 (web 55 / 197), verify +6 / 15, package starts no container library, the class lists = before/'s": [PR("live", r"^Testcontainers lines in the Maven log: package 0 ", "Testcontainers lines in the Maven log: package 4 "),
        P1("live", "equal to before/'s (recorded B0): yes", "equal to before/'s (recorded B0): no"), P1("live", "classes 55 tests 197", "classes 55 tests 196")],
    "the profile (S11.57 whole): no profile active by default, nightly by name, both help runs green, the active model and the absence checks; the held plant stopped and failed the build at the LOWERED limit": [
        P1("live", "active profiles without -P: []", "active profiles without -P: [ci]"), P1("live", "help runs BUILD SUCCESS 2 of 2", "help runs BUILD SUCCESS 1 of 2"),
        P1("live", "a fork limit without -P: none", "a fork limit without -P: set"), P1("live", ".mvn/maven.config in the tree: absent", ".mvn/maven.config in the tree: present"),
        PR("live", r"· BUILD FAILURE [1-9]\d* · watchdog stop: 0$", "· BUILD FAILURE 0 · watchdog stop: 0")],
    "exercise: both halves; the answers SOLVED (stopped AND failed), the question and every refusal NOT SOLVED, the ignored-failure answer refused": [
        P1("exercise", "REFUSED-junit file: verdict: NOT SOLVED", "REFUSED-junit file: verdict: SOLVED"), P1("exercise", "REFUSED-ignored file: verdict: NOT SOLVED", "REFUSED-ignored file: verdict: SOLVED"),
        P1("exercise", "SOLUTION-A file: held run (the context-load hang, -Pnightly, watchdog 120 s): stopped by the fork limit · BUILD FAILURE yes", "SOLUTION-A file: held run (the context-load hang, -Pnightly, watchdog 120 s): stopped by the fork limit · BUILD FAILURE no")],
    "say24.tsv: every MAY line passes the gates and carries its scope; every MAY NOT line is refused; each MAY line bound to its capture line": [
        lambda C: C.__setitem__("say", C["say"] + "MAY\tThe limit in the profile is two hundred and seventy.\tplant\n"),
        P1("records", "T5 untagged class in package: yes", "T5 untagged class in package: no")],
    "say24: every count of hangs says planted (ruling 21)": [lambda C: C.__setitem__("say", C["say"].replace("that planted test", "that test").replace("A planted context load", "A context load").replace("the planted context load", "the context load"))],
    "records: the gloss's scope, able to fail - every unplanted fork wall and build against the POM's OWN limit; every fork-timeout row, any label, a planted arm's": [
        RP(lambda u: edit_file(u, "harness/record/fork.tsv", "\t183.664\t", "\t1836.64\t")),
        RP(lambda u: edit_file(u, "harness/record/qV.out", "wall_s=317", "wall_s=900")),
        RP(lambda u: open(os.path.join(u, "harness/record/plants-S1.tsv"), "a").write("N9-healthy-nightly-verify\t21:00:00\t1 1 1\t500\trc=1\twatchdog_stopped=no\tfork_timeout_lines=1\tjunit_timeout_lines=0\tBUILD FAILURE\tno summary\n"))],
    "records: the hang kinds planted, a CLOSED list (every plant source of a known kind), and the kinds not planted": [
        RP(lambda u: open(os.path.join(u, "harness/src/harness24/PlantedSpinTest.java"), "w").write("class PlantedSpinTest { void spins() { while (!done) { Thread.onSpinWait(); } } }\n"))],
    "README: generated from the captures (byte-equal), the pin and the scope said": [P1("readme", "never reads the live", "reads")],
}
C0 = caps(U); ok_all = True; n = 0; npl = 0
for name, f in checks:
    real = bool(f(dict(C0))); n += 1; good = real
    for pf in PLANTS[name]:
        C = dict(C0); pf(C); pl = bool(f(C)); npl += 1; good &= not pl
        if pl: print(f"   plant NOT REFUSED for: {name}")
    ok_all &= good
    print(f"{'PASS' if good else 'FAIL'} {name}: real {'green' if real else 'RED'} · plants {len(PLANTS[name])} {'all red' if good else 'NOT ALL REFUSED'}")
# the false-sentence table, printed in full
for l in C0["say"].splitlines()[1:]:
    k, s = l.split("\t")[:2]; p, why = judge(s)
    print(f"  say {k:<7} {'passes' if p else 'refused'}{(' (' + '; '.join(why) + ')') if why else ''}: {s}")
# README regenerated byte-equal (the generator is the only writer)
tmp = tempfile.mkdtemp(); shutil.copytree(U, os.path.join(tmp, "u"), symlinks=True)
subprocess.run([sys.executable, "-I", os.path.join(U, "harness", "readme24.py"), os.path.join(tmp, "u")], capture_output=True)
same = open(os.path.join(tmp, "u", "README.md"), "rb").read() == open(os.path.join(U, "README.md"), "rb").read(); shutil.rmtree(tmp)
print(f"README regenerated from the captures: byte-equal {'yes' if same else 'no'}"); ok_all &= same
print(f"CHK24 {'ALL GREEN' if ok_all else 'RED'}: checks {n} · plants {npl} (each refused: {'yes' if ok_all else 'see above'})")
sys.exit(0 if ok_all else 1)
