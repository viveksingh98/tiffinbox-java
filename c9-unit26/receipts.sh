#!/bin/bash
XPATH=$PATH                                           # the PATH you started this with
export JAVA_HOME=/opt/homebrew/opt/openjdk@25        # JDK 25 on the author's Mac: point it at your JDK 25
export PATH="$JAVA_HOME/bin:$PATH"
# Course 9 · Unit 26 "What's Next: Who Is Allowed To Call It" - this unit's receipts. NO ANCHOR CHANGE: before and after are both links
# whose text is ../c9-unit25/after. The course's one change of the repository's root README.md, made in the same commit as the pin of
# its one live reader: c8-unit28's receipts.sh (seven places) and harness/chk28.py (two lines) read the README as 7698e93 left it; its
# receipts.md5 readme line and its README's readme block are the republished capture; one dated paragraph tells it (C9-1; Course 8's
# R.476, Course 9's R.587). c8-unit28's counts capture reads Course 8's contract beside the repository and has not reproduced since that
# contract gained rules on 2026-11-24: its whole receipt stops at counts - Course 8's drift, named here, never repaired (BLUE C9-U26 (c)).
# Every c8-unit28 run is in a full clone OUTSIDE this repository (a temporary folder whose path holds a space), never in ../c8-unit28.
# Captures (once per run of record; their 3/3 is across the three runs, hashed in receipts.md5): advisory before counts promise readers
# failure pin c8whole readme writes spec next safety change stale frozen exercise title.
# Ports (§P, 20900 + 10·25): 21150 the one TiffinBox (the default run, H2, the mappings exposure flag, GETs only) · 21151-21159 never
# bound · 20670 c8-unit28's own receipt in its clone (its own band 20670-20679). No container, no network.
shopt -u patsub_replacement 2> /dev/null || true
export LC_ALL=C
cd "$(dirname "$0")"
mkdir .r-lock 2> /dev/null || { echo "  *** another receipts.sh is running in this folder (.r-lock exists) - if none is, rmdir .r-lock ***"; exit 1; }
U="$PWD"; UP="$(cd .. && pwd)"; ME="$(id -un)"; G=/usr/bin/grep
TRACK_DIR=${TRACK_DIR:-"/Users/$ME/Downloads/Youtube Content/LearnProgrammingWithVivek"}; export TRACK_DIR
T9=${T9:-"$HOME/Desktop/PromptVidya-Automation"}; export T9
C9R="$TRACK_DIR/rest-apis-done-right"; SEED4="$C9R/_research/m2-seed-c9-s4"; SEED8="$TRACK_DIR/spring-data-beyond-jpa/_research/m2-seed-c8-s4b"
RUNNO=${RUNNO:-0}                                     # the run of record's number (1, 2, 3); 0 = development
H25=e6a0ce1                                           # unit 25's commit: every "untouched" diff is against it
DH="unix://$HOME/.orbstack/run/docker.sock"           # the docker socket, pinned (R.344): counted only
dk() { docker -H "$DH" "$@"; }
JPID=""; mpid=""; CL=""
trap 'trap "" INT TERM; for p in $mpid $JPID; do [ -z "$p" ] || kill "$p" 2> /dev/null; done; for p in $mpid $JPID; do wait "$p" 2> /dev/null; done; [ -z "$CL" ] || rm -rf "$CL"; rmdir .r-lock 2> /dev/null || rm -rf .r-lock; true' EXIT
trap 'exit 130' INT TERM
exec 3>&1
die() { echo "  *** $* ***" >&3; exit 1; }
java -version 2>&1 | $G -q 'version "25' || die "JDK 25 needed; JAVA_HOME gives: $(java -version 2>&1 | head -1)"
for t in python3 perl rsync lsof mvn md5 diff find curl openssl git; do command -v $t > /dev/null || die "$t is needed"; done
L1=$(sysctl -n vm.loadavg | awk '{ print $2 }')
echo "c9-unit26 receipts · bash $BASH_VERSION · $(java -version 2>&1 | head -1) · load $(sysctl -n vm.loadavg | awk '{ print $2, $3, $4 }') · run $RUNNO"
echo "  ~ run date $(date '+%Y-%m-%d %H:%M %Z') · uptime: $(uptime | sed 's/^ *//')"
awk -v l="$L1" 'BEGIN { exit !(l < 20) }' || die "R.480: load1 $L1 is not below 20 - start the run when the machine is quieter"

# ---- the day rule (C1): USTART is read from a file the first act of the day wrote, never typed here -----------------------------------
mkdir -p .harness
[ -s .harness/ustart ] || date +%Y-%m-%d > .harness/ustart
USTART=$(head -1 .harness/ustart)
echo "$USTART" | $G -qE '^20[0-9]{2}-[0-9]{2}-[0-9]{2}$' || die "the start day in .harness/ustart is not a date"
TODAY=$(date +%Y-%m-%d); NEXT=$(date -j -v+1d -f %Y-%m-%d "$USTART" +%Y-%m-%d)
[ "$TODAY" = "$USTART" ] || [ "$TODAY" = "$NEXT" ] || die "the day rule: this run's date $TODAY is neither the evidence's start day $USTART nor the next ($NEXT)"
ADVU="$C9R/_research/docs-$USTART/advisories-u25"
[ -s "$ADVU/fetched-at.txt" ] || die "no advisory read filed for the start day ($ADVU)"
echo "  ~ the day rule: USTART $USTART (read off .harness/ustart) · this run $TODAY · allowed $USTART or $NEXT"

