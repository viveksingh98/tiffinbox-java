#!/bin/bash
# receipts.sh - Course 11 unit 26 "What's Next: A Different Concurrency Model", the course's finale (EV26 2026-12-22, RULING 105). NO FILE OF THE APPLICATION
# CHANGES: no JVM, no Maven, no container, no port, no network.   bash c11-unit26/receipts.sh   (needs: git with this repository's full history, python3, zsh,
# openssl and the course folders beside the repository: TRACK=... names the folder that holds _briefs/ and testing-spring-apps/, T11=... the tools folder.)
# Captures: counts (harness/derive26.py; the day's record re-read by day26.py) - promise (promise26.py: Course 10's live promise against the registry, two
# plants) - edit (the one edit set outside this folder, re-applied by edit26.py to f73370b and compared) - readers (cls26.py: who reads the root README live;
# readers26.sh: every earlier finale's check of it RUN on three trees: before, the front page alone, with the pins) - chk - scan.
# This receipt never reads the live root README once its commit exists: git finds the commit that ADDED this file and the edit set is read from it, so a
# later course's front page moves nothing here.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; R=$(cd .. && pwd); H="$U/harness"; BASE=f73370b
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" LC_ALL=C
export TRACK="${TRACK:-$(cd "$R/../.." && pwd)}" T11="${T11:-$HOME/Desktop/PromptVidya-Automation}"; export C11_BUILDERS="$TRACK/testing-spring-apps/_builders"
[ -f "$TRACK/_briefs/TRACK-ROADMAP.md" ] && [ -f "$T11/java11_series.py" ] || { echo "receipts: set TRACK and T11 (see the header)" >&2; exit 2; }
P=$(mktemp -d "${TMPDIR:-/tmp}/c11u26.XXXXXX"); export P; trap 'rm -rf "$P"' EXIT
OWN=$(git -C "$R" log --diff-filter=A --format=%H -- c11-unit26/receipts.sh | tail -1)
SIX="README.md c10-unit44/README.md c10-unit44/exercise/check.sh c10-unit44/harness/README.tmpl c10-unit44/harness/pin44.sh c10-unit44/receipts.sh"
own() { if [ -n "$OWN" ]; then git -C "$R" show "$OWN:$1"; else cat "$R/$1"; fi; }
echo "== start: bash $BASH_VERSION - $(date '+%F %T %Z') - load$(uptime | sed 's/.*averages*://') - the edit set is read from $( [ -n "$OWN" ] && echo "this unit's commit" || echo 'the working tree, not committed yet')"
echo "== counts"
{ python3 -I -B "$H/derive26.py" "$R"; echo "== (7) the day's record (dated; not re-derived)"; python3 -I -B "$H/day26.py" --check harness/record/day-2026-12-22.txt; } > .r-counts.out 2>&1; cat .r-counts.out
echo "== promise"
{ python3 -I -B "$H/promise26.py"; echo "promise26 exit $?"; } > .r-promise.out 2>&1; cat .r-promise.out
echo "== edit"
tree() { git clone -q --shared --no-checkout "$R" "$1" && git -C "$1" checkout -q "$BASE"; }
keep() { git -C "$1" -c user.name=receipt -c user.email=receipt@localhost -c commit.gpgsign=false commit -qam "$2"; }
for t in before alone after; do tree "$P/tree $t"; done
for f in $SIX; do own "$f" > "$P/own.tmp"; cat "$P/own.tmp" > "$P/tree after/$f"; done; cp "$P/tree after/README.md" "$P/tree alone/README.md"
{ if [ -n "$OWN" ]; then CH=$(git -C "$R" diff --name-only "$OWN~1" "$OWN" -- . ':!c11-unit26'); else CH=$({ git -C "$R" diff --name-only HEAD -- . ':!c11-unit26'; git -C "$R" ls-files --others --exclude-standard -- . ':!c11-unit26'; }); fi
  echo "files changed outside c11-unit26/: $(echo "$CH" | grep -c .) - the edit set's six: $( [ "$(echo "$CH" | sort)" = "$(printf '%s\n' $SIX | sort)" ] && echo yes || echo no) - of c11-tiffinbox: $(echo "$CH" | grep -c '^c11-tiffinbox') - of c11-unit25: $(echo "$CH" | grep -c '^c11-unit25')"
  git -C "$P/tree after" diff --numstat "$BASE" | sed 's/^/  /'
  S="$P/tree again"; tree "$S"; python3 -I -B "$H/derive26.py" "$R" > "$P/dv.txt"; python3 -I -B "$H/edit26.py" "$S" "$P/dv.txt"
  for f in $SIX; do echo "  $f: the generator's output = the file: $(cmp -s "$S/$f" "$P/tree after/$f" && echo yes || echo no)"; done
  sed -n '/^## Course 11 — /,/^Videos publish/p' "$P/tree after/README.md" | sed '$d' > "$P/sec.md"
  echo "the root README's new section:"; sed 's/^/  | /' "$P/sec.md"
  echo "the roadmap line of the root README, before and after: $( [ "$(grep '^Videos publish' "$P/tree before/README.md")" = "$(grep '^Videos publish' "$P/tree after/README.md")" ] && echo equal || echo DIFFERS)"
  echo "words this unit may not claim, in the new section: employable $(grep -ci employable "$P/sec.md") - Reactive $(grep -c Reactive "$P/sec.md") - in CI $(grep -cE '\bin CI\b|GitHub' "$P/sec.md")"; } > .r-edit.out 2>&1
