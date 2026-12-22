"""chk25.py UNIT P - Course 11 unit 25 (EV25b+c 2026-12-22). The receipt's checks, each with a PLANT that must be refused:
  C1 before and after are the one pinned tree, so no file of the application changes. PLANT: after pointed at another tree -> refused.
  C2 the lines the README's numbers rest on are in this run's captures (each a fixed string). PLANTS: two flipped -> refused.
  C3 the exercise: QUESTION, both shortcuts NOT SOLVED, each for the trees it does not see; SOLUTION SOLVED. PLANTS: two verdicts changed -> refused.
  C4 the README's words, its MAY NOT section left out: never a run on GitHub or a green CI, a contract test in the project, a sum with the harnesses in it, the
     security number without its definition, the guard's limit as a number, or a guard called complete. PLANTS: README + one line of each kind -> refused.
  C5 the recorded batches: ten nightly rows, each green and equal to the filed list, no limit reached, registered before run 1; three sealed-clone rows on this very
     workflow file. PLANTS: a red row, a missing row, another workflow file -> refused.
  C6 the workflow: every mvn line is followed by a step that counts, in each job. PLANT: one count step taken out -> refused.
chk25.py --batch UNIT prints the batches' reading only. One line per check and plant, then CHK25 ALL GREEN or CHK25 RED."""
import sys, os, re, hashlib
def md(p): return hashlib.md5(open(p, "rb").read()).hexdigest()
def bare(p): return hashlib.md5("\n".join(l for l in open(p, encoding="utf-8").read().split("\n") if not l.lstrip().startswith("#")).encode()).hexdigest()   # a workflow without its comment lines
def tsv(p): L = open(p, encoding="utf-8").read().rstrip("\n").split("\n"); h = L[0].split("\t"); return [dict(zip(h, l.split("\t"))) for l in L[1:]]
def batch(U, edit=lambda r: r, wf=None):
    R = os.path.join(U, "harness/record/"); b = edit(tsv(R + "night25.tsv")); s = tsv(R + "sealed25.tsv")
    red = [r for r in b if r["rc"] != "0" or r["tests"] != "221" or r["classes_differing"] != "0"]; lim = sum(r["fork_limit_lines"] != "0" for r in b); ju = sum(r["junit_timeout_lines"] != "0" for r in b)
    m = re.match(r"filed \S+ (\S+) CET md5 (\w+)", open(R + "prereg25.md5").read()); same = m.group(2) == md(R + "prereg25.txt"); first = min(r["start"] for r in b); N = len(b)
    f = open(R + "sealed25.md5").read().split()[-1] == (wf or bare(os.path.join(U, "workflows/suite.yml"))); sg = [r for r in s if (r["workflow_exit"], r["lines_exit_0"], r["remotes"], r["project_tests"], r["api_contract_tests"], r["client_contract_tests"]) == ("0", "6", "0", "221", "1", "2")]
    ok = N == 10 and not red and not lim and not ju and same and m.group(1) < first and len(s) == 3 and len(sg) == 3 and f
    return ok, [f"the nightly batch (mvn clean verify -Pnightly on this lesson's tree, one after another, no re-run of a red test): runs {N} · red {len(red)} · runs in which the deadline guard fired {lim} · runs with a JUnit time-out {ju} · tests in each run {' '.join(sorted({r['tests'] for r in b}))} · containers created in each run {' '.join(sorted({r['container_creates'] for r in b}))}",
                f"  pre-registration: equal to its filed md5 {'yes' if same else 'no'} · filed {m.group(1)}, first run {first}, filed first: {'yes' if m.group(1) < first else 'no'}",
                f"  what it bounds: {len(red)} red of {N}: a red share below {100 * (1 - 0.05 ** (1 / N)):.1f} %, one-sided 95 % - for the README, never said in the lesson",
                f"the workflow in a sealed local clone (git clone, no remote, a path with a space): runs {len(s)} · green {len(sg)} · run: steps that exit 0 in each: {' '.join(sorted({r['lines_exit_0'] for r in s}))} · its workflow file = workflows/suite.yml, comment lines left out: {'yes' if f else 'no'}"]
