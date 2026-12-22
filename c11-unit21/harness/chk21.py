"""chk21.py UNIT P - Course 11 unit 21 (EV21b+c 2026-12-22). The receipt's checks, each with a PLANT that must be refused:
  C1 after/ = before/ + three files (two POMs, ArchitectureTest), nothing in src/main, no @Configuration class added under
     */src/test/java/com/tiffinbox/ (S11.39); the harness tests are in package harness21. PLANT: a tree with HarnessConfig -> refused.
  C2 the lines the README's numbers rest on are in this run's captures (each a fixed string). PLANT: one flipped -> refused.
  C3 the exercise: QUESTION NOT SOLVED, SOLUTION SOLVED, the four near misses NOT SOLVED, each refused by name for its own reason. PLANT: the
     QUESTION verdict swapped -> refused; two near misses' reasons swapped -> refused.
  C4 the README's words, its MAY NOT section left out: never that the rule prevents an old list, that a customer or a user sees it, or that no web
     class touches the entity repository; the three blind spots are named. PLANTS: README + one line of each kind -> refused; one spot cut -> refused.
  C5 the recorded batch: 30 rows, each green with 1 class, 1 test, 0 contexts; pre-registered before run 1, on this very test class. PLANTS: a row
     red, a row missing -> refused.
chk21.py --batch UNIT prints the batch's reading only. Prints one line per check and plant, then CHK21 ALL GREEN or CHK21 RED."""
import sys, os, re, glob, hashlib, shutil, subprocess
AT = "tiffinbox-web/src/test/java/com/tiffinbox/web/ArchitectureTest.java"
def md(p): return hashlib.md5(open(p, "rb").read()).hexdigest()
def batch(U, rows=None):
    R = os.path.join(U, "harness/record/"); L = open(R + "batch21.tsv", encoding="utf-8").read().rstrip("\n").split("\n")
    head, body = L[0].split("\t"), [dict(zip(L[0].split("\t"), l.split("\t"))) for l in L[1:]]
    if rows is not None: body = rows(body)
    red = [r for r in body if (r["rc"], r["classes"], r["tests"], r["failures"], r["errors"], r["contexts"]) != ("0", "1", "1", "0", "0", "0")]
    m = re.match(r"filed \S+ (\S+) CET md5 (\w+)", open(R + "batch-prereg.md5").read()); first = min(r["start"] for r in body)
    pre = open(R + "batch-prereg.txt", encoding="utf-8").read(); jm = re.search(r"java md5 (\w{32})", pre).group(1)
    same = m.group(2) == md(R + "batch-prereg.txt"); this = jm == md(os.path.join(U, "after", AT)); before = m.group(1) < first; n = len(body)
    ok = n == 30 and not red and same and this and before
    return ok, [f"the recorded batch (S11.5; mvn clean package on after/, ArchitectureTest alone, no re-run of a failing test): runs {n} · red {len(red)} · application contexts started {sum(int(r['contexts']) for r in body)}",
                f"  pre-registration: equal to its filed md5 {'yes' if same else 'no'} · filed {m.group(1)}, first run {first}, filed first: {'yes' if before else 'no'} · its test class = after/'s: {'yes' if this else 'no'}",
                f"  what it bounds: {len(red)} red of {n}" + (": below 9.5 %, one-sided 95 % - never 'not flaky'" if n == 30 and not red else "") + f" · machine time, the runs added up: {sum(int(r['seconds']) for r in body)} s"]
if sys.argv[1] == "--batch":
    print("\n".join(batch(sys.argv[2])[1])); sys.exit(0)
U, P = sys.argv[1], sys.argv[2]; ok = True
def say(c, m):
    global ok; ok = ok and bool(c); print(("PASS " if c else "FAIL ") + m)
