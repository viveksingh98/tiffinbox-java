#!/bin/bash
# derive44.sh REPO — Course 10 unit 44: every count the unit says, derived from its source file (never typed), read off the WORKING TREE of REPO
# (no date, no commit hash, no load in the output: the capture is hashed ×3). The S7B probe's derive44.sh, re-pointed: (1) the registry
# java10_series.py parsed with ast (never imported); (2) the roadmap's Course 10 / 11 headings; (3) REPO's c10-unitNN folders and the anchor's
# test classes and @Test lines per runner (Surefire's default-test = not *IT; its second execution container-tests = *IT), per module;
# (4) Course 9 unit 26's close sentence in its script, its md5 against the ledger's.
set -u; R=$(cd "$1" && pwd); T="$HOME/Desktop/PromptVidya-Automation"; L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
PY=${PY:-python3}
echo "== (1) registry java10_series.py (read with ast; its md5 goes to the run log, not here: other lanes edit it) "; echo "registry md5 $(md5 -q "$T/java10_series.py")" >&2
$PY -I - "$T/java10_series.py" <<'PYEOF'
import ast, sys, re
src = open(sys.argv[1]).read(); vals = {}
for node in ast.parse(src).body:
    if isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name) and node.targets[0].id in ('TITLES', 'SECTIONS', 'PLAYLIST_NAME'):
        vals[node.targets[0].id] = ast.literal_eval(node.value)
t = vals['TITLES']; s = vals['SECTIONS']
print(f"PLAYLIST_NAME {vals.get('PLAYLIST_NAME')!r} · len(TITLES) {len(t)} · len(SECTIONS) {len(s)} · TITLES['01'] {t['01']!r}")
line = [l for l in src.splitlines() if l.startswith('SECTION_OF')][0]
pairs = re.findall(r'\{f"\{i:02d\}": (\d+) for i in range\((\d+), (\d+)\)\}', line)
print("units per section (SECTION_OF): " + " · ".join(f"S{sec} {s.get(int(sec), '?')!r}: {int(b)-int(a)} (units {int(a):02d}-{int(b)-1:02d})" for sec, a, b in pairs) + f" · total {sum(int(b)-int(a) for _, a, b in pairs)}")
print("section names in order: " + " | ".join(s[k] for k in sorted(s)))
for k in sorted(t):
    if int(k) >= 41: print(f"TITLES[{k!r}] {t[k]!r}")
PYEOF
echo "== (2) roadmap TRACK-ROADMAP.md md5 $(md5 -q "$L/_briefs/TRACK-ROADMAP.md")"
grep -nE '^### COURSE 1[01] ' "$L/_briefs/TRACK-ROADMAP.md" | sed 's/^/  /'
echo "  :466 $(sed -n 466p "$L/_briefs/TRACK-ROADMAP.md" | cut -c1-160)"
echo "  :684 $(sed -n 684p "$L/_briefs/TRACK-ROADMAP.md" | cut -c1-160)"
echo "== (3) c10-unitNN folders at HEAD (git ls-tree) $(git -C "$R" ls-tree -d --name-only HEAD | grep -cE '^c10-unit[0-9]{2}$') · highest $(git -C "$R" ls-tree -d --name-only HEAD | grep -E '^c10-unit[0-9]{2}$' | sort | tail -1) · the anchor's test trees (the working tree):"
for m in tiffinbox-web tiffinbox-client tiffinbox-issuer tiffinbox-core; do
  d="$R/c10-tiffinbox/$m/src/test"; [ -d "$d" ] || { echo "  $m: no test tree"; continue; }
  ut=0; uc=0; it=0; ic=0
  for f in $(cd "$d" && find . -name '*.java' | sort); do n=$(grep -cE '^\s*@Test\b' "$d/$f"); [ "$n" = 0 ] && continue
    case $f in *IT.java) it=$((it+n)); ic=$((ic+1));; *Test.java|*Tests.java|*/Test*.java|*TestCase.java) ut=$((ut+n)); uc=$((uc+1));; *) echo "  $m: @Test in a file neither runner includes: $f";; esac; done
  echo "  $m: default-test (surefire, not *IT) $uc classes / $ut @Test lines · container-tests (surefire's second execution, *IT) $ic classes / $it @Test lines"
done
echo "== (4) Course 9 U26's close (C10-16b)"
f="$L/rest-apis-done-right/scripts-and-decks/26-whats-next-who-is-allowed-to-call-it.md"
q=$(grep -F 'The next course on this channel is Spring Security' "$f" | head -1 | sed -E 's/^> "//; s/"$//')
echo "  script md5 $(md5 -q "$f") (ledger: 0ad64f4e67fffeb5c8839b1dc907f5fe) · the line: $(grep -nF 'The next course on this channel is Spring Security' "$f" | cut -d: -f1 | paste -sd' ' -)"
echo "  the quote between its quotes: bytes $(printf %s "$q" | wc -c | tr -d ' ') · md5 $(printf %s "$q" | md5) (ledger: 320 B, 0f364b1c4f67bdfd2b0ab6fc8a600a9c)"
printf '%s\n' "$q" | fold -s -w 150 | sed 's/^/  | /'