if sys.argv[1] == "--batch": print("\n".join(batch(sys.argv[2])[1])); sys.exit(0)
U, P = sys.argv[1], sys.argv[2]; ok = True
def say(c, m):
    global ok; ok = ok and bool(c); print(("PASS " if c else "FAIL ") + m)
def rd(f): return open(os.path.join(U, f), encoding="utf-8", errors="replace").read() if os.path.exists(os.path.join(U, f)) else ""
def one(a, b): return a == b == "../c11-unit21/after" and [l.split()[0] for l in rd("tree.pin").splitlines() if l and l[0] != "#"] == ["c11-unit21/after"]
a, b = os.readlink(os.path.join(U, "before")), os.readlink(os.path.join(U, "after"))
say(one(a, b) and "re-derived equal: yes" in rd(".r-tree.out") and "target folders inside before/: 0" in rd(".r-tree.out"), "C1 before and after are one pinned tree, re-derived equal, and no build ran inside it")
say(not one(a, "../c11-tiffinbox"), "C1 PLANT (after pointed at the live project): refused")
NEED = {
 ".r-workflow.out": ["read by Ruby's psych: jobs 2 · run: steps 6 · uses: steps 4", "> tiffinbox-client default-test: classes 3 tests 6 failures 0 errors 0 skipped 0", "> tiffinbox-issuer default-test: classes 1 tests 2 failures 0 errors 0 skipped 0",
   "> tiffinbox-web default-test: classes 56 tests 198 failures 0 errors 0 skipped 0", "> tiffinbox-web container-tests: classes 6 tests 15 failures 0 errors 0 skipped 0", "> total: default-test 206 - container-tests 15 - all 221",
   "classes filed 66, ran 66 - tests filed 221, ran 221 - differences 0", "> total: default-test 1 - all 1", "> total: default-test 2 - all 2", "WORKFLOW GREEN: suite green · contracts green\nworkflow exit 0",
   "containers created: elasticsearch 1 · mongo 1 · postgres 1 · redis 2 · in all 5", "(ContextCacheReport, the last line per fork): 16 6", "fork-limit lines 0 · pull lines 0"],
 ".r-drift.out": ["removed: CustomerReadsTest loses the test aNameNobodyHasIsTyped", "> total: default-test 205 - container-tests 15 - all 220", "another count: tiffinbox-web default-test com.tiffinbox.web.CustomerReadsTest filed 5, ran 4\n    > COUNTS DIFFER\n    exit 1",
   "another count: tiffinbox-web default-test com.tiffinbox.web.FeedTest filed 1, ran 2", "skipped: a job it needs is not green\nWORKFLOW RED: suite red · contracts skipped", "the Maven log: BUILD SUCCESS lines 1",
   "the tree as it is: the total alone: 221 and 221, equal · the class list alone: equal · every class's count: 0 differ", "one test removed: the total alone: 221 and 220, differs · the class list alone: equal · every class's count: 1 differs (CustomerReadsTest)",
   "one removed, one added: the total alone: 221 and 221, equal · the class list alone: equal · every class's count: 2 differ (CustomerReadsTest, FeedTest)"],
 ".r-plants.out": ["(every Docker socket denied to the process): exit 0 · BUILD SUCCESS lines 1", "classes filed 60, ran 60 - tests filed 206, ran 206 - differences 0\nCOUNTS EQUAL", "differences 6 · all of them container tests: 6",
   "RedisDatastoreIT is now RedisDatastoreTest), package with Docker taken away: exit 1 · BUILD SUCCESS lines 0", "red: RedisDatastoreTest 1/1", "OpenApiSpecTest is now OpenApiSpecCheck), package: exit 0 · BUILD SUCCESS lines 1", "missing: tiffinbox-web default-test com.tiffinbox.web.OpenApiSpecTest (filed 1)",
   "ContractVerifierTst), with the workflow's -Dsurefire.failIfNoSpecifiedTests=false: exit 0 · BUILD SUCCESS lines 1", 'wrong name: exit 1 · on project tiffinbox-core: No tests matching pattern "ContractVerifierTst"', 'RIGHT name: exit 1 · on project tiffinbox-core: No tests matching pattern "ContractVerifierTest"', "total: all 0", "missing: tiffinbox-web default-test com.tiffinbox.web.ContractVerifierTest (filed 1)"] + [f"run {i}: exit 1 · BUILD SUCCESS lines 0 · Testcontainers named in the log: no · fork-limit lines 1" for i in (1, 2, 3)] + [
   "active profiles without -P: [] · with -Pnightly: [nightly] · help runs BUILD SUCCESS 2 of 2", "a fork limit without -P: none · with -Pnightly: set", "build files: 0"],
 ".r-reader.out": ["a red step, a later step after it: three runs, the same: exit 1 · the later step ran: no · the job that needs it ran: no", "a red line in the middle of a block: three runs, the same: exit 1 · the later step ran: no", "NEAR MISS, a red command before a pipe: three runs, the same: exit 0", "REFUSED: job suite uses continue-on-error", "REFUSED: not YAML"],
 ".r-census.out": ["SLICES: configurations in src/test/java/slice 7 (", "test classes that use one 7 · configurations used 7", "CONTAINERS: test classes in container-tests 6 · tests 15 (", "files that name a contract tool 0 · contracts or pacts folders 0 · so contract tests 0", "OpenApiSpecTest is not one: 1 test",
   "ARCHITECTURE: classes 1 (ArchitectureTest) · rules 1", "  33 classes, 99 tests · in default-test 32 classes, 98 tests · in container-tests 1 class, 1 test · from Course 10: 32 classes, 98 tests · from Course 11: 1 class, 1 test (GetPathSweepTest)", "imports Spring Security: 12 classes, 62 tests · the source names 401 or 403: 20 classes, 85 tests"],
 ".r-batch.out": ["runs 10 · red 0 · runs in which the deadline guard fired 0 · runs with a JUnit time-out 0 · tests in each run 221", "below 25.9 %, one-sided 95 %", "runs 3 · green 3 · run: steps that exit 0 in each: 6 · its workflow file = workflows/suite.yml, comment lines left out: yes"]}
