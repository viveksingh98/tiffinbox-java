# Course 11, unit 17 - Async, Scheduled and Event Code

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
    after/ = ../c11-tiffinbox byte for byte (target/ excluded): yes
      the same bytes as harness/edit/u17-edit-set.diff: yes
      files: 3 · non-blank added lines (^+[^+]): 181 · every added line (git numstat's count): 209 · removed lines (^-[^-]): 0 · new files: 3
      main code files in the diff (src/main or a pom.xml): 0 · the new files: tiffinbox-web/src/test/java/com/tiffinbox/FixedClockStampsTest.java tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerAddedEventsTest.java tiffinbox-web/src/test/java/slice/FixedClockDataSlice.java
      untouched (git blob id, first 12, before = after): DataSlice b0a4d4290ea4 = b0a4d4290ea4 · FeedTest f2cb75af4ad2 = f2cb75af4ad2 · TiffinBoxApp 130329d4a4f8 = 130329d4a4f8 · CustomerBills 1915cf214c2b = 1915cf214c2b · TiffinBoxSecurity 82d6faf005d8 = 82d6faf005d8
    WAITS in this unit's three shipped anchor files (after/, every line): await calls 0 · atMost calls 0 · Thread.sleep calls 0 · ConditionTimeoutException 0 - no shipped anchor test waits out a bound
    WAITS the same count with the EV17c wait put back (plant ix, a scratch copy of the events test): await calls 1 · atMost calls 1 · Thread.sleep calls 0 · ConditionTimeoutException 0 · lines changed 1
      harness/edit/apply17.sh on a fresh copy of ../c11-unit14/after: apply17: 3 files (3 new), applied clean · the result = after/ byte for byte: yes · applied a second time: refused
    S11.39 harness / exercise sources declaring package com.tiffinbox or below: 0 · configuration or component annotation lines in them: 0
    dur11 (testing-spring-apps/_builders/dur11.py, read-only) over the edit set and the exercise sources: comment lines with a duration word 0 · code lines carrying a harness literal (the wait's bound calls, the stamp type of java.time - listed by file:line, masked on any panel): 9 :: slice/FixedClockDataSlice.java:3 ; slice/FixedClockDataSlice.java:33 ; exercise/ListenerWaitTest.java:50 ; also-flag-for-commit/ListenerWaitTest.java:54 ; near-miss-commit-annotation/ListenerWaitTest.java:52 ; near-miss-longer-bound/ListenerWaitTest.java:50 ; near-miss-no-cleanup/ListenerWaitTest.java:49 ; near-miss-sleep-then-assert/ListenerWaitTest.java:51 ; solution/ListenerWaitTest.java:50

## P0 - the web module's default execution before and after (`clean package -pl tiffinbox-web -am`), Docker reachable (`.r-p0.out`)
    p0-before: default-test 52 classes · 193 tests · 0 failures · 0 errors · 0 skipped
    p0-before: census (ContextCacheReport, the web module's default-test JVM): last line 'context cache: 15 contexts loaded … last by OAuth2ProfileYamlTest' · lines 15
    p0-before: census contexts created, in order, by: DefaultLogoutTest AuthorizationBugsTest ResourceServerProfileYamlTest ResourceServerJwtTest ResourceServerOpaqueTest RateLimitFilterTest OpaqueProfileYamlTest TiffinBoxWebTest CustomerBillsTest TlsProfileTest DirectoryLoginTest FullStackTest OAuth2LoginTest OidcLogoutTest OAuth2ProfileYamlTest · created by CustomerAddedEventsTest: 0 · by FixedClockStampsTest: 0
    EVENTS p0-before (Testcontainers-labelled container events in the run's window, any session): lines 0 · image pull events 0
    p0-before: jar md5 46a656e2d029831b705688270d6c2858
    p0-after: default-test 54 classes · 196 tests · 0 failures · 0 errors · 0 skipped
    p0-after: census (ContextCacheReport, the web module's default-test JVM): last line 'context cache: 16 contexts loaded … last by OAuth2ProfileYamlTest' · lines 16
    p0-after: census contexts created, in order, by: FixedClockStampsTest DefaultLogoutTest AuthorizationBugsTest ResourceServerProfileYamlTest ResourceServerJwtTest ResourceServerOpaqueTest RateLimitFilterTest OpaqueProfileYamlTest TiffinBoxWebTest CustomerBillsTest TlsProfileTest DirectoryLoginTest FullStackTest OAuth2LoginTest OidcLogoutTest OAuth2ProfileYamlTest · created by CustomerAddedEventsTest: 0 · by FixedClockStampsTest: 1
    EVENTS p0-after (Testcontainers-labelled container events in the run's window, any session): lines 0 · image pull events 0
    p0-after: jar md5 46a656e2d029831b705688270d6c2858
    CENSUS contexts before 15 -> after 16 (+1): the fixed-clock slice's own key
    J1 — the jar (test sources never enter it): before / after built twice more each (clean package -DskipTests, Docker off)
    J1 before build 2: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858
    J1 before build 3: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858
    J1 after build 2: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858
    J1 after build 3: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858

**The census moved by one, and that is a fact of this unit, not a defect bent to fit:** the fixed-clock slice is a slice configuration of its
own, so its test gets a context of its own (+1). The events test takes the suite's shared `@TiffinBoxSpringTest` key (+0): it creates no
context (`created by CustomerAddedEventsTest: 0` above).

## E17-E - the events, as counts, in BOTH method orders (`.r-events.out`)
The listener counted here is the test's own after-commit listener, added to the shared context for this class and removed after it - not
the feed. Its phase and the annotation's default phase are read at run time:
    [ev-a] U17 EVENTS the test's listener's phase AFTER_COMMIT · @TransactionalEventListener's default phase AFTER_COMMIT

    [ev-a] method order MethodName · maven exit 0 · Downloading from 0 · the order the two tests ran in: the transactional test>the committed test
    [ev-a] U17 EVENTS the transactional test: recorded 1 · heard since this test began 0
    [ev-a] U17 EVENTS the transactional test, after the test's rollback: heard since this test began 0 · its customer in the database false
    [ev-a] U17 EVENTS the committed test: recorded 1 · heard since this test began 1
    [ev-a] U17 EVENTS the committed test: the test's listener ran on the test's own thread, before add returned: true
    [ev-a] U17 EVENTS the committed test's cleanup: its customer removed, the customer count back to before the test: true
    [ev-b] method order ReverseMethodName · maven exit 0 · Downloading from 0 · the order the two tests ran in: the committed test>the transactional test
    [ev-b] U17 EVENTS the committed test: recorded 1 · heard since this test began 1
    [ev-b] U17 EVENTS the committed test: the test's listener ran on the test's own thread, before add returned: true
    [ev-b] U17 EVENTS the committed test's cleanup: its customer removed, the customer count back to before the test: true
    [ev-b] U17 EVENTS the transactional test: recorded 1 · heard since this test began 0
    [ev-b] U17 EVENTS the transactional test, after the test's rollback: heard since this test began 0 · its customer in the database false
    the two orders' U17 EVENTS lines (sorted) equal: yes · lines 7

**No shipped anchor test waits out a bound** (EV17d, after RED #236; the `WAITS` lines of `.r-tree.out`, 0 in the three anchor files, and
1 with the EV17c wait put back - plant ix): the committed test's listener has heard the event by the time `add` returns - it runs on the
test's own thread, at add's commit (the line above, both orders, every run) - so the test asserts heard 1 with no wait. The transactional test
asserts heard 0 with no wait, and again after the test's rollback. This unit's one Awaitility timeout is the exercise's shipped test, a LABELLED
harness (`BROKEN AS SHIPPED: red as written (org.awaitility.core.ConditionTimeoutException)` below): a wait whose condition is never true
inside the test's transaction ends at its limit, whatever the limit.
The committed test writes a customer to the shared database and removes it again, then checks the count is back.

Which listeners hear `CustomerAdded` after the commit (`.r-census.out`; in the test's context, from the scan check):
      tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerFeed.java:58 @TransactionalEventListener · the class's profile: none
      tiffinbox-web/src/main/java/com/tiffinbox/web/KitchenEvents.java:51 @TransactionalEventListener · the class's profile: @Profile("dev")
    in the test's context (the scan check, events part): EVSCAN transactional listeners in TiffinBoxApp's context: [AFTER_COMMIT com.tiffinbox.web.CustomerFeed.stored(com.tiffinbox.CustomerAdded)]

`KitchenEvents` (`@Profile("dev")`) is not in any test context of this unit: the scan check lists the context's transactional listeners, and
only the feed's is there.

## The scan check - nothing of this unit is found by TiffinBoxApp's scan (`.r-events.out`)
    [ev-a] EVSCAN scan: beans of a unit-17 class in TiffinBoxApp's context 0 · DateTimeProvider beans 0 · listeners with no id (the test's listener) left in the shared context 0
    [ev-a] EVSCAN transactional listeners in TiffinBoxApp's context: [AFTER_COMMIT com.tiffinbox.web.CustomerFeed.stored(com.tiffinbox.CustomerAdded)]

## E17-C - the stamps (`.r-events.out`)
    [ev-a] U17 STAMPS the fixed-clock slice: first row createdAt 2026-01-01T00:00:00Z · updatedAt 2026-01-01T00:00:00Z · second row createdAt 2026-01-01T00:00:00Z · updatedAt 2026-01-01T00:00:00Z
    [ev-a] EVSTAMPS the shipped slice: first row createdAt <machine date-time> · second row createdAt <machine date-time>
    [ev-a] EVSTAMPS the shipped slice: the two rows' createdAt DIFFERENT · first row createdAt = updatedAt true

The shipped slice's two stamps are the machine's clock (masked in the capture; the line says only EQUAL or DIFFERENT). The fixed-clock
slice gives the one value its `DateTimeProvider` answers. That is "a fixed clock for the auditing stamps" - it is NOT a `Clock` bean in
the application's main code: that change (a `Clock` in `TiffinBoxApp`, the bill link's expiry, the TOTP filter) is NOT MEASURED here.

## The plants - each check can fail (`.r-plants.out`)
    EXPECT: (i) the test's listener never registered -> the committed test RED (its heard assert: expected 1, was 0), its line heard 0 · (ii) the fixed-clock test on the shipped slice -> RED, machine date-times (masked) · (iii) the transactional test's own transaction removed -> the transactional test RED (its heard-0 assert, no wait), its line heard 1 · (iv) a @Configuration fixed clock inside com.tiffinbox.web -> the scan check RED · (v) the test's listener never removed -> the class's own check RED and the scan check RED · (vi) a second publish in each test -> BOTH tests RED on their recorded-count asserts (expected 1, was 2) · (vii) the committed test's customer never removed -> the committed test RED on its cleanup check, its cleanup line false · (viii) the test's listener on AFTER_COMPLETION -> the transactional test RED on its after-rollback assert, that line heard 1, the committed test GREEN · (ix, static, tree part) the EV17c wait put back -> the WAITS count 1
    [plant-1] ROW com.tiffinbox.FixedClockStampsTest.everyStampIsTheFixedValue RED (failure) java.lang.AssertionError: Expecting ArrayList:   [<machine date-time>,     <machine date-time>,     <machine date-time>,     <machine date-time>] to contain only:   [2026-01-01T00:00:00Z] element(s) not found:   [2026-01-01T00:00:00Z]
    [plant-1] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard RED (failure) org.opentest4j.AssertionFailedError: expected: 1  but was: 0
    [plant-1] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears GREEN
    [plant-3] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard GREEN
    [plant-3] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears RED (failure) org.opentest4j.AssertionFailedError: expected: 0  but was: 1
    [plant-4] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard GREEN
    [plant-4] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears GREEN
    [plant-4] ROW ev17h.Ev17hScanCheckTest.noUnitSeventeenClassInTheAppsContext RED (failure) org.opentest4j.AssertionFailedError: expected: 0L  but was: 3L
    [plant-5] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard GREEN
    [plant-5] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears GREEN
    [plant-5] ROW com.tiffinbox.web.CustomerAddedEventsTest.<class> RED (failure) org.opentest4j.AssertionFailedError: expected: 0L  but was: 1L
    [plant-5] ROW ev17h.Ev17hScanCheckTest.noUnitSeventeenClassInTheAppsContext RED (failure) org.opentest4j.AssertionFailedError: expected: 0L  but was: 1L
    [plant-6] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard RED (failure) org.opentest4j.AssertionFailedError: expected: 1L  but was: 2L
    [plant-6] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears RED (failure) org.opentest4j.AssertionFailedError: expected: 1L  but was: 2L
    [plant-7] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard RED (failure) org.opentest4j.AssertionFailedError: Expecting value to be true but was false
    [plant-7] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears GREEN
    [plant-8] ROW com.tiffinbox.web.CustomerAddedEventsTest.theCommittedAddIsHeard GREEN
    [plant-8] ROW com.tiffinbox.web.CustomerAddedEventsTest.insideATransactionalTestTheListenerNeverHears RED (failure) org.opentest4j.AssertionFailedError: expected: 0  but was: 1

Which assert each plant reddens (EV17d, RED #237): (i) the committed test's heard-1 assert; (ii) the fixed-clock stamps assert; (iii) the
transactional test's heard-0 assert; (iv) and (v) the scan check and the class's own listener-left check; (vi) the recorded-count
assert of BOTH tests; (vii) the committed test's cleanup check; (viii) the after-rollback assert. (ix) - the EV17c wait put back - is counted
in the tree part, not run.

## @Scheduled and @Async on this tree (`.r-census.out`)
    the command: grep -rnE '^[[:space:]]*@<A>\b' --include=*.java after/*/src/main (an annotation USE: the line starts with it) and grep -rnE '@<A>\b' for every mention (after/ = ../c11-tiffinbox)
    @Scheduled: annotation lines 0 · mentions inside comments 0 · other lines 0
    @Async: annotation lines 0 · mentions inside comments 1 (TiffinBoxAuditor.java:17, a comment) · other lines 0
    @EnableScheduling: annotation lines 0 · mentions inside comments 0 · other lines 0
    @EnableAsync: annotation lines 0 · mentions inside comments 0 · other lines 0

Both are absent on this tree as annotations (0 annotation lines each; the one `@Async` mention is inside a Javadoc comment): nothing is
measured about them, so nothing is claimed, and no bean is added to be tested. Course 4 taught them on its own tree, units 27, 28 and 29;
unit 28 (*@Scheduled: Fixed Rate vs Fixed Delay vs Cron*) is the one that tests a schedule (their titles are re-read in `.r-stale.out`).

## The exercise (`.r-exercise.out`, `exercise/check.sh`)
"This test waits for the listener, and the listener never hears the event. Fix the test, not the wait." - the solution: "Remove the test's transaction, and remove the customer it adds."

    shipped [as written] RED · recorded 1 · heard since this test began 0 · left false | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left true -> BROKEN AS SHIPPED: red as written (org.awaitility.core.ConditionTimeoutException); without the test transaction it is GREEN
    solution [as written] GREEN · recorded 1 · heard since this test began 1 · left false | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left false -> SOLVED
    also-flag-for-commit [as written] GREEN · recorded 1 · heard since this test began 1 · left false | [no test transaction] RED · no line · left true -> SOLVED
    near-miss-no-cleanup [as written] GREEN · recorded 1 · heard since this test began 1 · left true | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left true -> NOT SOLVED: green, but its customer stays in the shared database (left true)
    near-miss-commit-annotation [as written] RED · recorded 1 · heard since this test began 0 · left true | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left true -> NOT SOLVED: red as written (error org.awaitility.core.ConditionTimeoutException); without the test transaction it is GREEN
    near-miss-longer-bound [as written] RED · recorded 1 · heard since this test began 0 · left false | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left true -> NOT SOLVED: red as written (error org.awaitility.core.ConditionTimeoutException); without the test transaction it is GREEN
    near-miss-sleep-then-assert [as written] RED · recorded 1 · heard since this test began 0 · left false | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left true -> NOT SOLVED: red as written (failure org.opentest4j.AssertionFailedError); without the test transaction it is GREEN
    near-miss-events-only [as written] GREEN · recorded 1 · heard since this test began 0 · left false | [no test transaction] GREEN · recorded 1 · heard since this test began 1 · left true -> NOT SOLVED: green without waiting for the test's listener (its line: recorded 1 · heard since this test began 0); the control is GREEN too - it cannot tell the two apart

Each answer runs twice: as written, and with its `@Transactional` / `@Commit` lines taken out (the control). The check reads both
results and the customer each answer left behind (`harness/ev17y`), never one exit. The also-accepted `TestTransaction` answer prints its
line AFTER `TestTransaction.end()` (EV17d, RED #240): what its listener had heard once the commit ran.

## B1 - S11.5's batch (`.r-b1.out`, recorded once in `harness/b1full-record.txt`)
    EXPECT b1full: 30 runs of 22 classes [ApiVersionTest,AuthorityNamesTest,BillingRunsTest,ConditionalGetTest,CustomerAddedEventsTest,CustomerFieldsTest,CustomerQueryCountTest,DefaultLogoutTest,FixedClockStampsTest,InputHardeningTest,KitchenHierarchyTest,MethodSecurityTest,OAuth2AccountLinkTest,OpenApiSpecTest,OrderPagesTest,OrderResourcesTest,OwnerRoutesTest,OwnershipTest,RetiredRouteTest,RouteCoverageTest,SecurityTestToolkitTest,TiffinBoxRestDocsTest] · each run maven 0 · every class 0 F 0 E · committed 'recorded 1 · heard since this test began 1' · transactional 'recorded 1 · heard since this test began 0' + after rollback 0 · stamps all 2026-01-01T00:00:00Z · census 2 contexts
    B1FULL tally: green 30 / red 0 of 30 · classes 22
    runs green with the four U17 lines and 2 contexts: 30

The bound holds for THIS batch only. No flake is claimed about anything.

## Stale readers (`.r-stale.out`)
    C3 U16 LIVE (the call-back, by TITLE 'Testing Concurrency and Time') build-and-test/scripts-and-decks/16-concurrency-and-time.md:246 md5 8958fd62e455… :: > "A retry changes the report. A barrier changes the test."
    C4 U27 title (by TITLE) spring-core/scripts-and-decks/27-async-and-the-taskexecutor.md:1 md5 3820fa2bef81… :: # Unit 27 — @Async and the TaskExecutor
    C4 U28 title (by TITLE) spring-core/scripts-and-decks/28-scheduled-fixed-rate-vs-fixed-delay-vs-cron.md:1 md5 b409e82a9004… :: # Unit 28 — @Scheduled: Fixed Rate vs Fixed Delay vs Cron
    C4 U29 title (by TITLE) spring-core/scripts-and-decks/29-scheduling-pitfalls-one-thread-every-job.md:1 md5 87480c5f5832… :: # Unit 29 — Scheduling Pitfalls: One Thread, Every Job
    C11 U16 close (this lesson by title) testing-spring-apps/scripts-and-decks/16-testing-http-clients.md:154 md5 d9cb869cb82c… :: > "In the next lesson, Async, Scheduled and Event Code. See you there."
    hunt '@RecordApplicationEvents|ApplicationEvents': scripts 0 ::
    hunt 'DateTimeProvider|dateTimeProviderRef': scripts 0 ::
    hunt '@Scheduled|@EnableScheduling': scripts 4 :: spring-boot/scripts-and-decks/18-virtual-threads-in-boot.md spring-core/scripts-and-decks/27-async-and-the-taskexecutor.md spring-core/scripts-and-decks/28-scheduled-fixed-rate-vs-fixed-delay-vs-cron.md spring-core/scripts-and-decks/29-scheduling-pitfalls-one-thread-every-job.md
    hunt '@Async|@EnableAsync': scripts 6 :: spring-boot/scripts-and-decks/05-conditional-and-the-condition-evaluation-report.md spring-boot/scripts-and-decks/18-virtual-threads-in-boot.md spring-boot/scripts-and-decks/19-aot-processing-and-native-image.md spring-core/scripts-and-decks/26-conditional-ordered-and-async-listeners.md spring-core/scripts-and-decks/27-async-and-the-taskexecutor.md spring-security-complete/scripts-and-decks/06-securitycontextholder-and-the-principal.md
    hunt 'Awaitility': scripts 1 :: build-and-test/scripts-and-decks/16-concurrency-and-time.md

## NOT measured here (CARRIED, never shown)
- The `Clock`-in-main seam (the bill link's expiry, the TOTP filter): a `src/main` change, its own RED / BLUE.
- A comparison of a hand-written poll with Awaitility: dropped - nothing here says one technique beats the other.
- A scheduled bean: none on this tree, none added.