# ---- gates: the folder, the links, the copies, the pins, the anchor note, the prose ----------------------------------------------------
[ "$(ls -A | $G -vxE '\.harness|\.r-lock|\.r-.*' | paste -sd' ' -)" = 'README.md after before exercise harness receipts.md5 receipts.sh' ] || die "this folder holds another file, or misses one: $(ls -A | paste -sd' ' -)"
[ "$(ls harness | paste -sd' ' -)" = 'chk26.py dur9.py mirror ops9s3.py s926.py tree26.py' ] || die "harness/ holds another file, or misses one: $(ls harness | paste -sd' ' -)"
[ "$(ls harness/mirror | paste -sd' ' -)" = 'pin8.diff' ] || die "harness/mirror holds another file, or misses one"
[ "$(ls exercise | $G -vxE '\.work' | paste -sd' ' -)" = 'README.md SOLUTION.md apply.sh break.sh check.sh rd.sh' ] || die "exercise/ holds another file, or misses one: $(ls exercise | paste -sd' ' -)"
for t in before after; do [ -L $t ] && [ "$(readlink $t)" = ../c9-unit25/after ] || die "$t must be a link whose text is exactly ../c9-unit25/after (this unit changes no anchor path)"; done
[ -d ../c9-unit25/after ] && [ ! -L ../c9-unit25/after ] || die "../c9-unit25/after must be a real folder (one hop)"
[ -e before/secrets ] || [ -e before/tiffinbox-web/target ] || [ -e before/.harness ] && die "before holds a secrets/, a target/ or a .harness/"
NOTUSED="Gen25.java answers.tsv norm.py scrape.py Bind.java Rec.java Boom.java Stub.java seal9.py cdp.mjs chrome20.py loc9.py walk.py repin.diff break.diff compat0.diff"
for f in $NOTUSED; do [ -z "$(find harness exercise -name "$f")" ] || die "$f is an instrument this unit does not carry"; done
echo "  before -> $(readlink before), after -> $(readlink after) (links; one hop to a real folder) · none of: $NOTUSED"
for f in dur9.py ops9s3.py; do [ "$(md5 -q harness/$f)" = "$(md5 -q ../c9-unit25/harness/$f)" ] || die "harness/$f is not unit 25's copy, byte for byte"; done
for u in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25; do [ "$(md5 -q harness/dur9.py)" = "$(md5 -q ../c9-unit$u/harness/dur9.py)" ] || die "harness/dur9.py is not ../c9-unit$u's copy"; done
D9=$(md5 -q harness/dur9.py); R9=$(sed -n 's/^DUR9_MD5 = "\([0-9a-f]*\)".*/\1/p' "$T9/java9_series.py"); [ "$R9" = "$D9" ] || die "harness/dur9.py ($D9) is not java9_series.DUR9_MD5 ($R9)"
[ "$(sed -n '5,$p' harness/tree26.py | md5 -q)" = "$(sed -n '5,$p' ../c9-unit25/harness/tree25.py | md5 -q)" ] || die "harness/tree26.py's code is not tree25.py's"
S25=$(md5 -q ../c9-unit25/harness/s925.py); [ "$S25" = "$(awk '$1 == "file" && $2 == "harness/s925.py" { print $3 }' ../c9-unit25/receipts.md5)" ] || die "U25's s925.py is not its receipts.md5 file line"
echo "  harness/dur9.py md5 $D9 = c9-unit01..25's copies = java9_series.DUR9_MD5 · tree26.py's code = tree25.py's · ops9s3.py = unit 25's · s926.py = unit 25's s925.py ($S25, its receipts.md5 file line) with XU26C9 added: lines of s925.py not in s926.py $(diff ../c9-unit25/harness/s925.py harness/s926.py | $G -c '^<' || true) (the glue lines), lines added $(diff ../c9-unit25/harness/s925.py harness/s926.py | $G -c '^>' || true)"
UA=$(awk '$1 == "after-tree" { print $2, $3 }' ../c9-unit25/receipts.md5); [ -n "$UA" ] || die "../c9-unit25/receipts.md5 has no after-tree line"
pin() { local nm=$1 dir=$2 got want; got=$(python3 -I harness/tree26.py "$dir/") || die "$dir's tree could not be hashed"
  want=$(awk -v n="$nm" '$1 == n { print $2, $3 }' receipts.md5)
  [ -n "$want" ] || { [ -n "${NOPIN:-}" ] && { echo "  $dir/: $got (NOPIN: no $nm line yet)"; return 0; }; die "receipts.md5 has no $nm line"; }
  [ "$want" = "$UA" ] || die "receipts.md5's $nm line ($want) is not ../c9-unit25/receipts.md5's after-tree line ($UA)"
  [ "$got" = "$want" ] || die "R.211: $dir/'s tree is $got, the pin in receipts.md5 is $want - the tree moved"
  echo "  $dir/: python3 -I harness/tree26.py $dir/ -> $got = receipts.md5's $nm line = ../c9-unit25/receipts.md5's after-tree line"; }
