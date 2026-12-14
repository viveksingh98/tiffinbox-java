#!/usr/bin/env python3
"""readme17.py UNITDIR - writes UNITDIR/README.md for Course 11 unit 17 "Async, Scheduled and Event Code" from the shipped captures (.r-*.out):
every number in it is a line a capture printed, quoted with the capture's name; nothing typed by hand except the prose around them."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
C = {k: rd(f".r-{k}.out") for k in ("tree", "p0", "events", "plants", "census", "exercise", "stale", "b1")}
def lines(k, rx): return [l.rstrip() for l in C[k].splitlines() if re.search(rx, l)]
def block(k, rx):
    ls = lines(k, rx); return "\n".join(f"    {l}" for l in ls) if ls else "    (no line - see the capture)"
question = next((l[len("QUESTION: "):] for l in rd("exercise/QUESTION.txt").splitlines() if l.startswith("QUESTION: ")), "")
solution = next((l[len("SOLUTION: "):] for l in rd("exercise/SOLUTION.txt").splitlines() if l.startswith("SOLUTION: ")), "")
BL = []
BL.append(block("tree", r"^(after/ =|  the same bytes|  files:|  main code|  untouched|  harness/edit/apply17|S11\.39|dur11|WAITS)"))
BL.append(block("p0", r"^p0-(before|after): (default-test|census|jar md5)|^EVENTS|^CENSUS|^J1 "))
BL.append(block("events", r"^\[ev-a\] U17 EVENTS the test.s listener.s phase"))
BL.append(block("events", r"^\[ev-[ab]\] method order|^\[ev-[ab]\] U17 EVENTS the (committed|transactional) test|^the two orders"))
BL.append(block("census", r"^  tiffinbox|^in the test's context"))
BL.append(block("events", r"^\[ev-a\] EVSCAN "))
BL.append(block("events", r"^\[ev-a\] (U17 STAMPS|EVSTAMPS )"))
BL.append(block("plants", r"^EXPECT|^\[plant-[0-9]\] ROW "))
BL.append(block("census", r"^the command|^@(Scheduled|Async|EnableScheduling|EnableAsync):"))
BL.append(block("exercise", r"^(shipped|solution|also-|near-miss-)[a-z-]* \[as written\]"))
BL.append(block("b1", r"^(EXPECT|B1FULL tally|runs green)"))
BL.append(block("stale", r"^C3 U16 LIVE \(the call-back|^C4 U2[789]|^C11 U16 close|^hunt"))
md = f"""# Course 11, unit 17 - Async, Scheduled and Event Code

An ANCHOR-CHANGE unit, test code only. `before` = `../c11-unit14/after` (units 15 and 16 are harness units and keep no `after/`); `after/` =
`before` + `harness/edit/apply17.sh` = `../c11-tiffinbox`: three new files in `tiffinbox-web/src/test/java`, no `src/main` line, no POM line:

- `slice/FixedClockDataSlice.java` - the data slice with a fixed clock for the auditing stamps: `@EnableJpaAuditing(dateTimeProviderRef = ...)`
  and a `DateTimeProvider` bean that always answers `2026-01-01T00:00:00Z`. A class of its own beside `slice/DataSlice.java`, which is NOT edited
  (the PostgreSQL IT builds its slice from it).
- `com/tiffinbox/FixedClockStampsTest.java` - the fixed-clock slice's test: two customers saved, all four stamps that one value.
- `com/tiffinbox/web/CustomerAddedEventsTest.java` - the events test on the suite's shared key (`@TiffinBoxSpringTest`) with
  `@RecordApplicationEvents` and the test's own after-commit listener; one publish per test (`add`), counts per test.

`FeedTest`, `TiffinBoxApp`, `CustomerBills` and `TiffinBoxSecurity` are untouched (their git blob ids before = after, `.r-tree.out`).
Everything else is a LABELLED harness in a scratch copy, outside `com.tiffinbox`: `harness/ev17h`, `harness/ev17y`, and the exercise answers.

Run it: `bash c11-unit17/receipts.sh` (bash 3.2 or 5; JDK 25, the Course 11 seed, offline; Docker only read - no container is started).

## The tree (`.r-tree.out`)
{BL[0]}

## P0 - the web module's default execution before and after (`clean package -pl tiffinbox-web -am`), Docker reachable (`.r-p0.out`)
{BL[1]}

