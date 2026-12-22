# c11-unit25 — Course 11, unit 25: Capstone: The TiffinBox Test Suite (no file of the application changes)

`before` and `after` both point at `../c11-unit21/after`: ONE frozen tree, pinned once in `tree.pin`, the form unit 20 used. This lesson adds nothing to the application and nothing to `../c11-tiffinbox`; what it adds is in this folder: a workflow, a count of every test class, and a check that compares the two. Run it: `bash c11-unit25/receipts.sh` (offline, on the seed `m2-seed-c11-s4`; Docker for its three `verify` runs; every build on a copy, inside `harness/loopback-only.sb`).

**This is not a GitHub run.** No workflow of this repository has run on GitHub. The receipt reads `workflows/suite.yml` with a YAML parser and executes its `run:` lines, unedited and in order, on one Mac, in a sealed copy.

## The files
- `workflows/suite.yml` — two jobs. `suite`: `mvn -B -ntp -Pnightly clean verify`, then the count. `contracts`, only when `suite` is green: the contract tests of the units 19 and 20, on their own trees, each followed by its count. It is not in `.github/` on purpose, as Course 3's `c3-unit25/workflows/build.yml` is not; copy it into your fork to use it.
- `harness/count25.py` — reads Surefire's reports; `--check` compares every class's count with a filed list and names what differs.
- `harness/suite.counts` — the filed list: 66 test classes, 221 tests, one row per class. `contract-api.counts` and `contract-client.counts`: the same for the two contract harnesses.
- `harness/workflow25.py` — the reader that runs the workflow's lines. `harness/census25.py` — what the suite holds. `harness/plant25.py` — the planted edits, on copies only.

