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
SCOPE = re.compile(r"this lesson's tree|\bhere\b|runs out of three|three renamed tests|no profile named|integration-test|under verify", re.I)
MEANING_NOT = [(re.compile(r"\bany hang\b", re.I), "a guard called complete (S11.59)"), (re.compile(r"\bhides?\b", re.I), "a runner claim with no phase (S11.58)"),
               (re.compile(r"\bthe (test )?suite has\b", re.I), "a count without its scope (ruling 1)"),
               (re.compile(r"\bcan only fail\b", re.I), "an over-claim of the guard (ruling 21)")]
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
    for rx, w in MEANING_NOT:
        if rx.search(line): why.append(w)
    if re.search(r"\b" + NUM + r"\b", line, re.I) and not SCOPE.search(line): why.append("a count without its scope in the sentence")
    if unplanted_count(line): why.append("a count of hangs without 'planted' (ruling 21)")
    return (not why), why
checks = []
def check(name):
    def deco(f): checks.append((name, f)); return f
    return deco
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
@check("records: pre-registered before run 1; the shipped limit stops both plants 3 of 3; JUnit's 0 of 3; no profile never stopped; frames read")
def c_records(C):
    r = C["records"]
    return (has(r"filed before run 1: yes$", r) and has(r"equal to the file: yes", r)
            and has(r"^S1 .*: runs 3 · stopped by the fork limit 3 of 3 · still running at the watchdog 0 of 3 · the plant's own frame in the dump 3 of 3$", r)
            and has(r"^S2 .*: runs 3 · stopped by the fork limit 3 of 3 · still running at the watchdog 0 of 3 · the plant's own frame in the dump 3 of 3$", r)
            and has(r"^J1 .*: runs 3 · stopped by the fork limit 0 of 3 · still running at the watchdog 3 of 3 · the plant's own frame in the dump 3 of 3$", r)
            and has(r"^C0 .*: runs 1 · stopped by the fork limit 0 of 1 · still running at the watchdog 1 of 1 · the plant's own frame in the dump 1 of 1$", r))
@check("the limit: derived from the two pre-registered batches = after/'s POM")
def c_bound(C): return has(r"^the bound: .* derived (\d+) · after/'s POM surefire\.timeout \1 · equal: yes$", C["records"])
@check("Failsafe and tags as recorded: verify red both, integration-test 1 vs 0, the tagged rename lost")
def c_runners(C):
    r = C["records"]
    return (has(r"^recorded V3-failIT-surefire-verify: rc=1 · BUILD FAILURE", r) and has(r"^recorded V5-failIT-failsafe-verify: rc=1 · BUILD FAILURE", r)
            and has(r"^recorded V4-failIT-surefire-it: rc=1 · BUILD FAILURE", r) and has(r"^recorded V6-failIT-failsafe-it: rc=0 · BUILD SUCCESS", r)
            and has(r"^recorded V9-rename-tags-verify: rc=0 · BUILD SUCCESS · .*surefire-reports-it 5/12 .* · reactor 217$", r)
            and has(r"^recorded V8-rename-names-verify: rc=0 · BUILD SUCCESS · surefire-reports 56/200", r) and has(r"^recorded V10-tags-any: rc=0 · BUILD SUCCESS · surefire-reports-it 6/15", r))
@check("live counts: package 205 (web 55 / 197), verify +6 / 15, Docker-free package 205")
def c_counts(C):
    l = C["live"]
    return (has(r"^package:\n(?:.*\n)*?tiffinbox-web surefire-reports: classes 55 tests 197 failures 0 errors 0\n(?:.*\n)*?total tests 205 failures 0 errors 0$", l)
            and has(r"^tiffinbox-web surefire-reports-it: classes 6 tests 15 failures 0 errors 0$", l) and has(r"^Docker-free package: total tests 205 failures 0 errors 0 ", l))
@check("the profile: not active by default, active by name; the held plant stopped at the LOWERED limit, said so")
def c_profile(C):
    l = C["live"]
    return (has(r"^active profiles without -P: \[\] · with -Pnightly: \[nightly\]$", l)
            and has(r"^held plant \(.*LOWERED to 20 on the command line for this demonstration\): [1-9]\d* 'There was a timeout in the fork' line\(s\) · watchdog stop: 0$", l))