pin before-tree before; pin after-tree after
AD=$(diff -rq -x .m2-demo -x target -x secrets -x .harness after/ ../c9-tiffinbox/ 2>&1 || true)
echo "  after/ against the live anchor (the start note): $( [ -z "$AD" ] && echo 'diff -rq empty - the anchor today' || echo 'they differ, or the anchor is not beside this folder - this unit pins its own frozen trees' )"
HF="harness/chk26.py harness/s926.py harness/tree26.py harness/dur9.py harness/ops9s3.py harness/mirror/pin8.diff exercise/rd.sh exercise/break.sh exercise/apply.sh exercise/check.sh"
for f in $HF; do w=$(awk -v n="$f" '$1 == "file" && $2 == n { print $3 }' receipts.md5); [ -n "$w" ] || { [ -n "${NOPIN:-}" ] && continue; die "receipts.md5 has no file line for $f"; }
  [ "$(md5 -q "$f")" = "$w" ] || { [ -n "${NOPIN:-}" ] && { echo "  $f: md5 $(md5 -q "$f") differs from receipts.md5 (NOPIN: development)"; continue; }; die "$f is not the published file (md5 $(md5 -q "$f"), receipts.md5 $w)"; }; done
echo "  the harness and the exercise's scripts: $(echo $HF | wc -w | tr -d ' ') files, each md5 = its receipts.md5 file line"
# the static lines (flag 15, reduced): no change outside this unit's paths, no pom moved, no read of the live anchor, no _builders/ equality
CH=$(git -C .. diff --stat $H25 -- c9-tiffinbox c9-unit01 c9-unit02 c9-unit03 c9-unit04 c9-unit05 c9-unit06 c9-unit07 c9-unit08 c9-unit09 c9-unit10 c9-unit11 c9-unit12 c9-unit13 c9-unit14 c9-unit15 c9-unit16 c9-unit17 c9-unit18 c9-unit19 c9-unit20 c9-unit21 c9-unit22 c9-unit23 c9-unit24 c9-unit25 | wc -l | tr -d ' ')
[ "$CH" = 0 ] || die "a path under c9-tiffinbox/ or c9-unit01..25/ differs from $H25"   # GITDIFF: a message or a git object, not a read of the folder
[ "$(git -C .. diff --stat $H25 -- '*pom.xml' | wc -l | tr -d ' ')" = 0 ] || die "a pom differs from $H25 (this unit changes no pom)"
LA=$($G -nF 'c9-tiffinbox' receipts.sh harness/chk26.py harness/tree26.py exercise/rd.sh exercise/break.sh exercise/apply.sh exercise/check.sh | $G -v ':[0-9]*: *#' | $G -vF 'AD=$(diff -rq' | $G -vF 'CH=$(git -C .. diff --stat' | $G -vF "\$G -nF 'c9-tiffinbox'" | $G -vF 'ENDCHECK' | $G -vF 'GITDIFF' | wc -l | tr -d ' ')
[ "$LA" = 0 ] || die "flag 15: a line of the receipts, the exercise or the harness reads the live anchor outside the start note, the git diff and the end check"
BLD=$($G -v '^ *#' receipts.sh harness/chk26.py | $G -F '_builders/' | $G -vF 'BLDFORM' | $G -vF '"_builders"' | $G -vF '_builders/s828.py' | wc -l | tr -d ' ')   # BLDFORM
[ "$BLD" = 0 ] || die "D9: receipts.sh or chk26.py names a _builders/ file other than Course 8's live builder (read for its md5 only)"   # BLDFORM
K1='pki''ll'; K2='kill''all'; ! $G -v '^ *#' receipts.sh exercise/*.sh | $G -qwE "$K1|$K2" || die "a script names $K1 or $K2 - every process is stopped by its pid"
! $G -v '^ *#' receipts.sh | $G -qE 'dk (run|pull|exec|create|start) ' || die "a docker run, pull, exec, create or start line"
echo "  static: c9-tiffinbox/ and c9-unit01..25/ byte-equal to $H25 · no pom moved · no read of the live anchor outside the start note, the diff and the end check · no _builders/ equality · no docker run · pid-only stops"   # GITDIFF: a message or a git object, not a read of the folder   # BLDFORM: a grep of the builders (R.580), no equality
PROSE='README.md exercise/README.md exercise/SOLUTION.md'
awk '/^## Course 9 — /{ f = 1 } f && /^Videos publish/ { exit } f { print }' <(git -C .. show 31a9744:README.md) > .r-lock/c9sec.md
[ -s .r-lock/c9sec.md ] || die "the root README has no ## Course 9 section before its Videos publish line"
DW=$(python3 -I -B harness/s926.py harness/dur9.py $PROSE .r-lock/c9sec.md) || die "the prose gate did not run (or its self-test failed): $(printf '%s\n' "$DW" | tail -3 | paste -sd';' -)"
printf '%s\n' "$DW" | tail -1 | $G -qE ' · U26 [0-9]+ families · refused: 0$' || die "a refused word or reading in this unit's prose or the root README's Course 9 section: $(printf '%s\n' "$DW" | $G ' line ' | head -4 | sed 's#\.r-lock/c9sec\.md#the root README Course 9 section#' | paste -sd';' -)"
printf '%s\n' "$DW" | tail -1 | sed 's/^/  prose (s926, per sentence, over README.md, the exercise and the root README'"'"'s Course 9 section): /'
PH=$($G -nE 'PLACEHOLDER|\{\{[a-z]+\}\}|\bTODO\b|\bTBD\b|\bFIXME\b|<measure>' $PROSE .r-lock/c9sec.md | head -2 | paste -sd';' -)
[ -z "$PH" ] || die "a placeholder in this unit's prose: $PH"
S5B="$C9R/_briefs/UNIT-BRIEFS-S5-CLOSE.md"
U26B=$(awk '/^## Unit 26 /{ f = 1; print; next } f && /^## /{ exit } f' "$S5B")
HOOK=$(printf '%s\n' "$U26B" | sed -n 's/^\*\*Hook[^"]*"\([^"]*\)".*/\1/p'); EXQ=$(printf '%s\n' "$U26B" | sed -n 's/^\*\*Exercise:\*\* "\(Your turn: [^"]*\)".*/\1/p')
[ -n "$HOOK" ] && [ -n "$EXQ" ] || die "the hook or the exercise line could not be read off S5B's Unit 26"
[ "$($G -cF -- "$HOOK" README.md)" -ge 1 ] || die "README.md: the hook (S5B's Unit 26 Hook line), byte for byte"
$G -qxF -- "**Your turn:** ${EXQ#Your turn: }" exercise/README.md || die "exercise/README.md: the spoken exercise line, byte for byte"
HW=$(printf '%s\n' "$HOOK" | wc -w | tr -d ' '); EW=$(printf '%s\n' "$EXQ" | wc -w | tr -d ' ')
[ "$EW" -le 25 ] && [ "$HW" -le 25 ] || die "a spoken line over 25 words (exercise $EW, the hook $HW)"
echo "  the hook ($HW words) and the exercise's line ($EW words with 'Your turn:'), byte for byte, read off S5B's Unit 26 (md5 $(md5 -q "$S5B"))"
echo "$HOOK" | $G -qE '[0-9]' && die "the hook carries a digit (the gate spells counts)"; true
L0=$(lsof -nP -iTCP:21150-21159 -sTCP:LISTEN 2> /dev/null | awk 'NR > 1' | wc -l | tr -d ' '); L8=$(lsof -nP -iTCP:20670-20679 -sTCP:LISTEN 2> /dev/null | awk 'NR > 1' | wc -l | tr -d ' ')
[ "$L0" = 0 ] && [ "$L8" = 0 ] || die "21150-21159 or 20670-20679 is bound before the run ($L0, $L8)"
OTHER=$(ps -axo pid=,command= | $G -E 'c9-unit26/receipts\.sh|c8-unit28/receipts\.sh' | $G -v "^ *$$ " | $G -v $G | wc -l | tr -d ' ')
echo "  ports 21150-21159 and 20670-20679 free · other receipts of unit 26 or c8-unit28 running: $OTHER · docker (counted only): images $(dk images -q 2> /dev/null | wc -l | tr -d ' ') · volumes $(dk volume ls -q 2> /dev/null | wc -l | tr -d ' ') · containers $(dk ps --format '{{.Names}}' 2> /dev/null | paste -sd, -)"

