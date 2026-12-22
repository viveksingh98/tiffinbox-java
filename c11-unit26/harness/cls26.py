#!/usr/bin/env python3
"""cls26.py TRACK TREE [PLANT] - Course 11 unit 26: every script that still reads the repository's root README.md off the WORKING TREE. Course 10 unit
44's cls44.py classed every reader, pinned or not; this one looks for the LIVE read, in more places: receipts.sh, harness/ AND exercise/ of every unit
folder of TREE (frozen trees before/ after/ step0/ and this unit left out), and every course's _builders/*.py under TRACK (this unit's own builder left
out). Forms: NAMED (the file by a path to the root), EXISTS (a test that it is there), UNNAMED (a git diff of one commit against the whole working
tree: the README is in it, no line says so), TEXT (a string that names it, no read). A read inside a comment line is not one. Totals of files are not printed (every lane adds files; the output
is hashed). PLANT adds one file. Prints one line per script: its form, its line numbers."""
import glob, os, re, sys
L, D = sys.argv[1], sys.argv[2]
out = []
for base, dn, fn in os.walk(D):
    rel = os.path.relpath(base, D); top = rel.split("/")[0]
    if rel == ".": dn[:] = [d for d in dn if re.match(r"^c\d+-unit\d\d$|^unit\d\d$", d) and d != "c11-unit26"]; continue
    dn[:] = [d for d in dn if d not in ("before", "after", "step0", "target", ".harness", ".m2-demo", "anchor") and not os.path.islink(os.path.join(base, d))]
    out += [(os.path.join(rel, f), os.path.join(base, f)) for f in fn if re.search(r"\.(sh|py)$", f) and (f == "receipts.sh" or re.search(r"/(harness|exercise)(/|$)", "/" + rel))]
out += [(os.path.relpath(p, L), p) for p in glob.glob(os.path.join(glob.escape(L), "*", "_builders", "*.py")) if os.path.basename(p) != "s1126.py"]
if len(sys.argv) > 3: out.append(("<PLANT>", sys.argv[3]))
NAMED = re.compile(r'''\$\{?(?:R|REPO|UP)\}?/README\.md|(?:open|rd|md5f)\((?:f"\{(?:REPO|TJ|D)\}/README\.md"|os\.path\.join\((?:REPO|TJ), "README\.md"\))|f"\{REPO\}/\{p\}"\) for p in \([^)]*"README\.md"''')
UP1 = re.compile(r'(?:\s|<\()\.\./README\.md(?=[\s;)]|$)')
TEXT = {"c10-unit44/harness/edit44.py": "the old text of an edit", "c6-unit32/receipts.sh": "a message", "c7-unit40/receipts.sh": "a count of the words in a cut-out function",
        "c9-unit26/harness/chk26.py": "a planted control"}   # each line read by a person, 2026-12-22: the name stands in a string, no file is opened
TREE = re.compile(r"\bdiff (?:-\S+ )*(?:[0-9a-f]{7}|\$[A-Z]\w*) (?:-- (?:\.|README\.md)(?=[ )|]|$)|\|)")
found = {}
for rel, p in sorted(out):
    for i, l in enumerate(open(p, encoding="utf-8", errors="replace"), 1):
        if l.lstrip().startswith("#"): continue
        named = NAMED.search(l) or (UP1.search(l) if rel.endswith("receipts.sh") or rel == "<PLANT>" else None)
        if named and rel in TEXT and not re.search(r"\[ -[fs] ", l): found.setdefault((rel, "TEXT"), []).append(i); continue
        k = ("EXISTS" if re.search(r'\[ -[fs] ', l) else "NAMED") if named else ("UNNAMED" if TREE.search(l) else None)
        if k: found.setdefault((rel, k), []).append(i)
for (rel, k), n in sorted(found.items()): print(f"  {k:7} {rel} :{' :'.join(map(str, n))}" + (f" ({TEXT[rel]})" if k == "TEXT" else ""))
print("  scripts by form: " + " - ".join(f"{k} {len([1 for r, q in found if q == k])}" for k in ("NAMED", "UNNAMED", "EXISTS", "TEXT")))
