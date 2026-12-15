# Course 11, unit 23 — Flaky Tests (a HARNESS unit: no anchor file changed)

`before` and `after` both point at `../c11-unit22/after`; `receipts.sh` prints their content hash beside the anchor's before the first live run and after every live run, and asserts all of them equal: no file under `c11-tiffinbox` changes and no POM line moves. The receipt copies the anchor into a scratch folder, adds the harness23 tests to that copy only, and runs them there; the anchor's tree hash is printed before and after.

## What was measured (`harness/record/`; pre-registered — N and stop rule filed and hashed before the first run, unchanged — EXCEPT: the rerun's N (a stop rule, run until three red first runs, filed after runs 1-3: prereg23-addendum2.txt) and the hold (filed after one design probe, HOLDPROBE-1, listed in runs.tsv))

| batch | test | red k of N | exact 95 % interval | load (1-min, printed as a condition, never a cause) | record |
|---|---|---|---|---|---|
| PLANTED, alternated with the fixed twin, K = 3000 | `harness23.PlantedRailFlakeTest` | 14 of 30 | 0.283-0.657 | 13.96-23.55 | `harness/flake-records/planted-alt.flake` |
| the fixed twin, alternated | `harness23.FixedRailTest` | 0 of 30 | 0.000-0.116 · one-sided 0.0950 | 15.04-23.55 | `harness/flake-records/fixed-alt.flake` |
| the fixed twin, confirmation | `harness23.FixedRailTest` | 0 of 59 | 0.000-0.061 · one-sided 0.0495 | 5.45-23.93 | `harness/flake-records/fixed-conf59.flake` |
| PLANTED under the hold (red whenever the gate is still on at the count; the gate line says it was, record/hold.txt) | `harness23.PlantedRailFlakeTest` | 10 of 10 | 0.692-1.000 | 9.71-33.07 | `harness/flake-records/hold-planted.flake` |
| the fixed twin under the hold | `harness23.FixedRailTest` | 0 of 10 | 0.000-0.308 · one-sided 0.2589 | 9.71-33.53 | `harness/flake-records/hold-fixed.flake` |
| the one-line swap (barrier in place of the bet) under the hold | `harness23.PlantedRailFlakeTest (cause plant: the barrier line swapped in, cause/)` | 0 of 10 | 0.000-0.308 · one-sided 0.2589 | 9.71-36.69 | `harness/flake-records/hold-swap.flake` |
| PLANTED with -Xint (a frequency, not a forcing condition) | `harness23.PlantedRailFlakeTest` | 3 of 3 | 0.292-1.000 | 7.53-17.36 | `harness/flake-records/xint-planted.flake` |
| the fixed twin with -Xint | `harness23.FixedRailTest` | 0 of 3 | 0.000-0.708 · one-sided 0.6316 | 6.53-9.24 | `harness/flake-records/xint-fixed.flake` |
| the one-line swap with -Xint | `harness23.PlantedRailFlakeTest (cause plant: the barrier line swapped in, cause/)` | 0 of 3 | 0.000-0.708 · one-sided 0.6316 | 3.92-5.74 | `harness/flake-records/xint-swap.flake` |
| PLANTED with rerunFailingTestsCount=2 (k = builds still red after the rerun; N chosen by the stop rule) | `harness23.PlantedRailFlakeTest` | 0 of 8 | 0.000-0.369 · one-sided 0.3123 | 5.45-17.24 | `harness/flake-records/rerun.flake` |
| PLANTED under @RepeatedTest(5), one fork | `harness23.RepeatedRailTest` | 1 of 3 | 0.008-0.906 | 7.53-9.79 | `harness/flake-records/near-repeated.flake` |
| near miss: a longer sleep | `harness23.LongerSleepRailTest` | 0 of 3 | 0.000-0.708 · one-sided 0.6316 | 12.15-17.36 | `harness/flake-records/near-longer.flake` |
| near miss: a short Awaitility limit | `harness23.ShortLimitRailTest` | 0 of 3 | 0.000-0.708 · one-sided 0.6316 | 9.23-10.12 | `harness/flake-records/near-limit.flake` |
| candidate: the feed test alone | `com.tiffinbox.web.FeedTest` | 0 of 30 | 0.000-0.116 · one-sided 0.0950 | 8.9-23.46 | `harness/flake-records/c1-feed.flake` |
| candidate: the PostgreSQL IT alone | `com.tiffinbox.CustomerEntityRepositoryIT` | 0 of 30 | 0.000-0.116 · one-sided 0.0950 | 5.51-18.4 | `harness/flake-records/c3-pgit.flake` |
| candidate: ElasticsearchIT alone (cut at its own N) | `com.tiffinbox.web.ElasticsearchIT` | 0 of 14 | 0.000-0.232 · one-sided 0.1926 | 5.51-12.91 | `harness/flake-records/c6-esit.flake` |

