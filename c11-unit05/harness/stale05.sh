#!/bin/bash
# stale05.sh CORECAPTURE [VERIFYCAPTURE] — BLOCK ev05 item 6: readers that would carry a stale form of what unit 05 names. Counts, titles,
# names and line numbers; a LIVE line is printed only byte-exact, as its own course's.
#  (a) the S1 brief's Unit 05 figures (PRE-BOUNDARY, the probe's tree) beside this receipt's captures: EQUAL / MOVED / not in this capture;
#  (b) Course 3 (build-and-test): Section 3's Java-layer test units (11-18) and U22 "JMH and JFR: Honest Measurement" - each script's title
#      line, LIVE = the factory's upload state for java3 holds a video for it (read only; no id printed); U22's ":53" and ":66" lines byte-exact;
#  (c) "test pyramid" / "testing pyramid" in every other course's scripts (scripts-and-decks/*.md): file:line, the line cut at 160;
#  (d) C11-7 (Failsafe, named forward to U24): the web POM's maven-failsafe-plugin lines and the execution that runs the *IT classes today.
set -u; R=$(cd "$(dirname "$0")/../.." && pwd); cd "$R"; core=$1; ver=${2:-}
C11="${C11_DIR:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps}"
LV="$(dirname "$C11")"
T="${FACTORY_TOOLS:-$HOME/Desktop/PromptVidya-Automation}"
echo "(a) the S1 brief's Unit 05 figures (pre-boundary) vs this receipt's captures:"
python3 -I - "$C11/_briefs/UNIT-BRIEFS-S1-SPRING-TEST-CONTEXT.md" "$core" "$ver" <<'PY'
import os, re, sys
b = open(sys.argv[1], encoding="utf-8").read(); c = open(sys.argv[2], encoding="utf-8").read()
v = open(sys.argv[3], encoding="utf-8").read() if sys.argv[3] and os.path.exists(sys.argv[3]) else ""
u5 = b[b.index("## Unit 05 "):b.index("## BUILDERS")]
def lay(t, name):
    m = re.search(r"LAYER " + re.escape(name) + r": (\d+) / (\d+) ", t); return f"{m.group(1)}/{m.group(2)}" if m else None
def rx(t, p, f=lambda m: m.group(1)):
    m = re.search(p, t, re.M); return f(m) if m else None
core1 = c[c.find("== L1"):c.find("== S11.21")]
rows = [
 ("plain JUnit (no context)", r"plain JUnit 1 class / 3 tests", "1/3", lay(core1, "no context")),
 ("minimal binder contexts", r"minimal binder contexts 3 / 3", "3/3", lay(core1, "minimal context")),
 ("@WebMvcTest slice", r"`@WebMvcTest` 1 / 15", "1/15", lay(core1, "slice")),
 ("full MOCK", r"full MOCK 22 / 90", "22/90", lay(core1, "full MOCK")),
 ("full RANDOM_PORT", r"full RANDOM_PORT 24 / 81", "24/81", lay(core1, "full RANDOM_PORT")),
 ("binder contexts' beans", r"start 14\s+beans", "14", rx(core1, r"LAYER minimal context: .* · beans (\S+) ")),
 ("@WebMvcTest slice's beans", r"starts 250 beans", "250", rx(core1, r"LAYER slice: .* · beans (\S+) ")),
 ("ctx#1 (full MOCK) beans", r"ctx#1: 702 beans", "702", rx(core1, r"^  +\w+ · \d+ · ctx#1 · (\d+) / ")),
 ("ctx#2 (full RANDOM_PORT) beans", r"ctx#2: 707 beans", "707", rx(core1, r"^  +\w+ · \d+ · ctx#2 · (\d+) / ")),
 ("contexts in package", r"contexts: 15 in `package`", "15", rx(core1, r"^  DERIVED contexts the census numbered in this run: (\d+)$")),
 ("tests that start the whole application", r"a hundred and seventy-one start the whole application", "171 of 192", rx(core1, r"DERIVED tests that start the whole application \(full MOCK \+ full RANDOM_PORT\): (\d+ of \d+)$")),
 ("tests that start no context", r"Three start none", "3 of 192", rx(core1, r"DERIVED tests that start no context: (\d+ of \d+)$")),
 ("by subject (the name rule)", r"32 classes / 97 tests", "32/97", rx(c, r"^  BY NAME: (\d+) classes / (\d+) tests", lambda m: f"{m.group(1)}/{m.group(2)}")),
 ("tiffinbox-core tests", r"`tiffinbox-core`: 0", "0", rx(c, r"tiffinbox-core's Surefire in this run: .*?(No tests to run)", lambda m: "0")),
 ("the locale argLine's pom.xml lines", r"only in `tiffinbox-web/pom.xml:21`", "tiffinbox-web/pom.xml:21 only",
  (lambda ls: " + ".join(ls) + (" only" if len(ls) == 1 else "") if ls else None)(re.findall(r"^    ((?:\S+/)?pom\.xml:\d+):", c, re.M))),
 ("container ITs", r"container ITs 6 / 15", "6/15", lay(v, "slice") and (lambda s, f: f"{int(s[0]) + int(f[0])}/{int(s[1]) + int(f[1])}")(lay(v, "slice").split("/"), (lay(v, "full RANDOM_PORT") or "0/0").split("/")) if v else None),
 ("container ITs: slices + full", r"5 slices \+ 1 full", "5 + 1", (lambda s, f: f"{s.split('/')[0]} + {f.split('/')[0]}")(lay(v, "slice") or "?/?", lay(v, "full RANDOM_PORT") or "?/?") if v else None),
 ("SessionsEverywhereIT, the full-context count over both runners", r"is the 172nd of 207", "172 of 207", rx(v, r"tests that start the whole application (\d+ of \d+)") if v else None),
]
for label, own, want, got in rows:
    found = re.search(own, u5) is not None or re.search(own, b) is not None   # the Unit 05 section first, then the whole brief (⚑U05, the AMENDMENT)
    st = "not in this capture" if got is None else ("EQUAL" if got == want else "MOVED")
    print(f"    {label}: brief {want}{'' if found else ' (NOT found in the brief text)'} · this receipt {got if got is not None else '-'} · {st}")
