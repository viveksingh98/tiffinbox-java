#!/usr/bin/env python3
"""edit44.py REPO DERIVE_OUT — Course 10 unit 44's ONE edit set (C10-1, ⚑S7-7), applied to REPO's working tree. Every count in the root
README's new section is FILLED from derive44.sh's printed lines (DERIVE_OUT), never typed here (the S7B probe's readme44.py, its literals made
arguments, its "starts from" clause removed). Each edit asserts its old text occurs exactly once. Files: README.md · c9-unit26/receipts.sh
(line 94 pinned) · c9-unit26/harness/chk26.py (lines 174, 180, 186 pinned) · c9-unit26/receipts.md5 (its `file harness/chk26.py` line) ·
c9-unit26/README.md (one dated paragraph) · c10-tiffinbox/README.md (one dated paragraph at the end)."""
import hashlib, re, sys, textwrap
R, dv = sys.argv[1], open(sys.argv[2], encoding="utf-8").read()
def g(rx):
    m = re.search(rx, dv, re.M); assert m, ("derive44 has no line for", rx); return m.groups()
nt, ns, _ = g(r"len\(TITLES\) (\d+) · len\(SECTIONS\) (\d+) · TITLES\['01'\] (.*)$")
names = g(r"^section names in order: (.*)$")[0].split(" | ")
ww, wi = g(r"tiffinbox-web: default-test \(surefire, not \*IT\) \d+ classes / (\d+) @Test lines · container-tests \(surefire's second execution, \*IT\) \d+ classes / (\d+) @Test")
wc = g(r"tiffinbox-client: default-test \(surefire, not \*IT\) \d+ classes / (\d+) @Test")[0]
wis = g(r"tiffinbox-issuer: default-test \(surefire, not \*IT\) \d+ classes / (\d+) @Test")[0]
assert len(names) == int(ns)
def edit(path, pairs):
    p = f"{R}/{path}"; s = open(p, encoding="utf-8").read()
    for old, new in pairs:
        assert s.count(old) == 1, ("not exactly once", path, old[:70], s.count(old)); s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s)
sec = ", ".join(f"`{n}`" for n in names[:-1]) + f" and `{names[-1]}`"
body = (f"**TiffinBox locked down**, in `c10-unitNN/` ({nt} units, {ns} sections), with the long-lived project in `c10-tiffinbox/`. Its sections, "
        f"as the registry names them: {sec}, whose capstone signs Asha in through a local identity provider and calls the API with a token from "
        f"TiffinBox's own authorization server. At the end the web module's tests are `{ww} + {wi}` (the second count runs in containers), the "
        f"client's `{wc}` and the issuer's `{wis}`.")
SEC = "## Course 10 — Spring Security — complete\n" + "\n".join(textwrap.wrap(body, 140, break_on_hyphens=False)) + "\n\n"
edit("README.md", [
    ("*Spring Data beyond JPA* and *REST APIs Done Right* (Learn Programming with Vivek)",
     "*Spring Data beyond JPA*, *REST APIs Done Right* and *Spring Security — complete* (Learn Programming with Vivek)"),
    ("Every unit of all nine courses builds", "Every unit of all ten courses builds"),
    ("Course 9 in `c9-unitNN/` + `c9-tiffinbox/`.", "Course 9 in `c9-unitNN/` + `c9-tiffinbox/`; Course 10 in `c10-unitNN/` + `c10-tiffinbox/`."),
    ("\nVideos publish a few per day", "\n" + SEC + "Videos publish a few per day")])
edit("c9-unit26/receipts.sh", [(
    "awk '/^## Course 9 — /{ f = 1 } f && /^Videos publish/ { exit } f { print }' ../README.md > .r-lock/c9sec.md",
    "awk '/^## Course 9 — /{ f = 1 } f && /^Videos publish/ { exit } f { print }' <(git -C .. show 31a9744:README.md) > .r-lock/c9sec.md")])
edit("c9-unit26/harness/chk26.py", [
    ('s1 = sl(rd(os.path.join(REPO, "README.md")))', 's1 = sl(git("show", "31a9744:README.md"))'),
    ('new = rd(os.path.join(REPO, "README.md"));', 'new = git("show", "31a9744:README.md");'),
    ('ns = git("diff", "--numstat", H25, "--", "README.md")', 'ns = git("diff", "--numstat", H25, "31a9744", "--", "README.md")')])
h = hashlib.md5(open(f"{R}/c9-unit26/harness/chk26.py", "rb").read()).hexdigest()
m5 = open(f"{R}/c9-unit26/receipts.md5", encoding="utf-8").read()
old = [l for l in m5.split("\n") if l.startswith("file harness/chk26.py ")]; assert len(old) == 1
edit("c9-unit26/receipts.md5", [(old[0] + "\n", f"file harness/chk26.py {h}\n")])
P26 = ("Course 10, unit 44 (2026-12-10): the root README gained its Course 10 section, so this unit's two live reads of it were pinned to\n"
       "`31a9744`, the commit that left the root README as this unit measured it: `receipts.sh`'s awk line (the Course 9 slice its prose gate\n"
       "reads) and three lines of `harness/chk26.py` (the slice in `readers`, the file and its numstat in `readme`). Only those lines moved;\n"
       "`receipts.md5`'s `file harness/chk26.py` line is the pinned file's md5. The published captures that read the README give the same bytes\n"
       "as published (`../c10-unit44/`, `pin`).\n\n")
edit("c9-unit26/README.md", [("\n## The values the video may say", "\n" + P26 + "## The values the video may say")])
PA = ("\n*Course 10, unit 44 (2026-12-10): three open rows, said as this course leaves them. Sentences above hand two of them to this course,\n"
      "and this course does not pay them. The committed spec's missing security scheme (\"no security scheme (*The Threat Model First*,\n"
      "Course 10)\") is not paid by Course 10, and no later course on the roadmap names it yet; nor is TLS for a client that TiffinBox calls.\n"
      "The rate limiter's key, the remote address (\"limited by this bucket and by nothing else (*Spring Security — complete*)\"), is handed\n"
      "on by name to *Microservices & Spring Cloud*, \"Gateway in Depth\". The sentences above stay as written; this note supersedes them.*\n")
s = open(f"{R}/c10-tiffinbox/README.md", encoding="utf-8").read(); assert s.endswith("\n") and "Course 10, unit 44 (" not in s
open(f"{R}/c10-tiffinbox/README.md", "w", encoding="utf-8").write(s + PA)
print(f"edit44: 6 files edited · README section filled from derive44: {nt} units · {ns} sections · web {ww} + {wi} · client {wc} · issuer {wis} · chk26.py md5 {h}")