# ---- the helpers -------------------------------------------------------------------------------------------------------------------------
mask() { sed -e "s#$U#<unit>#g" -e "s#$UP#<repo>#g" -e "s#$HOME#~#g"; }
cap() { local n=$1 e=0; shift; "$@" > .harness/cap-$n.raw 2>&1 || e=$?
  mask < .harness/cap-$n.raw > .r-$n.new; test -s .r-$n.new || die "$n: an empty capture (R.564)"
  [ "$e" = 0 ] || { $G -E 'FAIL|\*\*\*' .r-$n.new | head -6 >&3; die "$n: its check failed (exit $e) - .harness/cap-$n.raw"; }
  mv .r-$n.new .r-$n.out; local h w; h=$(md5 -q .r-$n.out); w=$(awk -v n="$n" '$1 == n { print $2 }' receipts.md5)
  if [ -z "$w" ]; then [ -n "${NOPIN:-}" ] || die "receipts.md5 has no $n line"; printf '  %-9s md5 %s  (NOPIN)\n' "$n" "$h"
  elif [ "$h" = "$w" ]; then printf '  %-9s md5 %s  = published\n' "$n" "$h"; NC=$((NC + 1))
  else printf '  %-9s md5 %s  DIFFERS from the published %s\n' "$n" "$h" "$w"; die "$n is not the published capture (diff .r-$n.out against a run of record)"; fi; }
chk() { python3 -I -B harness/chk26.py "$@"; }
NC=0
# the c8-unit28 clones: full clones of this repository OUTSIDE it, in a temporary folder whose path holds a space
CL=$(mktemp -d "${TMPDIR:-/tmp}/c9-unit26 c8.XXXXXX") || die "no temporary folder"
case "$CL" in "$UP"*) die "the c8 clones would sit inside this repository" ;; esac
FIVE="README.md c8-unit28/receipts.sh c8-unit28/harness/chk28.py c8-unit28/receipts.md5 c8-unit28/README.md"
clone8() { local name=$1 what=$2 f; git clone -q --no-hardlinks "$UP" "$CL/$name" || die "git clone of the repository into $name failed"
  case "$what" in none) ;; readme) cp "$UP/README.md" "$CL/$name/README.md" ;; five) for f in $FIVE; do cp "$UP/$f" "$CL/$name/$f"; done ;; esac; }
