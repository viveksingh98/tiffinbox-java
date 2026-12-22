# c11-unit26 — Course 11, unit 26: What's Next: A Different Concurrency Model (no file of the application changes)

The course's last unit. It reads a live promise back against the course, reads the course's counts off their own files, changes the repository's front page once, and names the next course. No file of `../c11-tiffinbox` moves. Run it: `bash c11-unit26/receipts.sh` (no JVM, no Maven, no container, no port, no network; it needs this repository's full history and the course folders beside it: `TRACK=...`, `T11=...`, see the script's header).

One commit changes six files outside this folder, all text and scripts [`.r-edit.out`]: the root `README.md` (+10 −3: the title, the opening line, the folder line, one new section) and five files of `../c10-unit44/`, the only finale that still read that front page live in checks we can run here.

## The files
- `harness/derive26.py` — every count, read off its source: the registry, this repository's folders, unit 25's filed lists, the test source of two trees, the roadmap's heading for the next course's name.
- `harness/promise26.py` — Course 10's live sentence against the registry, with two plants. `harness/day26.py` + `harness/record/day-2026-12-22.txt` — the two counts that move daily, recorded once with their date.
- `harness/edit26.py` — the one edit set outside this folder; the receipt re-applies it to `f73370b` and compares every file.
- `harness/cls26.py` — who reads the front page off the working tree. `harness/readers26.sh` — the earlier finales' own checks, run on three trees.
- `harness/chk26.py`, `scan.sh`, `secrets26.py` — the checks over the captures and this README, each with its plant.

## What was measured
- THE PROMISE. Course 10's last lesson, live, said: "Testing Spring Apps, listed as twenty-six units in five sections." The registry holds 26 units and 5 sections: PASS. On a scratch registry with one title removed it holds 25: FAIL. With one section removed it holds 4: FAIL. [`.r-promise.out`]
- THE COURSE. Units per section: 5, 6, 7, 5, 3. The 25 units before this one each have a README, a receipt and an exercise; their receipts publish 185 captures. [`.r-counts.out`]
- THE SUITE, BEFORE AND AFTER THE COURSE. One rule counts both trees: Course 10's last tree holds 215 tests in 61 classes, this course's last tree 221 in 66. Five classes and six tests were added; no class went, and no class's count changed. [`.r-counts.out`]
- The end is the number unit 25 measured: its `mvn verify` ran 221 tests, 206 of them in `package` and 15 in containers. This unit reads that unit's filed list; it does not run Maven. The two contract harnesses, 1 test and 2 tests, are counted apart; the project itself names no contract tool. [`.r-counts.out`]
- THE FRONT PAGE GREW, AND ONE CHECK BROKE. With the new front page alone, four of the 54 checks of Course 10's finale are red. Three of them the front page broke: a slice of it that had 15 lines has 22. The fourth was red before this unit (next line). [`.r-readers.out`]
- A READER THAT NAMES NO README. `c10-unit44/receipts.sh` also compared one commit with the whole working tree. No search for the file's name finds that line, and it had been listing Course 11's files since this course began, so one check was already red. Both forms are now pinned to commits. [`.r-readers.out`]
- WITH THE PINS all 54 checks are green, and seven of that unit's nine captures are its published bytes again; four were before this unit. The other two, `readers` and `pin`, count scripts of the whole repository and were not its published bytes before this unit either. [`.r-readers.out`]
- THE OLDER FINALES. Courses 5, 6, 7 and 8: their front-page captures are the published bytes on all three trees. Course 9: four of the six captures run here are; `readers` and `next` were not before this unit either. [`.r-readers.out`]
- THE NEXT COURSE, by name: *Reactive Spring*, the roadmap's heading after this course. [`.r-counts.out`]
- Dated, not a property of the course: on 2026-12-22, 18 lessons were live and 25 were built. [`.r-counts.out`]

## For the script — MAY say (each rests on the capture named)
- The previous course's last lesson promised twenty-six units in five sections. The registry holds twenty-six and five: the check passes. [.r-promise.out]
- With one title removed from a copy it finds twenty-five, and fails; with one section removed it finds four, and fails. [.r-promise.out]
- Five sections: five, six, seven, five and three lessons. [.r-counts.out]
- Every one of the twenty-five lessons before this one has a receipt and an exercise in the repository. [.r-counts.out]
- Those receipts publish one hundred and eighty-five captures. [.r-counts.out]
- This course started from a suite of two hundred and fifteen tests, and leaves two hundred and twenty-one on its last tree: six tests and five classes more, and none taken away. [.r-counts.out]
- Two hundred and six of them run without Docker, and fifteen in containers, as the capstone measured. [.r-counts.out]
- The project holds no contract test; the two contract harnesses keep theirs beside it, one and two. [.r-counts.out]
- One commit, six files outside this lesson's folder, and no file of TiffinBox. [.r-edit.out]
- The front page grew by one section, and three checks of the previous course's last lesson went red: a slice of fifteen lines had become twenty-two. [.r-readers.out]
- One reader never names the file: it compares a commit with the whole working tree. [.r-readers.out]
- With the reads pinned to a commit, all fifty-four of its checks are green. [.r-readers.out]
- The next course is Reactive Spring. [.r-counts.out]

## MAY NOT say
- You are employable now, or job-ready, or any word about a viewer's work. (No file of this course can measure it; the roadmap proposed the marker, no lesson promised it. Declined.)
- Anything of the next course but its name: no unit, no count, no date, no "coming soon", no download. (It is not built.)
- Reactive is faster, better, or what TiffinBox needs. (Nothing here measured it.)
- The course added only six tests of work. (Six is what the project's suite gained; most lessons measured on copies and left the project as it was.)
- Two hundred and twenty-one ran in this lesson. (They were counted from files here; unit 25 ran them.)
- Two hundred and twenty-one with the contract harnesses in it, or "TiffinBox's contract test". (One and two are counted apart.)
- The tests of Course 10 are unchanged. (Their counts are; their source was not compared.)
- Green in CI, or on GitHub. (No run exists there.)
- All twenty-six lessons are live. (On the day read, eighteen were; say a live count only with its date, or not at all.)
- Twenty-six receipts. (The rows count the twenty-five before this one.)
- Every earlier finale's receipt was run whole. (Their front-page checks were; see below.)
- The front page broke four checks. (Three; one was red before it.)
- Every reader is pinned. (Course 9's finale still reads the front page live in captures not run here.)

## No exercise
The course's contract asks every unit for one exercise except the finale. The last two finales shipped the pin as theirs; this one is the same pin a third time, so it is shown, not set.

## What this receipt does NOT run
- The parts of `c5-unit30`, `c6-unit32` and `c8-unit28` that build or start a server: they do not read the front page.
- `c9-unit26/receipts.sh` whole: it stops at its own date rule. Its captures `failure`, `pin`, `exercise` and `change` read the front page, or the whole working tree, live. Its `pin` prints the front page's md5, so it has not been its published bytes since Course 10's finale changed that page. Found here, not repaired here.
- The builders of earlier finales: they sit outside this repository. `cls26.py` lists the one live read among them (`s740.py`: the page's md5 at both ends of its own run, against no fixed value).
- `mvn verify`: unit 25's receipt.
