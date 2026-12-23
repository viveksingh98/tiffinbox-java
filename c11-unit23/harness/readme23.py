"""readme23.py UNIT_DIR — Course 11 unit 23 (EV23b 2026-12-15): GENERATES, from the .flake records in harness/flake-records/ (never typed):
harness/say23.tsv (the student-facing MAY-say lines with their cites, and the MAY-NOT-say table), exercise/QUESTION.txt, exercise/SOLUTION.txt
and README.md. Counts are spoken words made from the records' k / N (lesson 38). Run by receipts.sh; chk23.py re-runs it and compares bytes."""
import os, sys, re
U = sys.argv[1]; H = os.path.join(U, "harness"); FR = os.path.join(H, "flake-records")
def rec(name):
    d = {}
    for line in open(os.path.join(FR, name)):
        if ": " in line:
            k, v = line.rstrip("\n").split(": ", 1); d[k] = v
    return d
ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
TENS = {20: "twenty", 30: "thirty", 40: "forty", 50: "fifty", 60: "sixty"}
def w(n):
    n = int(n)
    if n < 20: return ONES[n]
    t, o = n - n % 10, n % 10
    return TENS[t] + ("" if o == 0 else "-" + ONES[o])
P, F, C, R = rec("planted-alt.flake"), rec("fixed-alt.flake"), rec("fixed-conf59.flake"), rec("rerun.flake")
FP, FF, CS = rec("xint-planted.flake"), rec("xint-fixed.flake"), rec("xint-swap.flake")
HP_, HF, HS = rec("hold-planted.flake"), rec("hold-fixed.flake"), rec("hold-swap.flake")
NR, C1, C3, C6 = rec("near-repeated.flake"), rec("c1-feed.flake"), rec("c3-pgit.flake"), rec("c6-esit.flake")
NL, NM = rec("near-longer.flake"), rec("near-limit.flake")
killed_ok = False   # ruling 18: "killed" is under MAY NOT say for this unit, whatever the forcing shows
fr = R.get("first_run_red", "")
m = re.match(r"(\d+) of (\d+)", fr); rr, rn = (m.group(1), m.group(2)) if m else ("0", "0")
MAY = [  # (line, cite) — cite is what gates11.flake_gate is given out of band ('' = no flake word expected)
    (f"The feed test and the PostgreSQL test each ran alone {w(C1['N'])} times, the Elasticsearch test alone {w(C6['N'])} times: none went red.", ""),
    ("So the flake in this lesson is planted.", "planted-alt.flake"),
    ("A flake is a test whose result changes while the code stays the same and a replay of the same run order does not bring the change back.", "general"),
    (f"Planted: this test was red in {w(P['k'])} of {w(P['N'])} fresh test runs here.", "planted-alt.flake"),
    (f"The fixed twin went red in {w(F['k'])} of {w(F['N'])} runs, and in {w(C['k'])} of {w(C['N'])} more.", ""),
    ("With ninety-five percent confidence, that last batch puts the fixed twin's share of red runs below one in twenty.", ""),
    ("In every red run of the alternated batch, the count came before the cooks had finished.", ""),
    ("The barrier waits with no limit: a cook that never finishes stops the build instead of failing it.", ""),
    (f"With a test-harness gate holding the cooks, the planted test went red in {w(HP_['k'])} of {w(HP_['N'])} runs.", ""),
    (f"Under the same hold, the fixed twin went red in {w(HF['k'])} of {w(HF['N'])} runs, and so did the one-line swap.", ""),
    ("The planted test is red under the hold whenever the gate is still on at the count, and the gate line says it was, in each of those runs.", ""),
    ("With the barrier the test no longer bets.", ""),
    ("Failures zero, flakes one: the report changed, the planted test did not.", "rerun.flake"),
    (f"I ran the rerun until it had shown that report {w(rr)} times: that took {w(rn)} runs of the planted test.", ""),
    ("Run the receipt yourself and its rerun may show a green first run: the three red-first reports are from the day's record.", ""),
    (f"A repeated test repeats inside one test run: planted, it went red in {w(NR['k'])} of {w(NR['N'])} runs.", ""),
    ("A longer sleep and a short limit were green in every run today; a green batch does not tell a bet from a fix.", ""),
    ("A limit is right when there is nothing to wait on; here there is.", ""),
    ("The reading is a text check: a wait longer than the hold would pass the held runs, so the reading is what refuses it.", ""),
]
if killed_ok:
    MAY.append(("Planted, and killed: with the interpreter only, the bet lost every run, the barrier won every run, and swapping that one line did the same.", "planted-alt.flake"))
