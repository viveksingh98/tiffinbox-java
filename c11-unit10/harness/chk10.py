#!/usr/bin/env python3
"""chk10.py UNITDIR — Course 11 unit 10's checker (chk06's form). Each check reads the shipped captures (.r-*.out, README.md) and is run TWICE:
on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong run would change it (must be red).
A check that cannot fail, or cannot tell its plant from the real thing, fails this checker. Prints one line per check; exit 0 only if every
check is green on the real text AND red on its plant. Reads numbers off the lines, never a verdict word alone (X1's SOLVED is re-derived from
the three values printed beside it). No EVENTS line = the run is VOID (S11.29): a check that needs it is red."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "reuse", "s1", "par", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def ev(run, t, lab):           # the EVENTS line of one run, by its own label; None = void
    s = g(rf"^{run} EVENTS label=c11\.reuse=<rid>-{lab}: (create=\d+ start=\d+ stop=\d+ kill=\d+ die=\d+ destroy=\d+) · present by the label after the run: \d+$", t)
    return dict((a, int(n)) for a, n in re.findall(r"(\w+)=(\d+)", s)) if s else None
def pres(run, t, lab): return g(rf"^{run} EVENTS label=c11\.reuse=<rid>-{lab}: [^\n]* · present by the label after the run: (\d+)$", t)
def ok_run(run, t, rows):
    return re.search(rf"^{run} maven exit 0 · Downloading from 0 · image pulls 0 · ~/\.testcontainers\.properties before absent, after absent · the run's database: PostgreSQL · id shape ok · rows found before the run {re.escape(rows)} · ", t, re.M) is not None
def sub(T, k, a, b, n=1):
    T = dict(T); T[k] = T[k].replace(a, b, n); return T

def c_tree(T):
    t = T["tree"]
    return (re.search(r"^\.\./c11-tiffinbox = \.\./c11-unit08/after byte for byte \(target/ excluded\): yes$", t, re.M) is not None
            and (g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t) or "x") == g(r"HEAD:c11-unit08/after ([0-9a-f]{40})", t)
            and (g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t) or "").startswith("975f084b") and " · equal: yes" in t
            and g(r"\(ev10h/, ReuseIT, P1StartupIT, P4PortIT\): (\d+)$", t) == "0" and "0 of before/ after/ present" in t)
def c_r1(T):
    t = T["reuse"]; e = ev("R1", t, "A")
    return ok_run("R1", t, "[]") and e is not None and e["create"] == 1 and e["start"] == 1 and e["destroy"] == 0 and pres("R1", t, "A") == "1"
def c_r2(T):                   # THE HOOK: create 0 / start 0 by Docker's events in R2's window + the same container + R1's row read
    t = T["reuse"]; e = ev("R2", t, "A")
    return (ok_run("R2", t, "[r1]") and e is not None and all(v == 0 for v in e.values()) and pres("R2", t, "A") == "1"
            and re.search(r"^R2 compared with R1: the run's own id = R1's: yes · fingerprint \(first 4 hex, shape ok\) = R1's: yes · the id in TC's 'Reusing existing container \(' line = R1's: yes · R1's row read: yes$", t, re.M) is not None
            and re.search(r"^R2 [^\n]*TC lines: 'Creating container for image' 1, 'Reusing existing container \(' 1, the reuse warning 0$", t, re.M) is not None)
def c_r3(T):
    t = T["reuse"]; e = ev("R3", t, "B")
    return (ok_run("R3", t, "[]") and e is not None and e["create"] == 1 and e["start"] == 1
            and re.search(r"^R3 compared with R1: the id = R1's: no · fingerprint = R1's: no$", t, re.M) is not None)
def c_r4(T):                   # env unset: the warning byte-exact, a new container, gone because the TEST stopped it (Ryuk off)
    t = T["reuse"]; e = ev("R4", t, "C")
    return (ok_run("R4", t, "[]") and e is not None and e["create"] == 1 and e["start"] == 1 and e["destroy"] == 1 and pres("R4", t, "C") == "0"
            and re.search(r"^R4 [^\n]*the reuse warning 1$", t, re.M) is not None
            and re.search(r"^R4 the warning as THIS tree prints it \(after the logger's ' -- '\): Reuse was requested but the environment does not support the reuse of containers · its level: WARN$", t, re.M) is not None
            and re.search(r"^R4 the test's own stop line [^\n]*: 1 · Ryuk: TESTCONTAINERS_RYUK_DISABLED=true", t, re.M) is not None)
def c_l1(T):
    t = T["reuse"]; n = g(r"^L1 labels \(org\.opencontainers\.\* of the image left out: \d+\): (\d+)$", t)
    listed = re.findall(r"^   (c11\.reuse|org\.testcontainers[a-z_.]*)=", t, re.M)
    return (n is not None and int(n) == len(listed) == 6 and "   c11.reuse=<rid>-A" in t
            and g(r"^L1 the session label org\.testcontainers\.sessionId on the reused container: (\d+)$", t) == "0"
            and re.search(r"^L1 the container on label A: rows 1 · its id = R1's: yes$", t, re.M) is not None)
def c_c1(T):                   # S11.28: the session sweep removes 0; the label sweep removes all; 0 left; volumes back to the start
    t = T["reuse"]; rm = re.findall(r"^C1 docker rm -fv by label=c11\.reuse=<rid>-([ABC]): removed (\d+) · left (\d+)$", t, re.M)
    return (re.search(r"^C1 R1's session id \(shape ok\) - containers by label=org\.testcontainers\.sessionId=<session>: 0 · by label=c11\.reuse=<rid>-A: 1$", t, re.M) is not None
            and [(a, b) for a, b, _ in rm] == [("A", "1"), ("B", "1"), ("C", "0")] and all(l == "0" for *_, l in rm)
            and re.search(r"^C1 removed in all 2 · volumes \(docker volume ls -q \| wc -l\) over the part's start: before the cleanup \+\d+, after \+0 · after = the part's start: yes$", t, re.M) is not None
            and g(r"containers with a c11\.reuse label of this run: (\d+)$", t) == "0")
def c_foreign(T):              # ruling 6: the foreign set by label, the same at the part's start and end, never this run's own
    t = T["reuse"]; a = g(r"^start: foreign containers \(no label of this run\), by name: (.*)$", t); b = g(r"^end: foreign containers \(no label of this run\), by name: ([^·\n]*) ·", t)
    return a is not None and a == (b or "").strip() and "<rid>" not in a
def c_tcprops(T):              # S11.28: ~/.testcontainers.properties absent before AND after every reuse / exercise run
    s = T["reuse"] + T["exercise"]; lines = re.findall(r"~/\.testcontainers\.properties before (\w+), after (\w+)", s)
    return len(lines) >= 14 and all(x == ("absent", "absent") for x in lines) and "~/.testcontainers.properties: absent" in T["exercise"]
def c_s1(T):
    t = T["s1"]
    return (re.search(r"^S1 maven exit 0 · Downloading from 0 · image pulls 0 · BUILD SUCCESS lines 1$", t, re.M) is not None
            and re.search(r"^S1 summary 1: Tests run: 192, Failures: 0, Errors: 0, Skipped: 0 · the witness before it: 15 contexts loaded in this test JVM, 15 held$", t, re.M) is not None
            and re.search(r"^S1 summary 2: Tests run: 15, Failures: 0, Errors: 0, Skipped: 0 · the witness before it: 6 contexts loaded in this test JVM, 6 held$", t, re.M) is not None
            and re.search(r"^S1 sessions that created a container in the window: 1 \(shapes: ok 1 \)$", t, re.M) is not None
            and re.search(r"^S1 EVENTS session <session>: create 5 · start 5 · destroy 5 · starts by image: elasticsearch=1 mongo=1 postgres=1 redis=2$", t, re.M) is not None
            and re.search(r"^S1 left by the session label: 0$", t, re.M) is not None
            and re.search(r"^S1 one fork [^\n]*: forkCount 0 · <parallel> 0 · junit\.jupiter\.execution\.parallel 0 \(any file\) · reuseForks 0 · junit-platform\.properties files 0$", t, re.M) is not None)
def c_p1(T):
    t = T["par"]
    return (re.search(r"^P1 sequential containers created before the first start: 1 in all 3$", t, re.M) is not None
            and re.search(r"^P1 parallel containers created before the first start: 2 in all 3$", t, re.M) is not None
            and re.search(r"^P1 sequential the create/start pattern: create,start,create,start in all 3$", t, re.M) is not None
            and all(re.search(rf"^P1 {m} EVENTS by label [^\n]*: create=2,start=2 in all 3$", t, re.M) for m in ("sequential", "parallel"))
            and all(re.search(rf"^P1 {m} maven-exit/tests/the mode line/Downloading/pulls/left by label: 0/Testsrun:1,Failures:0,Errors:0/1/0/0/0 in all 3$", t, re.M) for m in ("sequential", "parallel")))
def c_p2(T):
    t = T["par"]
    return (re.search(r"^P2 sessions per run: 2 in all 3$", t, re.M) is not None and re.search(r"^P2 starts per fork \(sorted, largest first\): 4\+1 in all 3$", t, re.M) is not None
            and re.search(r"^P2 maven-exit/summary/classes/Downloading/pulls: 0/Testsrun:15,Failures:0,Errors:0,Skipped:0/6/0/0 in all 3$", t, re.M) is not None
            and re.search(r"^P2 left by the runs' session labels: 0 in all 3$", t, re.M) is not None)
def c_p3(T):                   # the orchestrator's P3 ruling: only what cannot vary - 192 run ×3, each run red, the sequential run of the same execution 0 red; no names in the capture
    t = T["par"]; p3 = re.findall(r"^P3 [^\n]*$", t, re.M)
    return (re.search(r"^P3 tests run/Downloading: 192/0 in all 3$", t, re.M) is not None
            and re.search(r"^P3 each run red \(failures \+ errors > 0\): yes in all 3$", t, re.M) is not None
            and re.search(r"^P3 the same execution run sequentially on the same tree \(S1's default-test summary, \.r-s1\.out, this receipt\): Tests run: 192, Failures: 0, Errors: 0, Skipped: 0 -> red \(failures \+ errors\) 0$", t, re.M) is not None
            and re.search(r"^S1 summary 1: Tests run: 192, Failures: 0, Errors: 0, Skipped: 0 ", T["s1"], re.M) is not None
            and not any(re.search(r"[A-Z][A-Za-z0-9_]*Test\.[a-z][A-Za-z0-9_]+", l) for l in p3)
            and not re.search(r"^   [A-Z][A-Za-z0-9_]*\.[a-zA-Z0-9_]+$", t, re.M) and not any("VARIES" in l for l in p3))
def c_p4(T):
    t = T["par"]
    return (re.search(r"^P4 fixed builds that started their container: 1 · that lost: 1 · Downloading 0 · pulls 0$", t, re.M) is not None
            and re.search(r"^P4 fixed the winner: maven exit 0 · lines holding 'port is already allocated' 0 · EVENTS by label: create=1 start=1 ", t, re.M) is not None
            and re.search(r"^P4 fixed the loser: maven exit [1-9]\d* · lines holding 'port is already allocated' [1-9]\d* · EVENTS by label: create=1 start=0 [^\n]* · left by label 0$", t, re.M) is not None
            and re.search(r"^P4 fixed Docker's text, the part after 'Bind for': Bind for 127\.0\.0\.1:22190 failed: port is already allocated$", t, re.M) is not None
            and re.search(r"^P4 fixed the loser's exception chain \(EV10P4 lines\): org\.testcontainers\.containers\.ContainerLaunchException ", t, re.M) is not None
            and re.search(r"^P4 picked builds that started their container: 2 · that lost: 0 · Downloading 0 · pulls 0$", t, re.M) is not None
            and len(re.findall(r"^P4 picked the build [12] of 2: maven exit 0 · lines holding 'port is already allocated' 0 · EVENTS by label: create=1 start=1 [^\n]* · left by label 0$", t, re.M)) == 2)
def c_ex(T):                   # X1: re-derive each verdict from create / id / row; the shipped exercise and every near miss NOT SOLVED
    t = T["exercise"]; got = {}
    for a, c, eq, rd, v in re.findall(r"^([a-z-]+): run 2 create (\d+) · id = run 1's: (yes|no) · run 1's row read: (yes|no) -> (\S+)", t, re.M):
        solved = c == "0" and eq == "yes" and rd == "yes"
        if solved != (v == "SOLVED"): return False
        got[a] = solved
    clean = re.findall(r"^([a-z-]+) cleanup: [^\n]* left 0 · foreign set before = after: yes · volumes after = before: yes$", t, re.M)
    return (got == {"broken": False, "solution": True, "near-miss-noreuse": False, "near-miss-first-only": False, "near-miss-name": False}
            and len(clean) == 5 and re.search(r"^EXERCISE — [^\n]*\"Make the second run attach to the first run's container\.\" \(10 words by wc -w;", t, re.M) is not None
            and "this run's containers left (labels of this run + its sessions): 0 + 0" in t)
DUR = [r"started in PT", r"Time elapsed", r"Total time", r"Started \S+ in \d", r"\bUp \d", r"\b\d+(\.\d+)? ?(ms|s|sec|secs|seconds?|minutes?|min)\b", r"\bPT\d"]
def c_nodur(T):                # rule 8 / ruling 5: no duration in any capture or the README
    return not any(re.search(rx, T[k]) for rx in DUR for k in ("reuse", "s1", "par", "exercise", "readme"))
MASK_BAD = [r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", r"(?<!sha256:)\b[0-9a-f]{64}\b", r"\bu10r[a-z0-9]{6}\b",
            r"127\.0\.0\.1:(?!22190\b)\d{4,5}\b", r"\d{4}-\d\d-\d\d \d\d:\d\d", r"SHAPE-FAIL", r"/tmp/c11u10\."]
def c_masks(T):                # ruling 7: nothing run-varying left unmasked; every shape asserted before masking held
    return not any(re.search(rx, T[k]) for rx in MASK_BAD for k in ("reuse", "s1", "par", "exercise", "readme"))
def c_scan(T):
    t = T["scan"]; pl = re.findall(r"^plant(\d+) -> exit (\d)", t, re.M)
    return (re.search(r"^files scanned: \d+ · CLEAN \(0 generated values", t.split("-- the scan's plants")[0], re.M) is not None and len(pl) == 11 and all((e == "1") == (n != "0") for n, e in pl)
            and re.search(r"^secrets gate pg-password PLANT [^\n]*-> REFUSED · the masked form POSTGRES_PASSWORD=<pw>: lines hit 0 -> passes$", t, re.M) is not None
            and re.search(r"^  secrets10 exit 0$", t, re.M) is not None)
def c_readme(T):               # the hook written only off R2's lines; 'startup cost' only as the lesson's name; R4's removal said as the TEST's
    t = T["readme"]
    sc = [l for l in t.splitlines() if re.search(r"(?i)startup cost", l)]
    return ("**Allowed, as captured" in t and "the TEST stops it" in t and "Creating container for image" in t
            and len(sc) >= 1 and all(re.search(r"Startup Cost, Reuse and Parallelism", l) for l in sc))
CHECKS = [
 ("tree", c_tree, lambda T: sub(T, "tree", "byte for byte (target/ excluded): yes", "byte for byte (target/ excluded): no")),
 ("R1 first run creates one", c_r1, lambda T: sub(T, "reuse", "R1 EVENTS label=c11.reuse=<rid>-A: create=1", "R1 EVENTS label=c11.reuse=<rid>-A: create=2")),
 ("R2 create 0 (plant: R2 with create 1)", c_r2, lambda T: sub(T, "reuse", "R2 EVENTS label=c11.reuse=<rid>-A: create=0", "R2 EVENTS label=c11.reuse=<rid>-A: create=1")),
 ("R2 same container (plant: a differing fingerprint)", c_r2, lambda T: sub(T, "reuse", "(first 4 hex, shape ok) = R1's: yes", "(first 4 hex, shape ok) = R1's: no")),
 ("R2 void without its EVENTS line (plant: the line removed)", c_r2, lambda T: dict(T, reuse=re.sub(r"^R2 EVENTS [^\n]*\n", "", T["reuse"], flags=re.M))),
 ("R2 R1's row read (plant: rows [])", c_r2, lambda T: sub(T, "reuse", "rows found before the run [r1]", "rows found before the run []")),
 ("R3 another container", c_r3, lambda T: sub(T, "reuse", "R3 compared with R1: the id = R1's: no", "R3 compared with R1: the id = R1's: yes")),
 ("R4 warning + gone by the test's stop", c_r4, lambda T: sub(T, "reuse", "R4 the test's own stop line ('EV10 stopped by the test (reuse not in effect)'): 1", "R4 the test's own stop line ('EV10 stopped by the test (reuse not in effect)'): 0")),
 ("L1 labels, no session label", c_l1, lambda T: sub(T, "reuse", "on the reused container: 0", "on the reused container: 1")),
 ("C1 cleanup (plant: a reused container left)", c_c1, lambda T: sub(T, "reuse", "<rid>-A: removed 1 · left 0", "<rid>-A: removed 1 · left 1")),
 ("C1 cleanup (plant: a volume left)", c_c1, lambda T: dict(T, reuse=re.sub(r"after \+0 · after = the part's start: yes", "after +1 · after = the part's start: no", T["reuse"]))),
 ("foreign set by label", c_foreign, lambda T: dict(T, reuse=re.sub(r"^(end: foreign containers \(no label of this run\), by name: )", r"\1lucid_montalcini,", T["reuse"], flags=re.M))),
 ("~/.testcontainers.properties absent (plant: present)", c_tcprops, lambda T: sub(T, "reuse", "before absent, after absent", "before absent, after present")),
 ("S1 starts per clean verify", c_s1, lambda T: sub(T, "s1", "starts by image: elasticsearch=1 mongo=1 postgres=1 redis=2", "starts by image: elasticsearch=1 mongo=1 postgres=2 redis=2")),
 ("P1 overlap by mode", c_p1, lambda T: sub(T, "par", "P1 parallel containers created before the first start: 2 in all 3", "P1 parallel containers created before the first start: VARIES across the 3 runs (each in .r-par.run)")),
 ("P2 two forks", c_p2, lambda T: sub(T, "par", "4+1 in all 3", "5+1 in all 3")),
 ("P3 tests run ×3", c_p3, lambda T: sub(T, "par", "P3 tests run/Downloading: 192/0 in all 3", "P3 tests run/Downloading: VARIES across the 3 runs (each in .r-par.run)")),
 ("P3 each run red (plant: a P3 run with 0 red)", c_p3, lambda T: sub(T, "par", "P3 each run red (failures + errors > 0): yes in all 3", "P3 each run red (failures + errors > 0): VARIES across the 3 runs (each in .r-par.run)")),
 ("P3 sequential 0 red (plant: the sequential run red)", c_p3, lambda T: sub(T, "par", "Failures: 0, Errors: 0, Skipped: 0 -> red (failures + errors) 0", "Failures: 1, Errors: 0, Skipped: 0 -> red (failures + errors) 1")),
 ("P3 no run-varying name in the capture (plant: a name)", c_p3, lambda T: dict(T, par=T["par"].replace("P3 each run red", "P3 red by name in ALL three runs: 1\n   FeedTest.aListenerHearsANewCustomer\nP3 each run red", 1))),
 ("P4 fixed-port loser", c_p4, lambda T: sub(T, "par", "P4 fixed builds that started their container: 1 · that lost: 1", "P4 fixed builds that started their container: 2 · that lost: 0")),
 ("X1 exercise (plant: near miss read as SOLVED)", c_ex, lambda T: dict(T, exercise=re.sub(r"^near-miss-name: run 2 create [^\n]*$", "near-miss-name: run 2 create 0 · id = run 1's: yes · run 1's row read: yes -> SOLVED", T["exercise"], flags=re.M))),
 ("no duration (plant: a duration word)", c_nodur, lambda T: dict(T, s1=T["s1"] + "Tests run: 15 -- Time elapsed: 3.2 s\n")),
 ("masks (plant: a raw session id)", c_masks, lambda T: dict(T, reuse=T["reuse"] + "session 0f3a9c2e-1b2c-4d5e-8f90-123456789abc\n")),
 ("scan + secrets gates", c_scan, lambda T: sub(T, "scan", "  secrets10 exit 0", "  secrets10 exit 1")),
 ("scan (plant: the main scan HITS)", c_scan, lambda T: dict(T, scan=re.sub(r"^files scanned: (\d+) · CLEAN[^\n]*$", r"files scanned: \1 · HITS", T["scan"], count=1, flags=re.M))),
 ("README (plant: 'startup cost' as a claim)", c_readme, lambda T: dict(T, readme=T["readme"] + "\nReuse cuts the startup cost.\n")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: r = fn(REAL)
    except Exception as e: r = False
    try: p = fn(plant(REAL))
    except Exception: p = False
    good = r and not p; bad += not good
    print(f"{'OK  ' if good else 'FAIL'} {name}: real {'green' if r else 'RED'} · plant {'RED' if not p else 'green (cannot tell)'}")
print(f"chk10: {len(CHECKS) - bad}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(1 if bad else 0)
