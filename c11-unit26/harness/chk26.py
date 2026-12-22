#!/usr/bin/env python3
"""chk26.py UNITDIR - Course 11 unit 26's checks over its own captures and README (run by receipts.sh once the captures exist; Course 10 unit 44's chk44.py
form). Each check names the text it reads and a pattern it must match; its PLANT is the same text with the match replaced: the check must go red on it.
Then the README: every capture a MAY line cites exists and is not empty, every number word in the MAY list is a number some capture row below proves, and the
MAY list holds none of the words the MAY NOT list refuses - each with its plant."""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("counts", "promise", "edit", "readers")}; RM = rd("README.md")
part = {}; cur = None   # the readers capture, one text per tree
for l in F["readers"].split("\n"):
    m = re.match(r"^-- (before|alone|after): the root README", l)
    if m: cur = m.group(1); part[cur] = ""
    elif cur and not l.startswith("  "): cur = None
    if cur: part[cur] += l + "\n"
for k in ("before", "alone", "after"): F[k] = part.get(k, "")
OLD = (r"c5-unit30, c6-unit32, c7-unit40: the readme capture = published: yes yes yes - chk40\.py readme exit 0\n"
       r"  c8-unit28: the readme capture, three rounds = published: yes yes yes - chk28=0 ok=35 fail=0 - .*: PASS: .*\n"
       r"  c9-unit26: = published: counts yes, promise yes, readers no, readme yes, next no, stale yes\n")
C = [
 ("registry-26-5", "counts", r"^PLAYLIST_NAME 'Testing Spring Apps' - len\(TITLES\) 26 - len\(SECTIONS\) 5 - len\(SLUGS\) 26 - .*: yes$"),
 ("sections-5-6-7-5-3", "counts", r"^units per section: S1 '[^']+': 5 - S2 '[^']+': 6 - S3 '[^']+': 7 - S4 '[^']+': 5 - S5 '[^']+': 3 - total 26$"),
 ("slug", "counts", r"this unit's slug '26-whats-next-a-different-concurrency-model'$"),
 ("folders-26", "counts", r"^c11-unitNN folders 26 - one per title: yes$"),
 ("units-25", "counts", r"^the 25 units before this one: with a README\.md 25 - with a receipts\.sh 25 - with a receipts\.md5 25 - with an exercise folder 25$"),
 ("captures-185", "counts", r"^captures those 25 receipts\.md5 files publish: 185$"),
 ("filed-221", "counts", r"^filed in all: 66 classes 221 tests - default-test 206 - container-tests 15$"),
 ("contracts-apart", "counts", r"never added: contract-api\.counts 1 test\(s\); contract-client\.counts 2 test\(s\)$"),
 ("grew-six", "counts", r"^start, c10-unit43/after: 61 classes 215 tests - end, c11-unit21/after: 66 classes 221 tests - the rule's end = unit 25's filed list: yes\nclasses added 5: .* - classes gone 0 - classes on both trees with another count 0 - tests added 6\n.*class by class: yes$"),
 ("no-contract-tool", "counts", r"^files of c11-tiffinbox that name a contract tool: 0 - PLANT, .*: [1-9]\d* \(at least 1\) - OpenApiSpecTest there: yes - ArchitectureTest there: yes$"),
 ("next-by-name", "counts", r"^after 'Testing Spring Apps': 'Reactive Spring'$"),
 ("day-dated", "counts", r"^# Course 11 on 2026-12-22 .*\nlive 18: .*\nbuilt 25: .*\n.*\nevery lesson this record calls live still carries its video id: yes$"),
 ("promise-line", "promise", r"line 129 \(filed: 129\) - the script is the one the brief read: yes "),
 ("promise-words", "promise", r"units 'twenty-six' = 26 - sections 'five' = 5$"),
 ("promise-pass", "promise", r"^CHECK the registry today: .* holds 26 units, 5 sections, 'Testing Spring Apps' / PASS$"),
 ("promise-title-plant", "promise", r"^CHECK PLANT, .*title of unit 25 removed: .* holds 25 units, 5 sections, .* / FAIL$"),
 ("promise-section-plant", "promise", r"^CHECK PLANT, .*section 4 removed: .* holds 26 units, 4 sections, .* / FAIL$"),
 ("edit-six", "edit", r"^files changed outside c11-unit26/: 6 - the edit set's six: yes - of c11-tiffinbox: 0 - of c11-unit25: 0$"),
 ("edit-readme-10-3", "edit", r"^  10\t3\tREADME\.md$"),
 ("edit-generated", "edit", r"(?:^  \S+: the generator's output = the file: yes\n){6}"),
 ("edit-section-filled", "edit", r"^  \| \*\*TiffinBox under test\*\*, in `c11-unitNN/` \(26 units, 5 sections\)"),
 ("edit-roadmap-line", "edit", r"^the roadmap line of the root README, before and after: equal$"),
 ("edit-no-claims", "edit", r"in the new section: employable 0 - Reactive 0 - in CI 0$"),
 ("live-before", "readers", r"^  NAMED   c10-unit44/exercise/check\.sh :13\n(?:.*\n)*?  UNNAMED c10-unit44/receipts\.sh :35 :36\n(?:.*\n)*?  scripts by form: NAMED 5 - UNNAMED 2 "),
 ("live-after", "readers", r"^-- after\n(?:(?!.*(?:NAMED|UNNAMED) +c10-unit44).*\n)*?  scripts by form: NAMED 2 - UNNAMED 1 "),
 ("live-plant", "readers", r"^  NAMED   <PLANT> :1\n  UNNAMED <PLANT> :2\n  scripts by form: NAMED 3 - UNNAMED 2 "),
 ("before-old", "before", OLD), ("alone-old", "alone", OLD), ("after-old", "after", OLD),
 ("before-c10", "before", r"c10-unit44: = published: edit no, counts yes, promise yes, readers no, pin no, open yes, exercise yes, scan no, chk no\n    its own checks: checks 54 · red 1 · .* - red: scan-clean$"),
 ("alone-c10", "alone", r"exercise no, scan no, chk no\n    its own checks: checks 54 · red 4 · .* - red: pin-b-15-live ex-bash-broken-fail ex-zsh-broken-fail scan-clean$"),
 ("after-c10", "after", r"c10-unit44: = published: edit yes, counts yes, promise yes, readers no, pin no, open yes, exercise yes, scan yes, chk yes\n    its own checks: checks 54 · red 0 · plants not red 0 - red: none$"),
 ("slice-15-22", "readers", r"^  < bash broken: .* tree E \(edited README\) 15 lines.*\n  > bash broken: .* tree E \(edited README\) 22 lines"),
 ("c9-live-said", "readers", r"^Course 9's finale reads the front page live in captures that are not run here .*: no$"),
]
bad = broken = 0
for name, src, rx in C:
    r = re.compile(rx, re.M); t = F[src]; ok = bool(r.search(t)); pl = ok and not r.search(r.sub("PLANTED", t))
    bad += not ok; broken += ok and not pl; print(f"{'ok ' if ok else 'RED'} {name} ({src}) - plant: {'red' if pl else 'NOT RED'}")