FISHER planted red 14 of 30 · fixed twin red 0 of 30 · two-sided p 1.68e-05 · one-sided (planted > fixed) p 8.38e-06 (`harness/fisher23.py`). The occupied-port candidate: 0 failures in 44 container starts (record/c7.txt). The rerun's first run was red in 3 of 8 runs (runs 3, 5, 8: Run 1 red, Run 2 PASS, Flakes: 1, BUILD SUCCESS); Surefire's own report lines of those three runs are in record/rerun-report.txt. Those three reports are from the day's record; the receipt's own live rerun may show a green first run, a red first run that passes later, or a red build: it asserts only that its report is consistent with itself, never its colour (a frequency), so do not expect Flakes: 1 every time.

In the alternated batch every red row of the planted test says 'cooked after the bet: not all' and every green row 'all' (record/runs.tsv, counted by receipts.sh): the direct evidence that the count came before the cooks had finished. The barrier waits with no limit: a cook that never finishes stops the build instead of failing it.

THE HOLD is a test-harness device (`harness/src/harness23/HoldTheCooks.java`, JUnit extension auto-detection switched on per run): it occupies the single carrier the cooks' virtual threads run on, for a lower bound longer than the planted sleep, so the planted count is read while the work is unfinished WHILE the gate is still on (the hold bets that the test body ends inside the bound; each run's gate line says whether it did: record/hold-gate.tsv, hold.txt, and the receipt's live lines); no production code changes. `-Xint` is NOT a forcing condition: the planted test went red in 17 of 18 -Xint runs today (`harness/record/xint-receipts.txt` lists every one, the green run included; that one list is a sum over runs, said so); the receipt does not assert it. "Killed" is not said for this unit: with the barrier the test no longer bets, and the batches bound what they bound.

Each k of N holds only for its own batch on this machine on 2026-12-15; nothing is summed across batches except the -Xint list above. A red run is the Surefire XML's failures + errors > 0 in a fresh fork; a run with the wrong test count is excluded and listed in its record.

## What the batches do NOT run
The quiet machine (load at most 2), a fresh JVM against a warmed one, parallel execution, another machine or file system, ElasticsearchIT past fourteen runs. A K outside the ladder WAS run once, as an added arm (XK, K = 30000: twelve runs in runs.tsv, prereg23-addendum1.txt, no record). Batches with run lines and no record: CAL (the K ladder), NEAR-*-xint, XK-*, CAUSE-swapped (plain), HOLDPROBE-1 (a design probe), warm-up rows; EV23c's killed attempt-2 run 2 left -Xint runs in no list.

## For the script — MAY say (each line passes chk23 and the flake gate with its cite)