c8run() { local name=$1 bb=$2 e=0; cp -c -R "$SEED8" "$CL/$name/c8-unit28/.m2-demo" || die "the seed SEED8 could not be cloned into $name"
  case "$CL/$name/c8-unit28" in "$UP"/*) die "a c8 run whose folder is inside this repository" ;; esac
  (cd "$CL/$name/c8-unit28" && env -i HOME="$HOME" PATH="$PATH" TRACK_DIR="$TRACK_DIR" perl -e 'setpgrp(0, 0); exec @ARGV' "$bb" ./receipts.sh) > "$CL/$name.log" 2>&1 < /dev/null & mpid=$!
  wait "$mpid" || e=$?; mpid=""; echo "$e" > "$CL/$name.exit"; }
c8lines() { $G -E '^  (prose, per sentence|readme  md5|counts  md5|api     md5|chk28 (readme|counts|api):|\.m2-demo|built the anchor)|^c8-unit28: |^  \*\*\* ' "$1" | sed -E 's/ - suspect an edited .*$//'; }

# ---- the captures ------------------------------------------------------------------------------------------------------------------------
c_advisory() {
  echo "== advisory: S9.36 - unit 25's read of the start day stands (C1 (a), bound by the orchestrator); this unit's own full dependency:list, offline"
  echo "  USTART $USTART (.harness/ustart)"
  chk advisory "$ADVU" .harness/list.txt "$USTART"; }
c_before() {
  echo "== before: unit 25's after, through the link; the counters re-derived on this tree (R.527), from this unit's own offline build with tests"
  echo "  git rev-parse HEAD:c9-unit25/after $(git -C .. rev-parse $H25:c9-unit25/after) · $H25:c9-tiffinbox $(git -C .. rev-parse $H25:c9-tiffinbox)"   # GITDIFF: a message or a git object, not a read of the folder
  echo "  the build: mvn -o -B clean package <the list goal, through a file> on a scratch copy of before/, exit 0 · 'Downloading from' lines 0"
  chk before before .harness/b; }
c_counts() { echo "== counts: the course's numbers, each read off its file on the day (S5.7, R.579)"; chk counts; }
c_promise() { echo "== promise: Course 8 unit 28's hand-off read back (LED C9-10, C9-10b)"; chk promise; }
c_readers() { echo "== readers: every reader of the root README, classed (R.580); the readers of the Course 8 files the pin edits (D3)"; chk readers; }
c_failure() {
  echo "== failure: the shipped reader (c8-unit28 as $H25 left it) in a clone whose root README now carries the Course 9 section"
  clone8 fail readme
  echo "  the readme capture alone (exercise/rd.sh: c8-unit28's own mask(), helpers and readme(), cut out of the clone's receipts.sh), 3 rounds:"
  local r; r=$(exercise/rd.sh "$CL/fail" "$CL/fail-out") || { echo "FAIL the cut-out capture did not run"; return 1; }
  echo "  md5 ×3 $(echo "$r" | cut -d' ' -f1-3) · the published readme 73c9cee208ce63e9eb004ec453bfc19e · = it: $( [ "${r%% *}" = 73c9cee208ce63e9eb004ec453bfc19e ] && echo yes || echo no)"
  echo "  harness/chk28.py readme on round 1: $(echo "$r" | cut -d' ' -f4-)"; $G '^FAIL ' "$CL/fail-out/chk.out" | cut -c1-160 | sed 's/^/    /'
  [ "${r%% *}" != 73c9cee208ce63e9eb004ec453bfc19e ] && $G -q '^FAIL 2:' "$CL/fail-out/chk.out" && $G -q '^FAIL 6:' "$CL/fail-out/chk.out" || { echo "FAIL the failure receipt must fail (md5 moved, FAIL 2 and FAIL 6)"; return 1; }
  echo "  the Course 8 slice the reader reads: $(git -C .. show $H25:README.md | awk '/^## Course 8 — /{ f = 1 } f && /^Videos publish/ { exit } f' | wc -l | tr -d ' ') lines on unit 25's README -> $(awk '/^## Course 8 — /{ f = 1 } f && /^Videos publish/ { exit } f' "$CL/fail/README.md" | wc -l | tr -d ' ') on this README (the probe's plant gave 17, BLUE's 16: theirs, quoted)"
  echo "  the whole shipped receipt on that clone (bash 3.2, sealed env, its own prose gate first):"
  c8run fail /bin/bash; c8lines "$CL/fail.log" | cut -c1-200 | sed 's/^/    /'; echo "    exit $(cat "$CL/fail.exit")"
  [ "$(cat "$CL/fail.exit")" != 0 ] || { echo "FAIL the shipped receipt passed on the changed README"; return 1; }; }
c_pin() {
  echo "== pin: the five paths as this unit leaves them, in a clone; the pinned reader on BOTH READMEs (exercise/check.sh), chk28.py static"
  clone8 pin five
  for f in $FIVE; do echo "  $f md5 $(md5 -q "$CL/pin/$f") (= the working tree's: $( [ "$(md5 -q "$CL/pin/$f")" = "$(md5 -q "$UP/$f")" ] && echo yes || echo no))"; done
  git -C "$CL/pin" diff -U0 $H25 -- c8-unit28/receipts.sh c8-unit28/harness/chk28.py c8-unit28/receipts.md5 | $G -E '^[-+][^-+]' | cut -c1-150 | sed 's/^/    /'
  [ "$(git -C "$CL/pin" diff $H25 -- c8-unit28/receipts.sh c8-unit28/harness/chk28.py | md5 -q)" = "$(md5 -q harness/mirror/pin8.diff)" ] || { echo "FAIL the clone's pin is not harness/mirror/pin8.diff"; return 1; }
  echo "  the pin = harness/mirror/pin8.diff (md5 $(md5 -q harness/mirror/pin8.diff), $(wc -l < harness/mirror/pin8.diff | tr -d ' ') lines), byte for byte"
  echo "  the pin's places in receipts.sh: $(git -C "$CL/pin" diff -U0 $H25 -- c8-unit28/receipts.sh | $G -c '^+[^+]') added lines (the PIN8 line and six reads) · grep -c PIN8: $($G -c 'PIN8' "$CL/pin/c8-unit28/receipts.sh") (the seventh read takes the pinned copy, .harness/readme-after.md) · chk28.py :99 = $H25's: $( [ "$(sed -n 99p "$CL/pin/c8-unit28/harness/chk28.py")" = "$(git -C .. show $H25:c8-unit28/harness/chk28.py | sed -n 99p)" ] && echo yes || echo no)"
  echo "  receipts.md5 against $H25: $(git -C "$CL/pin" diff --numstat $H25 -- c8-unit28/receipts.md5 | awk '{ print "+" $1, "-" $2 }') · its counts line: $(awk '$1 == "counts" { print $2 }' "$CL/pin/c8-unit28/receipts.md5") (Course 8's published line, kept)"
  exercise/check.sh "$CL/pin" | sed 's/^/  /'; local e=${PIPESTATUS[0]}; [ "$e" = 0 ] || { echo "FAIL the pinned reader did not pass on both READMEs"; return 1; }
  local s; s=$(cd "$CL/pin/c8-unit28" && python3 -I -B harness/chk28.py static 2>&1); echo "  chk28.py static: exit $? · ok $(printf '%s\n' "$s" | $G -c '^ok ') · FAIL $(printf '%s\n' "$s" | $G -c '^FAIL')"
  local b1 b2; b1=$(git -C .. show $H25:c8-unit28/README.md | awk '/^### 1 · readme/ { h = 1 } h && /^```text$/ { f = 1; next } f && /^```$/ { exit } f' | md5 -q)
  b2=$(awk '/^### 1 · readme/ { h = 1 } h && /^```text$/ { f = 1; next } f && /^```$/ { exit } f' "$CL/pin/c8-unit28/README.md" | md5 -q)
  echo "  c8-unit28/README.md's readme block: $b1 ($H25) -> $b2 (= receipts.md5's readme line: $( [ "$b2" = "$(awk '$1 == "readme" { print $2 }' "$CL/pin/c8-unit28/receipts.md5")" ] && echo yes || echo no)) · lines that differ: $(diff <(git -C .. show $H25:c8-unit28/README.md | awk '/^### 1 · readme/ { h = 1 } h && /^```text$/ { f = 1; next } f && /^```$/ { exit } f') <(awk '/^### 1 · readme/ { h = 1 } h && /^```text$/ { f = 1; next } f && /^```$/ { exit } f' "$CL/pin/c8-unit28/README.md") | $G -c '^[<>]')"; }
c_c8whole() {
  local bb=/bin/bash; [ "$RUNNO" = 2 ] && bb=/opt/homebrew/bin/bash
  echo "  ~ c8whole runs c8-unit28's receipt under $bb" >&3
  echo "== c8whole: the WHOLE c8-unit28 receipt, unedited (the baseline) and as this unit leaves it, each in its own clone, sealed (env -i); run 2 under bash 5, runs 1 and 3 under bash 3.2"
  clone8 base none; c8run base $bb; echo "  the baseline ($H25, unedited): exit $(cat "$CL/base.exit")"; c8lines "$CL/base.log" | cut -c1-170 | sed 's/^/    /'
  clone8 whole five; c8run whole $bb; echo "  as this unit leaves it (the five paths): exit $(cat "$CL/whole.exit")"; c8lines "$CL/whole.log" | cut -c1-170 | sed 's/^/    /'
  $G -q '^  readme  md5 8dfaf66f07e38bbbb19dddc1605dbe1b  3/3  = published' "$CL/whole.log" || { echo "FAIL the pinned receipt's readme is not 8dfaf66f… 3/3"; return 1; }
  $G -q '^  chk28 readme: 35 checks, FAIL 0' "$CL/whole.log" || { echo "FAIL chk28 readme is not 35 / 0"; return 1; }
  $G -q '^  counts  md5 9315cb701545be13d7b795d47ae2d699  3/3  DIFFERS' "$CL/whole.log" || { echo "FAIL counts is not Course 8's named drift 9315cb70… (a second input moved?)"; return 1; }
  local cb; cb=$(cd "$CL/whole/c8-unit28" && diff <(awk '/^### 2 · counts/ { h = 1 } h && /^```text$/ { f = 1; next } f && /^```$/ { exit } f' README.md) .r-counts.1)
  echo "  the counts drift: diff of the README's counts block against .r-counts.1 - $(printf '%s\n' "$cb" | $G -c '^[<>]') lines:"; printf '%s\n' "$cb" | sed 's/^/    /'
  [ "$(printf '%s\n' "$cb" | $G -c '^[<>]')" = 2 ] || { echo "FAIL the counts drift is more than one line"; return 1; }
  local K="$TRACK_DIR/spring-data-beyond-jpa/_briefs/STYLE-CONTRACT.md"; echo "  Course 8's contract (read beside the repository by counts): md5 $(md5 -q "$K") · modified $(stat -f '%Sm' -t '%Y-%m-%d %H:%M' "$K") · $(wc -l < "$K" | tr -d ' ') lines"
  echo "  the whole receipt stops at counts on BOTH trees: Course 8's drift, named, not repaired (BLUE C9-U26 (c)); api not reached"; }
c_readme() { echo "== readme: the root README, once (C3 (a))"; chk readme; }
c_writes() {
  echo "== writes: every write handler on the default run, who may call it, each by its capture; no write is sent (R.581)"
  echo "  the 21150 JVM: after's jar from this unit's build, H2, harness-free but the one labelled flag --management.endpoints.web.exposure.include=health,prometheus,mappings (never shipped), the access log on; GET /actuator/mappings and GET /v3/api-docs only"
  chk writes before .harness/mappings.json .harness/run/access.log before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json; }
c_spec() { echo "== spec: the committed spec and the served document; the jar's lib; CORS"; chk spec before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json .harness/served.json .harness/b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar before; }
c_next() { echo "== next: Course 10 by title (C9-13)"; chk next; }
c_safety() { echo "== safety: Course 8 unit 28's LIVE video's files and builder, read only; the repository's untracked c8-unit28 captures (the tree the builder reads)"; chk safety "$TRACK_DIR/_deliverables/tiffinbox-java/c8-unit28"
  echo "  the capture bytes that move: the republished readme differs from the published one in one line, the shown \$ line (pin, above)"
  echo "  needs Vivek? NO - the live video's text says Course 9's finale pins this read; no on-screen claim of the video becomes false; its files are the start's"; }
c_change() {
  echo "== change: the derived list against $H25 (git status --short; git diff --stat)"
  git -C .. status --short | $G -v '^?? c9-unit26/$' | sed 's/^/  /'; echo "  untracked: $(git -C .. status --short | $G -c '^?? ' || true) ($(git -C .. status --short | $G '^?? ' | cut -c4- | paste -sd' ' -))"
  git -C .. diff --numstat $H25 | sed 's/^/  numstat /'
  local n; n=$(git -C .. diff --name-only $H25 | paste -sd' ' -); [ "$n" = "$FIVE" ] || [ "$n" = "README.md c8-unit28/README.md c8-unit28/harness/chk28.py c8-unit28/receipts.md5 c8-unit28/receipts.sh" ] || { echo "FAIL the tracked changes are not exactly the five paths: $n"; return 1; }
  for f in c8-unit28/pinned.txt c8-unit28/harness/dur8.py c8-unit28/harness/s828.py c8-unit28/harness/tree28.py .gitignore; do echo "  $f md5 $(md5 -q "$UP/$f") (= $H25's: $( [ "$(md5 -q "$UP/$f")" = "$(git -C .. show $H25:$f | md5 -q)" ] && echo yes || echo no))"; done; }
c_stale() { echo "== stale: the sentences the pin makes stale, each with its disposition (D7)"; chk stale
  echo "  disposition: c8-unit28/README.md :62 told by the dated paragraph beside it; the readme block republished; every other hit left - a frozen measurement of its own day"; }
c_frozen() {
  echo "== frozen: the flag-31-class lines, printed (no frozen receipt re-run; F-31 stays the orchestrator's)"
  for s in "c9-unit10/receipts.sh 611,613" "c9-unit13/receipts.sh 334,334" "c9-unit15/receipts.sh 396,396" "c9-unit15/harness/chk15.py 398,399"; do set -- $s; echo "  $1:$2 md5 $(sed -n "${2}p" "$UP/$1" | md5 -q)"; done
  echo "  git diff --stat $H25 -- '*pom.xml': $(git -C .. diff --stat $H25 -- '*pom.xml' | wc -l | tr -d ' ') lines (this unit changes no pom: the stats' summaries do not move)"; }
c_exercise() {
  echo "== exercise: broken and solved, three rounds each (rd.sh), in a clone with the changed README; the refused variants"
  local X="$CL/ex"; clone8 ex readme
  exercise/break.sh "$X" > "$CL/ex-break.out" || { cat "$CL/ex-break.out"; echo "FAIL break.sh did not run"; return 1; }; sed 's/^/  /' "$CL/ex-break.out"; exercise/check.sh "$X" > "$CL/ex-broken.out"; echo "  broken: exit $?"; sed 's/^/    /' "$CL/ex-broken.out" | cut -c1-220
  $G -q '^FAIL (1) the live read moved with the README' "$CL/ex-broken.out" || { echo "FAIL the broken copy did not fail"; return 1; }
  exercise/apply.sh "$X" "$UP/c8-unit28" > "$CL/ex-apply.out" 2>&1 || { cat "$CL/ex-apply.out"; echo "FAIL apply.sh did not run"; return 1; }; sed 's/^/  /' "$CL/ex-apply.out"; exercise/check.sh "$X" > "$CL/ex-solved.out"; local e=$?; echo "  solved: exit $e"; sed 's/^/    /' "$CL/ex-solved.out"
  [ "$e" = 0 ] || { echo "FAIL the solved copy did not pass"; return 1; }
  local vs="three head labels byhand dollar"
  for v in $vs; do exercise/break.sh "$X" > /dev/null || { echo "FAIL break.sh ($v)"; return 1; }; exercise/apply.sh "$X" "$UP/c8-unit28" $v > "$CL/ex-apply-$v.out" 2>&1 || { echo "FAIL apply.sh ($v) did not run"; return 1; }; exercise/check.sh "$X" > "$CL/ex-$v.out"; e=$?
    echo "  refused ($v): exit $e · its FAIL lines $($G -oE '^FAIL \([0-9]\)' "$CL/ex-$v.out" | cut -c6- | paste -sd' ' -) · first: $($G '^FAIL' "$CL/ex-$v.out" | head -1 | cut -c1-110)"; [ "$e" != 0 ] || { echo "FAIL the refused variant $v passed"; return 1; }; done; }
c_title() {
  local t; t=$(printf '%s\n' "$U26B" | sed -n 's/^\*\*Title for search:\*\* "\([^"]*\)".*/\1/p')
  echo "== title: \"$t\" - $(python3 -I -c 'import sys; print(len(sys.argv[1]))' "$t") characters (len) · a clash among java*_series.py's titles: $(cat "$T9"/java*_series.py | $G -cF -- "$t" || true)"
  [ "$(python3 -I -c 'import sys; print(len(sys.argv[1]) <= 60)' "$t")" = True ] || { echo "FAIL the title is over 60"; return 1; }; }

