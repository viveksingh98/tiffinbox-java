#!/usr/bin/env python3
"""edit26.py REPO DERIVE_OUT - Course 11 unit 26's ONE edit set outside its own folder (EV26 2026-12-22, RULING 105 (3); Course 10 unit 44's edit44.py
form), applied to REPO's working tree. Every count in the root README's new section is FILLED from derive26.py's printed lines (DERIVE_OUT), never typed
here. Each edit asserts that its old text occurs exactly the stated number of times. Files:
  README.md                      the title, the opening line, the folder line, one new section
  c10-unit44/receipts.sh         Course 10's finale reads the root README LIVE: pinned to d67b024, the commit that left it as that unit measured it;
                                 its list of what changed after its own commit ends at 2b9eb54, that unit's last commit (a later course sat in it)
  c10-unit44/harness/pin44.sh    the same README reads, pinned to d67b024
  c10-unit44/exercise/check.sh   its tree E, pinned to d67b024
  c10-unit44/README.md + harness/README.tmpl   one dated paragraph (the README is generated from the template: both carry it)
c10-unit44/receipts.md5 is NOT edited: the pins give back the published bytes."""
import re, sys, textwrap
R, dv = sys.argv[1], open(sys.argv[2], encoding="utf-8").read()
def g(rx):
    m = re.search(rx, dv, re.M); assert m, ("derive26 has no line for", rx); return m.groups()
nt, ns = g(r"len\(TITLES\) (\d+) - len\(SECTIONS\) (\d+) ")
names = g(r"^section names in order: (.*)$")[0].split(" | "); assert len(names) == int(ns)
cl, tt, dt, ct = g(r"^filed in all: (\d+) classes (\d+) tests - default-test (\d+) - container-tests (\d+)$"); assert int(dt) + int(ct) == int(tt)
assert g(r"^files of c11-tiffinbox that name a contract tool: (\d+) ")[0] == "0"
play = g(r"^PLAYLIST_NAME '([^']+)'")[0]
def edit(path, pairs):
    p = f"{R}/{path}"; s = open(p, encoding="utf-8").read()
    for old, new, *k in pairs:
        k = k[0] if k else 1; assert s.count(old) == k, ("count", path, old[:80], s.count(old), k); s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s)
sec = ", ".join(f"`{n}`" for n in names[:-1]) + f" and `{names[-1]}`"
body = (f"**TiffinBox under test**, in `c11-unitNN/` ({nt} units, {ns} sections), with the long-lived project in `c11-tiffinbox/`. Its sections, as the "
        f"registry names them: {sec}, whose capstone files a count for every test class and compares it with what ran. On that capstone's tree "
        f"`mvn verify` runs `{tt}` tests in `{cl}` classes: `{dt}` in `package`, which needs no Docker, and `{ct}` more in containers. The project holds "
        f"no contract test: `c11-unit19/` and `c11-unit20/` keep theirs on copies beside it.")
SEC = f"## Course 11 — {play}\n" + "\n".join(textwrap.wrap(body, 140, break_on_hyphens=False)) + "\n\n"
edit("README.md", [
    ("*REST APIs Done Right* and *Spring Security — complete* (Learn Programming with Vivek)", f"*REST APIs Done Right*, *Spring Security — complete* and *{play}* (Learn Programming with Vivek)"),
    ("Every unit of all ten courses builds", "Every unit of all eleven courses builds"),
    ("Course 10 in `c10-unitNN/` + `c10-tiffinbox/`.", "Course 10 in `c10-unitNN/` + `c10-tiffinbox/`; Course 11 in `c11-unitNN/` + `c11-tiffinbox/`."),
    ("\nVideos publish a few per day", "\n" + SEC + "Videos publish a few per day")])
SH = 'git -C "$R" show d67b024:README.md'
edit("c10-unit44/receipts.sh", [
    ("""{ print "    | " $0 }' "$R/README.md\"""", """{ print "    | " $0 }' <(""" + SH + ")"),
    ("""/^Videos publish/ { exit } f' "$R/README.md" | grep -c 'starts from')\"""", """/^Videos publish/ { exit } f' <(""" + SH + """) | grep -c 'starts from')\""""),
    ("git -C \"$R\" diff --numstat d67b024 -- . ':!c10-unit44'", "git -C \"$R\" diff --numstat d67b024 2b9eb54 -- . ':!c10-unit44'"),
    ("diff --name-only d67b024 -- README.md", "diff --name-only d67b024 2b9eb54 -- README.md"),
    ("  mkdir -p \"$P/added\"; for f in", "  mkdir -p \"$P/added\" \"$P/root\"; " + SH + " > \"$P/root/README.md\"; for f in"),
    ("bash \"$H/scan.sh\" $fl ../README.md ../c10-tiffinbox/README.md", "bash \"$H/scan.sh\" $fl \"$P/root/README.md\" ../c10-tiffinbox/README.md"),
    ("set -u\nU=$(cd", "# Course 11 unit 26 (2026-12-22): the root README gained its Course 11 section, so every read of it here is pinned to d67b024, and the edit capture's\n"
     "# list of what changed after d67b024 ends at 2b9eb54, this unit's last commit (its printed label is unchanged: the published bytes).\nset -u\nU=$(cd")])
edit("c10-unit44/harness/pin44.sh", [
    ("git -C \"$R\" show 31a9744:README.md > \"$W/pin.md\"; sl \"$W/pin.md\" > \"$W/a.md\"",
     "git -C \"$R\" show 31a9744:README.md > \"$W/pin.md\"; sl \"$W/pin.md\" > \"$W/a.md\"\n"
     "git -C \"$R\" show d67b024:README.md > \"$W/e.md\"   # Course 11 unit 26 (2026-12-22): the EDITED README = unit 44's own commit's, no longer the working tree's"),
    ("(cd \"$R/c9-unit26\" && eval \"$(echo \"${PL#*:}\" | sed \"s#> ", "(cd \"$R/c9-unit26\" && eval \"$(echo \"${PL#*:}\" | sed \"s#\\.\\./README\\.md#\\\"$W/e.md\\\"#; s#> "),
    ("grep -c '^## Course 10 — ' \"$R/README.md\"", "grep -c '^## Course 10 — ' \"$W/e.md\""),
    ("all eight' \"$R/README.md\"", "all eight' \"$W/e.md\"")])
edit("c10-unit44/exercise/check.sh", [
    ("cp \"$REPO/README.md\" \"$S/$t/README.md\"", "git -C \"$REPO\" show d67b024:README.md > \"$S/$t/README.md\"")])
PA = ("- *Course 11, unit 26 (2026-12-22), one later commit:* the root README gained its Course 11 section, so this unit's live reads of it are pinned to\n"
      "  `d67b024`, the commit that left it as this unit measured it: `receipts.sh` (the new section, the scan), `harness/pin44.sh` and\n"
      "  `exercise/check.sh` (the tree E). The edit capture's list of later files ends at `2b9eb54`, this unit's last commit: it had been listing\n"
      "  Course 11's files. `receipts.md5` is not edited. With the pins, seven captures are its published bytes again or still; `readers` and `pin` are\n"
      "  not, and were not before that commit: they count scripts of the whole repository (`../c11-unit26/`, `readers`).\n")
for f in ("c10-unit44/README.md", "c10-unit44/harness/README.tmpl"): edit(f, [("\n\n## UNMEASURED\n", "\n" + PA + "\n## UNMEASURED\n")])
print(f"edit26: 6 files edited - README section filled from derive26: {nt} units, {ns} sections, {tt} tests in {cl} classes, {dt} + {ct}")
