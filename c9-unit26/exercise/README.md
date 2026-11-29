# Unit 26 exercise: pin a receipt's read of the front page

**Your turn:** a receipt reads the front page live. Pin it to the commit it measured, so only its shown command line changes.

The receipt is Course 8 unit 28's `readme` capture, the part of `c8-unit28/receipts.sh` that reads the repository's root `README.md`.
Work in a full clone of this repository, never in the folder you cloned from: the capture rewrites the clone's `c8-unit28/.harness`.

```bash
git clone --no-hardlinks <this repository> /tmp/u26-copy
cp README.md /tmp/u26-copy/README.md      # the root README with the Course 9 section, if your clone does not have it yet
c9-unit26/exercise/break.sh /tmp/u26-copy # c8-unit28's reader as unit 25's commit shipped it: the README read live
c9-unit26/exercise/check.sh /tmp/u26-copy
```

`check.sh` runs the capture three rounds on the clone's README as it is, then on the README as `7698e93` left it, then puts the
README back. `rd.sh` is the helper both scripts use: it cuts `mask()`, the helpers and `readme()` out of the clone's own
`receipts.sh`, so nothing is retyped. No JVM, no Maven, no network.

What it prints (broken):

```text
the readme capture's md5 on the README as it is: cdb0d7e2… · on 7698e93's README: 73c9cee2… · the published capture: 73c9cee2…
FAIL (1) the live read moved with the README
FAIL (2) the capture differs from the published one in more than its $ line
FAIL (4) receipts.md5's readme line (73c9cee2…) is not the md5 this run printed (cdb0d7e2…)
FAIL (5) chk28.py readme does not pass: FAIL 2: the lines that differ …;FAIL 6: the README read live …
```

Its scope is the `readme()` function. The receipt's other reads of the README (its prose gate's slice) and `chk28.py`'s two lines are
the whole pin's; `SOLUTION.md` names them as the second step.
