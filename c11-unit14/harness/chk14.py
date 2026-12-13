#!/usr/bin/env python3
"""chk14.py UNITDIR — Course 11 unit 14's checker (chk13's form). Each check reads the shipped captures (.r-*.out, README.md, the harness and
exercise sources, the guard class in after/) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one
thing changed the way a wrong run would change it (must be red). Exit 0 only if every check is green on the real text AND red on its plant.
Values are read off the lines (per method, per counter, per database), never a verdict word or an exit alone."""
import glob, os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "p0", "harness", "pg", "exercise", "stale", "b1", "scan")}
REAL["readme"] = rd("README.md")
REAL["guard"] = rd("after/tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerQueryCountTest.java")
REAL["src"] = "\n".join(f"=== {os.path.relpath(f, u)}\n" + open(f, encoding="utf-8").read()
                        for f in sorted(glob.glob(os.path.join(u, "harness", "**", "*.java"), recursive=True) + glob.glob(os.path.join(u, "exercise", "**", "*.java"), recursive=True)))
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def has(rx, t): return re.search(rx, t, re.M) is not None
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found in {k}: {a[:70]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def subrx(T, k, rx, b):
    assert re.search(rx, T[k], re.M), f"plant anchor not found in {k}: {rx[:70]}"
    T = dict(T); T[k] = re.sub(rx, b, T[k], count=1, flags=re.M); return T
CAPS = ("tree", "p0", "harness", "pg", "exercise", "stale", "b1")
# ---- the tree: after/ = c11-tiffinbox, the diff of record = the shipped edit set, ONE test file, no main code, apply14 reproduces after/
def c_tree(T):
    t = T["tree"]
    return (has(r"^after/ = \.\./c11-tiffinbox byte for byte \(target/ excluded\): yes$", t)
            and has(r"^  the same bytes as harness/edit/u14-edit-set\.diff: yes$", t)
            and has(r"^  files: 1 · added lines \(\^\+\[\^\+\]\): \d+ · removed lines \(\^-\[\^-\]\): 0 · new files: 1$", t)
            and has(r"^  main code files in the diff \(src/main or a pom\.xml\): 0 · the new file: tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerQueryCountTest\.java$", t)
            and has(r"applied clean · the result = after/ byte for byte: yes · applied a second time: refused$", t)
            and has(r"^a unit 09 folder named by this unit's files: 0$", t))
# ---- S11.39 (a): the guard is a test class on the shared key: @TiffinBoxSpringTest + @Transactional only, no @Configuration / @Component
def c_guardconf(T):
    t = T["tree"]; gsrc = T["guard"]
    ann = re.findall(r"^@\w+", gsrc.split("class CustomerQueryCountTest")[0], re.M)
    return (has(r"annotation lines before 'class CustomerQueryCountTest': @TiffinBoxSpringTest @Transactional · @Configuration / @TestConfiguration / @Component lines: 0 ", t)
            and ann == ["@TiffinBoxSpringTest", "@Transactional"] and "Course 11, unit 14 (2026-12-13)" in gsrc)
# ---- S11.39 (b): harness classes outside com.tiffinbox, except the ONE labelled Ev14hPortTxTest; none carries a configuration annotation;
# 0 Ev14h* beans in the app's context (read from the run)
def c_harnesspkg(T):
    t = T["tree"]; h = T["harness"]
    return (has(r"^S11\.39 harness / exercise sources declaring package com\.tiffinbox or below: 1 \(labelled: harness/web/Ev14hPortTxTest\.java\) · configuration or component annotation lines in them \(@Configuration, @TestConfiguration, @Component\): 0$", t)
            and has(r"^harness files under after/ and \.\./c11-tiffinbox \(ev14h/, ev14x/, Ev14h\*\): 0$", t)
            and has(r"^EV14P beans whose class name starts with Ev14h in the app's context: 0$", h))
# ---- P0 counts: before 192 / 51, after 193 / 52, 0 F / 0 E, maven 0, Downloading from 0 (expectation printed before each run)
def c_p0counts(T):
    t = T["p0"]
    return (has(r"^p0-before: maven exit 0 · Downloading from 0$", t) and has(r"^p0-before: default-test 51 classes · 192 tests · 0 failures · 0 errors", t)
            and has(r"^p0-after: maven exit 0 · Downloading from 0$", t) and has(r"^p0-after: default-test 52 classes · 193 tests · 0 failures · 0 errors", t)
            and t.index("EXPECT p0-before") < t.index("p0-before: maven exit") and t.index("EXPECT p0-after") < t.index("p0-after: maven exit"))
# ---- the census: 15 contexts before AND after (+0: the guard shares the suite's full context); 16 = the +0 claim dead
def c_census(T):
    t = T["p0"]
    return all(g(rf"^{r}: census \(ContextCacheReport\): last line 'context cache: (\d+) contexts loaded'$", t) == "15" for r in ("p0-before", "p0-after", "p0-plant"))
# ---- EVENTS: each package run has its EVENTS line with 0 Testcontainers events and 0 pulls; a missing EVENTS line = the run is VOID
def c_events(T):
    t = T["p0"]
    return all(has(rf"^EVENTS {r} \(Testcontainers-labelled container events in the run's window, any session\): lines 0 · image pull events 0$", t) for r in ("p0-before", "p0-after", "p0-plant"))
# ---- the guard green in the suite and alone: prepareStatementCount 1, the counts masked (order-dependent), statistics off before
def c_guard(T):
    t = T["p0"]
    gl = r": U14 GUARD findAllByOrderByNameAsc · customers <n> · pause days <d> · prepareStatementCount 1 · queryExecutionCount 1 · statistics on before false$"
    return (has(r"^p0-after" + gl, t) and has(r"^p0-alone" + gl, t) and has(r"^p0-alone: default-test 1 classes · 1 tests · 0 failures · 0 errors", t)
            and not has(r"^p0-after: (FAILURE|ERROR) ", t) and not has(r"SHAPE-FAIL", t))
# ---- the plant: the guard the ONLY red, 'expected: 1L but was: <n+1>L', and the n read from the SAME run's guard line (customers + 1)
def c_plant(T):
    t = T["p0"]
    reds = re.findall(r"^p0-plant: (FAILURE|ERROR) (\S+): ", t, re.M)
    return (reds == [("FAILURE", "com.tiffinbox.web.CustomerQueryCountTest.everyCustomerAndHerPausesInOneStatement")]
            and has(r"^p0-plant: FAILURE com\.tiffinbox\.web\.CustomerQueryCountTest\.everyCustomerAndHerPausesInOneStatement: org\.opentest4j\.AssertionFailedError: expected: 1L but was: <n\+1>L$", t)
            and has(r"^p0-plant: the red's 'but was' = the same run's guard customers \+ 1 .*: yes · the red's prepareStatementCount = the same run's guard line's: yes$", t)
            and has(r"^p0-plant: maven exit 1 ", t) and has(r"^p0-plant: NO jar$", t))
# ---- the restore: statistics put back as found, asserted; red on its plant (statistics left ON after the guard)
def c_restore(T):
    t = T["p0"]
    return (has(r"^p0-restore: FAILURE com\.tiffinbox\.web\.CustomerQueryCountTest\.everyCustomerAndHerPausesInOneStatement: org\.opentest4j\.AssertionFailedError: \[Hibernate statistics put back as found\] expected: false but was: true$", t)
            and 'as("Hibernate statistics put back as found").isEqualTo(wasOn)' in T["guard"] and "stats.setStatisticsEnabled(wasOn);" in T["guard"])
# ---- J1: the jar md5 equal before x3 / after x3 (test sources never enter it)
def c_jar(T):
    t = T["p0"]
    ms = re.findall(r"^(?:p0-(?:before|after): jar md5|J1 (?:before|after) build [23]: maven exit 0 · Downloading from 0 · jar md5) ([0-9a-f]{32})$", t, re.M)
    return len(ms) == 6 and len(set(ms)) == 1
# ---- E14-C: each count credited to its COUNTER and its DATABASE: H2 and PostgreSQL, graph 1/1, findAll+getPauses 41/1, the red 41L on both
def c_counter(T):
    out = []
    for k, db, a, b in (("harness", r"H2 2\.5\.250 \(2026-08-29\)", "c1", "c2"), ("pg", r"PostgreSQL 18\.\d+", "p1", "p2")):
        t = T[k]
        out += [has(rf"^EV14C {a} findAllByOrderByNameAsc \(entity graph\) · database {db} · customers 40 · pause days 77 · prepareStatementCount 1 · queryExecutionCount 1$", t),
                has(rf"^EV14C {b} findAll \+ getPauses \(no graph, the PLANT\) · database {db} · customers 40 · pause days 77 · prepareStatementCount 41 · queryExecutionCount 1$", t),
                has(rf"^ROW ev14h\.\w+\.{b}PlantedNPlusOneRed FAILURE org\.opentest4j\.AssertionFailedError: expected: 1L but was: 41L$", t)]
    return all(out)
# ---- the database that answered: the PostgreSQL capture names PostgreSQL on every EV14C line, never H2 (and H2's never PostgreSQL)
def c_dbline(T):
    p = [l for l in T["pg"].splitlines() if l.startswith("EV14C ")]; h = [l for l in T["harness"].splitlines() if l.startswith("EV14C ")]
    return (len(p) == 2 and all("database PostgreSQL 18." in l and "H2" not in l for l in p)
            and len(h) == 2 and all("database H2 2.5.250" in l and "PostgreSQL" not in l for l in h))
# ---- the container: EVENTS by the run's own session (create 1 start 1 destroy 1, the local image), 0 left, 0 pulls, volumes as found
def c_pgevents(T):
    t = T["pg"]
    return (has(r"^EVENTS pg session <sid> \(shape uuid: 1\): create 1 start 1 die 1 destroy 1 · image postgres@sha256:77f585114c32…$", t)
            and has(r"^pg: docker ps -a by the session after: 0$", t)
            and has(r"^pg: image pull events in the window 0 · volumes at the end = at the start: yes$", t)
            and has(r"^pg: maven exit 1 \(p2 red on purpose\) · Downloading from 0 · sessions printed: 1$", t))
# ---- E14-R: rows 4 -> 5 -> 4, read
def c_rollback(T):
    t = T["harness"]
    return (has(r"^EV14 r1RollbackRemovesTheRow rows before the test's transaction: 4$", t) and has(r"^EV14 r1RollbackRemovesTheRow rows inside the test after save: 5$", t)
            and has(r"^EV14 r1RollbackRemovesTheRow rows after the test's rollback: 4$", t)
            and has(r"^EV14 r0Database H2 2\.5\.250 \(2026-08-29\) · TestTransaction\.isActive true · flaggedForRollback true$", t))
# ---- E14-F: no flush GREEN (Meera rows 1 = the UPDATE never sent); with flush Hibernate's ConstraintViolationException + H2's own code;
# the INSERT twin red AT save() with Spring's DataIntegrityViolationException
def c_flush(T):
    t = T["harness"]
    return (has(r"^EV14 f1RenameToATakenNameNoFlush renamed Ravi to Meera, no flush · Meera rows in the database now 1$", t)
            and has(r"^ROW ev14h\.Ev14DataTest\.f1RenameToATakenNameNoFlush green$", t)
            and has(r"^EV14 f2RenameToATakenNameFlush RED org\.hibernate\.exception\.ConstraintViolationException: ", t)
            and has(r"^EV14F the database's own code in f2's message \(read from the run, not typed\): \[23505-250\] · the exception class: org\.hibernate\.exception\.ConstraintViolationException$", t)
            and has(r"^EV14 f3InsertTwinNoFlush RED at save\(\), no flush: org\.springframework\.dao\.DataIntegrityViolationException: ", t))
# ---- E14-N: REQUIRES_NEW survives the rollback (5 -> 5) and the receipt CLEANS it (4, Survivor rows 0); a row left behind = red
def c_requiresnew(T):
    t = T["harness"]
    return (has(r"^EV14 n1RequiresNewSurvives rows inside the test after a REQUIRES_NEW insert: 5$", t) and has(r"^EV14 n1RequiresNewSurvives rows after the test's rollback: 5$", t)
            and has(r"^EV14 n1RequiresNewSurvives CLEANUP deleted 1 · rows after the cleanup: 4 · Survivor rows 0$", t)
            and has(r"^EV14 n2NextTestSeesNothingLeft Survivor rows 0$", t))
# ---- E14-P: RANDOM_PORT + @Transactional: 201, the row survives the test's rollback, cleaned to 0; the server class; the port masked
def c_port(T):
    t = T["harness"]
    return (has(r"^EV14P started web server org\.springframework\.boot\.tomcat\.TomcatWebServer · port shape <port>$", t)
            and has(r"^EV14P POST /customers over the socket: 201 · Port Kavya rows seen inside the test's transaction 1$", t)
            and has(r"^EV14P after the test's rollback: Port Kavya rows 1$", t) and has(r"^EV14P CLEANUP deleted 1 · Port Kavya rows after the cleanup 0$", t))
def c_unmasked(T):             # no port number, no session id left unmasked in any capture
    return not any(re.search(r"(127\.0\.0\.1|localhost):\d|port shape \d|session [0-9a-f]{8}-[0-9a-f]{4}-", T[k]) for k in CAPS)
# ---- E14-S: @Sql x4 as the lists the tests printed
def c_sql(T):
    t = T["harness"]
    return (has(r"^EV14S s1ClassOnly inside: \[Sql Class\]$", t) and has(r"^EV14S s2MethodOverride \(default OVERRIDE\) inside: \[Sql Method\]$", t)
            and has(r"^EV14S s3MethodMerge \(MERGE\) inside: \[Sql Class, Sql Method\]$", t) and len(re.findall(r"^EV14S s\d\w+ after the rollback: \[\]$", t, re.M)) == 3)
# ---- the exercise: 14 words; shipped NOT SOLVED (green on both); TWO accepted answers SOLVED; each near miss NOT SOLVED with its own reason
EX = {"shipped": r"\[taken: Meera\] green · \[free: Nobody\] green -> NOT SOLVED: green on the free name: the check cannot fail;",
      "solution": r"\[taken: Meera\] green · \[free: Nobody\] red-by-assertion AssertionError -> SOLVED",
      "also-solved-save-and-flush": r"\[taken: Meera\] green · \[free: Nobody\] red-by-assertion AssertionError -> SOLVED",
      "near-miss-flush-outside": r"\[taken: Meera\] red-by-error org\.hibernate\.exception\.ConstraintViolationException · \[free: Nobody\] green -> NOT SOLVED: red by ERROR on the taken name \(not asserted: red while the name is taken\); green on the free name: the check cannot fail;",
      "near-miss-save-and-flush-hibernate-type": r"\[taken: Meera\] red-by-assertion AssertionError · \[free: Nobody\] red-by-assertion AssertionError -> NOT SOLVED: red on the taken name \(AssertionError\);",
      "near-miss-clear-in-the-assertion": r"\[taken: Meera\] red-by-assertion AssertionError · \[free: Nobody\] red-by-assertion AssertionError -> NOT SOLVED: red on the taken name \(AssertionError\);",
      "near-miss-clear-no-flush": r"\[taken: Meera\] green · \[free: Nobody\] green -> NOT SOLVED: green on the free name: the check cannot fail;"}
def c_exercise(T):
    t = T["exercise"]
    if not has(r'^EXERCISE — exercise/check\.sh: "This test renames Ravi to Meera and passes\. Make it catch the taken name\." \(14 words by wc -w\)$', t): return False
    for n, rx in EX.items():
        if not has(rf"^{re.escape(n)} \(package ev14x\.\w+\) · {rx}$", t): return False
    return len(re.findall(r"-> SOLVED$", t, re.M)) == 2
# ---- RED-U14 #194: the flush-outside verdict said truly (red by ERROR while the name is taken, green on a free one), the old words refused
OLDWORDS = ("for ever", "catches nothing", "does not catch anything", "it catches nothing")
def c_flushtruly(T):
    t, r = T["exercise"], T["readme"]
    return (has(r"^near-miss-flush-outside .* -> NOT SOLVED: red by ERROR on the taken name \(not asserted: red while the name is taken\);", t)
            and not any(w in t or w in r for w in OLDWORDS))
def c_extype(T):               # the flush answer's red message is AssertJ's 'Expecting code to raise a throwable.' on the free name (read, not typed)
    t = T["exercise"]
    return (has(r"^\[free\] ev14x\.solution\.CustomerRenameTest\.renameRaviToATakenName FAILURE java\.lang\.AssertionError: Expecting code to raise a throwable\.", t)
            and has(r"^\[taken\] ev14x\.nearmisssaveandflushhibernatetype\.CustomerRenameTest\.renameRaviToATakenName FAILURE java\.lang\.AssertionError: .*org\.springframework\.dao\.DataIntegrityViolationException", t))
# ---- B1 full scope: 30 runs of 20 classes, green 30 / red 0, each run's guard line prepareStatementCount 1 and 1 context
def c_b1(T):
    t = T["b1"]
    return (has(r"^B1FULL tally: green 30 / red 0 of 30 · classes 20$", t) and has(r"^runs green with prepareStatementCount 1 and 1 context: 30$", t)
            and has(r"^record harness/b1full-record\.txt md5 [0-9a-f]{32} · runs listed 30$", t))
# ---- stale readers: the C7 U39 LIVE line and the C7 U30 pinned sentence held byte for byte
def c_stale(T):
    t = T["stale"]
    return (has(r"^C7 U39 LIVE \(C11-4, paid by title\) data-jpa-hibernate/scripts-and-decks/39-capstone-tiffinbox-on-postgres\.md:190 md5 db9e695f3f67… :: ", t)
            and has(r"^C7 U30 pinned sentence held byte for byte inside 30-n-plus-1-measured\.md:30: 1$", t) and has(r"^C7 U30 pinned sentence held byte for byte inside 30-n-plus-1-measured\.md:147: 1$", t)
            and has(r"^C11 U13 close \(this lesson by title\) .*:153 .*In the next lesson, The Persistence Layer\.", t))
# ---- no duration word anywhere shipped (captures + README)
DUR = re.compile(r"\b\d+([.,]\d+)? ?(ms|s|sec|secs|seconds?|minutes?|mins?)\b|\b(seconds|minutes|faster|slower|quicker)\b|Time elapsed", re.I)
def c_duration(T):
    return not any(DUR.search(T[k]) for k in CAPS + ("readme",))
# ---- every Maven run in the captures: Downloading from 0
def c_offline(T):
    ns = re.findall(r"Downloading from (\d+)", "\n".join(T[k] for k in CAPS))
    return len(ns) >= 12 and set(ns) == {"0"}
# ---- the README says the order-dependent count plainly and names the scope
def c_readme(T):
    r = T["readme"]
    return ("whatever the row count" in r and "**40 customers / 77 pause days** and **41 statements** belong to E14-C's LABELLED harness" in r
            and "NOT measured, NOT shown (carried): the JDBC-side count" in r and "Never voice the guard's customer count as a fixed number" in r)
# ---- the scan CLEAN, its plants HIT, the secrets gates (incl. PostgreSQL password) clean and refusing their plants
def c_scan(T):
    t = T["scan"]
    plants = re.findall(r"^plant(\d+) -> exit (\d)", t, re.M)
    return (has(r"^files scanned: \d+ · CLEAN ", t) and len(plants) == 11 and all((e == "0") == (n == "0") for n, e in plants)
            and has(r"^secrets gate pg-password .* lines hit 0 · CLEAN$", t) and has(r"^secrets gate pg-password PLANT .* -> REFUSED · the masked form POSTGRES_PASSWORD=<pw>: lines hit 0 -> passes$", t)
            and has(r"^  secrets14 exit 0$", t))
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "applied a second time: refused", "applied a second time: applied")),
    ("guard-not-configuration", c_guardconf, lambda T: sub(T, "guard", "@TiffinBoxSpringTest\n@Transactional\n", "@TiffinBoxSpringTest\n@Transactional\n@Configuration\n")),
    ("harness-outside-com.tiffinbox", c_harnesspkg, lambda T: subrx(T, "tree", r"declaring package com\.tiffinbox or below: 1 \(labelled: harness/web/Ev14hPortTxTest\.java\)", "declaring package com.tiffinbox or below: 2 (labelled: harness/web/Ev14hPortTxTest.java harness/ev14h/Ev14CounterTest.java)")),
    ("p0-counts", c_p0counts, lambda T: sub(T, "p0", "p0-after: default-test 52 classes · 193 tests · 0 failures", "p0-after: default-test 52 classes · 193 tests · 1 failures")),
    ("census-plus-0", c_census, lambda T: subrx(T, "p0", r"^p0-after: census \(ContextCacheReport\): last line 'context cache: 15", "p0-after: census (ContextCacheReport): last line 'context cache: 16")),
    ("events-or-void", c_events, lambda T: subrx(T, "p0", r"^EVENTS p0-after .*\n", "")),
    ("guard-green", c_guard, lambda T: subrx(T, "p0", r"^(p0-after: U14 GUARD .*prepareStatementCount )1", r"\g<1>2")),
    ("plant-red-same-run", c_plant, lambda T: sub(T, "p0", "the red's 'but was' = the same run's guard customers + 1 (one statement for the customers, one per customer for her pauses): yes", "the red's 'but was' = the same run's guard customers + 1 (one statement for the customers, one per customer for her pauses): no")),
    ("restore-asserted", c_restore, lambda T: sub(T, "guard", "            stats.setStatisticsEnabled(wasOn);\n", "")),
    ("jar-md5-x3", c_jar, lambda T: subrx(T, "p0", r"^(J1 after build 3: .* jar md5 )[0-9a-f]", r"\g<1>x")),
    ("counter-and-database", c_counter, lambda T: subrx(T, "pg", r"^(EV14C p2 .*) prepareStatementCount 41 · queryExecutionCount 1$", r"\1 prepareStatementCount 1 · queryExecutionCount 41")),
    ("database-line", c_dbline, lambda T: subrx(T, "pg", r"^(EV14C p1 .*)database PostgreSQL 18\.\d+", r"\1database H2 2.5.250 (2026-08-29)")),
    ("pg-events-or-void", c_pgevents, lambda T: subrx(T, "pg", r"^EVENTS pg session .*\n", "")),
    ("rollback-4-5-4", c_rollback, lambda T: sub(T, "harness", "r1RollbackRemovesTheRow rows after the test's rollback: 4", "r1RollbackRemovesTheRow rows after the test's rollback: 5")),
    ("flush", c_flush, lambda T: subrx(T, "harness", r"\[23505-250\]", "[23505-xxx]")),
    ("requires-new-cleaned", c_requiresnew, lambda T: sub(T, "harness", "rows after the cleanup: 4 · Survivor rows 0", "rows after the cleanup: 5 · Survivor rows 1")),
    ("port-row-cleaned", c_port, lambda T: sub(T, "harness", "Port Kavya rows after the cleanup 0", "Port Kavya rows after the cleanup 1")),
    ("port-masked", c_unmasked, lambda T: sub(T, "harness", "port shape <port>", "port shape 54321")),
    ("sql-x4", c_sql, lambda T: sub(T, "harness", "s3MethodMerge (MERGE) inside: [Sql Class, Sql Method]", "s3MethodMerge (MERGE) inside: [Sql Method]")),
    ("exercise", c_exercise, lambda T: subrx(T, "exercise", r"^(near-miss-flush-outside .*)-> NOT SOLVED:.*$", r"\1-> SOLVED")),
    ("flush-outside-said-truly", c_flushtruly, lambda T: sub(T, "exercise", "(not asserted: red while the name is taken)", "(not an assertion: red for ever, catches nothing)")),
    ("exercise-types-read", c_extype, lambda T: sub(T, "exercise", "Expecting code to raise a throwable.", "Expecting something else.", -1)),
    ("b1-full-scope", c_b1, lambda T: sub(T, "b1", "B1FULL tally: green 30 / red 0 of 30", "B1FULL tally: green 29 / red 1 of 30")),
    ("stale-readers", c_stale, lambda T: sub(T, "stale", "30-n-plus-1-measured.md:147: 1", "30-n-plus-1-measured.md:147: 0")),
    ("no-duration-word", c_duration, lambda T: dict(T, harness=T["harness"] + "\nthe harness took 3.2 s\n")),
    ("offline", c_offline, lambda T: sub(T, "pg", "Downloading from 0", "Downloading from 2")),
    ("readme-scope", c_readme, lambda T: sub(T, "readme", "whatever the row count", "with 36 customers", -1)),
    ("scan-secrets", c_scan, lambda T: subrx(T, "scan", r"^files scanned: (\d+) · CLEAN .*$", r"files scanned: \1 · HITS")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: real = fn(REAL)
    except Exception as e: real = False; print(f"  ({name}: {type(e).__name__} {e})")
    try: pl = fn(plant(REAL))
    except AssertionError as e: pl = None; print(f"  ({name}: {e})")
    except Exception: pl = False
    ok = real is True and pl is False
    bad += not ok
    print(f"{'PASS' if ok else 'FAIL'} {name}: real {'green' if real else 'RED'} · plant {'red' if pl is False else ('NOT PLANTED' if pl is None else 'GREEN (cannot fail)')}")
print(f"chk14: {len(CHECKS) - bad}/{len(CHECKS)} checks green on the real text and red on their own plant")
sys.exit(1 if bad else 0)