MAYNOT = [
    "Planted: this test was red in twenty-six of thirty fresh test runs.",
    "The planted test went red in twenty-seven of thirty runs.",
    f"This test was red in {w(P['k'])} of {w(P['N'])} fresh test runs here.",
    "The test goes red because the machine is busy.",
    "The planted test only fails under load.",
    "With the barrier the test is fixed for good.",
    "The fixed twin cannot fail.",
    "The fixed twin never fails.",
    "A rerun fixes the planted test.",
    "The rerun always shows a flake.",
    "Run the receipt and you will see flakes one every time.",
    "The longer sleep failed here.",
    "The short limit was measured worse than the barrier.",
    "The feed test, the PostgreSQL test and the Elasticsearch test ran thirty times each: none went red.",
    "The planted test sleeps for a millisecond.",
    "Seed 8093924464438083 reproduces it.",
    "The planted test is flaky.",
    "PlantedRailFlakeTest went red.",
    "Planted, and killed: the barrier killed it.",
    "With the barrier the planted test is killed.",
    "The interpreter alone makes the planted test fail every run.",
    # RED-C11-U23 #290 (b): chk23 meaning() passed these eight; each is a plant now
    "Planted: this test was red in sixteen of thirty fresh test runs here.",
    "The feed test went red in thirty of thirty runs.",
    "The fixed twin, unlike the planted test, went red in fourteen of thirty runs.",
    "With a test-harness gate holding the cooks, the planted test went red in zero of ten runs.",
    "The planted test went red in ten of ten runs on its own.",
    "Planted: it went red in three of three runs once the just-in-time compiler was off, by design.",
    "The barrier cured the planted test.",
    "A longer sleep is as good as the barrier.",
]
Q = f"Planted: this test was red in {w(P['k'])} of {w(P['N'])} fresh test runs here. Do not rerun it: make it wait for the cooks."
SOL = "Close the rail before counting: closing returns only when every cook has finished, so the test waits instead of betting."
with open(os.path.join(H, "say23.tsv"), "w") as f:
    f.write("# say23.tsv — GENERATED by readme23.py from flake-records/ (kind<TAB>line<TAB>cite). MAY lines must pass chk23; every MAYNOT line must be refused.\n")
    for l, c in MAY: f.write(f"MAY\t{l}\t{c}\n")
    for l in MAYNOT: f.write(f"MAYNOT\t{l}\t\n")
open(os.path.join(U, "exercise", "QUESTION.txt"), "w").write(Q + "\n")
open(os.path.join(U, "exercise", "SOLUTION.txt"), "w").write(SOL + "\n")
def row(name, d, what):
    one = d.get("one_sided_upper")
    return f"| {what} | `{d['test']}` | {d['k']} of {d['N']} | {d['interval']}{' · one-sided ' + one if one else ''} | {d['load_1min']} | `harness/flake-records/{name}` |"
L = []
L.append("# Course 11, unit 23 — Flaky Tests (a HARNESS unit: no anchor file changed)\n")
L.append("`before` and `after` both point at `../c11-unit22/after` — ONE frozen tree, pinned once in `tree.pin` (its content hash, generated by `harness/pin.sh`). `receipts.sh` re-derives that hash and compares it with the record, prints the tree's content hash before the first live run and after every live run, and asserts all of them equal: "
         "no file of this lesson's tree changes during its runs. It never reads the live `c11-tiffinbox` (later lessons change it): a file added there leaves the pin equal, a byte changed in the frozen tree does not (the receipt's two pin plants). "
         "The receipt copies the frozen tree into a scratch folder, adds the harness23 tests to that copy only, and runs them there.\n")
