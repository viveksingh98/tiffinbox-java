# Course 9 · Unit 26 — What's Next: Who Is Allowed To Call It

The course's last unit. It changes no anchor path: `before` and `after` are both links whose text is `../c9-unit25/after`. It makes the
course's one change to the repository's root `README.md`, and in the same commit it pins that README's one live reader, Course 8
unit 28's `readme` capture, to the commit it measured (`7698e93`). Then it asks the question in its title of the tree the next
course starts from, and answers it only with captures.

> On the default run, TiffinBox has eight handlers that write. Seven of them answer anyone who asks.

The hook is the brief's line, byte for byte; `receipts.sh` reads it off the brief and checks it here. Its counts are printed by the
`writes` capture below: the source and the running JVM each list `8` write handlers on the default run, and `/shutdown` is the one
that asks for something (a shared token).

## Runs of record

Three runs, each from `receipts.sh` in this folder: bash `3.2.57` (`./receipts.sh`), bash `5.3.9` (`bash receipts.sh`), and a sealed
fresh clone in a path with a space. The clone keeps its own `c9-tiffinbox` folder in place: the `change` capture reads `git status`,
which would list a folder moved aside. Each ends `c9-unit26: every capture = published (18)`;
`check_unit9.py 26 --runlog` passes on each log (its unit gate exits `2` until this unit's script exists, as expected). The dates,
the loads and the hashes are in the values block at the end.

## RE-MEASURE, settled

1. `advisory`: unit 25's read of the start day stands (C1 (a), picked by the orchestrator). `fetched-at.txt` is of the start day, its
   `MD5SUMS.txt` verifies `15` files, and this unit's own full dependency list (one offline build of a scratch copy of `before/`) has
   `260` lines, equal coordinate by coordinate to the filed `coords-middle.txt`. The filed OSV result for that list: `0` with
   vulnerabilities. `VERDICT.txt`'s line is printed as read: no Spring or Tomcat pin affected.
2. `before`: the tree through the link is `131` files, `5a51ff0f…`, unit 25's `after-tree` line; the git trees of `c9-unit25/after`
   and the anchor are the same object. Re-derived on this tree from this unit's own build with tests: web `95`, client `6`
   (`KeyedWriteTest` `1`), `0` failures; `14` integration test methods in `5` classes, counted from the sources (no `verify` here);
   `BOOT-INF/lib` `167` jars with `opentelemetry-api-1.68.0.jar`; the committed spec `37341` bytes, `21` operations on `19` paths.
3. `counts`: the registry says `26` units in `5` sections; the roadmap's Course 9 heading says the same; Course 10's heading says
   `44 · 7`, and its unit lines and section heads, counted, agree. The anchor changed in `20` units (`after` a folder) and stayed in
   `6` (`after` a link, this unit's among them); `25` commits carry a `Course 9 unit` subject up to unit 25's.
4. `promise`: Course 8 unit 28's hand-off, read back from its script (`:108`), md5 `196541df…`; its pinned sentence has two md5 values that
   hash two things: `2a866987…` is `pinned.txt`, the file with its newline, and `726bd728…` is the sentence without it. The close is
   paid by unit 25's caller, a program that is not TiffinBox: its client leg sent `7` requests and its keyed leg `15`.
5. `readers`: the grep over the tracked `receipts.sh` files finds `4` (Courses 5 to 8's finales), the builders `3`; the widened grep
   (three forms) over the tracked harness files finds `chk28.py`'s lines among its hits. On unit 25's commit `7` lines of
   `c8-unit28`'s receipt and checker read the README live; on this tree `0`. The planted controls are counted. Two lines of
   `c9-unit02` read `c8-unit28/README.md`; both lines are found once, byte-equal. The Course 8 slice that reader reads grows from `13`
   lines to `21` with this README (the probe's plant gave `17`, BLUE's `16`: their numbers, quoted).
6. `failure`, then `pin`: the shipped reader on the changed README prints md5 `cdb0d7e2…` three rounds, not the published `73c9cee2…`,
   and `chk28.py readme` ends with FAIL 2 and FAIL 6. The whole shipped receipt stops earlier still, at its own prose gate, because
   its slice now runs into Course 9's section. The pinned reader prints one md5, `8dfaf66f…`, on the README before and after this
   unit, three rounds each; it differs from the published capture by its shown `$` line only; `chk28.py readme` passes `35` checks
   and `chk28.py static` `10`. The pin is `harness/mirror/pin8.diff`: the `PIN8` line and six reads in `receipts.sh`, two lines in
   `chk28.py`; `receipts.md5` moves its `readme` line only.
7. `c8whole`: the whole `c8-unit28` receipt, in clones outside this repository, on the unedited tree and on the tree this unit leaves.
   Both stop at `counts`: `9315cb70…` three rounds, not the published `b71436ad…`. The one line that differs is Course 8's contract
   read on the day: it gained rules on `2026-11-24`, after that capture was made. That is Course 8's drift, named here and not
   repaired; the `counts` block and line stay as published. Before it stops, the pinned receipt prints `readme` `8dfaf66f…` three
   rounds and `chk28 readme` `35` checks with no FAIL. Its `api` capture is not reached in these runs; in one development
   measurement with a scratch `counts` line (not committed) it printed the published `fd32a451…` three rounds.
8. `readme`: the root README gains a `## Course 9 — REST APIs Done Right` section before its `Videos publish` line; three top lines
   are edited (the title, all nine courses, the folder line); Course 8's section and the roadmap line are byte-equal.
9. `writes`: the source lists `8` write mappings on the default run and `1` more under the `dev` profile (`POST /dishes`); the running
   JVM's mappings list the same `8`; the committed spec shows `6` operations that write, because the two PATCH handlers are one
   operation and the form post shares the JSON post's. Each handler's guard is read off the source: a request label (the pause
   route's `Idempotency-Key`, a header the caller mints), a shared token (`/shutdown`), or none. Each one's capture is a tracked line
   from an earlier unit, cited by file and line. No write is sent: the JVM's access log holds two GETs.
10. `spec`: the committed spec and the served document declare `0` security schemes and `0` requirements; the jar holds `0`
    Spring Security jars; `src/main` has `0` CORS lines. *Documenting Errors, Examples and Security* is called back by title: its
    `bearer` scheme lived on a harness copy, and the anchor's spec still has none.
11. `next`: *Spring Security — complete*, `44` units in `7` sections, read off the roadmap; *The Threat Model First* and *Testing
    Security* by title.
12. `exercise`: broken, the live read moves with the README; solved, one md5 on both READMEs and the one-line difference; the five
    refused variants each end with their own FAIL line, in every run.
13. `title`: "Unauthenticated Spring Boot REST Routes: Who Can Call Them", `58` characters, no clash among the registries' titles.

## The change, file by file

- `README.md` (the root): `+11 -3` against `e6a0ce1`.
- `c8-unit28/receipts.sh`: `+7 -6`, the pin. `c8-unit28/harness/chk28.py`: `+3 -2`, its two lines and a dated comment; its line `99`
  (part 3's frozen diff) is unmoved. `c8-unit28/receipts.md5`: the `readme` line only.
- `c8-unit28/README.md`: its `readme` block is the republished capture (one line differs), and one dated paragraph after
  RE-MEASURE 8's last bullet says what moved and why the `counts` capture now stops. No other sentence of that file is rewritten:
  its past tense is true of its own tree.
- `c9-unit26/`: this folder. Nothing under `c9-tiffinbox/`, `c9-unit01` to `c9-unit25`, no pom, no `_builders/` file.

## Which tree, which profile

`before`, the default run: H2 in memory, one JVM on `21150` with the one labelled flag that exposes `mappings` (never shipped),
asked two GETs, stopped by its recorded pid. No store, no container. The `c8-unit28` receipt runs its own JVM on `20670` inside its
clones.

## Unit 26's section

No new gloss. The exercise line is the brief's: see `exercise/README.md`. Earlier lessons are called back by title. The next course
is named by its title only.

## The captures

`advisory`, `before`, `counts`, `promise`, `readers`, `failure`, `pin`, `c8whole`, `readme`, `writes`, `spec`, `next`, `safety`,
`change`, `stale`, `frozen`, `exercise`, `title`: each is printed once per run of record into `.r-<name>.out` and hashed into
`receipts.md5`; the three runs print the same hashes.

## Measured, not shipped

The scratch copy of `before/` and its build; the `c8-unit28` clones (a temporary folder whose path holds a space, removed at the
end); the exercise's clone.

## Refused, named

- The hook's "eight" is a count of handlers. The spec's `6` operations and the `9` under `dev` are printed beside it; no sentence
  here calls the handlers routes or operations.
- `c8-unit28/README.md` is read by `c9-unit02`'s checker at two lines; neither line moves, and no frozen receipt is re-run.
- Course 8's live builder `_builders/s828.py` asserts that `c8-unit28/receipts.md5` is its evidence commit's and that each capture
  is the published one (its lines `50` and `58`). After this commit a run of it would stop there by design, as `s740.py` did at
  `7698e93`. The video is built and live; the builder is not edited and not run.
- The history check of `c8-unit28/receipts.sh` does not list `PIN8` (C8 (a): the seven places BLUE measured, no eighth).
- The whole `c8-unit28` receipt does not pass end to end today: it stops at `counts`, Course 8's drift.

## The repository, and the network

No network act in any run. The advisory read is unit 25's of the same day, filed under `rest-apis-done-right/_research/`.

## The folders, the harness and the ports

`harness/`: `chk26.py` (every check), `s926.py` (unit 25's prose gate with this unit's families added), `tree26.py`, `dur9.py`,
`ops9s3.py`, `mirror/pin8.diff`. `exercise/`: `README.md`, `SOLUTION.md`, `break.sh`, `apply.sh`, `check.sh`, `rd.sh`. Ports:
`21150` the one TiffinBox; `21151` to `21159` never bound; `20670` the Course 8 receipt's own, in its clones.

## Masks, filters and hygiene

Each capture masks this folder, the repository and the home folder. Every process is stopped by its pid. The docker socket is
pinned and only counted.

## Interrupted

No interrupt points were measured in this run: not captured, not said.

## Planted faults — each caught

The prose gate's own self-test (its plants refused, its near misses passed); the `readers` controls; the `spec` controls; the
exercise's five refused variants; the failure receipt itself. The wider plant list of the brief was not run: not captured, not said.

## What differed from the brief

- Every pick C1 to C12 is the orchestrator's (a). BLUE C9-U26's amendment rules over the prompt: this unit claims only
  `c8-unit28`'s `readme` capture.
- The brief's numbers that the print moved: the anchor changes are `20`, not `19`; the client's tests `6`, not `5`; the web tests
  `95`, not `93`; the slice `21` lines, not the probe's `17`; the shipped reader's md5 on the real README `cdb0d7e2…`, not BLUE's
  plant's `ff83cb31…`; the paid close is unit 25's `7` and `15`, never `23`.
- The root README's Course 9 section is the held run's text with two spans set as code (the section names and the advisory's
  id), so this unit's prose gate passes it; its md5 is the `readme` capture's, not the held run's `f10affc0…`.
- Cut for the cap, not captured, not said: the three `static` runs of flag 15 (the receipt's own static lines run in each run of
  record instead), the sealed run with its anchor folder moved aside, the SIGINT points, the brief's wider plant list, BLUE's
  two-line plant as a second row of the failure receipt, and `XU26C9`'s families beyond the ten this gate carries.

## For RED

The hook's eight handlers beside the spec's six operations; the live builder's lines `50` and `58`; the two `c9-unit02` reads of
`c8-unit28/README.md`; `PIN8` outside the history check; the whole `c8-unit28` receipt stopping at `counts` (Course 8's contract
drift, BLUE C9-U26 (c)); this unit's own receipt reads the root README live (its `readme` and `readers` captures), the next
course's finale pins it; F-31 is unchanged.

## The ledger rows this unit pays

C9-1 (the README once, its reader pinned), C9-10 and C9-10b (the hand-off read back), C9-10e (paid by unit 25), C9-13 (the next
course by title), C9-23 (the signed bill link, listed beside the writes by source). No new row.

Course 10, unit 44 (2026-12-10): the root README gained its Course 10 section, so this unit's two live reads of it were pinned to
`31a9744`, the commit that left the root README as this unit measured it: `receipts.sh`'s awk line (the Course 9 slice its prose gate
reads) and three lines of `harness/chk26.py` (the slice in `readers`, the file and its numstat in `readme`). Only those lines moved;
`receipts.md5`'s `file harness/chk26.py` line is the pinned file's md5. The published captures that read the README give the same bytes
as published (`../c10-unit44/`, `pin`).

Course 11 set-up (2026-12-10): a fourth line of `harness/chk26.py` was pinned the same way, `stale()`'s read of the root README
(`31a9744`); its output is byte-equal to the published one, and `receipts.md5`'s `file harness/chk26.py` line is that file's md5 again.

## The values the video may say

Each value below is a print of this unit's captures, the same in the three runs of record; the hook's counts are the `writes` prints,
never typed counts of their own.

<!-- values: begin -->
runs: 1 bash 3.2.57 2026-11-29 10:49 CET load1 2.28 · 2 bash 5.3.9 2026-11-29 10:54 CET load1 2.27 · 3 sealed clone (a path with a space) bash 3.2.57 2026-11-29 11:00 CET load1 9.07 · each: every capture = published (18) · check_unit9.py 26 --runlog PASS ×3
advisory: read day = USTART 2026-11-29 (unit 25's read stands) · list=260=filed · osv_middle=0 · MD5SUMS 15 verified
before: tree 131 5a51ff0f4f219442933c09ae7f373099 · web=95 client=6 (KeyedWriteTest 1) failures=0 · it_methods=14 it_classes=5 · lib=167 · spec=37341 B 4fd953f40012a2e70753ff179fabe19c ops=21 paths=19 · otel=1.68.0 · boot=4.1.3
counts: registry=26/5 · course10=44/7 (counted 44 unit lines, 7 section heads) · anchor_dirs=20 · links=6 (5 without c9-unit26) · commits=25
promise: handoff=196541dfbc2b07f7f89ed4e70cbca3c1 (:108) · pinned_file=2a866987eea96a5cb42553f5dfb319b3 · pinned_sentence=726bd7288807908e67237ce33149f606 · paid=U25 client leg 7, keyed leg 15
readers: receipts=196 hits=4 · builders=3 · live_before=7 live_after=0 · controls=8=6+2 · c9-unit02 reads=2 (byte-equal) · slice=13->21 · probe_plant=17 blue_plant=16 (theirs)
failure: unpinned_md5=cdb0d7e20be69d5f83e2ceb26a614900 ×3 · chk28=33 ok, FAIL 2+6 · whole shipped receipt: its prose gate refuses the slice (XU28)
pin: readme=73c9cee208ce63e9eb004ec453bfc19e->8dfaf66f07e38bbbb19dddc1605dbe1b on both READMEs ×3 · diff=1 line ($ line) · chk28_readme=35/0 · static=10/0 · receipts.md5 +1 -1 · pin8.diff 346b769fa470f2e50b4336556b590968
c8whole: baseline readme 73c9cee2 = published, counts 9315cb701545be13d7b795d47ae2d699 ≠ b71436adf1c94c1dcfa04796b04a9967 (stop) · pinned readme 8dfaf66f = published, chk28 35/0, counts 9315cb70 (stop) · drift=1 line (rules 146 -> 154) · contract 3f267e06094bc97ee07bf8d2c733d7a1 2026-11-24 04:49 · api fd32a451 ×3 measurement only
readme: before_lines=485 after_lines=493 · +11 -3 · section=before Videos publish · roadmap_line=equal · course8_section=equal
writes: source=8 mappings=8 spec_ops=6 dev=+1 (POST /dishes) · captures=8 of 8 cited · credential asked: /shutdown only (shared token) · non_get_lines=0
spec: securitySchemes=0 security=0 (committed and served) · spring_security_jars=0 · cors=0
next: course=Spring Security — complete units=44 sections=7 · The Threat Model First (:411) · Testing Security (:463)
safety: s828.py=d3576667 deck=00d666c5 script=14e9bb3b prompter=7fbe2eca mp4=d4c681f8 srt=98738d25 (start = end) · onscreen_lines=2 (:124 :152) · capture_lines_moved=1 · needs_vivek=no
exercise: broken=cdb0d7e2 FAIL (1) · solved=8dfaf66f PASS · refused=5 of 5
title: Unauthenticated Spring Boot REST Routes: Who Can Call Them · len=58 · clash=0
<!-- values: end -->
