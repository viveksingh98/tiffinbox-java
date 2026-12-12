#!/usr/bin/env python3
"""chk07.py UNITDIR — Course 11 unit 07's checker (unit 06's chk06.py, its own checks). Each check reads the shipped captures (.r-*.out,
README.md) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong
run would change it (must be red). A check that cannot fail, or that cannot tell its plant from the real thing, fails this checker. Prints
one line per check; exit 0 only if every check is green on the real text AND red on its plant. Reads numbers, never a verdict word alone (the
exercise's SOLVED is re-derived from the counts printed beside it). Plants named by the brief: the two ITs get TWO containers; the
fingerprints differ; the EVENTS line is missing (= void); the first try (no @ServiceConnection: the slice falls back to H2) caught by the
database line AND by the assertion."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "verify", "orders", "shapes", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def ev(label, t, img):
    """the EVENTS line of a run, one image: dict of counts + kill>=1 each; None if the line (or the image) is missing = VOID"""
    line = g(rf"^EVENTS {re.escape(label)}: ((?!every|sessions|none)[^\n]+)$", t)
    if not line: return None
    m = re.search(rf"\b{img} containers (\d+) create=(\d+) start=(\d+) stop=(\d+) kill>=1 each: (yes|no) die=(\d+) destroy=(\d+)", line)
    if not m: return None
    n, c, s, st, k, d, de = m.groups()
    return {"n": int(n), "create": int(c), "start": int(s), "stop": int(st), "kill1": k == "yes", "die": int(d), "destroy": int(de)}
def starts(label, t):
    line = g(rf"^EVENTS {re.escape(label)}: ((?!every|sessions|none)[^\n]+)$", t)
    return sum(int(x) for x in re.findall(r" start=(\d+)", line)) if line else None
def tail_ok(label, t, shared=True):
    who = "the shared PostgreSQL \\(its id, compared before any mask\\)" if shared else "a postgres container"
    return (re.search(rf"^EVENTS {re.escape(label)}: every container's kills before its die, its die before its destroy: yes · every container with more than one kill is {who}: yes$", t, re.M) is not None
            and re.search(rf"^EVENTS {re.escape(label)}: sessions 1 · left by session label after the run 0 · image pull events in the window 0$", t, re.M) is not None)
def sur(prefix, run, t):
    m = re.search(rf"^{re.escape(prefix)}: {run}: (\d+) classes · (\d+) tests · (\d+) failures · (\d+) errors · (\d+) skipped$", t, re.M)
    return tuple(int(x) for x in m.groups()) if m else None

def c_tree(T):
    t = T["tree"]
    return ((g(r"HEAD:c11-unit04/after ([0-9a-f]{40})", t) or "").startswith("da8f0b15")
            and "after/ = ../c11-tiffinbox byte for byte (target/ excluded): yes" in t
            and "the same bytes as harness/edit/u07-edit-set.diff: yes" in t
            and re.search(r"^  main code files in the diff \(src/main or a pom\.xml\): 0$", t, re.M) is not None
            and re.search(r"\(ev07h/, ev07x/, Ev07Census\*, PostgresBase\*\): 0$", t, re.M) is not None
            and re.search(r"applied clean · the result = after/ byte for byte: yes · applied a second time: refused$", t, re.M) is not None)
def c_diff(T):
    t = T["tree"]
    return (re.search(r"^  files: 3 · added lines \(\^\+\[\^\+\]\): (\d+) · removed lines \(\^-\[\^-\]\): (\d+) · new files: 1$", t, re.M) is not None
            and re.search(r"^    tiffinbox-web/src/test/java/slice/SharedPostgres\.java: \+\d+ -0 \(new file\)$", t, re.M) is not None
            and re.search(r"^  in after/: @Container on SharedPostgres 0 · @ServiceConnection on SharedPostgres 1 · @ImportTestcontainers\(SharedPostgres\.class\) 2 classes · the S11\.31 assertion in CustomerAggregatesIT 1$", t, re.M) is not None)
def c_s1_before(T):          # before: 6 starts, PostgreSQL 2 (one per IT)
    t = T["verify"]; p = ev("verify-before", t, "postgres")
    return p is not None and p["n"] == 2 and p["start"] == 2 and starts("verify-before", t) == 6 and tail_ok("verify-before", t, False)
def c_s1_after(T):           # after: 5 starts, ONE PostgreSQL for the two ITs
    t = T["verify"]; p = ev("verify-after", t, "postgres")
    return (p is not None and p["n"] == 1 and p["create"] == p["start"] == p["die"] == p["destroy"] == 1 and p["kill1"]
            and starts("verify-after", t) == 5 and tail_ok("verify-after", t, False))
def c_s1_counts(T):          # package numbers do not move; the container-tests numbers equal before / after; witness 15 / 6
    t = T["verify"]; ok = True
    for tr in ("before", "after"):
        ok &= re.search(rf"^S1 {tr}: clean verify -pl tiffinbox-web -am · maven exit 0 · 'Downloading from' lines 0$", t, re.M) is not None
        ok &= sur(f"S1 {tr}", "default-test", t) == (51, 192, 0, 0, 0) and sur(f"S1 {tr}", "container-tests", t) == (6, 15, 0, 0, 0)
        ok &= f"S1 {tr}: witness, default-test's last: context cache: 15 contexts loaded in this test JVM, 15 held" in t
        ok &= f"S1 {tr}: witness, container-tests' last: context cache: 6 contexts loaded in this test JVM, 6 held" in t
    return bool(ok)
def c_j1(T):
    t = T["verify"]; ms = re.findall(r"^J1 (before|after): ([0-9a-f]{32}) ([0-9a-f]{32}) ([0-9a-f]{32})$", t, re.M)
    vals = {x for m in ms for x in m[1:]}
    return (len(ms) == 2 and len(vals) == 1 and next(iter(vals)).startswith("46a656e2") and "J1 the six md5s equal: yes" in t
            and len(re.findall(r"^J1 (before|after) build [23]: maven exit 0 · 'Downloading from' lines 0$", t, re.M)) == 4)
def c_orders(T):             # S1b: both orders the same counts; 5 starts, postgres 1; 6 contexts; the data each class sees
    t = T["orders"]; ok = True
    for o in ("alphabetical", "reversealphabetical"):
        p = ev(f"orders-{o}", t, "postgres")
        ok &= p is not None and p["n"] == 1 and p["start"] == 1 and starts(f"orders-{o}", t) == 5 and tail_ok(f"orders-{o}", t)
        ok &= sur(f"S1b {o}", "container-tests", t) == (6, 15, 0, 0, 0) and f"S1b {o}: maven exit 0" in t
        ok &= f"S1b {o}: witness, the last: context cache: 6 contexts loaded in this test JVM, 6 held" in t
        ok &= re.search(rf"^S2 {o}: data: CustomerAggregatesIT test 1 customers 5 · Kavya 1\|test 2 customers 5 · Kavya 1 · CustomerEntityRepositoryIT customers \d+$", t, re.M) is not None
    return bool(ok)
def c_s2_one(T):             # one container, two classes: fingerprints equal, bindings equal, one distinct fingerprint, both orders
    t = T["orders"]
    return all(re.search(rf"^S2 {o}: the two PostgreSQL ITs' SharedPostgres fingerprints \(first 4 hex, compared before any mask\): both 4 hex yes · equal yes · distinct non-null fingerprints across the six classes 1$", t, re.M)
               and re.search(rf"^S2 {o}: the two ITs' printed bindings \(IT BINDINGS, compared before masking\): equal yes · ", t, re.M)
               for o in ("alphabetical", "reversealphabetical"))
def c_s2_db(T):              # S11.31: the database printed is PostgreSQL in both ITs, both orders, AND the assertion never failed
    t = T["orders"]
    return all(re.search(rf"^S2 {o}: the database each answered: CustomerEntityRepositoryIT jdbc:postgresql://localhost:<port>/\S+ · PostgreSQL [0-9.]+ · CustomerAggregatesIT jdbc:postgresql://localhost:<port>/\S+ · PostgreSQL [0-9.]+$", t, re.M)
               and re.search(rf"^S2 {o}: the assertion line \(S11\.31\) failed: 0$", t, re.M) for o in ("alphabetical", "reversealphabetical"))
def c_s2_beans(T):           # the census: 106 / 89 (proposed rows), the ConnectionDetails names of the imported container
    t = T["orders"]
    return all(re.search(rf"^S2 {o}: CustomerEntityRepositoryIT · beans 106 · connectionDetails \[flywayContainerConnectionDetailsForImportTestContainer\.slice\.SharedPostgres\.postgres, jdbcContainerConnectionDetailsForImportTestContainer\.slice\.SharedPostgres\.postgres\] · ", t, re.M)
               and re.search(rf"^S2 {o}: CustomerAggregatesIT · beans 89 · ", t, re.M) for o in ("alphabetical", "reversealphabetical"))
def c_t1(T):                 # the stale trap: A green, B red on the refusal line, the refused port = A's container's, 2 containers, Hikari cut
    t = T["shapes"]; p = ev("t1", t, "postgres")
    return (re.search(r"^T1: per class \(tests/failures/errors\): StaleAIT 1/0/0, StaleBIT 1/0/1$", t.replace("T1: container-tests per class", "T1: per class"), re.M) is not None
            and re.search(r"^T1: StaleBIT: Caused by: org\.postgresql\.util\.PSQLException: Connection to localhost:<port> refused\.", t, re.M) is not None
            and "T1: the refused port = StaleAIT's container's mapped port (compared before masking): yes · its plant (port + 1): no" in t
            and "T1: witness, the last: context cache: 1 contexts loaded in this test JVM" in t
            and p is not None and p["n"] == 2 and p["start"] == 2 and "request timed out after" not in t.replace("'request timed out after <n>ms' line: CUT", ""))
def c_single(T):
    t = T["shapes"]; p = ev("single", t, "postgres")
    return ("SINGLE: maven exit 0" in t and "SINGLE: the two classes' container (first 4 hex, compared before any mask): equal yes · SingleAIT PostgreSQL SingleBIT PostgreSQL" in t
            and p is not None and p["n"] == 1 and p["start"] == 1)
def c_cfg(T):
    t = T["shapes"]; p = ev("cfg", t, "postgres")
    return ("CFG: maven exit 0" in t and "CFG: the two classes' containers (first 4 hex, compared before any mask): equal no · " in t
            and "CFG: witness, the last: context cache: 2 contexts loaded in this test JVM, 2 held" in t and p is not None and p["n"] == 2 and p["start"] == 2)
def c_first(T):              # the first try: H2 answered, the assertion failed twice, the container started and nobody used it
    t = T["shapes"]; p = ev("first", t, "postgres"); n = g(r"^FIRST: the assertion's failure lines \(expected: \"PostgreSQL\"\): (\d+) ", t)
    return (re.search(r"^FIRST: lines removed from the copy's SharedPostgres\.java: 1 \(@ServiceConnection\)$", t, re.M) is not None
            and re.search(r"^FIRST: maven exit [1-9]\d*$", t, re.M) is not None
            and re.search(r"^FIRST: the database each test printed: jdbc:h2:mem:<uuid> · H2 [0-9.]+[^|]*$", t, re.M) is not None
            and n is not None and int(n) > 0 and p is not None and p["start"] == 1)
def c_fail(T):               # F1-F3: the exception classes, never a pull, the daemon-less run made no container
    t = T["shapes"]
    return (re.search(r"^F1 wrongWait: org\.testcontainers\.containers\.ContainerLaunchException: Container startup failed for image postgres@sha256:77f5… · the 'Timed out waiting for log output matching' line: CUT by name \(in the raw log: yes\)$", t, re.M) is not None
            and 'F2 imageAbsent: com.github.dockerjava.api.exception.NotFoundException: Status 404: {"message":"No such image: c11ev07.invalid/absent:never"}' in t
            and re.search(r"^F3: 'Could not find a valid Docker environment' lines: [1-9]\d* · the line 'Could not find a valid Docker environment\. Please check configuration\.': yes$", t, re.M) is not None
            and re.search(r"^F3: 'Failed to load ApplicationContext' lines: [1-9]\d* · the census: EV07CENSUS CustomerAggregatesIT no context$", t, re.M) is not None
            and "Timed out waiting for log output matching '" not in t)
def verdict(line):
    m = re.search(r"maven exit (\d+) · classes (\d+) · tests (\d+) · failures (\d+) · errors (\d+) · refusal lines (\d+) · postgres starts by the run's session (\d+) · left (\d+) · pulls (\d+) · (.*)$", line or "")
    if not m: return None
    _, nc, nt, nf, ne, rf, st, left, pulls, word = m.groups(); nc, nt, nf, ne, st = int(nc), int(nt), int(nf), int(ne), int(st)
    d = "NOT SOLVED" if (nf or ne or not nt) else ("REFUSED-2" if st > 1 else ("REFUSED-class" if nc < 2 else ("SOLVED" if st == 1 else "NOT SOLVED")))
    w = "SOLVED" if word == "SOLVED" else ("NOT SOLVED" if word.startswith("NOT SOLVED") else ("REFUSED-2" if "a second container" in word else ("REFUSED-class" if "a test class removed" in word else "?")))
    return d if d == w and left == "0" and pulls == "0" else "MISMATCH"
def c_exercise(T):
    t = T["exercise"]; q = g(r'^EXERCISE — exercise/check\.sh: "([^"]+)"', t) or ""; s = g(r'^the solution, in one sentence: "([^"]+)"$', t) or ""
    br = g(r"^(broken: .*)$", t)
    return (0 < len(q.split()) <= 16 and 0 < len(s.split()) <= 25
            and verdict(br) == "NOT SOLVED" and re.search(r"refusal lines [1-9]\d* · postgres starts by the run's session 2 ", br or "") is not None
            and verdict(g(r"^(solution: .*)$", t)) == "SOLVED" and verdict(g(r"^(near-miss-own: .*)$", t)) == "REFUSED-2"
            and verdict(g(r"^(near-miss-delete: .*)$", t)) == "REFUSED-class")
MASK_BAD = [r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", r"(?<!sha256:)\b[0-9a-f]{64}\b", r"localhost:\d+", r"127\.0\.0\.1:\d{2,}",
            r"\bmapped \d+", r"ctx@[0-9a-f]+", r"MergedContextConfiguration@[0-9a-f]+", r"\d{4}-\d\d-\d\d[ T]\d\d:\d\d:\d\d", r"Time elapsed: \d",
            r"\b\d+ ?(?:ms|s|sec|secs|seconds?|minutes?)\b", r"\bPT\d", r"\bUp \d", r"tcSession", r"sharedFp"]
def c_masks(T):              # nothing run-varying or duration-shaped left unmasked in a capture / the README
    return not any(re.search(rx, T[k]) for rx in MASK_BAD for k in ("verify", "orders", "shapes", "exercise", "readme"))
def c_offline(T):
    t = T["verify"] + T["orders"] + T["shapes"] + T["exercise"]
    return (not re.search(r"'Downloading from' lines [1-9]", t) and re.search(r"lines 'Downloading from' in them: 0$", T["exercise"], re.M) is not None
            and not re.search(r"image pull events in the window [1-9]", t) and len(re.findall(r"image pull events in the window 0$", t, re.M)) >= 10
            and len(re.findall(r" · pulls 0 · ", T["exercise"])) == 4)
def c_left(T):               # every run left 0 by its own session; nothing else removed
    t = T["verify"] + T["orders"] + T["shapes"]
    return (not re.search(r"left by session label after the run [1-9]", t) and re.search(r"^this run's sessions, all removed: left 0 of [1-9]\d* sessions$", T["exercise"], re.M) is not None)
def c_b1(T):                 # the filed S11.5 batch, read by command (not re-run): 30 of 30 as expected
    return re.search(r"· runs 30 · as expected \([^)]*\) 30 · the shared container's kill events: 2 in \d+ runs, 1 in \d+ runs$", T["tree"], re.M) is not None
def c_stale(T):
    t = T["stale"]
    return (re.search(r"^   _builders/s1105\.py:\d+$", t, re.M) and re.search(r"^   _builders/s1106\.py:\d+$", t, re.M)
            and "Course 7 U39: Capstone: TiffinBox on Postgres" in t and "Course 8 U07: Testing the JDBC Layer" in t
            and "Course 8 U27: Capstone: TiffinBox, Cached and Searchable" in t) is not None and bool(re.search(r"^   _builders/s1105\.py:\d+$", t, re.M))
def c_scan(T):
    t = T["scan"]
    pl = re.findall(r"^plant(\d+) -> exit (\d+) · (\S+)", t, re.M)
    return (re.search(r"^files scanned: \d+ · CLEAN ", t, re.M) is not None and len(pl) == 11
            and all((e == "1" and h == "HIT") if n != "0" else (e == "0" and h == "files") for n, e, h in pl)
            and re.search(r"^  secrets07 exit 0$", t, re.M) is not None
            and re.search(r"pg-password PLANT .*-> REFUSED · the masked form POSTGRES_PASSWORD=<pw>: lines hit 0 -> passes$", t, re.M) is not None)
def c_readme(T):             # the hook only beside T1's measured refusal; the kill count never voiced as always; the timings not measured
    r = T["readme"]; hook = "Two test classes, one cached context, and the second one cannot reach its database." in r
    return (hook == ("T1: the refused port = StaleAIT's container's mapped port (compared before masking): yes" in T["shapes"])
            and "cause argued, not measured" in r and not re.search(r"\b(always|every run)\b[^\n]*\bkill", r) and "the timings are not measured" in r)

def sub(k, a, b, n=1):
    def f(T):
        U = dict(T); assert re.search(a, U[k], re.M), f"plant anchor missing in {k}: {a!r}"
        U[k] = re.sub(a, b, U[k], count=n, flags=re.M); return U
    return f
def both(*fs):
    def f(T):
        for x in fs: T = x(T)
        return T
    return f
CHECKS = [
 ("tree: before = da8f0b15…, after/ = c11-tiffinbox, the diff re-made = the filed edit set, apply07 = after/, 0 main / 0 harness files", c_tree, sub("tree", r"the same bytes as harness/edit/u07-edit-set\.diff: yes", "the same bytes as harness/edit/u07-edit-set.diff: no")),
 ("diff: 3 files, 1 new; no @Container, @ServiceConnection kept, 2 importers, the S11.31 assertion", c_diff, sub("tree", r"@ServiceConnection on SharedPostgres 1", "@ServiceConnection on SharedPostgres 0")),
 ("S1 before: 6 starts, postgres 2 (one per IT)", c_s1_before, sub("verify", r"(^EVENTS verify-before: [^\n]*postgres containers )2 create=2 start=2", r"\g<1>1 create=1 start=1")),
 ("S1 after: 5 starts, ONE postgres for the two ITs", c_s1_after, sub("verify", r"(^EVENTS verify-after: [^\n]*postgres containers )1 create=1 start=1", r"\g<1>2 create=2 start=2")),
 ("S1 after: the EVENTS line missing = VOID (S11.29)", c_s1_after, sub("verify", r"^EVENTS verify-after: (?!every|sessions)[^\n]*\n", "")),
 ("S1 counts: default-test 51 / 192, container-tests 6 / 15, 0 F / 0 E, witness 15 / 6, both trees", c_s1_counts, sub("verify", r"^(S1 after: container-tests: 6 classes · 15 tests · 0 failures · )0 errors", r"\g<1>1 errors")),
 ("J1: the jar md5 equal x6, 46a656e2…", c_j1, sub("verify", r"^(J1 after: [0-9a-f]{32} [0-9a-f]{32} )[0-9a-f]{32}$", r"\g<1>" + "0" * 32)),
 ("S1b: both orders 5 starts / postgres 1 / 6 contexts / 15 green; CustomerAggregatesIT 5 and Kavya 1 in both tests", c_orders, sub("orders", r"^(S2 reversealphabetical: data: CustomerAggregatesIT test 1 customers 5 · Kavya )1", r"\g<1>2")),
 ("S1b: the two ITs get TWO containers in one order", c_orders, sub("orders", r"(^EVENTS orders-alphabetical: [^\n]*postgres containers )1 create=1 start=1", r"\g<1>2 create=2 start=2")),
 ("S2: one container - fingerprints equal, bindings equal, one distinct fingerprint, both orders", c_s2_one, sub("orders", r"^(S2 alphabetical: the two PostgreSQL ITs' SharedPostgres fingerprints [^\n]*equal )yes", r"\g<1>no")),
 ("S2 (S11.31): PostgreSQL printed by both ITs - the first try's H2 in the database line", c_s2_db, sub("orders", r"(^S2 alphabetical: the database each answered: [^\n]*CustomerAggregatesIT )jdbc:postgresql://localhost:<port>/\S+ · PostgreSQL [0-9.]+", r"\g<1>jdbc:h2:mem:<uuid> · H2 2.5.250")),
 ("S2 (S11.31): the first try caught by the assertion too", c_s2_db, sub("orders", r"^(S2 reversealphabetical: the assertion line \(S11\.31\) failed: )0$", r"\g<1>4")),
 ("S2: the census 106 / 89 and the imported container's ConnectionDetails names", c_s2_beans, sub("orders", r"^(S2 alphabetical: CustomerEntityRepositoryIT · beans )106", r"\g<1>104")),
 ("S3: the shared container's events - kills before die before destroy; a second kill only on the shared PostgreSQL", c_orders, sub("orders", r"(^EVENTS orders-reversealphabetical: every container's kills[^\n]*is the shared PostgreSQL \(its id, compared before any mask\): )yes", r"\g<1>no")),
 ("T1: the stale trap - B refused on A's port, 2 containers, Hikari cut", c_t1, sub("shapes", r"\(compared before masking\): yes · its plant", "(compared before masking): no · its plant")),
 ("T1: the Hikari line not cut", c_t1, sub("shapes", r"^(T1: StaleBIT: [^\n]*)$", r"\1\nCaused by: java.sql.SQLTransientConnectionException: HikariPool-1 - Connection is not available, request timed out after <n>ms")),
 ("singleton: 1 start, both classes on it", c_single, sub("shapes", r"(^EVENTS single: [^\n]*postgres containers )1 create=1 start=1", r"\g<1>2 create=2 start=2")),
 ("third shape: 2 contexts, 2 containers", c_cfg, sub("shapes", r"(^EVENTS cfg: [^\n]*postgres containers )2 create=2 start=2", r"\g<1>1 create=1 start=1")),
 ("first try: H2 answered, the assertion failed, the container started unused", c_first, sub("shapes", r"^(FIRST: the database each test printed: )[^\n]*$", r"\1jdbc:postgresql://localhost:<port>/test?loggerLevel=OFF · PostgreSQL 18.6")),
 ("F1-F3: the three failure receipts, F1's timeout line cut", c_fail, sub("shapes", r"^F2 imageAbsent: [^\n]*$", "F2 imageAbsent: ")),
 ("X1: Q <= 16, S <= 25 words; broken red / 2 starts; solution SOLVED / 1; near misses REFUSED - re-derived from the counts", c_exercise, sub("exercise", r"^(near-miss-own: [^\n]*· )REFUSED \(2 starts: a second container\)$", r"\1SOLVED")),
 ("X1: a solution with 2 starts is not SOLVED, whatever its word says", c_exercise, sub("exercise", r"^(solution: [^\n]*postgres starts by the run's session )1", r"\g<1>2")),
 ("masks: no session / port / hash / log time / duration word unmasked", c_masks, sub("orders", r"localhost:<port>", "localhost:33130")),
 ("offline: 0 'Downloading from', 0 image pulls in every window", c_offline, sub("shapes", r"image pull events in the window 0$", "image pull events in the window 1")),
 ("left: every run left 0 by its own session", c_left, sub("shapes", r"left by session label after the run 0", "left by session label after the run 1")),
 ("B1: the filed S11.5 batch read by command - 30 of 30", c_b1, sub("tree", r"\) 30 · the shared container's kill events", ") 29 · the shared container's kill events")),
 ("stale: the two builders that pin c11-tiffinbox, the three titles", c_stale, sub("stale", r"^   _builders/s1106\.py:\d+\n", "")),
 ("scan + secrets: CLEAN, each plant HIT, the control clean, the password plant refused", c_scan, sub("scan", r"CLEAN \(0 generated", "HITS (0 generated")),
 ("README: the hook only beside T1's refusal; the kill count argued, never always; timings not measured", c_readme, sub("readme", r"cause argued, not measured", "caused by the JVM hook")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: real = fn(REAL)
    except Exception as e: real = False; print(f"  (real raised {type(e).__name__}: {e})")
    try: red = not fn(plant(REAL))
    except AssertionError as e: red = False; print(f"  (plant could not be made: {e})")
    ok = real and red; bad += not ok
    print(f"{'✓' if ok else '✗'} {name} · real {'green' if real else 'RED'} · plant {'red' if red else 'GREEN (cannot fail)'}")
print(f"chk07: {len(CHECKS)} checks · {len(CHECKS) - bad} green with their plant red · {bad} failing")
sys.exit(1 if bad else 0)