def rd(f): return open(os.path.join(U, f), encoding="utf-8", errors="replace").read() if os.path.exists(os.path.join(U, f)) else ""
def files(t): return {os.path.relpath(os.path.join(dp, f), t): md(os.path.join(dp, f)) for dp, _, fn in os.walk(t) for f in fn if "/target/" not in dp + "/"}
def cfg(t): return {os.path.relpath(p, t) for p in glob.glob(t + "/*/src/test/java/com/tiffinbox/**/*.java", recursive=True) if re.search(r"^\s*@(Test)?Configuration", open(p, encoding="utf-8", errors="replace").read(), re.M)}
B, A = os.path.join(U, "before") + "/", os.path.join(U, "after") + "/"
fb, fa = files(B), files(A); ch = sorted(k for k in set(fa) | set(fb) if fa.get(k) != fb.get(k))
say(ch == ["pom.xml", "tiffinbox-web/pom.xml", AT], f"C1 after/ against before/: {len(ch)} files differ ({' '.join(ch)}) · in src/main: {sum('src/main' in k for k in ch)}")
say(cfg(A) == cfg(B), f"C1 S11.39: configuration classes under */src/test/java/com/tiffinbox/ in after/ beyond before/'s {len(cfg(B))}: {len(cfg(A) - cfg(B))}")
t = os.path.join(P, "chktree"); shutil.rmtree(t, ignore_errors=True); shutil.copytree(A, t, ignore=shutil.ignore_patterns("target"))
subprocess.run([sys.executable, "-I", os.path.join(U, "harness/mktree21.py"), t, "scanplant"], capture_output=True, check=True); x = cfg(t) - cfg(B); shutil.rmtree(t)
say(len(x) == 1, f"C1 PLANT (HarnessConfig in com.tiffinbox.web's tests): added {len(x)} -> {'refused' if x else 'NOT refused'}")
pk = {re.search(r"^package (\S+);", open(f, encoding="utf-8").read(), re.M).group(1) for f in glob.glob(os.path.join(U, "harness/src/harness21/*.java"))}
say(pk == {"harness21"}, f"C1 the harness tests' package: {' '.join(sorted(pk))}")
WR = "the rule was violated (1 times):"
NEED = {
 ".r-tree.out": ["harness/edit/u21-edit-set.diff: yes", "files: 3 (", "removed lines: 0 · src/main files in the diff: 0"],
 ".r-liveA.out": ["verify rc=0", "tiffinbox-web default-test: classes 56 tests 198 failures 0 errors 0 skipped 0", "tiffinbox-web container-tests: classes 6 tests 15 failures 0 errors 0 skipped 0 list-md5 60b39fb2",
   "sum of the modules: default-test 206 · container-tests 15 · all 221", "(ContextCacheReport, the last line per fork): 16 6", "equal to step 0's (c11-unit19/step0/step0.txt): yes",
   "different: 1 (META-INF/maven/com.tiffinbox/tiffinbox-web/pom.xml)", "BOOT-INF/lib jars 192 · the same list as before/'s: yes · jars naming ArchUnit: 0", "write methods, derived (12 names):",
   "names (save|delete|flush).* takes: 12 · equal to the derived names: yes", "names save.*|delete.* takes: 11 · equal to the derived names: no · write names it misses: flush",
   "tiffinbox-core 24 · tiffinbox-web 86 · class-file major versions: 69", "(jdeps): 1: com.tiffinbox.web.Pauses", "(javap): 1: Pauses calls findByName · of a write method: 0", "id archunit"],
 ".r-liveB.out": ["full rc=1", "red classes 1: ArchitectureTest 1/1", "Rule 'no class in com.tiffinbox.web writes through CustomerEntityRepository, because a write around CustomerRepository skips its @CacheEvict, and the cached list stays old' was violated (1 times):",
   "Method <com.tiffinbox.web.QuickAdd.add(java.lang.String)> calls method <com.tiffinbox.CustomerEntityRepository.save(java.lang.Object)> in (QuickAdd.java:12)", "the web module's jar built: no · modules skipped after it: 2",
   "ReferenceAdd: rc=1 · mktree21 rc=0", "(control, the unplanted tree of the verify above: JdbcAdd.class not in the built classes):", "references method <org.springframework.data.repository.CrudRepository.save(java.lang.Object)> in (ReferenceAdd.java:12)", "WiderTypeAdd: rc=1", "ClearOut: rc=1", "FlushNow: rc=1", "PausesSaves: rc=1",
   ] + [f"{n}: rc=0 · mktree21 rc=0\n  the plant: {n}.class in the built classes, its bytecode holds a call of {c}\n  ArchitectureTest: GREEN (0 of 1)" for n, c in (("QuickAddThrough", "CustomerRepository.add"), ("JdbcAdd", "JdbcTemplate.update"), ("EntityManagerAdd", "EntityManager.persist"), ("DirtyChange", "CustomerEntity.setMealsPerDay"))] + [
   "DishReference: rc=1", "Method <com.tiffinbox.web.DishReference.addAll(java.util.List)> references method <org.springframework.data.repository.CrudRepository.save(java.lang.Object)>"] + [f"tiffinbox-{m}: runtime EQUAL · compile EQUAL" for m in ("core", "web", "client", "issuer")],
 ".r-liveC.out": ["import DoNotIncludeTests: 110 classes {tiffinbox-core main=24, tiffinbox-web main=86}", "form shipped (access, assignableFrom, save|delete|flush): GREEN", "form depends on the repository: RED, 3 lines, blamed Pauses\n",
   "form shipped, tests imported too: RED, 4 lines, blamed CustomerAddedEventsTest CustomerFieldsTest CustomerQueryCountTest\n", "form a harness form without the name filter, the web package misspelt (com.tiffinbox.wep..): RED, failed to check any classes",
   "ArchitectureTest alone: arch rc=0 · tests 1 failures 0 · initialised 0 times · classes initialised in that JVM: more than 500", "control, StaleListTest, which starts one: stale rc=0 · initialised 1 times", "test configurations in com.tiffinbox (tiffinbox-web): 3 [OAuth2ProfileYamlTest$Bind, OpaqueProfileYamlTest$Bind, ResourceServerProfileYamlTest$Bind]",
   "form shipped (access, assignableFrom, save|delete|flush): RED, 7 lines, blamed ClearOut DishReference FlushNow Pauses QuickAdd ReferenceAdd WiderTypeAdd\n", "form access, assignableTo: RED, 4 lines, blamed ClearOut FlushNow Pauses QuickAdd\n",
   "around, CustomerEntityRepository.save: table 4 -> 5 · GET /api/v1/customers (Asha, OWNER) 4 -> 4 · Zoya in it: false", "around, JdbcClient INSERT: table 4 -> 5 · GET /api/v1/customers (Asha, OWNER) 4 -> 4 · Zoya in it: false",
   "around, EntityManager.persist: table 4 -> 5 · GET /api/v1/customers (Asha, OWNER) 4 -> 4 · Zoya in it: false", "table meals 3 · the list says 1 -> 1", "through, CustomerRepository.add: table 4 -> 5 · GET /api/v1/customers (Asha, OWNER) 4 -> 5 · Zoya in it: true",
   "who: Asha (OWNER) 200 · Ravi (a customer) 403 · nobody 401", "scan rc=0\n  ScanReachTest: GREEN (0 of 1)", "scanplant rc=1\n  ScanReachTest: RED (1 of 1)", "Class <com.tiffinbox.web.HarnessConfig> is meta-annotated with @Configuration"],
 ".r-batch.out": ["runs 30 · red 0 · application contexts started 0", "below 9.5 %, one-sided 95 %"]}
