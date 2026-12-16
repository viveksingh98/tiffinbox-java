# Course 11, unit 22 — Test Data: Builders and the Shared-Fixture Problem

An anchor change, test code only. `before` = `../c11-unit18/after`; `after/` = before + `harness/edit/apply22.sh` = `../c11-tiffinbox`. Run `bash c11-unit22/receipts.sh` (bash 3.2 or 5): every number below is read off its captures (`.r-*.out`, md5 in `receipts.md5`).

## The change
- Files: 2 (`tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerBuilder.java` `tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerFieldsTest.java`); lines added 90, removed 24; `src/main` or `pom.xml` files in the diff: 0.
- `CustomerBuilder.java`: a test-data builder for `Customer` (`aCustomer().named(…).mealsPerDay(…).build()`), a plain class: Spring stereotype or configuration annotation lines 0 (with `@Component` planted on a scratch copy: 1), no `@Test`.
- `CustomerFieldsTest.java`: its three list tests make two customers of their own with the builder, add them through the customer repository, assert only on those two, and remove them after each test. Lines naming Meera, before → after: 3 -> 0.

## P0, the census, the jar
- `p0-before: maven exit 0 · classes 55 · tests 197 · F 0 · E 0` · `p0-after: maven exit 0 · classes 55 · tests 197 · F 0 · E 0`
- `CENSUS contexts before 16 -> after 16 (+0)`: the fields test keeps the shared key; the builder is no test class and adds no context.
- `JAR md5 distinct values over the six builds (p0 + J1, before and after): 1 of 6 builds` (`46a656e2d029831b705688270d6c2858`): test sources never enter the jar.

## The order dependence (`before`)
Recorded once and only re-read here: the order batch, the plants and near misses, and B1; re-run by every receipt: P0 on both sides, the jar, the census, the witness, and the record's red and green seeds on before/ and after/. As ruling 10 has it, the receipt reads its red and green seeds off the hashed order record (it does not shuffle until one is red), so every run of record replays the same class orders.

- Red, as the shipped test prints it: `CustomerFieldsTest#namesOnly: actual starts [{"name":"Kavya"},{"name":"Meera"}… · expected to start with [{"name":"Meera"},{"name":"Priya"},{"name":"Ravi"},{"name":"Sunil"} · at CustomerFieldsTest.seedFirst(CustomerFieldsTest.java:53) <- CustomerFieldsTest.namesOnly(CustomerFieldsTest.java:76)`
- The red seed on before: `classes 55 · tests 197 · F 3 · E 0`, `feed@27 fields@50: the feed test before the fields test`; under the fix, the same seed: `classes 55 · tests 197 · F 0 · E 0`, `feed@27 fields@50: the feed test before the fields test`.
- The green seed (the control): before `classes 55 · tests 197 · F 0 · E 0` · after `classes 55 · tests 197 · F 0 · E 0`.
- "Before" always means before in that run's own class order (its `Running` lines), never "first of all classes".

