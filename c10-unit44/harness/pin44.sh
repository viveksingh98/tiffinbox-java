#!/bin/bash
# pin44.sh REPO — Course 10 unit 44's pin receipt (C10-1): Course 9 unit 26 (a PUBLISHED lesson) reads the root README; this unit's commit edits
# that README and pins unit 26's two live readers to 31a9744. Printed: (1) what changed in c9-unit26/ against 31a9744 (git diff, the working
# tree); (2) receipts.sh's awk line three ways: (a) 31a9744's README = the control, (b) the EDITED README read by the line AS PUBLISHED (live),
# (c) the line AS IT NOW STANDS run in c9-unit26/ (its output file redirected) — (c) must equal (a); then unit 26's prose gate over the pinned
# slice and the edited unit README; (3) unit 26's own captures (pub26.sh) on full scratch clones at b402642 (unit 43's commit, before this unit)
# and at HEAD, each against its published md5; (4) the three existence readers' lines; (5) chk26.py's other open() of the root README.
set -u; R=$(cd "$1" && pwd); here=$(cd "$(dirname "$0")" && pwd); : "${P:?}"; W=$(mktemp -d "$P/pin44 w.XXXXXX")
mask() { sed -e "s#$W#<w>#g" -e "s#$R#<repo>#g" -e "s#$HOME#~#g"; }
sl() { awk '/^## Course 9 — /{ f = 1 } f && /^Videos publish/ { exit } f { print }' "$1"; }
echo "== (1) c9-unit26/ against 31a9744 (the commit that published it), the working tree: git diff --numstat"
git -C "$R" diff --numstat 31a9744 -- c9-unit26 | sed 's/^/  /'
echo "  receipts.md5's file line for harness/chk26.py = the file's md5: $( [ "$(awk '$1 == "file" && $2 == "harness/chk26.py" { print $3 }' "$R/c9-unit26/receipts.md5")" = "$(md5 -q "$R/c9-unit26/harness/chk26.py")" ] && echo yes || echo no) · its other 29 lines = 31a9744's: $( [ "$(grep -v '^file harness/chk26.py ' "$R/c9-unit26/receipts.md5")" = "$(git -C "$R" show 31a9744:c9-unit26/receipts.md5 | grep -v '^file harness/chk26.py ')" ] && echo yes || echo no)"
echo "== (2) receipts.sh's awk line three ways"
git -C "$R" show 31a9744:README.md > "$W/pin.md"; sl "$W/pin.md" > "$W/a.md"
git -C "$R" show d67b024:README.md > "$W/e.md"   # Course 11 unit 26 (2026-12-22): the EDITED README = unit 44's own commit's, no longer the working tree's
PL=$(git -C "$R" show 31a9744:c9-unit26/receipts.sh | grep -n "^awk '/^## Course 9" ); NL=$(grep -n "^awk '/^## Course 9" "$R/c9-unit26/receipts.sh")
echo "  the line as published: receipts.sh:${PL%%:*} reads $(echo "${PL#*:}" | grep -oE "\.\./README\.md|<\(git -C \.\. show [0-9a-f]+:README\.md\)") · as it now stands: receipts.sh:${NL%%:*} reads $(echo "${NL#*:}" | grep -oE "\.\./README\.md|<\(git -C \.\. show [0-9a-f]+:README\.md\)")"
(cd "$R/c9-unit26" && eval "$(echo "${PL#*:}" | sed "s#\.\./README\.md#\"$W/e.md\"#; s#> \.r-lock/c9sec\.md#> \"$W/b.md\"#")")
(cd "$R/c9-unit26" && eval "$(echo "${NL#*:}" | sed "s#> \.r-lock/c9sec\.md#> \"$W/c.md\"#")")
for k in a b c; do case $k in a) lab="(a) 31a9744's README (control)";; b) lab="(b) the EDITED README, the line as published (live)";; c) lab="(c) the EDITED README, the line as it now stands (pinned)";; esac
  echo "  $lab: slice $(wc -l < "$W/$k.md" | tr -d ' ') lines · md5 $(md5 -q "$W/$k.md") · '## Course 10' in it: $(grep -c '^## Course 10' "$W/$k.md")"; done
echo "  (b) = (a): $(cmp -s "$W/a.md" "$W/b.md" && echo yes || echo no) · (c) = (a): $(cmp -s "$W/a.md" "$W/c.md" && echo yes || echo no) · the working README holds '## Course 10 — ': $(grep -c '^## Course 10 — ' "$W/e.md")"
G=$(cd "$R/c9-unit26" && python3 -I -B harness/s926.py harness/dur9.py README.md exercise/README.md exercise/SOLUTION.md "$W/c.md" 2>&1 | tail -1)
echo "  unit 26's prose gate (s926) over its README (with the dated paragraph), its exercise and the pinned slice: $(echo "$G" | grep -oE 'U26 [0-9]+ families · refused: [0-9]+$')"
echo "  the dated paragraph in c9-unit26/README.md: $(grep -c '^Course 10, unit 44 (2026-12-10): ' "$R/c9-unit26/README.md")"
echo "== (3) unit 26's own captures on full scratch clones (no build, no JVM: the six that need neither) - md5 against the published"
for rv in b402642 HEAD; do git clone -q --shared --no-checkout "$R" "$W/c $rv" && git -C "$W/c $rv" checkout -q "$(git -C "$R" rev-parse $rv)" 2> /dev/null
  echo "  -- at $rv$( [ $rv = HEAD ] && echo ' (this unit'"'"'s commit)' || echo " (unit 43's commit, before this unit)")"
  OUT="$W/o-$rv" bash "$here/pub26.sh" "$W/c $rv"; done