def miss(t, ls): return [l for l in ls if l not in t]
for f, ls in NEED.items():
    m = miss(rd(f), ls); say(not m, f"C2 {f}: {len(ls) - len(m)} of {len(ls)} lines the README rests on" + (f" - missing: {m[:3]}" if m else ""))
say(miss(rd(".r-liveB.out").replace("JdbcAdd.class in the built classes, its bytecode holds a call of JdbcTemplate.update", "JdbcAdd.class not in the built classes"), NEED[".r-liveB.out"]), "C2 PLANT (.r-liveB.out, the JDBC write GREEN on an unplanted tree): refused")
say(miss(rd(".r-liveC.out").replace("tests 1 failures 0 · initialised 0 times", "tests 1 failures 0 · initialised 1 times"), NEED[".r-liveC.out"]), "C2 PLANT (.r-liveC.out, a context class initialised under ArchitectureTest): refused")
WHY = {"NEAR-withoutPauses": "it does not see: Pauses\n", "NEAR-saveOnly": "it does not see: ClearOut FlushNow\n", "NEAR-withTests": "it blames code that is allowed (CustomerAddedEventsTest CustomerFieldsTest CustomerQueryCountTest)\n", "NEAR-assignableTo": "it does not see: ReferenceAdd WiderTypeAdd\n",
       "QUESTION": "it blames code that is allowed (Pauses)\n"}
