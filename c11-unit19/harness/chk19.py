"""chk19.py UNIT P — Course 11 unit 19 (EV19b 2026-12-21). The receipt's checks, each with a PLANT that must be refused:
  C1 S11.39: no file under after/*/src/test/java/com/tiffinbox/ holds @Configuration / @TestConfiguration beyond before/'s own list; the consumer's
     configuration lives in package slice (harness/consumer/). PLANT: a copy of after/ with harness/vary19.py's scanplant -> 1 added -> refused.
  C2 the live lines the README's numbers rest on are in this run's .r-live*.out (each a fixed string). PLANT: one of them flipped -> refused.
  C3 the exercise: QUESTION NOT SOLVED (contract test red), SOLUTION SOLVED, NEAR-cutdown (the contract cut down to the one field name, three
     fields deleted) NOT SOLVED and REFUSED by name although its run is green. PLANT: the QUESTION verdict line swapped for SOLVED -> refused.
  C4 the README never calls the consumer arm supported (RULING 88 (3)): no line of README.md says Stub Runner or the consumer is "supported".
     PLANT: README + one such line -> refused.
Prints one line per check and plant, then CHK19 ALL GREEN or CHK19 RED."""
import sys, os, re, shutil, subprocess
U, P = sys.argv[1], sys.argv[2]
ok = True
def say(c, m):
    global ok; ok = ok and c; print(("PASS " if c else "FAIL ") + m)
def cfg(tree):
    out = set()
    for mod in sorted(os.listdir(tree)):
        b = os.path.join(tree, mod, "src/test/java/com/tiffinbox")
        for dp, dn, fn in os.walk(b):
            for f in fn:
                p = os.path.join(dp, f)
                if re.search(r"@(Test)?Configuration", open(p, encoding="utf-8", errors="replace").read()): out.add(os.path.relpath(p, tree))
    return out
base = cfg(os.path.join(U, "before")); add = sorted(cfg(os.path.join(U, "after")) - base)
say(not add, f"C1 S11.39: configuration classes under */src/test/java/com/tiffinbox/ in after/ beyond before/'s {len(base)}: {len(add)}")
cons = open(os.path.join(U, "harness/consumer/StubRunnerSlice.java")).read()
say("package slice;" in cons and "@Configuration" in cons, "C1 the consumer's configuration (harness/consumer/StubRunnerSlice.java) is in package slice")
pt = os.path.join(P, "chkplant"); shutil.rmtree(pt, ignore_errors=True); shutil.copytree(os.path.join(U, "after"), pt, ignore=shutil.ignore_patterns("target"))
subprocess.run([sys.executable, "-I", os.path.join(U, "harness/vary19.py"), pt, "scanplant"], capture_output=True)
padd = sorted(cfg(pt) - base); shutil.rmtree(pt, ignore_errors=True)
say(len(padd) == 1, f"C1 PLANT (a @TestConfiguration left in com.tiffinbox.web): added {len(padd)} -> {'refused' if padd else 'NOT refused'}")
NEED = {".r-liveA.out": ["tiffinbox-web default-test: classes 56 tests 198 failures 0 errors 0 skipped 0",
                         "tiffinbox-web container-tests: classes 6 tests 15 failures 0 errors 0 skipped 0",
                         "tiffinbox-client default-test: classes 3 tests 6 failures 0 errors 0 skipped 0",
                         "tiffinbox-issuer default-test: classes 1 tests 2 failures 0 errors 0 skipped 0",
                         "application contexts (ContextCacheReport, the last line per fork): 16 6",
                         "against step 0's list (step0/bootinf-lib.txt): EQUAL",
                         "1 test source file(s): com/tiffinbox/web/ContractVerifierTest.java · 41 lines · @Test methods 1",
                         "stub files in target/stubs: 2 "],
        ".r-liveB.out": ["step 0 only: asm-9.11.1.jar this build only: asm-7.1.jar",
                         "web runtime tree, after/ against before/: EQUAL",
                         "client compile tree, the consumer as declared against before/: NOT EQUAL",
                         "  ContractVerifierTest: RED (1 of 1)", "  OpenApiSpecTest: GREEN (0 of 1)", "  TiffinBoxClientTest: GREEN (0 of 1)"],
        ".r-liveC.out": ["java.lang.NoSuchMethodError: 'org.eclipse.jetty.util.component.Environment org.eclipse.jetty.util.component.Environment.ensure(java.lang.String)'",
                         "doesn't match the JSON path [$[?(@.['mealKind'] == 'VEG')]]",
                         "expected: 200 but was: 401",
                         "doesn't match the JSON path [$[?(@.['mealType'] == 'VEG')]]"]}
def need(path, lines):
    t = open(path, encoding="utf-8", errors="replace").read() if os.path.exists(path) else ""
    return [l for l in lines if l not in t]
for f, ls in NEED.items():
    miss = need(os.path.join(U, f), ls)
    say(not miss, f"C2 {f}: {len(ls) - len(miss)} of {len(ls)} lines the README rests on" + (f" — missing: {miss[:2]}" if miss else ""))
pp = os.path.join(P, "chkplant.out"); t = open(os.path.join(U, ".r-liveA.out"), encoding="utf-8").read()
open(pp, "w").write(t.replace("(step0/bootinf-lib.txt): EQUAL", "(step0/bootinf-lib.txt): NOT EQUAL"))
say(bool(need(pp, NEED[".r-liveA.out"])), "C2 PLANT (.r-liveA.out with the lib list's EQUAL flipped): refused")
ex = open(os.path.join(U, ".r-exercise.out"), encoding="utf-8").read()
def exok(t):
    return ("QUESTION file: verdict: NOT SOLVED" in t and "QUESTION file:   ContractVerifierTest: RED (1 of 1)" in t
            and "SOLUTION file: verdict: SOLVED" in t and "NEAR-cutdown file: verdict: NOT SOLVED" in t
            and "NEAR-cutdown file: reading: REFUSED by name: the contract was cut down to the one field name (three fields deleted: mealsPerDay pricePerMeal mealType)" in t
            and "NEAR-cutdown file:   ContractVerifierTest: GREEN (0 of 1)" in t)
say(exok(ex), "C3 exercise: QUESTION NOT SOLVED (red) · SOLUTION SOLVED · NEAR-cutdown (one field kept, three deleted) green yet NOT SOLVED, refused by name")
say(not exok(ex.replace("QUESTION file: verdict: NOT SOLVED", "QUESTION file: verdict: SOLVED")), "C3 PLANT (the QUESTION verdict swapped for SOLVED): refused")
SUP = re.compile(r"(stub runner|consumer)[^.\n]*\bsupported\b|\bsupported\b[^.\n]*(stub runner|consumer)", re.I)
rd = open(os.path.join(U, "README.md"), encoding="utf-8").read()
say(not SUP.search(rd), "C4 README never calls the consumer arm supported")
say(bool(SUP.search(rd + "\nStub Runner is supported on this pin.\n")), "C4 PLANT (README + 'Stub Runner is supported on this pin.'): refused")
print("CHK19 ALL GREEN" if ok else "CHK19 RED")
