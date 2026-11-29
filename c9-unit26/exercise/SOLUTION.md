# Unit 26 exercise: the solution

The pin is one line at the top of `c8-unit28/receipts.sh` and four reads inside its `readme()` function, each copied from the pinned
file this unit commits (`c8-unit28/receipts.sh`, lines `58`, `184`, `188`, `227`, `229`):

```bash
PIN8=7698e93                                         # 2026-11-29, Course 9 unit 26 (C9-1, Course 8's R.476, R.587): the root README as this unit's commit left it, pinned
  cp $WT/README.md .harness/readme-before.md; git -C .. show $PIN8:README.md > .harness/readme-after.md
  ... git -C .. diff --numstat $BASE $PIN8 -- README.md ...
  echo "\$ git -C .. show $PIN8:README.md"; view28 .harness/readme-after.md
  awk '/^## Course 8 — /{ f = 1 } f && /^Videos publish/ { exit } f && NF { print "  " $0 }' .harness/readme-after.md
```

The second step is `harness/chk28.py`: the two lines that find the shown `$` line and read the README name the same commit. The labels
stay as they were: only the shown `$` line names the pin. Then the capture is run again and `receipts.md5`'s `readme` line is the md5
that run printed. `apply.sh` makes exactly these edits, copying each line from the pinned file.

What it prints (solved):

```text
the readme capture's md5 on the README as it is: 8dfaf66f… · on 7698e93's README: 8dfaf66f… · the published capture: 73c9cee2…
the lines that differ from the published capture: 2
  < $ cat ../README.md
  > $ git -C .. show 7698e93:README.md
chk28.py readme on round 1: chk28=0 ok=35 fail=0
PASS: one md5 on the README before and after, the published capture but its $ line
```

Refused, each with its own FAIL line: three of the four reads pinned (the md5 still moves with the README), the pin naming `HEAD`
(it moves with the next commit), the labels rewritten too (more than one line differs), the md5 typed by hand without a run (the
line is not the run's md5), and the reads pinned while the shown `$` line still says `cat ../README.md` (the capture is the
published one byte for byte, so its shown command line names a read it no longer makes).
