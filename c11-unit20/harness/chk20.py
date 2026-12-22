"""chk20.py UNIT P - Course 11 unit 20 (EV20b+c 2026-12-22). The receipt's checks, each with a PLANT that must be refused:
  C1 S11.39: the harness tree adds no @Configuration / @TestConfiguration class under */src/test/java/com/tiffinbox/, and both tests are in
     package harness20. PLANT: mktree20.py's scanplant -> 1 added -> refused.
  C2 the lines the README's numbers rest on are in this run's captures (each a fixed string). PLANT: one flipped -> refused.
  C3 the exercise: QUESTION NOT SOLVED (red), SOLUTION SOLVED, both near misses green yet NOT SOLVED and refused by name. PLANT: the QUESTION
     verdict swapped -> refused.
  C4 the README's words: both truths about guava are said; no line says that the anchor holds a contract test, that unit 19's stub was
     consumed, or that a broker is used here. PLANT: README + one line of each kind -> refused; README without the seed's truth -> refused.
  C5 the telemetry: the tracking notice is in the run without the switch and in no other log. PLANT: the run without the switch read as if it
     were one of the others -> refused.
Prints one line per check and plant, then CHK20 ALL GREEN or CHK20 RED."""
import sys, os, re, glob, shutil, subprocess
U, P = sys.argv[1], sys.argv[2]; ok = True
def say(c, m):
    global ok; ok = ok and bool(c); print(("PASS " if c else "FAIL ") + m)
def rd(f): return open(os.path.join(U, f), encoding="utf-8", errors="replace").read() if os.path.exists(os.path.join(U, f)) else ""
def cfg(tree):
    out = set()
    for mod in os.listdir(tree):
        for dp, dn, fn in os.walk(os.path.join(tree, mod, "src/test/java/com/tiffinbox")):
            for f in fn:
                p = os.path.join(dp, f)
                if re.search(r"@(Test)?Configuration", open(p, encoding="utf-8", errors="replace").read()): out.add(os.path.relpath(p, tree))
    return out
def tree(*v):
    t = os.path.join(P, "chktree"); shutil.rmtree(t, ignore_errors=True); shutil.copytree(os.path.join(U, "before") + "/", t, ignore=shutil.ignore_patterns("target"))
    subprocess.run([sys.executable, "-I", os.path.join(U, "harness/mktree20.py"), t, *v], capture_output=True, check=True); return t
base = cfg(os.path.join(U, "before") + "/"); add = cfg(tree()) - base
say(not add, f"C1 S11.39: configuration classes under */src/test/java/com/tiffinbox/ in the harness tree beyond before/'s {len(base)}: {len(add)}")
pk = [re.search(r"^package (\S+);", open(f).read(), re.M).group(1) for f in glob.glob(os.path.join(U, "harness/src/*/*.java"))]
say(pk == ["harness20"] * 2, f"C1 both tests are in package harness20: {len(pk)} files")
padd = cfg(tree("scanplant")) - base; shutil.rmtree(os.path.join(P, "chktree"), ignore_errors=True)
say(len(padd) == 1, f"C1 PLANT (a @TestConfiguration left in com.tiffinbox.web): added {len(padd)} -> {'refused' if padd else 'NOT refused'}")
NEED = {
 ".r-tree.out": ["harness/edit/u20-edit-set.diff: yes", "src/main files in the diff: 0"],
 ".r-liveA.out": ["tiffinbox-client default-test: classes 4 tests 7 failures 0 errors 0 skipped 0", "tiffinbox-web default-test: classes 56 tests 198 failures 0 errors 0 skipped 0",
   "tiffinbox-web container-tests: classes 6 tests 15 failures 0 errors 0 skipped 0", "tiffinbox-issuer default-test: classes 1 tests 2 failures 0 errors 0 skipped 0",
   "application contexts (ContextCacheReport, the last line per fork): 16 6", "(c11-unit19/step0/bootinf-lib.txt): EQUAL", "naming Pact or harness20: 0",
   "TiffinBox Client>TiffinBox Web>", "interactions 1 ", "= harness/record's copy: yes", "has status code 200 (OK)", "has a matching body (OK)",
   "(NoClassDefFoundError, ClassNotFoundException): 0 · lines naming com.google.common: 0 · lines of Pact's tracking notice: 0"],
 ".r-liveB.out": ["1.1) body: $ Actual map is missing the following keys: mealType, mealsPerDay, pricePerMeal", "1.1) body: $ Actual map is missing the following keys: mealType\n",
   "the harness tree, web runtime tree: EQUAL", "the harness tree, web compile tree: EQUAL", "the harness tree, client runtime tree: EQUAL", "the harness tree, client compile tree: EQUAL",
   "exclusions, web runtime tree: NOT EQUAL", "com.google.guava:guava:jar:33.7.2-jre", "java.net.UnknownHostException: www.google-analytics.com", "lines of Pact's Metrics class: 0"],
 ".r-liveC.out": ["1.1) status: expected status of 200 but was 404", "1.1) status: expected status of 200 but was 401", 'Did not find a test class method annotated with @State("Ravi exists")',
   "1.1) body: $ Actual map is missing the following keys: mealKind", "1.1) body: $.name Expected 'Ravi' (String) to be equal to 'Meera' (String)", "No Pact files were found to verify", "TiffinBox Client SKIPPED"]}