def miss(t, ls): return [l for l in ls if l not in t]
for f, ls in NEED.items():
    m = miss(rd(f), ls); say(not m, f"C2 {f}: {len(ls) - len(m)} of {len(ls)} lines the README rests on" + (f" - missing: {m[:3]}" if m else ""))
say(miss(rd(".r-drift.out").replace("the class list alone: equal", "the class list alone: differs"), NEED[".r-drift.out"]), "C2 PLANT (.r-drift.out, the class list said to see the removed test): refused")
say(miss(rd(".r-plants.out").replace("exit 0", "exit 1"), NEED[".r-plants.out"]), "C2 PLANT (.r-plants.out, the package run without Docker said to be red): refused")
WHY = {"QUESTION": "NOT SOLVED - it does not see: a test removed; a test removed and another added\n", "SOLUTION": "SOLVED - green on the tree as it is, red on both others\n",
       "NEAR-classlist": "NOT SOLVED - it does not see: a test removed; a test removed and another added\n", "NEAR-total": "NOT SOLVED - it does not see: a test removed and another added\n"}
def exok(t): return all(f"{n} file: verdict: {v}" in t for n, v in WHY.items()) and t.count("Maven BUILD SUCCESS 1") == 12 and "byte for byte: yes" in t and t.count("SOLUTION file:   | another count: tiffinbox-web default-test com.tiffinbox.web.CustomerReadsTest filed 5, ran 4") == 2 and all(f"{n} file: the tree as it is: Maven BUILD SUCCESS 1 · your workflow GREEN" in t for n in WHY)
ex = rd(".r-exercise.out")
say(exok(ex), "C3 exercise: Maven BUILD SUCCESS on all three trees · QUESTION NOT SOLVED · SOLUTION SOLVED · the class list alone and the total alone NOT SOLVED, each for the trees it does not see")
say(not exok(ex.replace("QUESTION file: verdict: NOT SOLVED", "QUESTION file: verdict: SOLVED")), "C3 PLANT (the QUESTION verdict swapped for SOLVED): refused")
say(not exok(ex.replace("NEAR-total file: verdict: NOT SOLVED - it does not see: a test removed and another added", "NEAR-total file: verdict: SOLVED - green on the tree as it is, red on both others")), "C3 PLANT (the total alone said to solve it): refused")
R = rd("README.md"); i = R.find("## MAY NOT say"); j = R.find("\n## ", i + 5); body = R[:i] + R[j:]
BAD = [("a run on GitHub, or a green CI", re.compile(r"\b(passes|passed|green|runs|ran) (in|on) (CI|GitHub)\b|\bCI is green\b", re.I), "The suite is green in CI."),
       ("a contract test in the project", re.compile(r"\b(the (course )?project|the anchor|TiffinBox|this tree)('s contract tests?| (now )?(has|holds|carries|gains) (a|an|one|its|two|\d+) contract tests?)\b", re.I), "The project has a contract test."),
       ("a sum with the harnesses in it", re.compile(r"\b(224|222|two hundred and twenty-(two|three|four)) tests\b", re.I), "In all, 224 tests."),
       ("the security number without its definition", re.compile(r"\b(99|ninety-nine) security tests\b", re.I), "TiffinBox has 99 security tests."),
       ("the guard's limit as a number", re.compile(r"\b(limit|guard|budget|time-?out)\b[^.\n]{0,20}\b(is|of|at)\b [^.\n]{0,12}\b\d{2,}\b", re.I), "The limit is 551."),
       ("a guard called complete", re.compile(r"\b(stops?|catches|catch) (any|every|all) (hangs?|hung)", re.I), "The guard stops any hang.")]