PY
echo "(b) Course 3 (build-and-test) units unit 05 calls back BY TITLE — LIVE = the factory's upload_state_java3.json holds a video id for the unit (read only):"
S3="$LV/build-and-test/scripts-and-decks"
python3 -I - "$S3" "$T/upload_state_java3.json" <<'PY'
import glob, hashlib, json, os, sys
d, st = sys.argv[1], sys.argv[2]
try: up = json.load(open(st))
except Exception as e: up = None; print(f"    the upload state could not be read: {type(e).__name__} - LIVE not known")
for n in ["11", "12", "13", "14", "15", "16", "17", "18", "22"]:
    fs = sorted(glob.glob(os.path.join(d, f"{n}-*.md")))
    if not fs: print(f"    U{n}: no script found"); continue
    f = fs[0]; t = open(f, encoding="utf-8").read().splitlines()
    live = "?" if up is None else ("yes" if isinstance(up.get(n), dict) and up[n].get("video_id") else "no")
    print(f"    U{n}: {os.path.basename(f)} · title line: {t[0]} · LIVE {live} · md5 {hashlib.md5(open(f, 'rb').read()).hexdigest()[:8]}…")
f = sorted(glob.glob(os.path.join(d, "22-*.md")))
if f:
    t = open(f[0], encoding="utf-8").read().splitlines()
    print(f"    U22 :53 byte-exact: {t[52]}")
    print(f"    U22 :66 byte-exact: {t[65]}")
    print(f"    U22 lines carrying 'A duration is never a fact.': {' '.join(':' + str(i + 1) for i, l in enumerate(t) if 'A duration is never a fact.' in l)}")
PY
echo "(c) 'test pyramid' / 'testing pyramid' in the other courses' scripts (scripts-and-decks/*.md, case-insensitive; testing-spring-apps left out):"
n=0; for f in "$LV"/*/scripts-and-decks/*.md; do case "$f" in "$C11"/*) continue;; esac
  h=$(/usr/bin/grep -niE 'test(ing)? pyramid' "$f" 2>/dev/null); [ -n "$h" ] || continue
  echo "$h" | while IFS= read -r l; do echo "    ${f#$LV/}:$(echo "$l" | cut -c1-160)"; done; n=$((n+$(echo "$h" | wc -l | tr -d ' '))); done
echo "    files read: $(ls "$LV"/*/scripts-and-decks/*.md 2>/dev/null | /usr/bin/grep -vc '/testing-spring-apps/') · hits: $n"
echo "(d) C11-7 (Failsafe - named forward to U24, not taught here): the anchor web POM today"
W="$R/c11-unit04/after/tiffinbox-web/pom.xml"
echo "    maven-failsafe-plugin lines in ../c11-unit04/after/tiffinbox-web/pom.xml: $(/usr/bin/grep -c 'maven-failsafe-plugin' "$W") · the execution that runs **/*IT.java: $(/usr/bin/grep -n '<id>container-tests</id>' "$W" | sed -E 's/^([0-9]+):.*<id>(.*)<\/id>/:\1 \2/') of maven-surefire-plugin (:$(/usr/bin/grep -n 'maven-surefire-plugin' "$W" | tail -1 | cut -d: -f1)) · its reportsDirectory: $(/usr/bin/grep -o 'surefire-reports-it' "$W" | head -1)"
echo "    the promise ledger's C11-7 row (first 160 chars): $(/usr/bin/grep -h 'C11-7\b' "$C11"/_briefs/PROMISE-LEDGER-*.md 2>/dev/null | head -1 | cut -c1-160)"