def miss(t, ls): return [l for l in ls if l not in t]
for f, ls in NEED.items():
    m = miss(rd(f), ls); say(not m, f"C2 {f}: {len(ls) - len(m)} of {len(ls)} lines the README rests on" + (f" - missing: {m[:3]}" if m else ""))
B = rd(".r-liveB.out")
say(B.count("  OpenApiSpecTest: GREEN (0 of 1)") == 2 and B.count("  CustomerPactVerificationTest: RED (1 of 1)") == 2 and B.count("  CustomerPactTest: GREEN (0 of 1)") == 2 and B.count("  TiffinBoxClientTest: GREEN (0 of 1)") == 2,
    "C2 under both breaks: the verification RED, OpenApiSpecTest, CustomerPactTest and TiffinBoxClientTest GREEN")
say(miss(rd(".r-liveA.out").replace("bootinf-lib.txt): EQUAL", "bootinf-lib.txt): NOT EQUAL"), NEED[".r-liveA.out"]), "C2 PLANT (.r-liveA.out with the lib list's EQUAL flipped): refused")
def exok(t):
    v = [f"{n} file: verdict: {w}" in t for n, w in (("QUESTION", "NOT SOLVED"), ("SOLUTION", "SOLVED"), ("NEAR-cutdown", "NOT SOLVED"), ("NEAR-nopacts", "NOT SOLVED"))]
    return (all(v) and "QUESTION file:   CustomerPactVerificationTest: RED (1 of 1)" in t and all(f"{n} file:   CustomerPactVerificationTest: GREEN (0 of 1)" in t for n in ("SOLUTION", "NEAR-cutdown", "NEAR-nopacts"))
            and "NEAR-cutdown file: reading: REFUSED by name" in t and "NEAR-nopacts file: reading: REFUSED by name: the verification ignores a missing pact file and reads another folder, one with no pact file in it" in t and re.search(r"NEAR-nopacts file: run: .*interactions replayed 0$", t, re.M) is not None)
ex = rd(".r-exercise.out")
say(exok(ex), "C3 exercise: QUESTION red, NOT SOLVED · SOLUTION SOLVED · both near misses green yet NOT SOLVED, refused by name")
say(not exok(ex.replace("QUESTION file: verdict: NOT SOLVED", "QUESTION file: verdict: SOLVED")), "C3 PLANT (the QUESTION verdict swapped for SOLVED): refused")
BAD = [("the anchor holds a contract test", re.compile(r"\banchor\b[^.\n]*\b(holds|carries|now has|gains)\b[^.\n]*\bcontract test", re.I), "The anchor now has a contract test."),
       ("unit 19's stub was consumed", re.compile(r"(?<!not )(?<!never )\b(consumed|read) (by )?(the )?(client )?[^.\n]*unit 19's stub|unit 19's stub was (consumed|read)", re.I), "Unit 19's stub was consumed by the client."),
       ("a broker is used here", re.compile(r"\b(this lesson|the harness|here we) (uses|use|runs|run|starts|start) a (pact )?broker", re.I), "This lesson uses a broker.")]
R = rd("README.md"); may = R
def truths(t): return "broker client" in t and "offline seed does not hold" in t
say(R and not any(rx.search(may) for _, rx, _ in BAD), "C4 README: none of the three refused claims")
for n, rx, s in BAD: say(rx.search(R + "\n" + s + "\n"), f"C4 PLANT (README + '{s}'): refused")
say(truths(R), "C4 README says both truths about guava (Pact's broker client names it, no broker here; the course's offline seed does not hold that jar)")
say(not truths(R.replace("offline seed does not hold", "")), "C4 PLANT (README without the seed's truth): refused")
def tracked(names): return [n for n in names if "tracking events anonymously" in open(n, encoding="utf-8", errors="replace").read()]
logs = sorted(glob.glob(os.path.join(P, "logs/*.log"))); tk = [l for l in logs if os.path.basename(l) == "track.log"]; rest = [l for l in logs if l not in tk]
say(len(tracked(tk)) == 1 and not tracked(rest) and len(rest) > 10, f"C5 the tracking notice: in the run without the switch, and in {len(tracked(rest))} of the other {len(rest)} logs")
say(tracked(rest + tk), "C5 PLANT (the run without the switch counted among the others): refused")
print("CHK20 ALL GREEN" if ok else "CHK20 RED")