def exok(t): return (all(f"{n} file: verdict: NOT SOLVED — {w}" in t for n, w in WHY.items() if n != "QUESTION") and "QUESTION file: verdict: NOT SOLVED — it blames code that is allowed (Pauses)" in t
                     and "SOLUTION file: verdict: SOLVED — green on the code as it is, and every planted write is named" in t and t.count("byte for byte: yes") == 1 and t.rstrip().endswith("ArchitectureTest.java: yes") and t.count("planted calls found in the built classes: 6 of 6") == 6)
ex = rd(".r-exercise.out")
say(exok(ex), "C3 exercise: QUESTION NOT SOLVED (red on Pauses) · SOLUTION SOLVED · four near misses NOT SOLVED, each for its own reason, by name")
say(not exok(ex.replace("QUESTION file: verdict: NOT SOLVED", "QUESTION file: verdict: SOLVED")), "C3 PLANT (the QUESTION verdict swapped for SOLVED): refused")
say(not exok(ex.replace("it does not see: ClearOut FlushNow", "it does not see: ReferenceAdd WiderTypeAdd")), "C3 PLANT (one near miss given another's reason): refused")
R = rd("README.md"); i = R.find("## MAY NOT say"); j = R.find("\n## ", i + 5); body = R[:i] + R[j:]
BAD = [("the rule prevents an old list", re.compile(r"\b(prevents?|stops?|rules? out|makes? impossible|guarantees?)\b[^.\n]{0,40}\b(old|stale)\b[^.\n]{0,20}\blists?\b", re.I), "The rule prevents stale lists."),
       ("a customer or a user sees the old list", re.compile(r"\b(a|the) (signed-in )?(customer|user)s? (sees?|would see|gets?|reads?) (an?|the) (old|stale)", re.I), "A customer sees an old list."),
       ("no web class touches the repository", re.compile(r"\bno web class (reaches|touches|uses|depends on|reads)\b", re.I), "No web class touches CustomerEntityRepository.")]
say(i > 0 and not any(rx.search(body) for _, rx, _ in BAD), "C4 README (MAY NOT left out): none of the three refused claims")
for n, rx, s in BAD: say(rx.search(body + "\n" + s + "\n"), f"C4 PLANT (README + '{s}'): refused")
SPOTS = ["JdbcTemplate INSERT", "EntityManager.persist", "changed inside a transaction"]
say(all(s in body for s in SPOTS) and "the owner sees an old list" in body, "C4 README names the three writes the rule does not see, and says 'the owner sees an old list'")
say(not all(s in body.replace(SPOTS[1], "") for s in SPOTS), "C4 PLANT (README without one of the three): refused")
b, ls = batch(U); say(b, "C5 " + ls[0].split(": ", 1)[1] + " · pre-registered first, on after/'s own test class")
def flip(rows): rows[7]["failures"] = "1"; rows[7]["rc"] = "1"; return rows
say(not batch(U, flip)[0], "C5 PLANT (one row red): refused"); say(not batch(U, lambda r: r[:-1])[0], "C5 PLANT (one row missing): refused")
print("CHK21 ALL GREEN" if ok else "CHK21 RED")
