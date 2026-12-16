#!/bin/bash
# check.sh FILE — Course 11 unit 23's exercise check. FILE = your PlantedRailFlakeTest.java. It READS the file first (harness/read23.py: a TEXT
# check with a listed refusal set — the test method must close the rail before it counts; a wait of any listed spelling, a repeat or a rerun is
# refused by name), then runs it three times in fresh test runs UNDER THE HOLD (a test-harness gate holds the cooks for a lower bound longer than
# the planted sleep; K = 3000) on a COPY of the anchor, and reads each run's gate line. The held runs ALONE cannot tell a wait longer than the
# hold from a barrier (a longer wait is green under it): the reading is what refuses that. NOT SOLVED: the reading names a bet, or a held run is
# red. SOLVED only when the reading is clean AND the three held runs are green (ruling 19, BLUE-23 ruling 20). Reads result lines, never one exit.
# Needs: JDK 25, mvn, the Course 11 seed (SEED=...), the unit's frozen tree before/ (-> ../c11-unit22/after). bash 3.2.
F="$1"; LBL="${CHK_LABEL:-$(basename "$F")}"
U="$(cd "$(dirname "$0")/.." && pwd)"; A="$(cd "$U/before/" && pwd -P)"
P="${P:-$(mktemp -d /tmp/c11u23.XXXXXX)}"; . "$U/harness/lib23.sh"; seed23
rd=$(python3 -I "$U/harness/read23.py" "$F"); echo "$LBL file: $rd"
T=$(wtree "check-$LBL" "$F"); red=0; tests=0; held=0
for i in 1 2 3; do s=$(m23 "$T" "check-$LBL-$i" -Dtest=PlantedRailFlakeTest -Dplant.k=3000 "$HA")
  n=$(echo "$s" | sed -n 's/^tests=\([0-9]*\) failures=\([0-9]*\) errors=\([0-9]*\).*/\1 \2 \3/p'); set -- $n
  grep -q 'the gate still held when the body ended: yes' "$P/logs/check-$LBL-$i.log" && held=$((held+1))
  [ "${1:-0}" = 1 ] || { echo "$LBL file: run $i: wrong test count (${1:-none}) — excluded"; continue; }; tests=$((tests+1)); [ $(( ${2:-0} + ${3:-0} )) -gt 0 ] && red=$((red+1)); done
echo "$LBL file: runs: red $red of $tests · gate still held when the body ended: $held of $tests (under the hold: a test-harness gate holds the cooks; K = 3000, one test per run)"
case "$rd" in "reading: clean"*) [ $tests = 3 ] && [ $red = 0 ] && v=SOLVED || v="NOT SOLVED";; *) v="NOT SOLVED";; esac
echo "$LBL file: verdict: $v"