**The recorded batch** (Surefire's random class order, module `tiffinbox-web`, this machine; alternated before / after; `harness/order-record.txt`): before red in 11 of 30 complete runs, after red in 0 of 30.

| side | feed test before the fields test, red | … green | fields test before the feed test, red | … green |
|---|---|---|---|---|
| before/ | 11 | 4 | 0 | 15 |
| after/ | 0 | 20 | 0 | 10 |

- `BOUND after/ 0 red of 30: one-sided 95 % upper bound 0.095` — never more is claimed.
- `FISHER before red 11 of 30 · after red 0 of 30 · two-sided p 0.000319 · one-sided (before > after) p 0.000159`
- Voiced only as "eleven of thirty before, zero of thirty after", with its scope: Surefire's random class order, this module, this machine.
- The full red condition: red when the feed test has committed its customer AND the fields test's context reads the list after that commit.

## Why: one database, many contexts, a cached list (the witness, a labelled harness on a scratch copy)
- before, default order: `classes witnessed 54 · contexts 16 · on jdbc:h2:mem:tiffinbox 11 · another DataSource 1 · no DataSource 4` · `writer classes (net customer rows up on the shared H2 after the class) 7: ConditionalGetTest+3 CsrfSameSiteTest+1 CustomerAuditByTest+2 CustomerPatchesTest+12 CustomerReadsTest+2 FeedTest+1 InputHardeningTest+2` · `rows: the seed 4 -> after the first class 4 -> after the last 27`
- after, default order: `classes witnessed 54 · contexts 16 · on jdbc:h2:mem:tiffinbox 11 · another DataSource 1 · no DataSource 4` · `writer classes (net customer rows up on the shared H2 after the class) 7: ConditionalGetTest+3 CsrfSameSiteTest+1 CustomerAuditByTest+2 CustomerPatchesTest+12 CustomerReadsTest+2 FeedTest+1 InputHardeningTest+2` · `rows: the seed 4 -> after the first class 4 -> after the last 27`
- At the fields test (after/): `AT CustomerFieldsTest: table rows 13 (after the class before it: 13) · Kavya rows 0 · its context's cached list: absent · rows named zf<hex>- left behind 0` — the fixed test writes and deletes its own two rows in each test, so the witness does not count it as a writer.
- A green run with the feed test before the fields test (EV22a's): `feed@7 fields@23: the feed test before the fields test` · `AT CustomerFieldsTest: table rows 17 (after the class before it: 17) · Kavya rows 1 · its context's cached list: 4 names, Kavya in it: no · rows named zf<hex>- left behind 0`
- A green run with the feed test before the fields test (EV22a's): `feed@25 fields@32: the feed test before the fields test` · `AT CustomerFieldsTest: table rows 10 (after the class before it: 10) · Kavya rows 1 · its context's cached list: 9 names, Kavya in it: no · rows named zf<hex>- left behind 0`
- Those two: wit-s1 explained by the witness (green, the feed test before the fields test, Kavya in the table, the fields test's context's list cached without her: read before her commit); wit-s2 explained by the witness (green, the feed test before the fields test, Kavya in the table, the fields test's context's list cached without her: read before her commit); 

## B1 (S11.5's batch for this change, recorded)
- `B1FULL tally: green 30 / red 0 of 30 · classes 22` — the fields test and every class it shares the test context with; `runs green with 22 classes, the fields test's 5 tests and 1 context: 30`.

## What the fix removes
It removes this test's dependence on rows other test classes commit. The shared database stays, and every context still keeps a cached customer list: the fields test now compares only the values of the rows it wrote (it still checks that every row of the list has exactly the asked fields, `CustomerFieldsTest.java:80-81`), and after each of its tests it removes its rows and clears its own context's caches (`:60-:61`).
Fix A (the fields test on a database of its own) is not built: BLUE measured it at one context more (16 → 17), and it still reads the seed.

## Plants and near misses (recorded, `harness/plants-record.txt`, three runs each)
| plant | red · green (S11.54) | the reds |
|---|---|---|
| a fifth seed row that sorts first (V2) | red 3 · green 194 | `CustomerFieldsTest#namesAndMealTypes` `CustomerFieldsTest#namesOnly` `CustomerFieldsTest#theFullListHoldsEveryField` |
| a fifth seed row that sorts last + her login (V2 + V8) | red 1 · green 196 | `UsersTableTest#everySeededCustomerHasARowAndOnlyRaviALogin` |
| the filter answer + Priya's meal type changed (V2) | red 2 · green 195 | `CustomerFieldsTest#namesAndMealTypes` `CustomerFieldsTest#theFullListHoldsEveryField` |
| fix B + Priya's meal type changed (V2) | red 0 · green 197 | none |

## Exercise
- Question: "Shuffled, this test goes red: another class's customer comes first. Give it customers of its own with a builder; replay that order." (22 words)
- Solution: "The test builds two customers of its own, adds them, and compares only their values; the shared database stays." (19 words)

| answer | verdict (read from two lines) |
|---|---|
| broken | BROKEN as shipped (the exercise's start) |
| solution | SOLVED |
| near-miss-dirties-context | NOT SOLVED: still red, and +1 context (closing a context does not empty the shared database) |
| near-miss-order | NOT SOLVED: a bare @Order moved nothing and stayed red; with the class orderer the fields test runs first and goes green - the order is pinned, the dependence stays |
| near-miss-rerun | NOT SOLVED: red on every try - a rerun repeats the same state |
| near-miss-filter | NOT SOLVED - green today, still reads the seed's rows |

## What the order batch runs, and does not run
- what the batch runs: module tiffinbox-web with -am (tiffinbox-core has no test class); 55 test classes (derived from each run's own Running lines: 'classes run' on every run line); Surefire's class-level shuffle (runOrder=random), one seed per run
- not JUnit's method order (unchanged; the brief's Course 3 U18 shuffled methods, this batch shuffles classes)
- not parallel forks or parallel classes (one fork, Surefire's default)
- not the IT classes that need a container (Failsafe, not bound to test; no container started)
  - *Correction (2026-12-15, Course 11 unit 24): the anchor runs no Failsafe — its integration tests run in Surefire's second execution `container-tests`, bound to integration-test. The line above is the pre-registered record's word, kept as filed.*
- not another file system's default order (E-S4-1, NOT MEASURED) and not the fixed orders (filesystem / alphabetical / reversealphabetical)
- not another machine: this Mac (darwin, 8 CPUs), JDK 25, Maven offline from the Course 11 seed copy, under this lane's other runs' load
- That part's md5: `29aa6c65347698a77d736d315923dfca`.

## For the script
- Spoken names: `CustomerFieldsTest` → the fields test · `FeedTest` → the feed test · `CustomerBuilder` → the customer builder · `UsersTableTest` → the users-table test · `runOrder=random` → Surefire's random order.
- May not say: a seed number; any sentence chk22's lesson-34 gate refuses; a bare default-order claim (say: green in the three fixed orders tried on this machine); S11.50's words for this red (it is an order dependence: one seed, the same red three times); a rate; a count the receipt does not re-derive on its own trees.

## Not measured
- Surefire's default order on another file system (E-S4-1) · parallel forks · the container ITs · fix A on this tree.
