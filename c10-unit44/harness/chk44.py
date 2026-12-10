#!/usr/bin/env python3
"""chk44.py — Course 10 unit 44's checks over its own captures and README (run by receipts.sh after the captures exist). Each check names the
capture it reads and a regex one line (or block) of it must match (MULTILINE). Then each check's PLANT: the capture text with the first match
replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported as BROKEN). The card's word count and the notes'
duration words are planted by adding words. usage: chk44.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("edit", "counts", "promise", "readers", "pin", "open", "exercise", "scan")}; F["README"] = rd("README.md")
C = [
 ("edit-six-files", "edit", r"^  files changed outside c10-unit44/: 6 · the edit set's six: 6 · any other path: 0$"),
 ("edit-no-code", "edit", r"^  c10-tiffinbox/ changed outside its README\.md: 0 \(no code, no test\)$"),
 ("edit-root-readme", "edit", r"^  10\t3\tREADME\.md$"),
 ("edit-chk26-three", "edit", r"^  3\t3\tc9-unit26/harness/chk26\.py$"),
 ("edit-receipts-one", "edit", r"^  1\t1\tc9-unit26/receipts\.sh$"),
 ("edit-generated", "edit", r"^  README\.md: the generator's output = the working file: yes\n  c9-unit26/receipts\.sh: the generator's output = the working file: yes\n  c9-unit26/harness/chk26\.py: the generator's output = the working file: yes\n  c9-unit26/receipts\.md5: the generator's output = the working file: yes\n  c9-unit26/README\.md: the generator's output = the working file: yes\n  c10-tiffinbox/README\.md: the generator's output = the working file: yes$"),
 ("edit-no-starts-from", "edit", r"· 'starts from' in the new section: 0$"),
 ("counts-registry", "counts", r"^PLAYLIST_NAME 'Spring Security — complete' · len\(TITLES\) 44 · len\(SECTIONS\) 7 · TITLES\['01'\] 'The Threat Model First'$"),
 ("counts-sections", "counts", r"S1 'The Architecture': 6 .* S2 'Authentication': 9 .* S3 'Sessions': 4 .* S4 'OAuth2 and OIDC': 9 .* S5 'Authorization': 7 .* S6 'Browser and Protocol Defences': 5 .* S7 'Proving It': 4 \(units 41-44\) · total 44$"),
 ("counts-course11", "counts", r"^  470:### COURSE 11 — Testing Spring Apps \(26 units · 5 sections\)$"),
 ("counts-folders", "counts", r"^== \(3\) c10-unitNN folders at HEAD \(git ls-tree\) 44 · highest c10-unit44 "),
 ("counts-web", "counts", r"^  tiffinbox-web: default-test \(surefire, not \*IT\) 51 classes / 192 @Test lines · container-tests \(surefire's second execution, \*IT\) 6 classes / 15 @Test lines$"),
 ("counts-client", "counts", r"^  tiffinbox-client: default-test \(surefire, not \*IT\) 3 classes / 6 @Test lines"),
 ("counts-issuer", "counts", r"^  tiffinbox-issuer: default-test \(surefire, not \*IT\) 1 classes / 2 @Test lines"),
 ("counts-quote", "counts", r"^  the quote between its quotes: bytes 320 · md5 (\w{32}) \(ledger: 320 B, \1\)$"),
 ("promise-pass", "promise", r"^CHECK the registry today \(java10_series\.py\): .* / got 44 · 7 · 'The Threat Model First' / PASS$"),
 ("promise-plant-fail", "promise", r"^CHECK PLANT a scratch registry copy, TITLES\['43'\] removed \(one line\): .* / got 43 · 7 · 'The Threat Model First' / FAIL$"),
 ("readers-root-12", "readers", r"^files searched \d+ \(.*\) · matching the H5\.2 regex \d+ · classed ROOT 12 · UNIT \d+ · OTHER \d+$"),
 ("readers-plant-13", "readers", r"\+ 1 PLANT\) · matching the H5\.2 regex \d+ · classed ROOT 13 "),
 ("pin-diff", "pin", r"^  9\t0\tc9-unit26/README\.md\n  4\t4\tc9-unit26/harness/chk26\.py\n  1\t1\tc9-unit26/receipts\.md5\n  1\t1\tc9-unit26/receipts\.sh$"),   # Course 11 set-up 2026-12-10: + stale()'s pin and its dated line
 ("pin-stale-pinned", "pin", r"reads in stale\(\) of 31a9744:README\.md: 1 · open\(\) of the working README in stale\(\): 0$"),
 ("pin-md5-line", "pin", r"file line for harness/chk26\.py = the file's md5: yes · its other 29 lines = 31a9744's: yes$"),
 ("pin-a-8", "pin", r"^  \(a\) 31a9744's README \(control\): slice 8 lines "),
 ("pin-b-15-live", "pin", r"^  \(b\) the EDITED README, the line as published \(live\): slice 15 lines .* '## Course 10' in it: 1$"),
 ("pin-c-equal", "pin", r"^  \(b\) = \(a\): no · \(c\) = \(a\): yes · the working README holds '## Course 10 — ': 1$"),
 ("pin-gate", "pin", r"its exercise and the pinned slice: U26 \d+ families · refused: 0$"),
 ("pin-u26-readme-published", "pin", r"-- at HEAD \(this unit's commit\)\n(?:.*\n)*?  readme: md5 (\w+) · published \1 · = published: yes"),
 ("pin-u26-stale-published", "pin", r"-- at HEAD \(this unit's commit\)\n(?:.*\n)*?  stale: md5 (\w+) · published \1 · = published: yes"),
 ("pin-u26-counts-published", "pin", r"-- at HEAD \(this unit's commit\)\n(?:.*\n)*?  counts: md5 (\w+) · published \1 · = published: yes"),
 ("pin-u26-promise-published", "pin", r"-- at HEAD \(this unit's commit\)\n(?:.*\n)*?  promise: md5 (\w+) · published \1 · = published: yes"),
 ("pin-u26-readme-same", "pin", r"^  readme: b402642 = HEAD byte for byte: yes$"),
 ("pin-u26-stale-same", "pin", r"^  stale: b402642 = HEAD byte for byte: yes$"),
 ("pin-u26-next-same", "pin", r"^  next: b402642 = HEAD byte for byte: yes$"),
 ("pin-existence-3", "pin", r"c5-unit30/receipts\.sh:80: '\.\./README\.md' on the line: 1 · a test of presence .*: 1 · the root README present: yes\n.*c6-unit32/receipts\.sh:94: .*: 1 · .*: 1 · .*: yes\n.*c7-unit40/receipts\.sh:87: .*: 1 · .*: 1 · .*: yes$"),
 ("open-rows-unpaid", "open", r"C10-14 client TLS: .*: 0 · PLANT .*: [1-9]\d*\n  C10-16e the spec's scheme: .*: 0 · PLANT .*: [1-9]\d*\n  C10-23 the limiter's key: .*: 0 · PLANT .*: [1-9]\d*$"),
 ("open-ctls-both-halves", "open", r"^  C10-14 client TLS: nested YAML keys flattened .*, yaml 0 \+ java 0, total: 0 · PLANT the same check on a scratch copy .*, yaml [1-9]\d* \+ java [1-9]\d*, total: [1-9]\d*$"),   # Course 11 set-up 2026-12-10, RED #1183
 ("open-ctls-near-miss", "open", r"^  C10-14's near miss .*: yaml 0 \+ java 0, total: 0 · server\.ssl\.\* keys the flattener sees on the anchor \(nested\): [1-9]\d*$"),
 ("open-684", "open", r"^  :684 - 14 \*\*Gateway in Depth\*\* .* · its course: ### COURSE 16 — Microservices & Spring Cloud "),
 ("open-tls-course10-only", "open", r"^  lines naming tls \(grep -n -i tls\): [\d ]+ · each line's course: COURSE 10$"),
 ("open-no-scheme-line", "open", r"^  lines naming a security scheme .*  none$"),
 ("open-paragraph", "open", r"^  the dated paragraph: 1 · .* \(the last paragraph: yes\) · it names: Microservices & Spring Cloud 1 · Gateway in Depth 1 · 'not paid by Course 10' 1$"),
 ("open-modules", "open", r"^  'spring-security-rsocket': 0 · 'spring-security-messaging': 0 · PLANT .*: [1-9]\d*$"),
]
for sh in ("bash", "zsh"):
    C += [
     (f"ex-{sh}-broken-fail", "exercise", rf"^{sh} broken: rc 1 · FAIL · pinned slice 8 lines · tree E \(edited README\) 15 lines, = pinned: no · tree O \(today's README\) 8 lines, = pinned: yes$"),
     (f"ex-{sh}-solution-pass", "exercise", rf"^{sh} solution: rc 0 · PASS · pinned slice 8 lines · tree E \(edited README\) 8 lines, = pinned: yes · tree O \(today's README\) 8 lines, = pinned: yes$"),
     (f"ex-{sh}-wrong-refused", "exercise", rf"^{sh} wrong-course10-stop: rc 1 · REFUSED BY NAME: the stop '\^Videos publish' replaced by '\^## Course 10' .* tree E \(edited README\) 8 lines, = pinned: yes · tree O \(today's README\) 11 lines, = pinned: no$"),
     (f"ex-{sh}-nearmiss-fail", "exercise", rf"^{sh} planted-near-miss: rc 1 · FAIL · "),
    ]
C += [
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN "),
 ("scan-plants-hit", "scan", r"^plant1 -> exit 1 · HIT .*\n(?:plant\d+ -> exit 1 · HIT .*\n){9}plant0 -> exit 0 · files scanned: 1 · CLEAN"),
]
bad = broken = 0
for name, src, rx in C:
    t = F[src]; r = re.compile(rx, re.M)
    ok = bool(r.search(t))
    planted = r.sub("PLANTED", t, count=1) if ok else t
    pl = not r.search(planted)
    bad += not ok; broken += not pl
    print(f"{'ok ' if ok else 'RED'} {name} ({src}) · plant: {'red' if pl else 'NOT RED - BROKEN'}")
m = re.search(r"Exercise card \((\d+) words, `wc -w`\):\*\* \"([^\"]+)\"", F["README"])
wc = len(m.group(2).split()) if m else -1; okw = m is not None and wc <= 25 and int(m.group(1)) == wc
print(f"{'ok ' if okw else 'RED'} card-words: {wc} (<= 25, = the number the README states; plant: the card + twenty words -> {wc + 20}, {'red' if wc + 20 > 25 else 'NOT RED'})")
notes = re.search(r"^## Notes for the script writer\n(.*?)(?=^## )", F["README"], re.M | re.S)
n = notes.group(1) if notes else ""
dwr = r"\b(seconds?|minutes?|hours?|weeks?|years?|days?)\b(?!=)"
dw = len(re.findall(dwr, n, re.I))
print(f"{'ok ' if notes and dw == 0 else 'RED'} notes-duration-words: {dw} in {len(n.splitlines())} lines (plant: 'two seconds' appended -> {'red' if re.findall(dwr, n + ' two seconds', re.I) else 'NOT RED'})")
bad += (not okw) + (not notes or dw != 0)
print(f"checks {len(C) + 2} · red {bad} · plants not red {broken}")
sys.exit(1 if bad or broken else 0)