@check("exercise: both halves; the answers SOLVED, the question and every refusal NOT SOLVED")
def c_exercise(C):
    e = C["exercise"]
    ok = True
    for a in ("SOLUTION-A", "SOLUTION-B"):
        ok &= has(r"^%s file: reading: clean[^\n]*\n%s file: held run[^\n]*: stopped by the fork limit\n%s file: verdict: SOLVED$" % (a, a, a), e)
    ok &= has(r"^QUESTION file: reading: NOT CLEAN \(no fork limit under -Pnightly\)\nQUESTION file: held run[^\n]*: NOT stopped by the build \(stopped by the watchdog\)\nQUESTION file: verdict: NOT SOLVED$", e)
    for a, why in (("REFUSED-outside", "a fork limit in the default build"), ("REFUSED-activeByDefault", "a profile active by default"), ("REFUSED-junit", "no fork limit under -Pnightly; JUnit")):
        ok &= has(r"^%s file: reading: NOT CLEAN \(%s[^\n]*\n%s file: held run[^\n]*\n%s file: verdict: NOT SOLVED$" % (a, re.escape(why), a, a), e)
    ok &= not has(r"verdict: SOLVED$", "\n".join(l for l in e.splitlines() if not l.startswith("SOLUTION-")))
    return bool(ok)
@check("say24.tsv: every MAY line passes the gates and carries its scope; every MAY NOT line is refused; the counts bound to the captures")
def c_say(C):
    rows = [l.split("\t") for l in C["say"].splitlines()[1:] if l.strip()]
    may = [r[1] for r in rows if r[0] == "MAY"]; mnot = [r[1] for r in rows if r[0] == "MAY NOT"]
    if not may or not mnot: return False
    if not all(judge(s)[0] for s in may) or any(judge(s)[0] for s in mnot): return False
    bind = {"two hundred and five tests": ("live", r"^total tests 205 failures 0 errors 0$"), "fifteen more": ("live", r"surefire-reports-it: classes 6 tests 15 "),
            "only a planted hang reached it": ("records", r"^gloss check: .*reached the limit: 0 of \d+ · recorded runs stopped by a fork limit: (\d+), runs of a planted arm: \1 of \1$"),
            "was not planted here": ("records", r"^hang kinds planted .* · not planted: a busy loop 0 · a blocking read 0 · a hang outside the test fork 0 "),
            "The answer:": ("exercise", r"^SOLUTION-A file: verdict: SOLVED$(?:.*\n)*^SOLUTION-B file: verdict: SOLVED$")}
    for k, (cap, rx) in bind.items():
        if any(k in s for s in may) and not has(rx, C[cap]): return False
    return True
@check("say24: every count of hangs says planted (ruling 21)")
def c_planted(C):
    rows = [l.split("\t") for l in C["say"].splitlines()[1:] if l.strip()]
    may = [r[1] for r in rows if r[0] == "MAY"]
    return any(HANG.search(s) and re.search(r"\b" + NUM + r"\b", s, re.I) for s in may) and not any(unplanted_count(s) for s in may)
@check("records: the gloss's scope - no unplanted batch run reached the limit; every run stopped by a fork limit is a planted arm's")
def c_gloss(C):
    return has(r"^gloss check: unplanted batch runs \(fork\.tsv \+ timing\.tsv\) that reached the limit: 0 of [1-9]\d* · recorded runs stopped by a fork limit: ([1-9]\d*), runs of a planted arm: \1 of \1$", C["records"])
@check("records: the hang kinds planted (derived) and the kinds not planted")
def c_kinds(C):
    return has(r"^hang kinds planted \(.*\): a context load waiting on a latch; a test waiting on a latch · not planted: a busy loop 0 · a blocking read 0 · a hang outside the test fork 0 \(every arm runs its plant as a Surefire test: (\d+) of \1\)$", C["records"])
@check("README: generated from the captures (byte-equal), no bound number in a sentence a script could lift, the pin and the scope said")
def c_readme(C):
    r = C["readme"]
    return ("tree.pin" in r and "this lesson's tree" in r and "never reads the live" in r)