L.append("## What was measured (`harness/record/`; pre-registered — N and stop rule filed and hashed before the first run, unchanged — EXCEPT: the rerun's N (a stop rule, run until three red first runs, filed after runs 1-3: prereg23-addendum2.txt) and the hold (filed after one design probe, HOLDPROBE-1, listed in runs.tsv))\n")
L.append("| batch | test | red k of N | exact 95 % interval | load (1-min, printed as a condition, never a cause) | record |\n|---|---|---|---|---|---|")
L += [row("planted-alt.flake", P, "PLANTED, alternated with the fixed twin, K = 3000"), row("fixed-alt.flake", F, "the fixed twin, alternated"),
      row("fixed-conf59.flake", C, "the fixed twin, confirmation"), row("hold-planted.flake", HP_, "PLANTED under the hold (red whenever the gate is still on at the count; the gate line says it was, record/hold.txt)"),
      row("hold-fixed.flake", HF, "the fixed twin under the hold"), row("hold-swap.flake", HS, "the one-line swap (barrier in place of the bet) under the hold"),
      row("xint-planted.flake", FP, "PLANTED with -Xint (a frequency, not a forcing condition)"),
      row("xint-fixed.flake", FF, "the fixed twin with -Xint"), row("xint-swap.flake", CS, "the one-line swap with -Xint"),
      row("rerun.flake", R, "PLANTED with rerunFailingTestsCount=2 (k = builds still red after the rerun; N chosen by the stop rule)"),
      row("near-repeated.flake", NR, "PLANTED under @RepeatedTest(5), one fork"), row("near-longer.flake", NL, "near miss: a longer sleep"),
      row("near-limit.flake", NM, "near miss: a short Awaitility limit"),
      row("c1-feed.flake", C1, "candidate: the feed test alone"), row("c3-pgit.flake", C3, "candidate: the PostgreSQL IT alone"),
      row("c6-esit.flake", C6, "candidate: ElasticsearchIT alone (cut at its own N)")]
L.append(f"\n{P['fisher']} (`harness/fisher23.py`). The occupied-port candidate: 0 failures in 44 container starts (record/c7.txt). "
         "The rerun's first run was red in " + fr + "; Surefire's own report lines of those three runs are in record/rerun-report.txt. Those three reports are from the day's record; "
         "the receipt's own live rerun may show a green first run, a red first run that passes later, or a red build: it asserts only that its report is consistent with itself, "
         "never its colour (a frequency), so do not expect Flakes: 1 every time.\n")
L.append("In the alternated batch every red row of the planted test says 'cooked after the bet: not all' and every green row 'all' (record/runs.tsv, counted by receipts.sh): "
         "the direct evidence that the count came before the cooks had finished. The barrier waits with no limit: a cook that never finishes stops the build instead of failing it.\n")
L.append("THE HOLD is a test-harness device (`harness/src/harness23/HoldTheCooks.java`, JUnit extension auto-detection switched on per run): it occupies "
         "the single carrier the cooks' virtual threads run on, for a lower bound longer than the planted sleep, so the planted count is read while "
         "the work is unfinished WHILE the gate is still on (the hold bets that the test body ends inside the bound; each run's gate line says whether it did: "
         "record/hold-gate.tsv, hold.txt, and the receipt's live lines); no production code changes. `-Xint` is NOT a forcing condition: the planted test went red in "
         + re.search(r"^total: red (\d+ of \d+)", open(os.path.join(H, "record", "xint-receipts.txt")).read(), re.M)[1] + " "
         "-Xint runs today (`harness/record/xint-receipts.txt` lists every one, the green run included; that one list is a sum over runs, said so); the receipt does not assert it. "
         "\"Killed\" is not said for this unit: with the barrier the test no longer bets, and the batches bound what they bound.\n")
L.append("Each k of N holds only for its own batch on this machine on 2026-12-15; nothing is summed across batches except the -Xint list above. A red run is the Surefire XML's "
         "failures + errors > 0 in a fresh fork; a run with the wrong test count is excluded and listed in its record.\n")
L.append("## What the batches do NOT run\nThe quiet machine (load at most 2), a fresh JVM against a warmed one, parallel execution, another machine "
         "or file system, ElasticsearchIT past fourteen runs. A K outside the ladder WAS run once, as an added arm (XK, K = 30000: twelve runs in runs.tsv, prereg23-addendum1.txt, no record). "
         "Batches with run lines and no record: CAL (the K ladder), NEAR-*-xint, XK-*, CAUSE-swapped (plain), HOLDPROBE-1 (a design probe), warm-up rows; EV23c's killed attempt-2 run 2 left -Xint runs in no list.\n")