**The census moved by one, and that is a fact of this unit, not a defect bent to fit:** the fixed-clock slice is a slice configuration of its
own, so its test gets a context of its own (+1). The events test takes the suite's shared `@TiffinBoxSpringTest` key (+0): it creates no
context (`created by CustomerAddedEventsTest: 0` above).

## E17-E - the events, as counts, in BOTH method orders (`.r-events.out`)
The listener counted here is the test's own after-commit listener, added to the shared context for this class and removed after it - not
the feed. Its phase and the annotation's default phase are read at run time:
{BL[2]}

{BL[3]}

**No shipped anchor test waits out a bound** (EV17d, after RED #236; the `WAITS` lines of `.r-tree.out`, 0 in the three anchor files, and
1 with the EV17c wait put back - plant ix): the committed test's listener has heard the event by the time `add` returns - it runs on the
test's own thread, at add's commit (the line above, both orders, every run) - so the test asserts heard 1 with no wait. The transactional test
asserts heard 0 with no wait, and again after the test's rollback. This unit's one Awaitility timeout is the exercise's shipped test, a LABELLED
harness (`BROKEN AS SHIPPED: red as written (org.awaitility.core.ConditionTimeoutException)` below): a wait whose condition is never true
inside the test's transaction ends at its limit, whatever the limit.
The committed test writes a customer to the shared database and removes it again, then checks the count is back.

Which listeners hear `CustomerAdded` after the commit (`.r-census.out`; in the test's context, from the scan check):
{BL[4]}

`KitchenEvents` (`@Profile("dev")`) is not in any test context of this unit: the scan check lists the context's transactional listeners, and
only the feed's is there.

## The scan check - nothing of this unit is found by TiffinBoxApp's scan (`.r-events.out`)
{BL[5]}

## E17-C - the stamps (`.r-events.out`)
{BL[6]}

The shipped slice's two stamps are the machine's clock (masked in the capture; the line says only EQUAL or DIFFERENT). The fixed-clock
slice gives the one value its `DateTimeProvider` answers. That is "a fixed clock for the auditing stamps" - it is NOT a `Clock` bean in
the application's main code: that change (a `Clock` in `TiffinBoxApp`, the bill link's expiry, the TOTP filter) is NOT MEASURED here.

## The plants - each check can fail (`.r-plants.out`)
{BL[7]}

Which assert each plant reddens (EV17d, RED #237): (i) the committed test's heard-1 assert; (ii) the fixed-clock stamps assert; (iii) the
transactional test's heard-0 assert; (iv) and (v) the scan check and the class's own listener-left check; (vi) the recorded-count
assert of BOTH tests; (vii) the committed test's cleanup check; (viii) the after-rollback assert. (ix) - the EV17c wait put back - is counted
in the tree part, not run.

## @Scheduled and @Async on this tree (`.r-census.out`)
{BL[8]}

Both are absent on this tree as annotations (0 annotation lines each; the one `@Async` mention is inside a Javadoc comment): nothing is
measured about them, so nothing is claimed, and no bean is added to be tested. Course 4 taught them on its own tree, units 27, 28 and 29;
unit 28 (*@Scheduled: Fixed Rate vs Fixed Delay vs Cron*) is the one that tests a schedule (their titles are re-read in `.r-stale.out`).

## The exercise (`.r-exercise.out`, `exercise/check.sh`)
"{question}" - the solution: "{solution}"

{BL[9]}

Each answer runs twice: as written, and with its `@Transactional` / `@Commit` lines taken out (the control). The check reads both
results and the customer each answer left behind (`harness/ev17y`), never one exit. The also-accepted `TestTransaction` answer prints its
line AFTER `TestTransaction.end()` (EV17d, RED #240): what its listener had heard once the commit ran.

## B1 - S11.5's batch (`.r-b1.out`, recorded once in `harness/b1full-record.txt`)
{BL[10]}

The bound holds for THIS batch only. No flake is claimed about anything.

## Stale readers (`.r-stale.out`)
{BL[11]}

## NOT measured here (CARRIED, never shown)
- The `Clock`-in-main seam (the bill link's expiry, the TOTP filter): a `src/main` change, its own RED / BLUE.
- A comparison of a hand-written poll with Awaitility: dropped - nothing here says one technique beats the other.
- A scheduled bean: none on this tree, none added.
"""
open(os.path.join(u, "README.md"), "w", encoding="utf-8").write(md)
print("README.md written")