- The feed test and the PostgreSQL test each ran alone thirty times, the Elasticsearch test alone fourteen times: none went red.
- So the flake in this lesson is planted. [cite: planted-alt.flake]
- A flake is a test whose result changes while the code stays the same and a replay of the same run order does not bring the change back. [cite: general]
- Planted: this test was red in fourteen of thirty fresh test runs here. [cite: planted-alt.flake]
- The fixed twin went red in zero of thirty runs, and in zero of fifty-nine more.
- With ninety-five percent confidence, that last batch puts the fixed twin's share of red runs below one in twenty.
- In every red run of the alternated batch, the count came before the cooks had finished.
- The barrier waits with no limit: a cook that never finishes stops the build instead of failing it.
- With a test-harness gate holding the cooks, the planted test went red in ten of ten runs.
- Under the same hold, the fixed twin went red in zero of ten runs, and so did the one-line swap.
- The planted test is red under the hold whenever the gate is still on at the count, and the gate line says it was, in each of those runs.
- With the barrier the test no longer bets.
- Failures zero, flakes one: the report changed, the planted test did not. [cite: rerun.flake]
- I ran the rerun until it had shown that report three times: that took eight runs of the planted test.
- Run the receipt yourself and its rerun may show a green first run: the three red-first reports are from the day's record.
- A repeated test repeats inside one test run: planted, it went red in one of three runs.
- A longer sleep and a short limit were green in every run today; a green batch does not tell a bet from a fix.
- A limit is right when there is nothing to wait on; here there is.
- The reading is a text check: a wait longer than the hold would pass the held runs, so the reading is what refuses it.

## MAY NOT say (each refused by chk23)

- Planted: this test was red in twenty-six of thirty fresh test runs.
- The planted test went red in twenty-seven of thirty runs.
- This test was red in fourteen of thirty fresh test runs here.
- The test goes red because the machine is busy.
- The planted test only fails under load.
- With the barrier the test is fixed for good.
- The fixed twin cannot fail.
- The fixed twin never fails.
- A rerun fixes the planted test.
- The rerun always shows a flake.
- Run the receipt and you will see flakes one every time.
- The longer sleep failed here.
- The short limit was measured worse than the barrier.
- The feed test, the PostgreSQL test and the Elasticsearch test ran thirty times each: none went red.
- The planted test sleeps for a millisecond.
- Seed 8093924464438083 reproduces it.
- The planted test is flaky.
- PlantedRailFlakeTest went red.
- Planted, and killed: the barrier killed it.
- With the barrier the planted test is killed.
- The interpreter alone makes the planted test fail every run.
- Planted: this test was red in sixteen of thirty fresh test runs here.
- The feed test went red in thirty of thirty runs.
- The fixed twin, unlike the planted test, went red in fourteen of thirty runs.
- With a test-harness gate holding the cooks, the planted test went red in zero of ten runs.
- The planted test went red in ten of ten runs on its own.
- Planted: it went red in three of three runs once the just-in-time compiler was off, by design.
- The barrier cured the planted test.
- A longer sleep is as good as the barrier.

The longer sleep and the short limit are refused BY READING only: the code still waits for a guess instead of for the cooks; this lane never saw either one go red.

## Exercise
`exercise/QUESTION.txt`: Planted: this test was red in fourteen of thirty fresh test runs here. Do not rerun it: make it wait for the cooks.

`exercise/SOLUTION.txt`: Close the rail before counting: closing returns only when every cook has finished, so the test waits instead of betting.

`bash exercise/check.sh FILE` READS the file (`harness/read23.py`: a TEXT check with a listed refusal set — the test method must close the rail before the line that counts; a wait of any listed spelling (Thread.sleep, TimeUnit…sleep, LockSupport.park…, Object.wait, join, a while-poll loop, onSpinWait, an Awaitility await), a repeat or a rerun is refused by name) and runs it three times under the hold, reading each run's gate line. The held runs ALONE cannot tell a wait longer than the hold from a barrier: measured — a file whose sleep is longer than the hold (harness/exercise-plants/, a TimeUnit sleep) is green in its three held runs, and the reading is what refuses it (.r-exercise.out, LONGWAIT). NOT SOLVED rests on the reading and the held runs; SOLVED only on a clean reading AND three green held runs.

