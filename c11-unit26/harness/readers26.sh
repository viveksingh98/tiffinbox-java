#!/bin/bash
# readers26.sh TREE LABEL OUTDIR - Course 11 unit 26 (EV26 2026-12-22, RULING 105 (3)): every check of an earlier finale that reads the repository's root
# README.md, RUN on TREE (a scratch clone with its state committed; never the repository you work in). No JVM, no Maven, no port, no network: the parts of
# those receipts that start a server or build are not README reads and are not run here (README, "What this receipt does NOT run").
#   c5-unit30, c6-unit32, c7-unit40   their readme function, cut out of the shipped receipts.sh whole, in its own folder: md5 against its receipts.md5; chk40.py
#   c8-unit28   c9-unit26/exercise/rd.sh (its readme capture x3 + chk28.py readme), then c9-unit26/exercise/check.sh (the README as it is, and 7698e93's)
#   c9-unit26   c10-unit44/harness/pub26.sh (the six captures that need no build)
#   c10-unit44  its whole receipts.sh: nine captures against its receipts.md5, and chk44.py's own verdict
# Prints yes / no against the published md5s, never a value that another lane's work moves; keeps every capture under OUTDIR.
set -u; T=$(cd "$1" && pwd); LB=$2; mkdir -p "$3"; O=$(cd "$3" && pwd); G=/usr/bin/grep; export LC_ALL=C
pubd() { awk -v n="$2" '$1 == n { print $2 }' "$T/$1/receipts.md5"; }
eq() { [ -n "$2" ] && [ "$(md5 -q "$1")" = "$2" ] && echo yes || echo no; }
echo "-- $LB: the root README $(wc -l < "$T/README.md" | tr -d ' ') lines, course sections $($G -cE '^## Course [0-9]+ — ' "$T/README.md")"
for u in c5-unit30 c6-unit32 c7-unit40; do [ -f "$T/$u/../README.md" ] || echo "  $u: NO ROOT README"; done
f5=$(sed -n '/^readmecap() {/,/; }$/p' "$T/c5-unit30/receipts.sh"); ( cd "$T/c5-unit30" && eval "$f5" && readmecap ) > "$O/c5" 2>&1
( cd "$T/c6-unit32" && rm -rf .harness && mkdir .harness && PIN=0458d2b C5=../c5-unit30 U="$PWD" && die() { echo "  *** $* ***"; exit 1; } && eval "$(sed -n '/^view() {/,/; }$/p;/^readmecap() {/,/; }$/p' receipts.sh)" && readmecap; rm -rf .harness ) > "$O/c6" 2>&1
( cd "$T/c7-unit40" && rm -rf .harness && mkdir .harness && U="$PWD" UP="$T" C6=../c6-unit32 C5=../c5-unit30 PIN6=828e395 PIN5=0458d2b WAS=06ae5dd PIN7=70ad921 && die() { echo "  *** $* ***"; exit 1; }
  a=$($G -n '^view() {' receipts.sh | cut -d: -f1); b=$($G -n '^  rm -rf .harness/unp; }$' receipts.sh | cut -d: -f1); eval "$(sed -n "${a},${b}p" receipts.sh)" && readmecap40 ) > "$O/c7" 2>&1
( cd "$T/c7-unit40" && python3 -I -B harness/chk40.py readme "$O/c7" ) > "$O/c7.chk" 2>&1; k7=$?; rm -rf "$T"/c[567]-unit*/.harness
echo "  c5-unit30, c6-unit32, c7-unit40: the readme capture = published: $(eq "$O/c5" "$(pubd c5-unit30 readme)") $(eq "$O/c6" "$(pubd c6-unit32 readme)") $(eq "$O/c7" "$(pubd c7-unit40 readme)") - chk40.py readme exit $k7"
r=$(bash "$T/c9-unit26/exercise/rd.sh" "$T" "$O/c8" 2>&1 | tail -1); p8=$(pubd c8-unit28 readme)
echo "  c8-unit28: the readme capture, three rounds = published: $(for i in 1 2 3; do eq "$O/c8/readme.$i" "$p8"; done | tr '\n' ' ')- $(echo "$r" | cut -d' ' -f4-) - on the README as it is and on the one it measured: $(bash "$T/c9-unit26/exercise/check.sh" "$T" 2>&1 | tail -1)"
OUT="$O/c9" bash "$T/c10-unit44/harness/pub26.sh" "$T" > "$O/c9.txt" 2>&1
echo "  c9-unit26: = published: $(sed -E 's/^  ([a-z]+): .* = published: (yes|no) .*/\1 \2/' "$O/c9.txt" | paste -sd, - | sed 's/,/, /g')"
bash "$T/c10-unit44/receipts.sh" > "$O/c10.log" 2>&1; mkdir -p "$O/c10"; cp "$T"/c10-unit44/.r-*.out "$O/c10/"; pub=$(git -C "$T" show 2b9eb54:c10-unit44/receipts.md5)
echo "  c10-unit44: = published: $(for n in edit counts promise readers pin open exercise scan chk; do echo "$n $(eq "$O/c10/.r-$n.out" "$(echo "$pub" | awk -v n=$n '$1 == n { print $2 }')")"; done | paste -sd, - | sed 's/,/, /g')"
echo "    its own checks: $($G '^checks ' "$O/c10/.r-chk.out") - red: $($G '^RED' "$O/c10/.r-chk.out" | awk '{ print $2 } END { if (!NR) print "none" }' | paste -sd' ' -)"
git -C "$T" checkout -q -- c10-unit44/receipts.md5
