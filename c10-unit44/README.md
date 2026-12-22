# Course 10 · Unit 44 — What's Next: Proving It Stays Working (`44-whats-next-proving-it-stays-working`) (NO CODE CHANGE)

**NO CODE CHANGE — README text only (C10-1, ⚑S7-7).** One commit edits six files outside this folder (.r-edit.out:8):
the root `README.md` (+10 −3, .r-edit.out:2: three top lines and a new Course 10 section), Course 9 unit 26's two live readers of
that README pinned to `31a9744` — `c9-unit26/receipts.sh`'s awk line (.r-edit.out:7) and three lines of
`c9-unit26/harness/chk26.py` (.r-edit.out:5) — with `c9-unit26/receipts.md5`'s `file harness/chk26.py` line and one
dated paragraph in `c9-unit26/README.md`, and one dated paragraph at the end of `c10-tiffinbox/README.md`. No line of code or test moves
(.r-edit.out:9). Every edited file is what `harness/edit44.py` writes when re-applied to unit 43's
commit `b402642` (.r-edit.out:11 and the five lines after it); the root README's counts are
filled from `harness/derive44.sh`'s printed lines, and its new section carries no "starts from" clause (.r-edit.out:25).

**The anchor.** `c10-tiffinbox/`'s code and tests are unit 43's; its README gains the dated paragraph, so `HEAD:c10-tiffinbox` is no longer the
tree `4f4495b1…` = `c10-unit43/after` — the two differ in `README.md` only (.r-open.out:21). Unit 43's receipt reads
the live anchor in two places (its byte-equality line and its scan's file list, .r-open.out:17): the same `diff -r` its
equality line runs now answers no (.r-open.out:21); unit 43's receipt itself was not re-run here (RED C10-S7B #1156 read
the same turn for units 25-28's equality lines after later anchor changes).

## Runs of record — `receipts.sh`

`bash c10-unit44/receipts.sh` writes `.r-edit.out`, `.r-counts.out`, `.r-promise.out`, `.r-readers.out`, `.r-pin.out`, `.r-open.out`,
`.r-exercise.out` (bash AND `zsh -f`), `.r-scan.out`, `.r-chk.out`; md5s in `receipts.md5`. No JVM, no Maven, no container, no port: unit 44's
band 21830-21839 is never bound. Timing and load go to `.r-<name>.run`, never into a capture. Runs of record: ×3, md5-equal — bash 3.2, bash 5,
and bash 3.2 in a sealed sparse clone in a path with a space.

## The rows

- **The promise, read back (C10-16b):** Course 9 unit 26's close, script 26 line 183, the quote 320 bytes with the ledger's md5
  (.r-counts.out:21); its words read as numbers — forty-four lessons, seven sections, first lesson
  *The Threat Model First* (.r-promise.out:1); against the registry: 44 · 7 · *The Threat Model First* → PASS
  (.r-promise.out:2); PLANT, one title removed from a scratch registry copy → 43 → FAIL (.r-promise.out:3).
- **The course in its own numbers:** 44 titles, 7 sections (.r-counts.out:2); per section 6 / 9 / 4 / 9 / 7 / 5 / 4
  (.r-counts.out:3); web default-test **51 classes / 192 tests**, the ITs 6 / 15 (.r-counts.out:15), client 3 / 6
  (.r-counts.out:16), issuer 1 / 2 (.r-counts.out:17) — counted from the anchor's test source; the next course, *Testing
  Spring Apps*, 26 units · 5 sections (.r-counts.out:11); roadmap line 466 says only "hand-off to course 11" (.r-counts.out:12).
- **The front page grows:** the new section as filled (.r-edit.out:17); the root README +10 −3
  (.r-edit.out:25).
- **The readers (C10-1):** every file the widened grep hits, classed by reading each match line: ROOT 12 (.r-readers.out:2), the
  twelve named (.r-readers.out:5); PLANT, one temp file with a `git show HEAD:README.md` line → ROOT 13 (.r-readers.out:19);
  the `exercise/` scripts that name the README, searched (.r-readers.out:20). Of the twelve, two read the WORKING-TREE README:
  Course 9 unit 26's receipt and checker; three only test that it exists (.r-pin.out:46 and the two lines after it).
- **The pin:** `c9-unit26/` against `31a9744` changes in four files (.r-pin.out:2 and the three lines after it); the
  receipt's awk line: (a) 31a9744's README, 8 lines (.r-pin.out:9); (b) the EDITED README read by the line as published, 15 lines with the
  Course 10 section inside (.r-pin.out:10); (c) the line as it now stands → 8 lines, = (a) (.r-pin.out:11, .r-pin.out:12). Unit 26's
  prose gate over its README (with the dated paragraph) and the pinned slice: refused 0 (.r-pin.out:13).
- **Course 9 unit 26's own captures (a PUBLISHED lesson):** the six that need no build and no JVM, made as its `cap()` makes them, at `b402642`
  and at this commit, against its published `receipts.md5`. At this commit `counts`, `promise`, `readme` and `stale` = published
  (.r-pin.out:23 and the six lines after it) — `readme` and `stale` are the two that read the root README. `readers` and `next` were
  NOT the published bytes already at `b402642`, before this unit (.r-pin.out:16 and the six lines after it): `readers` counts the
  repository's tracked receipts and harness files, which every unit since 2026-11-29 has added to, and `next` quotes a line number of the
  upload script that moved. Which of the six this commit moves: .r-pin.out:30 and the five lines after it; the lines that
  differ (.r-pin.out:36).
- **What stays open, by name (⚑S7-6):** each row still unpaid on the anchor, each with a plant that hits (.r-open.out:2 and the
  two lines after it). C10-23, the limiter's key, → roadmap line 684, *Microservices & Spring Cloud*, "Gateway in Depth"
  (.r-open.out:7). C10-14 and C10-16e: the roadmap's `tls` lines are Course 10's own (.r-open.out:8) and no line names a
  security scheme (.r-open.out:9) — Course 10 does not pay them and no later course on the roadmap names them yet.
  The anchor README's sentences that hand two of them to this course (.r-open.out:11, .r-open.out:12)
  stay as written; the dated paragraph at its end supersedes them (.r-open.out:14). rsocket and messaging: not declared in any
  of the anchor's poms (.r-open.out:20).
- **Hand-off:** *Testing Spring Apps* (Course 11) by name, roadmap line 470.

## Notes for the script writer

- **The hook, first breath:** Course 9's last lesson promised this course in words: forty-four lessons in seven sections, starting with *The
  Threat Model First* (.r-counts.out:22). Then the registry, read: 44, 7, *The Threat Model First* — the check passes
  (.r-promise.out:2); with one title removed from a copy it fails (.r-promise.out:3). Say "read back", never "verified
  by hand".
- The course's counts are READS of files (the registry, the roadmap, the test source); the test totals are counted from source here — the
  `mvn verify` runs that print 192 / 0 and 15 / 0 are unit 43's lane research, not a capture of this folder.
- The front page: "grows" = the root README's diff (+10 −3) and the Course 9 slice that becomes 15 lines when read live (.r-pin.out:10).
- Course 9's receipt does NOT "break" on the new README — what moves is the slice its gate reads; say "reads fifteen lines instead of eight".
- The pin: say "pinned to the commit Course 9 measured" (31a9744); the published lesson's captures that read the README give the same bytes
  (.r-pin.out:23). Do not say "the whole receipt reruns": its date rule stops it outside its own evidence dates (UNMEASURED below).
- The readers: twelve read the root README; two read it live; three only check that it exists. Not "every reader was run".
- Open rows: C10-23 → *Microservices & Spring Cloud*, "Gateway in Depth". C10-14 and C10-16e: "this course does not pay them, and no later
  course on the roadmap names them yet" — no course or unit title for them.
- rsocket / messaging: "not on TiffinBox's build" (the poms, .r-open.out:20); the advisory's artifact is named only as unit
  42's dated read shows it.
- The exercise RESEMBLES Course 9 unit 26's (pin a live read) and DIFFERS in its check: two trees.
- No duration word; nothing unmeasured voiced.

**Exercise card (24 words, `wc -w`):** "Course 9's receipt reads the front page live, and the front page grew. Pin that line so both trees give the same eight lines."

`exercise/` = four one-line answers (`broken.line` = the line as published, `solution.line`, `wrong-course10-stop.line`,
`planted-near-miss.line`); `check.sh` runs the line on TWO scratch trees (E = the edited README, O = 31a9744's) and needs the pinned 8-line slice
on both: broken FAIL (.r-exercise.out:2), solution PASS (.r-exercise.out:3), the named wrong solution — the stop
`^Videos publish` replaced by `^## Course 10` — REFUSED BY NAME: 8 lines = the pinned bytes on E, 11 lines on O (.r-exercise.out:4),
the planted near-miss (pinned to unit 25's commit) FAIL (.r-exercise.out:5); the same four under `zsh -f`
(.r-exercise.out:6 to .r-exercise.out:9).

## Secrets gate

`harness/scan.sh` (unit 43's fixed form, unit 44's NAMED allow-lines added, each with its reason in the script) over this folder's captures,
README, scripts, the root and anchor READMEs whole and the lines this commit adds to Course 9 unit 26's files: .r-scan.out:39; the
allow-lines used, per file, from .r-scan.out:5; the plants each HIT and the empty control CLEAN
(.r-scan.out:41 to .r-scan.out:51).

## Checks — `harness/chk44.py`

.r-chk.out:55: every check green, each red on its own plant.

## Stale lines in the brief (found, not patched)

- The brief names the current anchor tree `46ea239e…` (written at `16eab8b`); at this unit's base it is `4f4495b1…` = `c10-unit43/after`
  (unit 43's commit), and after this commit it moves again (README only, above).
- The anchor README's lines the brief cites as `:553` and `:816` are now :561 and :824 (.r-open.out:11,
  .r-open.out:12).
- BLUE's "readers of the anchor README: 0 lines" was read at `16eab8b`; unit 43's receipt (committed after) reads it (.r-open.out:17).
- BLOCK (1)'s "every capture md5 = receipts.md5's but the chk26 line": `readers` and `next` were not the published bytes before this unit
  (.r-pin.out:16); and chk26.py has a fourth read of the root README, `stale()` at its line 305, not in the brief's list — its capture is
  the published bytes at this commit (.r-pin.out:49 and the line after it); it is not pinned (outside the brief's edit set).
- *Course 11 set-up (2026-12-10), the Course 10 repo fixes, one later commit:* (1) `harness/open44.sh`'s C10-14 grep could not fail (a dotted
  pattern over nested YAML; its plant used another pattern; RED #1183): it now flattens the YAML to dotted keys and reads main Java too, and its
  plant is the same check on a scratch copy with a nested client-TLS block and an `SslBundles` line (.r-open.out:2); a near
  miss, server-side TLS, stays 0 (.r-open.out:5). (2) `stale()` is pinned to `31a9744` like its siblings, its capture unchanged
  (.r-pin.out:49; .r-pin.out:35); `c9-unit26/README.md` gained one dated line, so the pin's numstat reads +9 / +4 −4
  (.r-pin.out:2). (3) a dated line in `../c10-unit43/README.md`. The edit capture reads unit 44's own commit
  `d67b024` and lists those later files apart (.r-edit.out:26 and the lines after it). No video line moves.
- *Course 11, unit 26 (2026-12-22), one later commit:* the root README gained its Course 11 section, so this unit's live reads of it are pinned to
  `d67b024`, the commit that left it as this unit measured it: `receipts.sh` (the new section, the scan), `harness/pin44.sh` and
  `exercise/check.sh` (the tree E). The edit capture's list of later files ends at `2b9eb54`, this unit's last commit: it had been listing
  Course 11's files. `receipts.md5` is not edited. With the pins, seven captures are its published bytes again or still; `readers` and `pin` are
  not, and were not before that commit: they count scripts of the whole repository (`../c11-unit26/`, `readers`).

## UNMEASURED

- Course 9 unit 26's FULL `receipts.sh`: it stops at its date rule outside its evidence date and the next ("no advisory read filed for the
  start day", its own words) — run in a scratch clone at this commit, filed in lane research; its captures that need a build, a JVM or the c8 clones (advisory,
  before, failure, pin, c8whole, writes, spec, safety, change, frozen, exercise, title) were not re-made.
- A fresh advisory read: this run is before 2026-12-14 (unit 42's read of 2026-12-08 stands until 2026-12-16).
- The `mvn verify` totals: not run in this unit (unit 43's lane research holds the last runs).