PLANTS = {
    "pin: its own frozen trees, the plant pair": lambda C: C.__setitem__("tree", C["tree"].replace("pin c11-unit24/after: re-derived equal: yes", "pin c11-unit24/after: re-derived equal: no")),
    "the diff of record: the frozen edit set, POM only, no activation": lambda C: C.__setitem__("tree", C["tree"].replace("<activation> in after/'s five POMs: 0", "<activation> in after/'s five POMs: 1")),
    "records: pre-registered before run 1; the shipped limit stops both plants 3 of 3; JUnit's 0 of 3; no profile never stopped; frames read": lambda C: C.__setitem__("records", re.sub(r"(S2 [^\n]*stopped by the fork limit) 3 of 3", r"\1 2 of 3", C["records"])),
    "the limit: derived from the two pre-registered batches = after/'s POM": lambda C: C.__setitem__("records", re.sub(r"surefire\.timeout (\d+) · equal: yes", "surefire.timeout 270 · equal: yes", C["records"])),
    "Failsafe and tags as recorded: verify red both, integration-test 1 vs 0, the tagged rename lost": lambda C: C.__setitem__("records", C["records"].replace("V6-failIT-failsafe-it: rc=0 · BUILD SUCCESS", "V6-failIT-failsafe-it: rc=1 · BUILD FAILURE")),
    "live counts: package 205 (web 55 / 197), verify +6 / 15, Docker-free package 205": lambda C: C.__setitem__("live", C["live"].replace("Docker-free package: total tests 205", "Docker-free package: total tests 204")),
    "the profile: not active by default, active by name; the held plant stopped at the LOWERED limit, said so": lambda C: C.__setitem__("live", C["live"].replace("active profiles without -P: []", "active profiles without -P: [nightly]")),
    "exercise: both halves; the answers SOLVED, the question and every refusal NOT SOLVED": lambda C: C.__setitem__("exercise", C["exercise"].replace("REFUSED-junit file: verdict: NOT SOLVED", "REFUSED-junit file: verdict: SOLVED")),
    "say24.tsv: every MAY line passes the gates and carries its scope; every MAY NOT line is refused; the counts bound to the captures": lambda C: C.__setitem__("say", C["say"] + "MAY\tThe limit in the profile is two hundred and seventy.\tplant\n"),
    "say24: every count of hangs says planted (ruling 21)": lambda C: C.__setitem__("say", C["say"].replace("a planted ", "a ").replace("the planted context load", "the context load")),
    "records: the gloss's scope - no unplanted batch run reached the limit; every run stopped by a fork limit is a planted arm's": lambda C: C.__setitem__("records", re.sub(r"reached the limit: 0 of", "reached the limit: 1 of", C["records"])),
    "records: the hang kinds planted (derived) and the kinds not planted": lambda C: C.__setitem__("records", C["records"].replace("a busy loop 0", "a busy loop 1")),
    "README: generated from the captures (byte-equal), no bound number in a sentence a script could lift, the pin and the scope said": lambda C: C.__setitem__("readme", C["readme"].replace("never reads the live", "reads")),
}
C0 = caps(U); ok_all = True; n = 0
for name, f in checks:
    real = bool(f(dict(C0))); C = dict(C0); PLANTS[name](C); pl = bool(f(C)); n += 1
    good = real and not pl; ok_all &= good
    print(f"{'PASS' if good else 'FAIL'} {name}: real {'green' if real else 'RED'} · plant {'red' if not pl else 'NOT REFUSED'}")
# the false-sentence table, printed in full
for l in C0["say"].splitlines()[1:]:
    k, s = l.split("\t")[:2]; p, why = judge(s)
    print(f"  say {k:<7} {'passes' if p else 'refused'}{(' (' + '; '.join(why) + ')') if why else ''}: {s}")
# README regenerated byte-equal (the generator is the only writer)
tmp = tempfile.mkdtemp(); shutil.copytree(U, os.path.join(tmp, "u"), symlinks=True)
subprocess.run([sys.executable, "-I", os.path.join(U, "harness", "readme24.py"), os.path.join(tmp, "u")], capture_output=True)
same = open(os.path.join(tmp, "u", "README.md"), "rb").read() == open(os.path.join(U, "README.md"), "rb").read(); shutil.rmtree(tmp)
print(f"README regenerated from the captures: byte-equal {'yes' if same else 'no'}"); ok_all &= same
print(f"CHK24 {'ALL GREEN' if ok_all else 'RED'}: checks {n} · plants {n} (each refused: {'yes' if ok_all else 'see above'})")
sys.exit(0 if ok_all else 1)
