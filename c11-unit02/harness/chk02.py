#!/usr/bin/env python3
"""chk02.py — Course 11 unit 02's checks over its own captures and README (run by receipts.sh after the captures exist). Each check names
the capture it reads and a regex (MULTILINE) that must match. Then each check's PLANT: the capture text with the check's first match
replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported BROKEN). Checks that DISTINGUISH carry a second
regex that must NOT match (the wrong answer's shape) - planted by writing that shape into the text. usage: chk02.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("build", "core", "verify", "seven", "stale", "exercise", "scan")}; F["README"] = rd("README.md")
def row(name):  # one twin row's block of core
    m = re.search(r"^ROW " + re.escape(name) + r" ·.*?(?=^ROW |^== \(5b\)|\Z)", F["core"], re.M | re.S)
    return m.group(0) if m else ""
for r in ("baseline", "control-tag", "contaminated", "p1-classes", "p2-props", "p3-profiles", "p4-tps", "p5-init", "p6-dps", "p7-import",
          "p8-mockleader", "p9-webenv", "p10-hier", "natural", "natural-off", "m-dirty", "lru-default", "lru-max1", "pause-default",
          "pause-never", "pause-always", "threshold"):
    F["row:" + r] = row(r)
# repo fix 2026-12-11 (unit 01's chk01 form): scan-plants reads plant1..plant10 one line each, in order - each exit 1 AND its own HIT field
# non-zero (plant2 = the scratch path) - and plant0 exit 0 CLEAN; the shipped regex let any line stand between plant1 and plant10.
SCANF = {1: "values", 2: "scratch path", 3: "auth header", 4: "values", 5: "values", 6: "32-hex not allow-listed", 7: "base64-24 not allow-listed",
         8: "32-hex not allow-listed", 9: "32-hex not allow-listed", 10: "32-hex not allow-listed"}
TWIN2 = r"census: FeedTwinTest · ctx#2 NEW beans \d+ \(\d+ TiffinBox's\) · cache size 2 misses 2\n(?:.*\n)*?  context cache: 2 contexts loaded in this test JVM, 2 held, last by FeedTwinTest"
C = [
 # build
 ("trees", "build", r"^after/ = \.\./c11-tiffinbox byte for byte \(target/ excluded\): yes\nbefore/ = \.\./c10-unit43/after but for: README\.md · ", None),
 ("diff-eleven-files", "build", r"^  files: 11 · added lines \(\^\+\[\^\+\]\): \d+ · removed lines \(\^-\[\^-\]\): \d+ · new files: 1$", None),
 ("no-main-code", "build", r"^  main code files in the diff \(src/main or a pom\.xml\): 0$", None),
 ("fixed-ports-gone", "build", r"^  before/ src/test: bindIpAndPort 6 · 2189x on a non-comment line 7 · .*\n  after/ src/test: bindIpAndPort 0 · 2189x on a non-comment line 0 · ", None),
 ("no-harness-in-anchor", "build", r"^  harness files under after/ and \.\./c11-tiffinbox \(census/, harness02/, \*Twin\*, Probe\*\): 0$", None),
 ("es-pattern-refuses", "build", r"^  ES assertion on \[127\.0\.0\.1, one port\]: passes\n  ES assertion on \[0\.0\.0\.0 \(every interface\)\]: FAILS\n  ES assertion on \[:: \(IPv6 any\)\]: FAILS\n  ES assertion on \[a second published port\]: FAILS$", None),
 # core (1)
 ("jar-equal", "core", r"^  before: maven exit 0 · jar md5 46a656e2d029831b705688270d6c2858 · BOOT-INF/lib jars (\d+)\n  after: maven exit 0 · jar md5 46a656e2d029831b705688270d6c2858 · BOOT-INF/lib jars \1\n", None),
 ("per-class-equal", "core", r"^  before: 51 classes · 192 tests · 0 failures\+errors · 0 skipped\n  after: 51 classes · 192 tests · 0 failures\+errors · 0 skipped\n  classes whose test names or count differ: 0\n  PER-CLASS EQUAL$", None),
 ("per-class-plant-differs", "core", r"^  classes whose test names or count differ: 1 · \w+\n  PER-CLASS DIFFER$", None),
 ("witness-after-15", "core", r"^  -- the witness's lines, after: 15\n(?:    context cache: .*\n){14}    context cache: 15 contexts loaded in this test JVM, 15 held, last by OAuth2ProfileYamlTest$", r"lookups loaded nothing\n(?=  -- the witness's lines, bw)"),
 ("witness-before-16", "core", r"^  -- the witness's lines, bw: 16\n(?:    context cache: .*\n){15}    context cache: 16 contexts loaded in this test JVM, 16 held, last by ", None),
 ("witness-before-none", "core", r"^  -- the witness's lines, before: 0$", None),
 # (2)-(5) rows
 ("baseline-reuses", "row:baseline", r"census: FeedTwinTest · ctx#1 reused beans 707 \(50 TiffinBox's\) · cache size 1 misses 1", r"2 contexts loaded"),
 ("control-tag-0", "row:control-tag", r"census: FeedTwinTest · ctx#1 reused beans 707 \(50 TiffinBox's\) · cache size 1 misses 1", r"2 contexts loaded"),
 ("bean-check-census", "row:baseline", r"census: FeedTest · ctx#1 NEW beans 707 \(50 TiffinBox's\)", None),
 ("bean-check-contaminated-fails", "row:contaminated", r"census: FeedTwinTest · ctx#1 reused beans (?!707 \(50 TiffinBox's\))\d+ \(\d+ TiffinBox's\)", None),
] + [("plant-" + p, "row:" + p, TWIN2, r"ctx#1 reused") for p in ("p1-classes", "p2-props", "p3-profiles", "p4-tps", "p5-init", "p6-dps", "p7-import", "p8-mockleader", "p9-webenv", "p10-hier")] + [
 ("plant8-created", "row:p8-mockleader", r"PLANT8 leaderboard beans=1 mock=true", None),
 ("natural-merge", "row:natural", r"census: FullStackTest · ctx#1 reused beans 711 \(50 TiffinBox's\)", None),
 ("natural-feedtest-errors", "row:natural", r"aListenerHearsANewCustomer: java\.util\.concurrent\.TimeoutException \(FeedTest\.java:73\)", None),
 ("natural-off-green", "row:natural-off", r"census: FullStackTest · ctx#2 NEW beans 711 \(50 TiffinBox's\)(?:.*\n)*  tests: FeedTest 1 run · 0 failures · 0 errors", r"TimeoutException"),
 ("dirty-closed-new", "row:m-dirty", r"event: ctx#1 ContextClosedEvent\n  census: UsersTableTest · ctx#2 NEW", None),
 ("lru-default-reuse", "row:lru-default", r"census: UsersTableTest · ctx#1 reused", r"ContextClosedEvent"),
 ("lru-max1-evicts", "row:lru-max1", r"event: ctx#1 ContextClosedEvent(?:.*\n)*  event: ctx#2 ContextClosedEvent\n  census: UsersTableTest · ctx#3 NEW(?:.*\n)*  context cache: 3 contexts loaded in this test JVM, 1 held", None),
 ("pause-default", "row:pause-default", r"PAUSEPROBE pause #1\n  PAUSEPROBE stop #1\n  event: ctx#1 ContextPausedEvent(?:.*\n)*  PAUSEPROBE start #2\n  event: ctx#1 ContextRestartedEvent\n  census: ZPauseTwinTest · ctx#1 reused", r"ContextClosedEvent"),
 ("pause-never", "row:pause-never", r"census: ZPauseTwinTest · ctx#1 reused", r"Paused|PAUSEPROBE stop|Restarted"),
 ("pause-always", "row:pause-always", r"census: ZPauseTwinTest · ctx#1 reused beans 710 \(50 TiffinBox's\) · cache size 2 misses 2\n  PAUSEPROBE pause #2\n  PAUSEPROBE stop #2\n  event: ctx#1 ContextPausedEvent", None),
 ("threshold-no-load", "row:threshold", r"context cache: FeedTwin2Test loaded no context \(1 lookups loaded nothing\); still 1 contexts loaded in this test JVM, 1 held\n(?:.*\n)*  context cache: FeedTwinTest loaded no context \(2 lookups loaded nothing\); still 1 contexts loaded in this test JVM, 1 held", r"[23] contexts loaded"),
 ("threshold-cause", "row:threshold", r"cause: java\.lang\.IllegalStateException: ApplicationContext failure threshold \(1\) exceeded: skipping repeated attempt to load context$", None),
 # (5b)
 ("s1119-census-eq-witness", "core", r"^  census: 50 Spring test classes seen, 15 contexts NEW · the witness's last line: 15 loaded, 15 held · S11\.19 equal: yes$", None),
 ("s1120-argline", "core", r"^  S11\.20: the POM's argLine -Duser\.language=en -Duser\.country=US · the fork's JVM arguments contain it as one run: yes$", None),
 ("s1120-plants", "core", r"^  S11\.20 PLANT country dropped: contains: no \(MISSING\)\n  S11\.20 PLANT re-ordered: contains: no \(MISSING\)$", None),
 ("listen-unmatched-ldap", "core", r"^  ctx#\d+ \(DirectoryLoginTest\): listeners \d+, new \d+: [^\n]*UNMATCHED", None),
 ("listen-plant", "core", r"at the last context's reading \(ctx#\d+\): (\d+) listening sockets · (\d+) matched[^\n]*\n  -- PLANT[^\n]*\n  at the last context's reading \(ctx#\d+\): \1 listening sockets · (?!\2 )\d+ matched", None),
 # verify (6)
 ("verify-container-tests", "verify", r"^after:   container-tests: 6 classes · 15 tests · 0 failures · 0 errors · 0 skipped$", None),
 ("verify-default-tests", "verify", r"^after:   default-test: 51 classes · 192 tests · 0 failures · 0 errors · 0 skipped$", None),
 ("verify-loopback", "verify", r"^after: containers with Ports 6 · one published port each, on loopback only: 6 · other: 0$", None),
 ("verify-exit0", "verify", r"^after: maven exit 0 · ", None),
 ("verify-left0", "verify", r"^after: maven exit 0 · .*left after the run 0", None),
 ("loser-allocated", "verify", r"^loser:   docker said: +\d+ port is already allocated$", None),
 # seven (7), stale (8)
 ("seven-equal", "seven", r"^  anon: the seven's status lines, before/ jar vs after/ jar: EQUAL \(7 lines;(?:.*\n)  signed: the seven's status lines, before/ jar vs after/ jar: EQUAL \(7 lines;", None),
 ("stale-anchor-clean", "stale", r"^\(a\) c11-tiffinbox \(this work tree\): bindIpAndPort in src/test 0 · 2189x on a non-comment line of src/test 0 · ", None),
 ("stale-tools-none", "stale", r"^    the factory's tools naming 21890-21895: 0$", None),
 # exercise, scan
 ("ex-broken", "exercise", r"^broken: rc 1 · .*witness 2 · twin theTwinSeesTheFeed-ok · FeedTest ok · FAIL: the witness: 2 contexts loaded", None),
 ("ex-solution", "exercise", r"^solution: rc 0 · .*witness 1 · twin theTwinSeesTheFeed-ok · FeedTest ok · PASS: ", None),
 ("ex-near-miss", "exercise", r"^near-miss-no-test: rc 1 · .*FAIL: REFUSED: no test", None),
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN ", None),
 ("scan-plants", "scan", r"^" + r"".join(f"plant{i} -> exit 1 · HIT <plant file>: .*{SCANF[i]} [1-9].*\n" for i in range(1, 11)) + r"plant0 -> exit 0 · files scanned: 1 · CLEAN ", None),
 ("secrets-gates", "scan", r"^secrets gate v3 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v3 PLANT[^\n]*REFUSED\nsecrets gate v4 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v4 PLANT[^\n]*REFUSED$", None),
 # README
 ("readme-newer-ga", "README", r"Spring Boot 4\.2\.0 is GA \(2026-11-19\)", None),
 ("readme-no-duration-word", "README", r"\A(?![\s\S]*\b(fast|slow|crawl|quick)\b)", None),
]
bad = broken = 0
for name, cap, rx, neg in C:
    t = F.get(cap, "")
    m = re.search(rx, t, re.M)
    ok = bool(m) and not (neg and re.search(neg, t, re.M))
    # plant: break the first match (or, for the README word check, add a refused word)
    if name == "readme-no-duration-word":
        pt = t + "\nthe second test is fast\n"
    elif m and m.group(0):
        pt = t[:m.start()] + "PLANTED" + t[m.end():]
    else:
        pt = "PLANTED"
    pm = re.search(rx, pt, re.M); pok = bool(pm) and not (neg and re.search(neg, pt, re.M))
    nplant = ""
    if neg:  # distinguish: the wrong answer's shape written in must turn it red
        wrong = {"lookups loaded nothing\n(?=  -- the witness's lines, bw)": None}.get(neg)
        sample = {"2 contexts loaded": "\n  context cache: 2 contexts loaded in this test JVM, 2 held, last by FeedTwinTest\n",
                  "ctx#1 reused": "\n  census: FeedTwinTest · ctx#1 reused beans 707 (50 TiffinBox's) · cache size 1 misses 1\n",
                  "TimeoutException": "\n    aListenerHearsANewCustomer: java.util.concurrent.TimeoutException (FeedTest.java:73)\n",
                  "ContextClosedEvent": "\n  event: ctx#1 ContextClosedEvent\n",
                  "Paused|PAUSEPROBE stop|Restarted": "\n  event: ctx#1 ContextPausedEvent\n",
                  "[23] contexts loaded": "\n  context cache: 2 contexts loaded in this test JVM, 1 held, last by FeedTwinTest\n"}.get(neg)
        if sample:
            nt = t + sample; nm = re.search(rx, nt, re.M); nok = bool(nm) and not re.search(neg, nt, re.M)
            nplant = " · distinguish plant: " + ("red" if not nok else "STILL GREEN")
            broken += nok
    if name == "scan-plants":  # its own plants: each plant line in turn made CLEAN (exit 0), its own field zeroed, plant0 made a HIT; a near miss stays green
        CLEAN = " · files scanned: 1 · CLEAN (0 generated values, 0 scratch paths, 0 JWTs, 0 auth headers, 0 32-hex / base64-24 runs outside the named allow-lines) "
        own = []
        for i in range(0, 11):
            lm = re.search(rf"^plant{i} -> .*$", t, re.M)
            if not lm: own.append(True); continue
            if i == 0: variants = [f"plant0 -> exit 1 · HIT <plant file>: values 0 · scratch path 1 · jwt 0 · auth header 0 · 32-hex not allow-listed 0 · base64-24 not allow-listed 0 files scanned: 1 · HITS "]
            else: variants = [f"plant{i} -> exit 0{CLEAN}", re.sub(rf"{re.escape(SCANF[i])} \d+", f"{SCANF[i]} 0", lm.group(0))]
            for v in variants:
                vt = t[:lm.start()] + v + t[lm.end():]
                own.append(bool(re.search(rx, vt, re.M)))
        nm = re.search(r"^plant2 -> .*$", t, re.M)
        near = t[:nm.start()] + nm.group(0).replace("values 0", "values 1") + t[nm.end():] if nm else ""
        nok = bool(re.search(rx, near, re.M))
        nplant = f" · own plants (each plant line CLEAN or its field 0, plant0 a HIT): {sum(not g for g in own)} of {len(own)} red · near miss (plant2 also hits a value): {'green' if nok else 'RED'}"
        broken += any(own) + (not nok)
    print(f"CHECK {name} [{cap}]: {'PASS' if ok else 'FAIL'} · plant: {'red' if not pok else 'STILL GREEN (BROKEN)'}{nplant}")
    bad += not ok; broken += pok
print(f"checks {len(C)} · failing {bad} · broken (green on their plant) {broken}")
sys.exit(1 if bad or broken else 0)