may = RM.split("MAY say (each rests on the capture named)\n")[1].split("\n## ")[0] if "MAY say (each" in RM else ""
ML = [l for l in may.split("\n") if l.startswith("- ")]
def cites(ls): return [l for l in ls if not re.search(r"\[(\.r-[a-z]+\.out(?:, )?)+\]$", l) or any(not rd(c) for c in re.findall(r"\.r-[a-z]+\.out", l))]
W = {w: i for i, w in enumerate("zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen".split())}; W.update(twenty=20, fifty=50, eighty=80)
def nums(t):   # number words as numbers ("two hundred and twenty-one" -> 221)
    out = []; w = r"(?:" + "|".join(sorted(W, key=len, reverse=True)) + r")"
    for m in re.finditer(rf"\b(?:({w}) hundred and )?({w})(?:-({w}))?\b", t.lower()): out.append(100 * W.get(m.group(1), 0) + W[m.group(2)] + W.get(m.group(3), 0))
    return out
PROVED = {1, 2, 3, 4, 5, 6, 7, 15, 22, 25, 26, 54, 185, 206, 215, 221}   # each of them stands in a pattern above (3 = 4 red - 1 red before; 4 = the plant's sections)
NOT = re.compile(r"employ|job|faster|better|soon|GitHub|\bin CI\b|\blive\b|StepVerifier|WebFlux|download", re.I)
R3 = [("may-cites", lambda L: not cites(L), "- a line with no capture"), ("may-numbers", lambda L: set(nums(" ".join(L))) <= PROVED, "- two hundred and twenty-two tests. [.r-counts.out]"),
      ("may-words", lambda L: not NOT.search(" ".join(L)), "- You are employable now. [.r-counts.out]"), ("may-thirteen-lines", lambda L: len(L) == 13, "- One more. [.r-counts.out]")]
for name, fn, plant in R3:
    ok, pl = fn(ML), not fn(ML + [plant]); bad += not ok; broken += not pl; print(f"{'ok ' if ok else 'RED'} {name} (README) - plant: {'red' if pl else 'NOT RED'}")
print(f"checks {len(C) + len(R3)} - red {bad} - plants not red {broken}"); print("CHK26 ALL GREEN" if not bad and not broken else "CHK26 RED"); sys.exit(1 if bad or broken else 0)