say(i > 0 and not any(rx.search(body) for _, rx, _ in BAD), "C4 README (MAY NOT left out): none of the six refused claims" + "".join(f" - FOUND {n}: {rx.search(body).group(0)!r}" for n, rx, _ in BAD if rx.search(body)))
for n, rx, s in BAD: say(rx.search(body + "\n" + s + "\n"), f"C4 PLANT (README + '{s}'): refused")
say("C11-19: UNPAID, 2026-12-22" in body, "C4 README carries the dated C11-19 line")
bk, ls = batch(U); say(bk, "C5 " + ls[0].split("): ", 1)[1] + " · registered first · the sealed clones ran this workflow file")
def flip(r): r[4]["rc"] = "1"; return r
def fire(r): r[2]["fork_limit_lines"] = "1"; return r
say(not batch(U, flip)[0], "C5 PLANT (one row red): refused"); say(not batch(U, fire)[0], "C5 PLANT (the guard fired in one row): refused"); say(not batch(U, lambda r: r[:-1])[0], "C5 PLANT (one row missing): refused"); say(not batch(U, wf="0" * 32)[0], "C5 PLANT (another workflow file): refused")
def counted(t):
    n = 0
    for job in re.split(r"(?m)^  (?=\w+:\n    )", t.split("\njobs:\n", 1)[1])[1:]:
        steps = re.split(r"(?m)^      - ", job)[1:]; k = [bool(re.search(r"^\s*(run: )?mvn ", s, re.M)) for s in steps]
        for q, x in enumerate(k):
            if x:
                if q + 1 >= len(steps) or "count25.py" not in steps[q + 1] or "--check" not in steps[q + 1]: return 0
                n += 1
    return n
Y = rd("workflows/suite.yml"); say(counted(Y) == 3, f"C6 workflow: steps that run Maven and are followed by a count: {counted(Y)} of 3")
cut = Y[:Y.index("      - name: that contract test ran")] + Y[Y.index("      - name: the client writes the contract"):]
say(counted(cut) == 0, "C6 PLANT (one count step taken out): refused")
print("CHK25 ALL GREEN" if ok else "CHK25 RED")
