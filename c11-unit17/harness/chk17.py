#!/usr/bin/env python3
"""chk17.py UNITDIR - Course 11 unit 17's checker (chk14's form). Each check reads the shipped captures (.r-*.out, README.md, the exercise texts,
the harness and exercise sources) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed
the way a wrong run would change it (must be red). Exit 0 only if every check is green on the real text AND red on its plant. Values are read off
the lines (per test, per order, per run), never a verdict word or an exit alone."""
import glob, os, re, sys, types
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
KEYS = ("tree", "p0", "events", "plants", "census", "exercise", "stale", "b1", "scan")
REAL = {k: rd(f".r-{k}.out") for k in KEYS}
REAL["readme"] = rd("README.md")
REAL["prose"] = "\n".join(rd(n) for n in ("README.md", "exercise/QUESTION.txt", "exercise/SOLUTION.txt"))
REAL["student"] = "\n".join(rd(n) for n in ("README.md", "exercise/QUESTION.txt", "exercise/SOLUTION.txt", "exercise/check.sh"))
REAL["src"] = "\n".join(f"=== {os.path.relpath(f, u)}\n" + open(f, encoding="utf-8").read() for f in sorted(
    glob.glob(os.path.join(u, "harness", "ev17*", "*.java")) + glob.glob(os.path.join(u, "exercise", "**", "*.java"), recursive=True)))
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
_s = open(os.path.join(B, "dur11.py")).read(); _s = _s[:_s.index('if __name__ == "__main__":')] if 'if __name__ == "__main__":' in _s else _s
DUR = types.ModuleType("dur11"); DUR.__dict__["__file__"] = os.path.join(B, "dur11.py"); exec(_s, DUR.__dict__)
def has(rx, t): return re.search(rx, t, re.M) is not None
def cnt(rx, t): return len(re.findall(rx, t, re.M))
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found in {k}: {a[:80]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def subrx(T, k, rx, b):
    assert re.search(rx, T[k], re.M), f"plant anchor not found in {k}: {rx[:80]}"
    T = dict(T); T[k] = re.sub(rx, b, T[k], count=1, flags=re.M); return T
def add(T, k, line): T = dict(T); T[k] = T[k] + "\n" + line + "\n"; return T
CAPS = ("tree", "p0", "events", "plants", "census", "exercise", "stale", "b1")
F3 = "tiffinbox-web/src/test/java/com/tiffinbox/FixedClockStampsTest.java tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerAddedEventsTest.java tiffinbox-web/src/test/java/slice/FixedClockDataSlice.java"
def c_tree(T):
    t = T["tree"]
    return (has(r"^after/ = \.\./c11-tiffinbox byte for byte \(target/ excluded\): yes$", t) and has(r"^  the same bytes as harness/edit/u17-edit-set\.diff: yes$", t)
            and has(r"^  files: 3 · non-blank added lines \(\^\+\[\^\+\]\): \d+ · every added line \(git numstat's count\): \d+ · removed lines \(\^-\[\^-\]\): 0 · new files: 3$", t)
            and has(r"applied clean · the result = after/ byte for byte: yes · applied a second time: refused$", t) and has(r"^a unit 09 folder named by this unit's files: 0$", t))
def c_main(T): return has(r"^  main code files in the diff \(src/main or a pom\.xml\): 0 · the new files: " + re.escape(F3) + "$", T["tree"])
def c_untouched(T):
    m = re.search(r"^  untouched .*$", T["tree"], re.M)
    if not m: return False
    pairs = re.findall(r"(DataSlice|FeedTest|TiffinBoxApp|CustomerBills|TiffinBoxSecurity) ([0-9a-f]{12}) = ([0-9a-f]{12})", m.group(0))
    return len(pairs) == 5 and all(a == b for _, a, b in pairs)
def c_s1139(T):
    t = T["tree"]
    ok = has(r"^S11\.39 harness / exercise sources declaring package com\.tiffinbox or below: 0 · configuration or component annotation lines in them: 0$", t)
    for f, pk in (("FixedClockDataSlice.java", "slice"), ("FixedClockStampsTest.java", "com.tiffinbox"), ("CustomerAddedEventsTest.java", "com.tiffinbox.web")):
        ok = ok and has(rf"^  {f} \(after/\): annotation lines before its class: .*· @Configuration / @TestConfiguration / @Component lines: 0 · package {re.escape(pk)} · the dated Javadoc 'Course 11, unit 17 \(2026-12-14\)' 1$", t)
    return ok and has(r"^harness files under after/ and \.\./c11-tiffinbox \(ev17h/, ev17x/, ev17y/\): 0$", t)
def c_p0(T):
    p = T["p0"]
    return (has(r"^p0-before: default-test 52 classes · 193 tests · 0 failures · 0 errors", p) and has(r"^p0-after: default-test 54 classes · 196 tests · 0 failures · 0 errors", p)
            and has(r"^p0-before: BUILD SUCCESS$", p) and has(r"^p0-after: BUILD SUCCESS$", p))
def c_census(T):
    p = T["p0"]
    return (has(r"^p0-before: census .*'context cache: 15 contexts loaded", p) and has(r"^p0-after: census .*'context cache: 16 contexts loaded", p)
            and has(r"^p0-after: census contexts created, in order, by: .* · created by CustomerAddedEventsTest: 0 · by FixedClockStampsTest: 1$", p)
            and has(r"^CENSUS contexts before 15 -> after 16 \(\+1\): the fixed-clock slice's own key$", p)
            and "CENSUS contexts before 15 -> after 16 (+1): the fixed-clock slice's own key" in T["readme"])
def c_events0(T):
    p = T["p0"]; ls = re.findall(r"^EVENTS p0-(before|after) .*: lines (\d+) · image pull events (\d+)$", p, re.M)
    return len(ls) == 2 and all(a == "0" and b == "0" for _, a, b in ls)
def c_jar(T):
    p = T["p0"]; m = re.findall(r"^(?:p0-(?:before|after): |J1 (?:before|after) build [23]: .*)jar md5 ([0-9a-f]{32})$", p, re.M)
    return len(m) == 6 and len(set(m)) == 1
EV = {"committed": "recorded 1 · heard since this test began 1", "transactional": "recorded 1 · heard since this test began 0"}
def c_counts(T):
    e = T["events"]; ok = True
    for r in ("ev-a", "ev-b"):
        for case, want in EV.items():
            ls = re.findall(rf"^\[{r}\] U17 EVENTS the {case} test: (recorded .*)$", e, re.M); ok = ok and ls == [want]
        ok = ok and re.findall(rf"^\[{r}\] U17 EVENTS the transactional test, after the test's rollback: (.*)$", e, re.M) == ["heard since this test began 0 · its customer in the database false"]
    return ok
def c_orders(T):
    e = T["events"]
    a = re.search(r"^\[ev-a\] method order MethodName .* the order the two tests ran in: (.*)$", e, re.M); b = re.search(r"^\[ev-b\] method order ReverseMethodName .* the order the two tests ran in: (.*)$", e, re.M)
    la = sorted(l[7:] for l in e.splitlines() if l.startswith("[ev-a] U17 EVENTS")); lb = sorted(l[7:] for l in e.splitlines() if l.startswith("[ev-b] U17 EVENTS"))
    return (bool(a and b) and a.group(1) == "the transactional test>the committed test" and b.group(1) == "the committed test>the transactional test"
            and la == lb and len(la) == 7 and has(r"^the two orders' U17 EVENTS lines \(sorted\) equal: yes · lines 7$", e))
def c_cleanup(T):
    return cnt(r"^\[ev-[ab]\] U17 EVENTS the committed test's cleanup: its customer removed, the customer count back to before the test: true$", T["events"]) == 2
def c_nowait(T):
    t, e = T["tree"], T["events"]
    return (has(r"^WAITS in this unit's three shipped anchor files \(after/, every line\): await calls 0 · atMost calls 0 · Thread\.sleep calls 0 · ConditionTimeoutException 0 - no shipped anchor test waits out a bound$", t)
            and has(r"^WAITS the same count with the EV17c wait put back \(plant ix, a scratch copy of the events test\): await calls 1 · atMost calls 1 · .* · lines changed 1$", t)
            and not has(r"U17 EVENTS the transactional test's wait", e)
            and cnt(r"^\[ev-[ab]\] U17 EVENTS the committed test: the test's listener ran on the test's own thread, before add returned: true$", e) == 2)
def c_timeout(T):
    return (has(r"^shipped \[as written\] RED · .* -> BROKEN AS SHIPPED: red as written \(org\.awaitility\.core\.ConditionTimeoutException\)", T["exercise"])
            and not any(has(r"fulfilled within \d|Lambda expression in", T[k]) for k in CAPS))
def c_listener(T):
    e = T["events"]
    return (cnt(r"^\[ev-[ab]\] U17 EVENTS the test's listener's phase AFTER_COMMIT · @TransactionalEventListener's default phase AFTER_COMMIT$", e) == 2
            and cnt(r"^\[ev-[ab]\] U17 EVENTS the test's listener left in the shared context: 0$", e) == 2)
def c_scan_ctx(T):
    e = T["events"]
    return (cnt(r"^\[ev-[ab]\] EVSCAN scan: beans of a unit-17 class in TiffinBoxApp's context 0 · DateTimeProvider beans 0 · listeners with no id \(the test's listener\) left in the shared context 0$", e) == 2
            and cnt(r"^\[ev-[ab]\] EVSCAN transactional listeners in TiffinBoxApp's context: \[AFTER_COMMIT com\.tiffinbox\.web\.CustomerFeed\.stored\(com\.tiffinbox\.CustomerAdded\)\]$", e) == 2
            and cnt(r"^\[ev-[ab]\] ROW ev17h\.Ev17hScanCheckTest\.\S+ GREEN$", e) == 2)
def c_stamps(T):
    e = T["events"]
    return (cnt(r"^\[ev-[ab]\] U17 STAMPS the fixed-clock slice: first row createdAt 2026-01-01T00:00:00Z · updatedAt 2026-01-01T00:00:00Z · second row createdAt 2026-01-01T00:00:00Z · updatedAt 2026-01-01T00:00:00Z$", e) == 2
            and cnt(r"^\[ev-[ab]\] EVSTAMPS the shipped slice: the two rows' createdAt DIFFERENT · first row createdAt = updatedAt true$", e) == 2)
def c_green(T):
    e = T["events"]; rows = re.findall(r"^\[ev-[ab]\] ROW (\S+) (GREEN|RED.*)$", e, re.M)
    return len(rows) == 10 and all(r == "GREEN" for _, r in rows)
def c_plants(T):
    p = T["plants"]
    return (has(r"^\[plant-1\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.theCommittedAddIsHeard RED \(failure\) org\.opentest4j\.AssertionFailedError: expected: 1", p)
            and has(r"^\[plant-1\] U17 EVENTS the committed test: recorded 1 · heard since this test began 0$", p)
            and has(r"^\[plant-1\] ROW com\.tiffinbox\.FixedClockStampsTest\.\S+ RED \(failure\) java\.lang\.AssertionError: .*<machine date-time>.*2026-01-01T00:00:00Z", p)
            and has(r"^\[plant-3\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears RED \(failure\) org\.opentest4j\.AssertionFailedError: expected: 0", p)
            and has(r"^\[plant-3\] U17 EVENTS the transactional test: recorded 1 · heard since this test began 1$", p)
            and has(r"^\[plant-4\] ROW ev17h\.Ev17hScanCheckTest\.\S+ RED", p) and has(r"^\[plant-4\] EVSCAN scan: beans of a unit-17 class in TiffinBoxApp's context [1-9]", p)
            and has(r"^\[plant-5\] ROW ev17h\.Ev17hScanCheckTest\.\S+ RED", p) and has(r"^\[plant-5\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.<class> RED", p)
            and has(r"^\[plant-5\] U17 EVENTS the test's listener left in the shared context: 1$", p))
def c_plants_more(T):
    p = T["plants"]
    return (has(r"^\[plant-6\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.theCommittedAddIsHeard RED \(failure\) org\.opentest4j\.AssertionFailedError: expected: 1L? +but was: 2", p)
            and has(r"^\[plant-6\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears RED \(failure\) org\.opentest4j\.AssertionFailedError: expected: 1L? +but was: 2", p)
            and has(r"^\[plant-6\] U17 EVENTS the committed test: recorded 2 · ", p) and has(r"^\[plant-6\] U17 EVENTS the transactional test: recorded 2 · ", p))
def c_plant_cleanup(T):
    p = T["plants"]
    return (has(r"^\[plant-7\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.theCommittedAddIsHeard RED \(failure\) ", p)
            and has(r"^\[plant-7\] U17 EVENTS the committed test's cleanup: .*: false$", p)
            and has(r"^\[plant-7\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears GREEN$", p))
def c_plant_rollback(T):
    p = T["plants"]
    return (has(r"^\[plant-8\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears RED \(failure\) org\.opentest4j\.AssertionFailedError: expected: 0", p)
            and has(r"^\[plant-8\] U17 EVENTS the transactional test, after the test's rollback: heard since this test began 1 · ", p)
            and has(r"^\[plant-8\] U17 EVENTS the transactional test: recorded 1 · heard since this test began 0$", p)
            and has(r"^\[plant-8\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.theCommittedAddIsHeard GREEN$", p))
def c_sched(T):
    c = T["census"]
    return (all(has(rf"^@{a}: annotation lines 0 · mentions inside comments \d+.* · other lines 0$", c) for a in ("Scheduled", "Async", "EnableScheduling", "EnableAsync"))
            and has(r"^  tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerFeed\.java:58 @TransactionalEventListener · the class's profile: none$", c)
            and has(r"^  tiffinbox-web/src/main/java/com/tiffinbox/web/KitchenEvents\.java:\d+ @TransactionalEventListener · the class's profile: @Profile\(\"dev\"\)$", c))
def c_schedclaim(T):
    bad = [l for l in T["readme"].splitlines() if re.search(r"@(Scheduled|Async)\b", l) and not re.search(r"^## |^    (C4 U2[6-9] title|hunt ')|absent|annotation lines 0|the command|Course 4|\*@Async and the TaskExecutor\*|\*@Scheduled: Fixed Rate|Every Job|grep", l)]
    return not bad and "absent on this tree" in T["readme"]
def c_kitchen(T):
    c = T["census"]   # EV17d (RED #246): the fact from the census lines, not from README prose
    return (has(r"^  tiffinbox-web/src/main/java/com/tiffinbox/web/KitchenEvents\.java:\d+ @TransactionalEventListener · the class's profile: @Profile\(\"dev\"\)$", c)
            and has(r"^in the test's context \(the scan check, events part\): EVSCAN transactional listeners in TiffinBoxApp's context: \[AFTER_COMMIT com\.tiffinbox\.web\.CustomerFeed\.stored\(com\.tiffinbox\.CustomerAdded\)\]$", c)
            and "KitchenEvents.java" in T["readme"])
EXV = {"shipped": r"BROKEN AS SHIPPED: red as written \(org\.awaitility\.core\.ConditionTimeoutException\); without the test transaction it is GREEN",
       "solution": r"SOLVED", "also-flag-for-commit": r"SOLVED",
       "near-miss-no-cleanup": r"NOT SOLVED: green, but its customer stays in the shared database \(left true\)",
       "near-miss-commit-annotation": r"NOT SOLVED: red as written \(error org\.awaitility\.core\.ConditionTimeoutException\); without the test transaction it is GREEN",
       "near-miss-longer-bound": r"NOT SOLVED: red as written \(error org\.awaitility\.core\.ConditionTimeoutException\); without the test transaction it is GREEN",
       "near-miss-sleep-then-assert": r"NOT SOLVED: red as written \(failure org\.opentest4j\.AssertionFailedError\); without the test transaction it is GREEN",
       "near-miss-events-only": r"NOT SOLVED: green without waiting for the test's listener \(its line: recorded 1 · heard since this test began 0\); the control is GREEN too - it cannot tell the two apart"}
def c_exercise(T):
    x = T["exercise"]
    return all(has(rf"^{re.escape(k)} \[as written\] .* -> {v}$", x) for k, v in EXV.items()) and has(r"\(19 words by wc -w\)$", x)
def c_exboth(T):
    x = T["exercise"]; ls = re.findall(r"^(\S+) \[as written\] (GREEN|RED) · .* · left (true|false) \| \[no test transaction\] (GREEN|RED) · .* · left (true|false) -> ", x, re.M)
    return len(ls) == 8 and has(r"^exercise run \[as written\]: .*EV17Y after the harness cleanup: exercise customers left 0$", x) and has(r"^exercise run \[no test transaction\]: .*EV17Y after the harness cleanup: exercise customers left 0$", x)
def c_solution_clean(T):
    return has(r"^solution \[as written\] GREEN · [^|]* · left false \|", T["exercise"]) and has(r"^also-flag-for-commit \[as written\] GREEN · [^|]* · left false \|", T["exercise"])
def c_flag_after_end(T):   # EV17d (RED #240): the also-accepted answer prints its line AFTER TestTransaction.end() - what the listener heard once the commit ran
    return (has(r"^also-flag-for-commit \[as written\] GREEN · recorded 1 · heard since this test began 1 · left false \| ", T["exercise"])
            and has(r"^\[as written\] EV17X Ev17x alsoflagforcommit: recorded 1 · heard since this test began 1$", T["exercise"])
            and "TestTransaction.end();\n        System.out.println(\"EV17X " in T["src"])
def c_stale(T):
    s = T["stale"]
    return (has(r"16-concurrency-and-time\.md:246 md5 8958fd62e455… :: > \"A retry changes the report\. A barrier changes the test\.\"$", s)
            and has(r"16-testing-http-clients\.md:154 md5 \S+ :: > \"In the next lesson, Async, Scheduled and Event Code\. See you there\.\"$", s))
REFUSED_NAMES = ("the counter", "the feed heard", "feed heard it")
def c_names(T):
    caps = "\n".join(T[k] for k in CAPS if k != "stale") + T["student"] + T["src"]
    return not any(n in caps.lower() for n in REFUSED_NAMES)
WORDING = ("awaitility at work", "flaky", "faster", "catches nothing", "for ever", "forever", "faithful")
def c_wording(T): return not any(re.search(r"\b" + re.escape(w) + r"\b", T["student"].lower()) for w in WORDING)
def c_duration(T):
    hits = [w for l in T["prose"].splitlines() for w in DUR.words(l)]
    return not hits and has(r"comment lines with a duration word 0 ·", T["tree"])
def c_b1(T):
    b = T["b1"]
    return has(r"^B1FULL tally: green 30 / red 0 of 30 · classes 22$", b) and has(r"^runs green with the four U17 lines and 2 contexts: 30$", b) and has(r"^record harness/b1full-record\.txt md5 [0-9a-f]{32} · runs listed 30$", b)
def c_offline(T):
    allt = "\n".join(T[k] for k in CAPS)
    return not has(r"Downloading from [1-9]", allt) and cnt(r"Downloading from 0", allt) >= 10
def c_shape(T): return not any("SHAPE-FAIL" in T[k] for k in CAPS)
def c_scan(T):
    s = T["scan"]
    return has(r"^files scanned: \d+ · CLEAN ", s) and has(r"^  secrets17 exit 0$", s) and cnt(r"^plant(?:[1-9]|10) -> exit 1 ", s) == 10 and has(r"^plant0 -> exit 0 ", s)
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "applied a second time: refused", "applied a second time: applied")),
    ("no-main-no-pom", c_main, lambda T: subrx(T, "tree", r"^(  main code files in the diff \(src/main or a pom\.xml\)): 0", r"\1: 1")),
    ("dataslice-feedtest-untouched", c_untouched, lambda T: subrx(T, "tree", r"(DataSlice [0-9a-f]{12} = )[0-9a-f]{12}", r"\g<1>000000000000")),
    ("s11.39-not-reachable", c_s1139, lambda T: subrx(T, "tree", r"declaring package com\.tiffinbox or below: 0", "declaring package com.tiffinbox or below: 1")),
    ("p0-counts", c_p0, lambda T: sub(T, "p0", "p0-after: default-test 54 classes · 196 tests · 0 failures", "p0-after: default-test 54 classes · 196 tests · 1 failures")),
    ("census-15-to-16", c_census, lambda T: sub(T, "p0", "CENSUS contexts before 15 -> after 16 (+1)", "CENSUS contexts before 15 -> after 17 (+2)")),
    ("testcontainers-events-0", c_events0, lambda T: subrx(T, "p0", r"^(EVENTS p0-after .*: lines )0", r"\g<1>2")),
    ("jar-md5-6-equal", c_jar, lambda T: subrx(T, "p0", r"^(J1 after build 3: .*jar md5 )[0-9a-f]{32}$", r"\g<1>" + "0" * 32)),
    ("counts-per-test", c_counts, lambda T: sub(T, "events", "[ev-b] U17 EVENTS the committed test: recorded 1 · heard since this test began 1", "[ev-b] U17 EVENTS the committed test: recorded 1 · heard since this test began 0")),
    ("not-cumulative", c_counts, lambda T: sub(T, "events", "[ev-a] U17 EVENTS the committed test: recorded 1 · heard since this test began 1", "[ev-a] U17 EVENTS the committed test: recorded 1 · heard since this test began 2")),
    ("count-to-the-right-test", c_counts, lambda T: sub(sub(T, "events", "[ev-a] U17 EVENTS the committed test: recorded 1 · heard since this test began 1", "[ev-a] U17 EVENTS the committed test: recorded 1 · heard since this test began 0"), "events", "[ev-a] U17 EVENTS the transactional test: recorded 1 · heard since this test began 0", "[ev-a] U17 EVENTS the transactional test: recorded 1 · heard since this test began 1")),
    ("both-orders-equal", c_orders, lambda T: sub(T, "events", "[ev-b] U17 EVENTS the test's listener left in the shared context: 0", "[ev-b] U17 EVENTS the test's listener left in the shared context: 0 ")),
    ("committed-row-cleaned", c_cleanup, lambda T: sub(T, "events", "count back to before the test: true", "count back to before the test: false")),
    ("timeout-on-the-exercise-only-masked", c_timeout, lambda T: add(T, "exercise", "[as written] EV17X x: Condition with Lambda expression in ev17x.ListenerWaitTest was not fulfilled within 1 seconds.")),
    ("no-shipped-wait", c_nowait, lambda T: subrx(T, "tree", r"^(WAITS in this unit's three shipped anchor files \(after/, every line\): await calls )0", r"\g<1>1")),
    ("no-wait-line-in-events", c_nowait, lambda T: add(T, "events", "[ev-a] U17 EVENTS the transactional test's wait: org.awaitility.core.ConditionTimeoutException: Condition with <condition> was not fulfilled within <bound>.")),
    ("listener-phase-and-removed", c_listener, lambda T: sub(T, "events", "the test's listener's phase AFTER_COMMIT ·", "the test's listener's phase AFTER_ROLLBACK ·")),
    ("scan-does-not-see-unit17", c_scan_ctx, lambda T: sub(T, "events", "beans of a unit-17 class in TiffinBoxApp's context 0", "beans of a unit-17 class in TiffinBoxApp's context 1")),
    ("stamps", c_stamps, lambda T: sub(T, "events", "second row createdAt 2026-01-01T00:00:00Z", "second row createdAt <machine date-time>")),
    ("stamps-shipped-different", c_stamps, lambda T: sub(T, "events", "the two rows' createdAt DIFFERENT", "the two rows' createdAt EQUAL")),
    ("events-part-green", c_green, lambda T: subrx(T, "events", r"^(\[ev-a\] ROW com\.tiffinbox\.FixedClockStampsTest\.\S+) GREEN$", r"\1 RED (failure) x")),
    ("plants-red", c_plants, lambda T: subrx(T, "plants", r"^(\[plant-3\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears) RED .*$", r"\1 GREEN")),
    ("plants-recorded-counts-red", c_plants_more, lambda T: subrx(T, "plants", r"^(\[plant-6\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears) RED .*$", r"\1 GREEN")),
    ("plant-cleanup-red", c_plant_cleanup, lambda T: subrx(T, "plants", r"^(\[plant-7\] U17 EVENTS the committed test's cleanup: .*: )false$", r"\1true")),
    ("plant-after-rollback-red", c_plant_rollback, lambda T: subrx(T, "plants", r"^(\[plant-8\] ROW com\.tiffinbox\.web\.CustomerAddedEventsTest\.insideATransactionalTestTheListenerNeverHears) RED .*$", r"\1 GREEN")),
    ("scheduled-async-census", c_sched, lambda T: subrx(T, "census", r"^@Scheduled: annotation lines 0", "@Scheduled: annotation lines 1")),
    ("scheduled-async-claims", c_schedclaim, lambda T: add(T, "readme", "@Async runs the test's listener on another thread.")),
    ("kitchen-events-said", c_kitchen, lambda T: sub(T, "census", "KitchenEvents.java:51 @TransactionalEventListener · the class's profile: @Profile(\"dev\")", "KitchenEvents.java:51 @TransactionalEventListener · the class's profile: none")),
    ("exercise-verdicts", c_exercise, lambda T: subrx(T, "exercise", r"^(near-miss-commit-annotation \[as written\] .* -> ).*$", r"\1SOLVED")),
    ("exercise-both-runs-read", c_exboth, lambda T: subrx(T, "exercise", r"^(near-miss-longer-bound \[as written\] .*) \| \[no test transaction\] .* -> ", r"\1 -> ")),
    ("solution-leaves-no-row", c_solution_clean, lambda T: subrx(T, "exercise", r"^(solution \[as written\] GREEN · [^|]* · left )false", r"\1true")),
    ("flag-for-commit-line-after-end", c_flag_after_end, lambda T: sub(T, "exercise", "[as written] EV17X Ev17x alsoflagforcommit: recorded 1 · heard since this test began 1", "[as written] EV17X Ev17x alsoflagforcommit: recorded 1 · heard since this test began 0")),
    ("stale-readers", c_stale, lambda T: sub(T, "stale", "16-concurrency-and-time.md:246 md5 8958fd62e455…", "16-concurrency-and-time.md:246 md5 000000000000…")),
    ("refused-names", c_names, lambda T: add(T, "readme", "The counter heard one event.") if False else dict(T, student=T["student"] + "\nthe counter heard it\n")),
    ("refused-wording", c_wording, lambda T: dict(T, student=T["student"] + "\nThis is Awaitility at work.\n")),
    ("no-duration-word", c_duration, lambda T: dict(T, prose=T["prose"] + "\nthe wait took 2 seconds\n")),
    ("b1-full-scope", c_b1, lambda T: sub(T, "b1", "B1FULL tally: green 30 / red 0 of 30", "B1FULL tally: green 29 / red 1 of 30")),
    ("offline", c_offline, lambda T: subrx(T, "p0", r"Downloading from 0", "Downloading from 3")),
    ("masks-held", c_shape, lambda T: add(T, "plants", "SHAPE-FAIL line 4: a value left unmasked")),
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
print(f"chk17: {len(CHECKS) - bad}/{len(CHECKS)} checks green on the real text and red on their own plant")
sys.exit(1 if bad else 0)