for n in counts promise readers readme next stale; do echo "  $n: b402642 = HEAD byte for byte: $(cmp -s "$W/o-b402642.$n" "$W/o-HEAD.$n" && echo yes || echo no)"; done
echo "  readers, the lines that differ b402642 -> HEAD:"; diff "$W/o-b402642.readers" "$W/o-HEAD.readers" | grep '^[<>]' | cut -c1-170 | mask | sed 's/^/    /'
echo "== (4) the three existence readers (their lines read the root README's presence only)"
for spec in c5-unit30/receipts.sh:80 c6-unit32/receipts.sh:94 c7-unit40/receipts.sh:87; do f=${spec%%:*}; l=${spec##*:}
  echo "  $spec: '../README.md' on the line: $(git -C "$R" show HEAD:$f | sed -n "${l}p" | grep -c '\.\./README\.md') · a test of presence ([ -f / -f): $(git -C "$R" show HEAD:$f | sed -n "${l}p" | grep -cE '\[ -f|\[ -f "\$f" \]') · the root README present: $( [ -f "$R/README.md" ] && echo yes || echo no)"; done
echo "== (5) chk26.py's other read of the root README (not in the brief's list): its stale() - pinned at the Course 11 set-up (2026-12-10), reads in stale() of 31a9744:README.md: $(awk '/^def stale/,/done\(\)/' "$R/c9-unit26/harness/chk26.py" | grep -c 'git("show", "31a9744:README.md")') · open() of the working README in stale(): $(awk '/^def stale/,/done\(\)/' "$R/c9-unit26/harness/chk26.py" | grep -c 'open(os.path.join(REPO, f)')"
echo "  $(grep -n 'for f in ("c8-unit28/README.md", "README.md"):' "$R/c9-unit26/harness/chk26.py" | cut -d: -f1 | sed 's/^/chk26.py:/') · its pattern's hits in the edited README: $(grep -ciE 'cat \.\./README|read live|live read|pins this read|eight courses|all eight' "$W/e.md") · in 31a9744's: $(grep -ciE 'cat \.\./README|read live|live read|pins this read|eight courses|all eight' "$W/pin.md") · the stale capture above"
rm -rf "$W"