cat .r-edit.out; keep "$P/tree after" "the edit set"; keep "$P/tree alone" "the front page alone"
echo "== readers (three trees, side by side)"
for t in before alone after; do bash "$H/readers26.sh" "$P/tree $t" "$t" "$P/out $t" > "$P/readers-$t.txt" 2>&1 & done; wait
{ echo "WHO READS THE ROOT README OFF THE WORKING TREE (harness/cls26.py)"
  for t in before after; do echo "-- $t"; python3 -I -B "$H/cls26.py" "$TRACK" "$P/tree $t"; done
  printf 'cat ../README.md > x\ngit diff --numstat 1234567 -- .\n# cat ../README.md in a comment\n' > "$P/plant.sh"
  echo "-- PLANT, one more file: a cat of ../README.md, a diff of one commit against the working tree, and the name in a comment"; python3 -I -B "$H/cls26.py" "$TRACK" "$P/tree after" "$P/plant.sh" | grep -E 'PLANT|by form'
  echo "THE EARLIER FINALES' OWN CHECKS, RUN (harness/readers26.sh)"; cat "$P/readers-before.txt" "$P/readers-alone.txt" "$P/readers-after.txt"
  echo "what moved in Course 10's exercise check when the front page alone changed:"; diff "$P/out before/c10/.r-exercise.out" "$P/out alone/c10/.r-exercise.out" | grep '^[<>] bash' | sed 's/^/  /'
  echo "Course 9's finale reads the front page live in captures that are not run here (its receipts.sh, the NAMED and UNNAMED lines above): the root README it measured (31a9744) = the one before this unit: $(git -C "$R" diff --quiet 31a9744 "$BASE" -- README.md && echo yes || echo no)"; } > .r-readers.out 2>&1
cat .r-readers.out
echo "== chk"
python3 -I -B "$H/chk26.py" "$U" > .r-chk.out 2>&1; grep -vE '^ok ' .r-chk.out
echo "== scan"
SH=$(find "$U" -type f ! -name '.DS_Store' ! -name 'receipts.md5' ! -name '.r-scan.out' ! -path '*/__pycache__/*' | sort)
openssl rand -hex 16 > "$P/pl1.txt"; echo "$P/x" > "$P/pl2.txt"; : > "$P/pl0.txt"
{ echo "$SH" | tr '\n' '\0' | xargs -0 bash harness/scan.sh | sed "s#$U/##g"
  for i in 1 2 0; do bash harness/scan.sh "$P/pl$i.txt" > /dev/null 2>&1; rc=$?; echo "scan plant $i ($(echo 'an empty file:a bare 32-hex value:a path inside this run'"'"'s own folder' | cut -d: -f$((i + 1)))): exit $rc"; done
  echo "$SH" | tr '\n' '\0' | xargs -0 python3 -I -B harness/secrets26.py | sed "s#$U/##g"
  echo "$P/tree after/README.md" | tr '\n' '\0' | xargs -0 python3 -I -B harness/secrets26.py | grep 'lines hit' | sed 's/^/the root README, whole: /'
  echo "shipped files that hold an absolute home path: $(echo "$SH" | tr '\n' '\0' | xargs -0 grep -lE '/User[s]/[a-z]' | wc -l | tr -d ' ')"; } > .r-scan.out 2>&1
cat .r-scan.out
{ for f in .r-counts.out .r-promise.out .r-edit.out .r-readers.out .r-chk.out .r-scan.out README.md; do echo "$f $(md5 -q "$f")"; done
  for f in $(find harness -type f ! -name '.DS_Store' ! -path '*/__pycache__/*' | sort); do echo "$f $(md5 -q "$f")"; done; } > receipts.md5
echo "receipts.md5 $(md5 -q receipts.md5)"
G=yes; grep -q 'CHK26 ALL GREEN' .r-chk.out || G=no; grep -q '^files scanned: .* CLEAN' .r-scan.out || G=no; grep -q 'NOT REFUSED' .r-scan.out && G=no; grep -q 'home path: 0$' .r-scan.out || G=no
grep -q '^scan plant 1 .*exit 1$' .r-scan.out && grep -q '^scan plant 2 .*exit 1$' .r-scan.out && grep -q '^scan plant 0 .*exit 0$' .r-scan.out || G=no
echo "RECEIPT $( [ $G = yes ] && echo GREEN || echo RED ) - $(date '+%T')"
[ $G = yes ]