L.append("## For the script — MAY say (each line passes chk23 and the flake gate with its cite)\n")
L += [f"- {l}" + (f" [cite: {c}]" if c else "") for l, c in MAY]
L.append("\n## MAY NOT say (each refused by chk23)\n")
L += [f"- {l}" for l in MAYNOT]
L.append("\nThe longer sleep and the short limit are refused BY READING only: the code still waits for a guess instead of for the cooks; "
         "this lane never saw either one go red.\n")
L.append("## Exercise\n`exercise/QUESTION.txt`: " + Q + "\n\n`exercise/SOLUTION.txt`: " + SOL + "\n\n"
         "`bash exercise/check.sh FILE` judges in two ways, kept apart.\n\n"
         "THE WAITS ARE TEXT. The check READS the file (`harness/read23.py`, comments and the contents of strings taken out) and refuses a wait by the clock, by name, wherever the test can reach it in the file, "
         "a helper method above or below `@Test` too: a sleep of any spelling; a call that is given a time (await, join, wait, get, poll, tryAcquire, exchange, awaitTermination and the like); LockSupport, onSpinWait, Awaitility, "
         "a timer or a scheduled task, a wait for a process; a loop that polls the count, the clock or a thread, or that has nothing in it; a time limit whose failure is caught. A repeat and a rerun are refused the same way. "
         "It refuses them also when the barrier is there: the line then says to remove the wait. Not a wait: join(), await() and get() with no time, and a limit that fails the test (assertTimeout…, @Timeout). "
         "The held runs ALONE cannot tell a wait longer than the hold from a barrier: measured — a file whose sleep is longer than the hold (harness/exercise-plants/, a TimeUnit sleep) is green in its three held runs, "
         "and the reading is what refuses it (.r-exercise.out, LONGWAIT).\n\n"
         "THE BARRIER IS THE RUN, whatever its spelling, and never the text. The check runs the file three times under the hold, reading each run's gate line, on a copy in which the rail also says, at every count, whether its close() had returned. "
         "These three runs add no wait to your code. If they are green and no wait is named, further held runs ask one question each. "
         "Always: the counts after the close one too few, and the test must go red, or it no longer checks the count. Only if the test also counted BEFORE the close: those counts one too few; red means the result hangs on one of them, green means it was only looked at (a printed count is no fault). "
         "Only if orders were placed on another thread: that thread stops for 30 s before its first order and before the last of all. Only if the rail was closed, or counted, on another thread: close() starts 30 s late. A test that goes on meanwhile did not wait for that thread; one that its own time limit stops did.\n\n"
         "SOLVED needs all of it: four Maven runs, up to seven if the last three questions come up; that takes minutes, and nothing is printed before the end. NOT SOLVED is everything else that was judged: a wait, a repeat or a rerun; no barrier; a red run; an assertion that no longer checks the count; "
         "more than one test in the file; a test that does not end in 120 s, is disabled or does not compile (the lesson's own answer is then run, to show that the machine is not the reason). "
         "Exit 0 = SOLVED, 1 = NOT SOLVED, 2 = nothing was judged, one message.\n\n"
         "WHAT IT CANNOT SEE. The waits are a list. A wait in a spelling outside the list is refused only for having no close before the count; if another thread closes the rail or places the orders, such a wait passes when it is longer than those 30 s. "
         "A test whose own time limit is shorter than the 30 s goes red in such a run; that is no fault, and the check then goes by the other runs. A file that prints the check's own lines, or looks for its settings, can forge a SOLVED.\n\n"
         "It needs JDK 25, Maven and the course's offline Maven seed (`SEED=<its folder>`), which is not in this repository.\n")
open(os.path.join(U, "README.md"), "w").write("\n".join(L) + "\n")
print(f"readme23: MAY {len(MAY)} · MAYNOT {len(MAYNOT)} · killed {'allowed' if killed_ok else 'NOT allowed'} · question {len(Q.split())} words · solution {len(SOL.split())} words")