# ---- the build (one offline package with tests of a scratch copy of before/, the list goal in the same reactor) -------------------------
echo "  building a scratch copy of before/ offline (mvn -o -B clean package + the full dependency list; tests run) ..."
rm -rf .harness/b .harness/m2 .harness/list.txt; rsync -a --exclude target --exclude secrets --exclude .m2-demo before/ .harness/b/
cp -c -R "$SEED4" .harness/m2 || die "the seed SEED4 could not be cloned"
printf '%s\n' 'dependency:list' > .harness/goals.txt   # the goal, through a file
(cd .harness/b && perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B -Dmaven.repo.local="$U/.harness/m2" clean package "$(sed -n 1p "$U/.harness/goals.txt")" -DoutputFile="$U/.harness/list.txt" -DappendOutput=true) > .harness/build.log 2>&1 < /dev/null & mpid=$!
wait "$mpid" || die "the offline build failed: $($G -E '^\[ERROR\]' .harness/build.log | head -3 | paste -sd';' -)"; mpid=""
[ "$($G -cE 'Download(ing|ed) from ' .harness/build.log || true)" = 0 ] || die "Maven's log says it downloaded (offline: no)"
echo "  built: exit 0 · Downloading from 0 · $($G -cE '^\[INFO\] Tests run: .*Failures: 0' .harness/build.log || true) Surefire summary lines"