## What was measured
- EVERY RUNNER, ONE RECEIPT, on this lesson's tree. `mvn verify`: 221 tests. Client 6, issuer 2, web 198 in default-test, and 15 in container-tests; 16 and 6 application contexts; five containers created (two Redis, one PostgreSQL, one MongoDB, one Elasticsearch). [`.r-workflow.out`]
- PACKAGE NEEDS NO DOCKER: 206 tests green with every Docker socket denied to the process. [`.r-plants.out`]
- THE SPINE: MAVEN DOES NOT SEE A LOST TEST. One test taken out of `CustomerReadsTest`: BUILD SUCCESS, 220 tests. The count step turns the job red and names the class: filed 5, ran 4. The contracts job is skipped. [`.r-drift.out`]
- THREE WAYS TO COMPARE. One test removed: the total differs, the class list is equal. One removed and an empty one added elsewhere: the total is equal too. The count of every class sees both. This is a limit of this course's own rule S11.55, which compares class lists. [`.r-drift.out`]
- What the count does not see: a test that still runs and checks less. A count says how many ran, never what they checked.
- CONTRACTS. The course project holds no contract test; `OpenApiSpecTest` compares the served document with the committed one and is not a contract test. The two contracts live in harness copies beside the project: unit 19's one test, unit 20's two. They are counted apart, never added to the 221. [`.r-census.out`, `.r-workflow.out`]
- A MISSPELT `-Dtest` IS GREEN HERE. The contracts job names its tests with `-Dtest` and sets `surefire.failIfNoSpecifiedTests` to false. With one letter wrong Maven then says BUILD SUCCESS with 0 tests, and the count step is red. Without that setting Maven refuses the wrong name, and the right one as well: it stops in `tiffinbox-core`, which is built on the way and has no such test. [`.r-plants.out`]
- THE CENSUS. Seven slice configurations, one test class each: two in package, five with a container. Six container test classes, 15 tests. One architecture rule. [`.r-census.out`]
- SECURITY, by one definition: the web test classes that Course 10 first added, and those Course 11 added that import Spring Security. 33 classes, 99 tests; 32 from Course 10 and one from Course 11 (`GetPathSweepTest`). Derived from the repository's history by `harness/census25.py`. Not chosen, printed beside it: the classes whose source imports Spring Security (12 classes, 62 tests), and those whose source names 401 or 403 (20 classes, 85 tests). [`.r-census.out`]
- A CONTAINER TEST WITH ANOTHER NAME. `RedisDatastoreIT` called `RedisDatastoreTest` runs in package: red without Docker. A class no runner's pattern takes (`OpenApiSpecTest` called `OpenApiSpecCheck`): BUILD SUCCESS, the count names it as missing. [`.r-plants.out`]
- AN EXECUTION THAT DID NOT RUN is missing too: a package-only tree against the whole list differs in the six container test classes. [`.r-plants.out`]
- THE DEADLINE GUARD (unit 24's nightly profile). Recorded once and re-read: ten nightly runs, registered before the first; 0 red, and the guard fired in none. It can fire here: a planted test waiting on a latch, with the profile's limit lowered on the copy, was stopped in three runs of three. The profile is active only when named. [`.r-batch.out`, `.r-plants.out`]
- What ten green runs bound: a red share below 25.9 %, one-sided 95 %. That is a wide bound, and it says no more.
- C11-19: UNPAID, 2026-12-22. "A stated time budget" (the roadmap's word) is said as this count. No timing was measured: no run of the day started at a load at or below 2.
- THE WORKFLOW READER CAN FAIL: a red step stops its job and the job that needs it; an unknown key and a broken file are refused. Its near miss is green: a red command before a pipe, because `bash -e` alone does not see it. [`.r-reader.out`]
- THE SAME WORKFLOW FILE in a sealed local clone, recorded: three runs, all green (its comment lines have been reworded since; nothing it runs has). [`.r-batch.out`]

In `harness/record/prereg25.txt` one expectation was wrong and stays as filed: P-NAME with Docker said 210 tests; it ran 209.

## For the script — MAY say (each rests on the capture named)
- On this lesson's tree, verify ran two hundred and twenty-one tests: two hundred and six in package, fifteen more with containers. [.r-workflow.out]
- Package ran green with Docker taken away. [.r-plants.out]
- Sixty-six test classes, and a filed count for every one. [.r-workflow.out]
- We removed one test, and Maven said build success. The count step went red and named the class: filed five, ran four. [.r-drift.out]
- We removed one test and added an empty one elsewhere: the same total, the same class list. Only the count per class saw it. [.r-drift.out]
- The course project holds no contract test. The contracts live beside it, in the two harness copies: one test, and two tests. [.r-census.out, .r-workflow.out]
- The contracts job tells Maven not to fail when a module has no such test. With that setting, one letter wrong in the test's name gave build success and no test run; the count step was red. [.r-plants.out]
- Seven slice configurations, one test class each; two run in package, five need a container. [.r-census.out]
- One verify created five containers. [.r-workflow.out]
- The security course added thirty-two of these test classes, and this course one more: ninety-nine tests in them today. [.r-census.out]
- One architecture rule. [.r-census.out]
- Ten nightly runs, registered before the first: ten of ten green, and the deadline guard fired in none. [.r-batch.out]
- A planted hang was stopped in three runs of three, with the limit lowered on that copy. [.r-plants.out]
- These are the workflow's own lines, run on this Mac, in a sealed copy. It is not a GitHub run. [.r-workflow.out]

## MAY NOT say
- The suite is green in CI, or passes on GitHub. (No run exists there. The `uses:` steps, Linux and GitHub's own YAML reader were not run.)
- The course project has a contract test, or `OpenApiSpecTest` is one.
- Any total with the harnesses in it. (221 is the project's; one and two are the harnesses'.)
- Ninety-nine security tests, without the definition. (Other definitions give other numbers.)
- The course's test suite has 221 tests, without "on this lesson's tree". (Unit 20's harness ran 222, unit 24's tree 220.)
- The count proves the tests are good. (It counts what ran; a test that checks less is not seen.)
- Every lost test is caught. (Lost against the filed list: whoever edits the list with the test is not caught.)
- A class list would have caught it. (It did not.)
- The suite is not flaky, or is fast. (Ten runs give a wide bound; no time was measured.)
- The bound of the ten runs, or the guard's limit, as a number. (The first is for this README; the second is a setting, S11.56.)
- The guard stops any hang. (One kind was planted here, a test waiting on a latch.)
- The guard fired at the shipped limit in this lesson. (The planted runs had it lowered; unit 24's record holds the shipped one.)
- A renamed container test is lost. (It moves to package, where it needs Docker.)
- Maven never notices a misspelt `-Dtest`. (It does by default; this workflow turns that off.)

## Exercise (`exercise/`)
`QUESTION.txt`: One test was removed and this workflow stays green. Add a step that turns it red, even when another test was added elsewhere. The shipped `suite.yml` is the `suite` job without its count step.

From this folder, `bash exercise/check.sh exercise/suite.yml` judges your workflow on three trees: as it is (green), with one test removed, and with one removed and one added (red on both). Maven's line must stay as shipped; it runs once per tree, and says BUILD SUCCESS on all three. Measured in every receipt (`.r-exercise.out`): QUESTION NOT SOLVED; SOLUTION SOLVED; two shortcuts NOT SOLVED, each by name:
- `NEAR-classlist`, the class list alone: it does not see the removed test, with or without the added one.
- `NEAR-total`, the total alone: it sees the removed test, and does not see it when another was added.

## What this receipt does NOT run
A run on GitHub; a pull of the images; setup-java's cache; the contract harnesses' own receipts (`../c11-unit19`, `../c11-unit20`: they need this Mac's tools and are not a Linux step); the nightly batch and the sealed clones (recorded once); `RedisDatastoreTest` with Docker present (the day's record: green, 209 tests in package).
