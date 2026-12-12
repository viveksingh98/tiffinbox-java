#!/usr/bin/env python3
"""chk08.py UNITDIR — Course 11 unit 08's checker (unit 07's chk07.py form, its own checks). Each check reads the shipped captures (.r-*.out,
README.md) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong
run would change it (must be red). A check that cannot fail, or that cannot tell its plant from the real thing, fails this checker. Prints
one line per check; exit 0 only if every check is green on the real text AND red on its plant. Reads numbers, never a verdict word alone (the
exercise's verdicts are re-derived from the counts printed beside them). Plants named by the brief: the dev app class inside the scan (P0 read
on the measured plant run's lines); a wiring whose database line says H2; a missing EVENTS line (= void); a listener on 0.0.0.0 (built on the
captured text - nothing is ever bound to 0.0.0.0)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "p0", "wirings", "d1", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def has(rx, t): return re.search(rx, t, re.M) is not None
def ev(label, t, img):
    """the EVENTS line of a run (ev08.py), one image; None if the line (or the image) is missing = VOID"""
    line = g(rf"^EVENTS {re.escape(label)}: ((?!every|sessions|none)[^\n]+)$", t)
    if not line: return None
    m = re.search(rf"\b{img} containers (\d+) create=(\d+) start=(\d+) stop=(\d+) kill>=1 each: (yes|no) die=(\d+) destroy=(\d+)", line)
    if not m: return None
    n, c, s, st, k, d, de = m.groups()
    return {"n": int(n), "create": int(c), "start": int(s), "kill1": k == "yes", "die": int(d), "destroy": int(de)}
def tail_ok(label, t):
    return (has(rf"^EVENTS {re.escape(label)}: every container's kills before its die, its die before its destroy: yes · ", t)
            and has(rf"^EVENTS {re.escape(label)}: sessions 1 · left by session label after the run 0 · image pull events in the window 0$", t))
def pg1(label, t):
    p = ev(label, t, "postgres")
    return p is not None and p["n"] == 1 and p["create"] == p["start"] == p["die"] == p["destroy"] == 1 and p["kill1"] and tail_ok(label, t)
def sur(prefix, run, t):
    m = re.search(rf"^{re.escape(prefix)}: {run}: (\d+) classes · (\d+) tests · (\d+) failures · (\d+) errors · (\d+) skipped", t, re.M)
    return tuple(int(x) for x in m.groups()) if m else None
def win(label, t):
    return g(rf"^EVENTS {re.escape(label)} window \(label org\.testcontainers=true\): ([^\n]+)$", t)

def c_tree(T):
    t = T["tree"]
    return ((g(r"HEAD:c11-unit07/after ([0-9a-f]{40})", t) or "").startswith("5d25e1fe")
            and "after/ = ../c11-tiffinbox byte for byte (target/ excluded): yes" in t
            and "the same bytes as harness/edit/u08-edit-set.diff: yes" in t
            and has(r"^  main code files in the diff \(src/main or a pom\.xml\): 0$", t)
            and has(r"\(ev08h/, ev08x/, census/, Ev08\*\): 0$", t)
            and has(r"applied clean · the result = after/ byte for byte: yes · applied a second time: refused$", t))
def c_diff(T):
    t = T["tree"]
    return (has(r"^  files: 1 · added lines \(\^\+\[\^\+\]\): \d+ · removed lines \(\^-\[\^-\]\): 0 · new files: 1$", t)
            and has(r"^    tiffinbox-web/src/test/java/devtime/TestTiffinBoxApp\.java: \+\d+ -0 \(new file\)$", t)
            and has(r"^  in after/: the dev app's package line 'package devtime;' 1 · files under com/tiffinbox naming TestTiffinBoxApp 0 · annotation lines @ServiceConnection 1 · @TestConfiguration 1 · the dated Javadoc 'Course 11, unit 08' 1 · its install line 1$", t))
def census(label, t): return g(rf"^{re.escape(label)}: census bean counts \(count: classes\): ([^\n]+)$", t)
def c_p0(T):                 # package stays Docker-free with the dev app in the tree
    t = T["p0"]
    return (has(r"^p0: Docker reachable for the run: 1 ", t) and has(r"^p0: clean package -pl tiffinbox-web -am · maven exit 0$", t)
            and has(r"^p0: default-test: 51 classes · 192 tests · 0 failures · 0 errors · 0 skipped · report files naming TestTiffinBoxApp 0$", t)
            and win("p0", t) == "none · sessions 0 · left by those sessions 0 · image pull events in the window 0"
            and has(r"^p0: census lines naming devtime / TestTiffinBoxApp / DevContainers: 0$", t) and has(r"^p0: 'Downloading from' lines 0 · BUILD SUCCESS$", t)
            and census("p0", t) is not None and census("p0", t) == census("p0-ref", t) and has(r"^p0: the jar after this run: present$", t))
def c_ref(T):
    t = T["p0"]
    return (has(r"^p0-ref: default-test: 51 classes · 192 tests · 0 failures · 0 errors · 0 skipped", t)
            and win("p0-ref", t) == "none · sessions 0 · left by those sessions 0 · image pull events in the window 0")
def c_plant(T):              # the measured plant: the dev app inside com.tiffinbox.web -> containers during package, red, no jar
    t = T["p0"]; w = win("p0-plant", t) or ""; m = re.search(r"containers (\d+) create=(\d+) start=(\d+)", w)
    s = sur("p0-plant", "default-test", t)
    return (m is not None and int(m.group(2)) > 0 and int(m.group(3)) > 0 and "left by those sessions 0" in w
            and has(r"^p0-plant: clean package -pl tiffinbox-web -am · maven exit 1$", t) and s is not None and (s[2] + s[3]) > 0
            and has(r"^p0-plant: the jar after this run: NONE", t) and has(r"the plant's jar: none \(no jar", t))
def as_plant(t):             # P0's lines replaced by the measured plant run's (relabelled): the dev app class inside the scan
    pl = [l for l in t.splitlines() if l.startswith("p0-plant: ") or l.startswith("EVENTS p0-plant ")]
    keep = [l for l in t.splitlines() if not (l.startswith("p0: ") or l.startswith("EVENTS p0 "))]
    return "\n".join(keep + [l.replace("p0-plant", "p0", 1) for l in pl]) + "\n"
def c_j1(T):
    t = T["p0"]; ms = re.findall(r"^J1 (before|after): ([0-9a-f]{32}) ([0-9a-f]{32}) ([0-9a-f]{32})$", t, re.M)
    vals = {x for m in ms for x in m[1:]}
    return (len(ms) == 2 and len(vals) == 1 and next(iter(vals)).startswith("46a656e2") and "J1 the six md5s equal: yes" in t
            and len(re.findall(r"^J1 (before|after) build [23]: clean package -DskipTests · maven exit 0 · 'Downloading from' lines 0$", t, re.M)) == 4
            and has(r"^J1 BOOT-INF/lib: jars \d+ · lines naming devtools 0 · naming testcontainers 0 · jar entries naming devtime 0$", t)
            and "J1 cannot tell this edit apart" in t)
def c_b1(T):
    t = T["p0"]
    return has(r"^B1 [^\n]*compiled in p0: TestTiffinBoxApp\$DevContainers\.class TestTiffinBoxApp\.class · Surefire report files naming it: 0 · default-test classes 51 · no N = 30 run$", t)
def wl(lab, what, t): return g(rf"^{lab}: EV08W \[\w+\] (?:\(container running: (?:true|false)\) )?{what}([^\n]*)$", t)
def c_w1(T):                 # @ServiceConnection: PostgreSQL answers while the property still says H2
    t = T["wirings"]
    return (sur("w1", "container-tests", t) == (1, 1, 0, 0, 0) and has(r"^w1: [^\n]*the database: jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF \[pg-shape-ok\] · PostgreSQL$", t)
            and has(r"^w1: [^\n]*spring\.datasource\.url=jdbc:h2:mem:tiffinbox;DB_CLOSE_DELAY=-1$", t)
            and has(r"^w1: [^\n]*JdbcConnectionDetails beans 1 jdbcContainerConnectionDetailsForTest=\S+\$JdbcContainerConnectionDetails jdbcUrl=jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF \[pg-shape-ok\] · Flyway's DataSource jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF \[pg-shape-ok\] applied \d+$", t)
            and has(r"^w1: EV08C W1ServiceConnectionIT connectionDetails 2 ", t) and has(r'^w1: Flyway: Successfully applied \d+ migrations to schema "public"', t) and pg1("w1", t))
def c_w2(T):
    t = T["wirings"]
    return (sur("w2", "container-tests", t) == (1, 1, 0, 0, 0) and has(r"^w2: [^\n]*the database: jdbc:postgresql://localhost:<port>/\S+ \[pg-shape-ok\] · PostgreSQL$", t)
            and has(r"^w2: [^\n]*spring\.datasource\.url=jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF \[pg-shape-ok\]$", t)
            and has(r"^w2: [^\n]*JdbcConnectionDetails beans 1 jdbcConnectionDetails=\S*PropertiesJdbcConnectionDetails ", t) and has(r"^w2: EV08C W2DynamicPropertySourceIT connectionDetails 2 ", t) and pg1("w2", t))
def c_w3(T):                 # neither: green on H2, the container unused; + the check: red, but was "H2"
    t = T["wirings"]; p3 = ev("w3", t, "postgres"); p3c = ev("w3c", t, "postgres")
    return (sur("w3", "container-tests", t) == (1, 1, 0, 0, 0) and has(r"^w3: [^\n]*\(container running: true\) the database: jdbc:h2:mem:<uuid> \[h2-uuid-shape-ok\] · H2$", t)
            and has(r'^w3: the check\'s lines: expected "PostgreSQL" 0 · but was "H2" 0$', t) and p3 is not None and p3["start"] == 1 and tail_ok("w3", t)
            and sur("w3c", "container-tests", t) == (1, 1, 1, 0, 0) and has(r'^w3c: the check\'s lines: expected "PostgreSQL" [1-9]\d* · but was "H2" [1-9]\d*$', t)
            and p3c is not None and p3c["start"] == 1 and tail_ok("w3c", t))
C1 = [("CustomerAggregatesIT", 2, "flywayContainerConnectionDetailsForImportTestContainer.slice.SharedPostgres.postgres"),
      ("CustomerEntityRepositoryIT", 2, "jdbcContainerConnectionDetailsForImportTestContainer.slice.SharedPostgres.postgres"),
      ("ElasticsearchIT", 1, "elasticsearchContainerConnectionDetailsForTest"), ("MongoDatastoreIT", 1, "mongoContainerConnectionDetailsForTest"),
      ("RedisDatastoreIT", 1, "redisContainerConnectionDetailsForTest"), ("SessionsEverywhereIT", 3, "jdbcConnectionDetails=org.springframework.boot.jdbc.autoconfigure.PropertiesJdbcConnectionDetails")]
def c_c1(T):
    t = T["wirings"]; ok = sur("c1", "container-tests", t) == (6, 15, 0, 0, 0)
    for cls, n, name in C1:
        line = g(rf"^c1: EV08C {cls} connectionDetails (\d+ \{{[^\n]*\}})$", t) or ""
        ok &= line.startswith(f"{n} ") and name in line
    ok &= "redisContainerConnectionDetailsForTest" in (g(r"^c1: EV08C SessionsEverywhereIT ([^\n]*)$", t) or "")
    return bool(ok)
def c_d1(T):                 # the dev app: guard, the command needs the installs, bean container, 127.0.0.1:22170 only, UP, SIGTERM -> gone
    t = T["d1"]; mig = g(r"^  Flyway migrations in after/ \([^)]*\): (\d+)$", T["tree"])
    e = g(r"^EVENTS d1 \(session of the bean container, the whole window\): ([^\n]+)$", t) or ""
    return (has(r"^d1: guard: [^\n]*CLEAN$", t) and has(r"^d1: the seed holds com/tiffinbox: no$", t)
            and has(r"^d1: the Javadoc's command, no install first: maven exit [1-9]\d* · \[ERROR\] lines naming com\.tiffinbox:tiffinbox-core [1-9]", t)
            and has(r"^d1: -N install -DskipTests \(own repository clone\) · maven exit 0 · 'Downloading from' lines 0$", t)
            and has(r"^d1: -pl tiffinbox-core install -DskipTests · maven exit 0 · 'Downloading from' lines 0$", t)
            and has(r"^d1: Boot's 'Started' line seen: yes$", t) and has(r"^d1: Testcontainers sessions created in the window: 1 ", t)
            and has(r"^d1: listeners 22170-22179 \(lsof\): 127\.0\.0\.1:22170 $", t) and has(r"^d1: the app JVM's listening sockets: 1 · 127\.0\.0\.1:22170 $", t)
            and has(r'^d1: GET /actuator/health -> 200 · body \{"groups":\["liveness","readiness"\],"status":"UP"\}$', t)
            and has(r"^d1: maven \(spring-boot:test-run\) exit \d+ · its line: Process terminated with exit code: 143 · BUILD FAILURE$", t)
            and mig is not None and has(rf"^d1: Flyway's count read off its line: {mig}$", t)
            and e.startswith("create=1 destroy=1 die=1 start=1 · kill>=1: yes · after the SIGTERM: kill die destroy · image pull events 0")
            and has(r"^d1: after: docker ps -a by the session 0 · listeners 22170-22179 0$", t)
            and has(r"^d1: Boot's generated security password lines: 0 · the generated config-tree values in the log: 0 · 'Downloading from' lines 0$", t)
            and has(r"^d1: trap: containers by the session 0 · listeners 22170-22179 0 · the config tree gone$", t))
def c_d1_lines(T):           # Boot's start lines, durations masked; the container image by digest on 127.0.0.1
    t = T["d1"]
    return (has(r"^d1:   Container is started \(JDBC URL: jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF\)$", t)
            and has(r'^d1:   Successfully applied \d+ migrations to schema "public", now at version v\d+ \(execution time <masked>\)$', t)
            and has(r"^d1:   Tomcat started on port 22170 \(http\) with context path '/'$", t)
            and has(r"^d1:   Started TiffinBoxServer in <N> seconds \(process running for <N>\)$", t)
            and has(r"^d1: the container: 77f585114c32 · 127\.0\.0\.1:<port>->5432/tcp$", t))
def verdict(line):
    m = re.search(r"maven exit (\d+) · the check present (\d+) · tests (\d+) · failures (\d+) · errors (\d+) · the database that answered (\w+) · but was \"H2\" lines (\d+) · postgres starts by the run's session (\d+) · left (\d+) · pulls (\d+) · (.+)$", line)
    if not m: return None, None
    rc, chk, nt, nf, ne, db, bw, st, left, pulls, word = m.groups()
    if chk == "0": v = "REFUSED (the check is missing"
    elif nf != "0" or ne != "0" or nt == "0": v = "NOT SOLVED (red)"
    elif db != "PostgreSQL": v = "REFUSED ("
    elif st != "1": v = "REFUSED ("
    else: v = "SOLVED"
    return v, word
def c_exercise(T):
    t = T["exercise"]; q = g(r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\"", t) or ""; s = g(r"^the solution, in one sentence: \"([^\"]+)\"", t) or ""
    ok = q == "This test is green on the wrong database. Make the check catch it, then fix it." and len(q.split()) <= 16 and 0 < len(s.split()) <= 25
    want = {"broken": ("REFUSED (the check is missing", "H2"), "step1": ("NOT SOLVED (red)", "H2"), "solution": ("SOLVED", "PostgreSQL"),
            "alt-dynamic": ("SOLVED", "PostgreSQL"), "near-miss-delete": ("REFUSED (the check is missing", "PostgreSQL"), "near-miss-mode": ("NOT SOLVED (red)", "H2")}
    for lab, (v, db) in want.items():
        line = g(rf"^{lab}: (maven exit [^\n]+)$", t) or ""; dv, word = verdict(line)
        ok &= dv is not None and word.startswith(dv) and dv == v and f"the database that answered {db} " in line and " · left 0 · pulls 0 · " in line
    ok &= has(r"^this run's sessions, all removed: left 0$", t)
    return bool(ok)
def all_caps(T): return "\n".join(T[k] for k in ("tree", "p0", "wirings", "d1", "exercise", "stale"))
def c_masks(T):
    t = all_caps(T)
    return not (re.search(r"localhost:\d|127\.0\.0\.1:(?!22170\b)\d|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|\d+(\.\d+)? ?(ms|seconds?|secs?|minutes?|min)\b|Time elapsed: \d|execution time \d|Total time|Finished at|PT\d|\d{2}:\d{2}:\d{2}", t)
                or "<HOME>" in t or "/Users/" in t)
def c_offline(T):
    t = all_caps(T)
    return (not re.search(r"'Downloading from' lines [1-9]|lines 'Downloading from' in them: [1-9]|image pull events (in the window )?[1-9]|pulls [1-9]", t)
            and len(re.findall(r"'Downloading from' lines 0", t)) >= 10)
def c_left(T):
    t = all_caps(T)
    return (not re.search(r"left by session label after the run [1-9]|left by those sessions [1-9]|· left [1-9]", t)
            and len(re.findall(r"left by session label after the run 0", t)) >= 5 and len(re.findall(r" · left 0 · pulls 0 · ", t)) == 6)
def c_stale(T):
    t = T["stale"]; nm = g(r"names C1 printed on the changed anchor \(this receipt's \.r-wirings\.out\): ([^\n]*)$", t) or ""
    u7 = g(r"^   c11-unit07/README\.md: ([^\n]*)$", t) or ""
    return (has(r"^-- 1\. [^\n]*\n   none$", t) and nm.strip() != "" and set(u7.split()) <= set(nm.split()) and len(u7.split()) == 2
            and "Course 5 U17: Docker Compose for Development" in t and "Course 7 U39: Capstone: TiffinBox on Postgres" in t and "Course 8 U07: Testing the JDBC Layer" in t
            and has(r"lines holding Course 8's sentence on the database that answered \(grep -F\): 1 · lines teaching the neither-trap [^\n]*: 1$", t))
def c_scan(T):
    t = T["scan"]
    m = re.search(r"^files scanned: (\d+) · CLEAN \(0 generated", t, re.M)
    return (m is not None and int(m.group(1)) >= 20 and len(re.findall(r"^plant(?:[1-9]|10) -> exit 1 · HIT ", t, re.M)) == 10 and has(r"^plant0 -> exit 0 · files scanned: 1 · CLEAN", t)
            and len(re.findall(r"-> REFUSED", t)) == 4 and len(re.findall(r"lines hit 0 -> passes", t)) == 2 and has(r"^  secrets08 exit 0$", t))
def c_readme(T):
    t = T["readme"]
    return ("**NOT MEASURED**" in t and "@RestartScope" in t and "cannot tell this edit apart" in t and "*Testing the JDBC Layer*" in t
            and "one Jdbc connection-details bean per wiring (two counting Flyway's)" in t and "The property still says H2. The test talks to PostgreSQL." in t
            and "MODE=PostgreSQL" in t and "no jar" in t)
def sub(k, rx, rep, n=1):
    def f(T):
        T2 = dict(T); new, c = re.subn(rx, rep, T2[k], count=n, flags=re.M)
        assert c, f"plant pattern not found in {k}: {rx}"
        T2[k] = new; return T2
    return f
def fn_plant(k, f):
    def p(T): T2 = dict(T); T2[k] = f(T2[k]); return T2
    return p
CHECKS = [
 ("tree: before = 5d25e1fe…, after/ = c11-tiffinbox, the diff re-made = the filed edit set, apply08 = after/ and refused twice, 0 main / 0 harness files", c_tree, sub("tree", r"the same bytes as harness/edit/u08-edit-set\.diff: yes", "the same bytes as harness/edit/u08-edit-set.diff: no")),
 ("diff: 1 new file in package devtime, outside com.tiffinbox; @ServiceConnection, the dated Javadoc, its install line", c_diff, sub("tree", r"files under com/tiffinbox naming TestTiffinBoxApp 0", "files under com/tiffinbox naming TestTiffinBoxApp 1")),
 ("P0: package with the dev app - 192 / 51 green, 0 Testcontainers events, census = the reference, the jar", c_p0, fn_plant("p0", as_plant)),
 ("P0: the EVENTS line missing = VOID (S11.29)", c_p0, sub("p0", r"^EVENTS p0 window[^\n]*\n", "")),
 ("P0: the census's bean counts moved against the reference", c_p0, sub("p0", r"^(p0: census bean counts \(count: classes\): )(\d+)", lambda m: m.group(1) + str(int(m.group(2)) + 2))),
 ("P0 reference: before, 192 / 51, 0 events", c_ref, sub("p0", r"^(EVENTS p0-ref window \(label org\.testcontainers=true\): )none", r"\g<1>containers 1 create=1 start=1 kill>=1 each: yes die=1 destroy=1")),
 ("P0 plant (measured): the dev app in com.tiffinbox.web - containers during package, red, maven 1, no jar", c_plant, sub("p0", r"^(EVENTS p0-plant window \(label org\.testcontainers=true\): )[^·]*", r"\g<1>none ")),
 ("J1: the jar md5 equal x6, 46a656e2…, no devtools / testcontainers / devtime in it; said it cannot tell", c_j1, sub("p0", r"^(J1 after: [0-9a-f]{32} [0-9a-f]{32} )[0-9a-f]{32}$", r"\g<1>" + "1" * 32)),
 ("B1: empty - TestTiffinBoxApp compiled, no report file, 51 classes", c_b1, sub("p0", r"Surefire report files naming it: 0", "Surefire report files naming it: 1")),
 ("W1 @ServiceConnection: PostgreSQL answers, the property still H2's, the container's details bean, 1 start", c_w1, sub("wirings", r"^(w1: [^\n]*the database: )jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF \[pg-shape-ok\] · PostgreSQL$", r"\g<1>jdbc:h2:mem:<uuid> [h2-uuid-shape-ok] · H2")),
 ("W1: the EVENTS line missing = VOID (S11.29)", c_w1, sub("wirings", r"^EVENTS w1: (?!every|sessions)[^\n]*\n", "")),
 ("W2 @DynamicPropertySource: the property = the container's URL, the properties details bean", c_w2, sub("wirings", r"^(w2: [^\n]*spring\.datasource\.url=)jdbc:postgresql://localhost:<port>/test\?loggerLevel=OFF \[pg-shape-ok\]$", r"\g<1>jdbc:h2:mem:tiffinbox;DB_CLOSE_DELAY=-1")),
 ("W3 neither: green on H2 with the container unused; W3 + the check red (S11.31's plant)", c_w3, sub("wirings", r"^(w3c: container-tests: 1 classes · 1 tests · )1 failures", r"\g<1>0 failures")),
 ("C1: the six ITs' ConnectionDetails beans 2, 2, 1, 1, 1, 3, the PostgreSQL ITs' names after unit 07", c_c1, sub("wirings", r"ForImportTestContainer\.slice\.SharedPostgres\.postgres", "ForTest", 0)),
 ("D1: the dev app - guard, installs needed, 127.0.0.1:22170 only, UP, SIGTERM -> gone, 0 left", c_d1, sub("d1", r"^(d1: listeners 22170-22179 \(lsof\): )127\.0\.0\.1:22170 $", r"\g<1>*:22170 ")),
 ("D1: a listener on 0.0.0.0 (the app JVM's own sockets)", c_d1, sub("d1", r"^(d1: the app JVM's listening sockets: 1 · )127\.0\.0\.1:22170 $", r"\g<1>0.0.0.0:22170 ")),
 ("D1: the EVENTS line missing = VOID", c_d1, sub("d1", r"^EVENTS d1 [^\n]*\n", "")),
 ("D1: Boot's start lines, durations masked; the image by digest on 127.0.0.1", c_d1_lines, sub("d1", r"in <N> seconds", "in 4.2 seconds")),
 ("X1: Q = the ruling's 16 words; verdicts re-derived from the counts; both wirings SOLVED; near misses refused by name", c_exercise, sub("exercise", r"^(solution: [^\n]*the database that answered )PostgreSQL", r"\g<1>H2")),
 ("X1: a near miss whose word says SOLVED", c_exercise, sub("exercise", r"^(near-miss-delete: [^\n]*· )REFUSED \(the check is missing: green proves nothing\)$", r"\1SOLVED")),
 ("masks: no port / session / duration / clock time unmasked", c_masks, sub("wirings", r"localhost:<port>", "localhost:33130")),
 ("offline: 0 'Downloading from', 0 image pulls", c_offline, sub("wirings", r"image pull events in the window 0$", "image pull events in the window 1")),
 ("left: every run left 0 by its own session", c_left, sub("wirings", r"left by session label after the run 0", "left by session label after the run 1")),
 ("stale: nothing names the dev app before; unit 07's names = C1's; the three titles; Course 8's two lines", c_stale, sub("stale", r"^   Course 8 U07: [^\n]*\n", "")),
 ("scan + secrets: CLEAN, each plant HIT, the control clean, the four gate plants refused", c_scan, sub("scan", r"^(files scanned: \d+ · )CLEAN \(0 generated[^\n]*", r"\g<1>HITS")),
 ("README: @RestartScope NOT MEASURED, J1 cannot tell, the call-back, the voicing note, the hook", c_readme, sub("readme", r"\*\*NOT MEASURED\*\*", "measured")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: real = fn(REAL)
    except Exception as e: real = False; print(f"  (real raised {type(e).__name__}: {e})")
    try: red = not fn(plant(REAL))
    except AssertionError as e: red = False; print(f"  (plant could not be made: {e})")
    ok = real and red; bad += not ok
    print(f"{'✓' if ok else '✗'} {name} · real {'green' if real else 'RED'} · plant {'red' if red else 'GREEN (cannot fail)'}")
print(f"chk08: {len(CHECKS)} checks · {len(CHECKS) - bad} green with their plant red · {bad} failing")
sys.exit(1 if bad else 0)