# ---- the one TiffinBox on 21150 (GETs only; stopped by its recorded pid) -------------------------------------------------------------
R=.harness/run; rm -rf $R; mkdir -p $R/secrets/tiffinbox; (umask 077 && printf '%s\n' "$(openssl rand -hex 16)" > $R/secrets/tiffinbox/shutdown-token) || die "the token was not written"
JL=(-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8)
AX=(--server.tomcat.accesslog.enabled=true "--server.tomcat.accesslog.directory=$U/$R" --server.tomcat.accesslog.prefix=access --server.tomcat.accesslog.suffix=.log --server.tomcat.accesslog.rotate=false --server.tomcat.accesslog.buffered=false '--server.tomcat.accesslog.pattern=%m %U %s')
(cd $R && exec perl -e '$SIG{INT}="DEFAULT"; alarm 600; exec @ARGV' java "${JL[@]}" -jar "$U/.harness/b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=21150 --management.endpoints.web.exposure.include=health,prometheus,mappings "${AX[@]}" > jvm.log 2>&1) &
JPID=$!; i=0
while ! $G -qE 'Started TiffinBox(App|Server) in' $R/jvm.log 2> /dev/null; do kill -0 $JPID 2> /dev/null || { tail -15 $R/jvm.log | mask >&3; die "the 21150 JVM exited before its Started line"; }; i=$((i + 1)); [ $i -lt 1200 ] || die "no Started line on 21150"; sleep 0.1; done
curl --noproxy '*' -s -f -o .harness/mappings.json http://127.0.0.1:21150/actuator/mappings || die "GET /actuator/mappings failed"
curl --noproxy '*' -s -f -o .harness/served.json http://127.0.0.1:21150/v3/api-docs || die "GET /v3/api-docs failed"
kill $JPID; wait $JPID 2> /dev/null; JPID=""
[ "$(lsof -nP -iTCP:21150 -sTCP:LISTEN 2> /dev/null | awk 'NR > 1' | wc -l | tr -d ' ')" = 0 ] || die "something still listens on 21150"
echo "  the 21150 JVM: up, two GETs, stopped by its recorded pid (SIGTERM); 21150 free again"

cap advisory c_advisory; cap before c_before; cap counts c_counts; cap promise c_promise; cap readers c_readers
cap failure c_failure; cap pin c_pin; cap c8whole c_c8whole; cap readme c_readme; cap writes c_writes; cap spec c_spec; cap next c_next
cap safety c_safety; cap change c_change; cap stale c_stale; cap frozen c_frozen; cap exercise c_exercise; cap title c_title

# ---- the end ------------------------------------------------------------------------------------------------------------------------------
pin before-tree before; pin after-tree after
AD=$(diff -rq -x .m2-demo -x target -x secrets -x .harness after/ ../c9-tiffinbox/ 2>&1 || true)   # ENDCHECK
echo "  after/ against the live anchor (the end note): $( [ -z "$AD" ] && echo 'diff -rq empty - the anchor today' || echo 'they differ - this unit pins its own frozen trees' )"
L0=$(lsof -nP -iTCP:21150-21159 -sTCP:LISTEN 2> /dev/null | awk 'NR > 1' | wc -l | tr -d ' '); L8=$(lsof -nP -iTCP:20670-20679 -sTCP:LISTEN 2> /dev/null | awk 'NR > 1' | wc -l | tr -d ' ')
[ "$L0" = 0 ] && [ "$L8" = 0 ] || die "21150-21159 or 20670-20679 is bound at the end ($L0, $L8)"
echo "  ports 21150-21159 and 20670-20679 free at the end · the c8 clones removed with their folder"
[ -n "${NOPIN:-}" ] && { echo "c9-unit26 (NOPIN, development): every capture printed"; exit 0; }
echo "c9-unit26: every capture = published ($NC)"
