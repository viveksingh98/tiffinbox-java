#!/usr/bin/env python3
# cls44.py — Course 10 unit 44 (from the S7B probe's cls44.py, the classifier unchanged): every file the widened H5.2 regex hits, classed by READING
# EACH MATCH LINE — ROOT (the repository's own README: `show <rev>:README.md`, a receipt's `../README.md`), UNIT (a unit's own README), ANCHOR (a
# course anchor's README), KEY (a bare "README.md" label), OTHER (printed as a context, to be read by a person). Files searched: every
# L/*/_builders/*.py on disk, and REPO's receipts.sh + harness/*.sh|*.py AT HEAD (read with git cat-file, so a sparse clone answers the same),
# EXCEPT c10-unit44/ (this unit's own scripts read the README by `git show <rev>:` and are not a reader of the course's README).
# No date and no per-file builder text in the summary (the capture is hashed ×3). usage: python3 -I cls44.py L REPO [PLANT]
import sys, re, glob, os, subprocess
L = sys.argv[1]; D = sys.argv[2]; files = sorted(glob.glob(os.path.join(L, '*', '_builders', '*.py'))); NB = len(files)
dl = [l for l in subprocess.run(['git', '-C', D, 'ls-tree', '-r', '--name-only', 'HEAD'], capture_output=True, text=True).stdout.splitlines()
      if re.search(r'(^|/)receipts\.sh$|/harness/[^/]+\.(sh|py)$', l) and not l.startswith('c10-unit44/')]
blob = {}
p = subprocess.run(['git', '-C', D, 'cat-file', '--batch'], input=''.join(f'HEAD:{l}\n' for l in dl).encode(), capture_output=True).stdout
i = 0
for l in dl:
    hdr_end = p.index(b'\n', i); n = int(p[i:hdr_end].split()[2]); blob[l] = p[hdr_end + 1:hdr_end + 1 + n].decode('utf-8', 'replace'); i = hdr_end + 1 + n + 1
files += ['D/' + l for l in dl]
if len(sys.argv) > 3: files.append(sys.argv[3])
def text(f): return blob[f[2:]] if f.startswith('D/') else open(f, errors='replace').read()
RX = re.compile(r'''(\.\./README\.md|show [^ ]*:README\.md|cat \.\./README|README\.md["']\))''')
OCC = re.compile(r'''([\w{}\[\]./$-]*)README\.md''')
def line_class(l, m):
    pre = m.group(1); before = l[:m.start()]
    if pre.endswith('../'): return 'ROOT'
    if re.search(r'show\s+\S*:$', before + pre) or (pre == '' and re.search(r'''show[" ,]+(f?["']?\{?[\w$]+\}?["']?[ ,]*)?$''', before.rstrip('f"\' ').rstrip() + ' ')): return 'ROOT'
    if pre == '' and re.search(r'''(show|gitb?\("show",)\s*f?["']?\{?[\w$]+\}?\s+$''', before): return 'ROOT'
    if pre == '' and re.search(r'''show",\s*f?["'][^"']*:$''', before): return 'ROOT'   # S7B pass 2: git("show", f"{EVC}:README.md")
    if re.search(r'c\d+-tiffinbox/$', pre): return 'ANCHOR'   # S7B pass 2: a course anchor's own README (not the root)
    if re.search(r'(unit[{\d]|\{R\}/|R \+ "/|exercise/|harness/|attack/|solution/|c\d+-unit|after/|before/|anchor/|\$UP/|[A-Z] \+ "/)', pre + before[-30:]): return 'UNIT'   # S7B pass 2: + after/ before/ anchor/ $UP/ X + "/
    if pre == '' and re.search(r'''(open\(|join\([^)]*,\s*)f?["']$''', before): return 'UNIT'   # S7B: open("README.md") / join(<folder arg>, "README.md"): the unit's (receipts cd to their folder)
    if pre == '' and before.endswith(('"', "'")): return 'KEY'
    return 'OTHER'
counts = {'ROOT': [], 'UNIT': [], 'OTHER': []}; nfiles = 0; lines_total = {'ROOT': 0, 'UNIT': 0, 'KEY': 0, 'OTHER': 0, 'ANCHOR': 0}
for f in files:
    txt = text(f).splitlines()
    if not any(RX.search(l) for l in txt): continue
    nfiles += 1; cls = set(); why = []
    for i, l in enumerate(txt, 1):
        for m in OCC.finditer(l):
            c = line_class(l, m); cls.add(c); lines_total[c] += 1
            if c in ('ROOT', 'OTHER'): why.append(f"{c}@{i}: {l.strip()[:150]}")
    fc = 'ROOT' if 'ROOT' in cls else ('OTHER' if 'OTHER' in cls else 'UNIT')
    rel = f if f.startswith('D/') else (f.replace(L + '/', 'L/') if f.startswith(L) else '<PLANT temp file>')
    counts[fc].append((rel, why))
print(f"files searched {len(files)} (L builders {NB} · D receipts.sh {sum(1 for l in dl if l.endswith('receipts.sh'))} · D harness {sum(1 for l in dl if '/harness/' in l)}{' · + 1 PLANT' if len(sys.argv) > 3 else ''}) · matching the H5.2 regex {nfiles} · classed ROOT {len(counts['ROOT'])} · UNIT {len(counts['UNIT'])} · OTHER {len(counts['OTHER'])}")
print(f"README.md occurrences on all lines of the matching files: ROOT {lines_total['ROOT']} · UNIT {lines_total['UNIT']} · ANCHOR {lines_total['ANCHOR']} · KEY {lines_total['KEY']} · OTHER {lines_total['OTHER']}")
oth = {}
for k in ('OTHER',):
    for rel, why in counts[k]:
        for w in why:
            if w.startswith('OTHER@'):
                for m in re.finditer(r'.{0,50}README\.md.{0,20}', w.split(': ', 1)[1]): oth.setdefault(re.sub(r'\d+', 'N', m.group(0)), set()).add(rel)
print(f"OTHER occurrence contexts (digits -> N), distinct {len(oth)}")
pass
for k in ('ROOT',):
    print(f"  {k} files: L builders {sum(1 for r, _ in counts[k] if r.startswith('L/'))} · D {sum(1 for r, _ in counts[k] if r.startswith('D/'))}")
    for rel, why in sorted(counts[k]): print(f"  {k} {rel}")
