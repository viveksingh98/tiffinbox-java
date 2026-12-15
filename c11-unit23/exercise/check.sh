#!/bin/bash
# check.sh FILE — Course 11 unit 23's exercise check. FILE = your PlantedRailFlakeTest.java. It READS the file first (a sleep, a limit,
# a repeat or a rerun is refused by name: each still bets on the cooks), then runs it three times in fresh test runs UNDER THE HOLD (a
# test-harness gate holds the cooks for longer than the planted sleep; K = 3000) on a COPY of the anchor. NOT SOLVED: the reading names a
# bet, or a run under the hold is red. SOLVED only when the reading is clean AND the three held runs are green (ruling 19). Reads result lines,
# never one exit code. Needs: JDK 25, mvn, the Course 11 seed (SEED=...), the anchor at ../../c11-tiffinbox. bash 3.2.
F="$1"; LBL="${CHK_LABEL:-$(basename "$F")}"
U="$(cd "$(dirname "$0")/.." && pwd)"; A="$(cd "$U/../c11-tiffinbox" && pwd)"
P="${P:-$(mktemp -d /tmp/c11u23.XXXXXX)}"; . "$U/harness/lib23.sh"; seed23
why=""
grep -q 'Thread\.sleep' "$F" && why="$why a sleep;"
grep -qE 'atMost|await\(\)' "$F" && why="$why a limit;"
grep -q '@RepeatedTest' "$F" && why="$why a repeat;"
grep -qiE 'rerunFailingTestsCount|RetryingTest' "$F" && why="$why a rerun;"
grep -q 'rail\.close()' "$F" || why="$why no barrier before the count;"
[ -z "$why" ] && echo "$LBL file: reading: clean (no sleep, no limit, no repeat, no rerun; the rail is closed before the count)" || echo "$LBL file: reading: NOT CLEAN (${why# }) — still a bet on the cooks"
T=$(wtree "check-$LBL" "$F"); red=0; tests=0
for i in 1 2 3; do s=$(m23 "$T" "check-$LBL-$i" -Dtest=PlantedRailFlakeTest -Dplant.k=3000 "$HA")
  n=$(echo "$s" | sed -n 's/^tests=\([0-9]*\) failures=\([0-9]*\) errors=\([0-9]*\).*/\1 \2 \3/p'); set -- $n
  [ "${1:-0}" = 1 ] || { echo "$LBL file: run $i: wrong test count (${1:-none}) — excluded"; continue; }; tests=$((tests+1)); [ $(( ${2:-0} + ${3:-0} )) -gt 0 ] && red=$((red+1)); done
echo "$LBL file: runs: red $red of $tests (under the hold: a test-harness gate holds the cooks; K = 3000, one test per run)"
[ -z "$why" ] && [ $tests = 3 ] && [ $red = 0 ] && echo "$LBL file: verdict: SOLVED" || echo "$LBL file: verdict: NOT SOLVED"
