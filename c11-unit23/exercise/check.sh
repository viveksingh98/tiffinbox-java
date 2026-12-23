#!/bin/bash
# check.sh FILE — Course 11 unit 23's exercise check. FILE = your PlantedRailFlakeTest.java. It READS the file first (harness/read23.py: a TEXT
# check with a listed refusal set — the test method must close the rail before it counts; a wait of any listed spelling, a repeat or a rerun is
# refused by name), then runs it three times in fresh test runs UNDER THE HOLD (a test-harness gate holds the cooks for a lower bound longer than
# the planted sleep; K = 3000) on a COPY of the anchor, and reads each run's gate line. The held runs ALONE cannot tell a wait longer than the
# hold from a barrier (a longer wait is green under it): the reading is what refuses that. NOT SOLVED (exit 1): the reading names a bet, or a held
# run is red, or the count came while the cooks were still held. SOLVED (exit 0) only when the reading is clean AND the three held runs are green
# (ruling 19, BLUE-23 ruling 20). Reads result lines, never one exit.
# NO VERDICT (exit 2, one message) when nothing was judged: no answer it can read or copy, no offline Maven seed, or a Maven that never reached the
# test. A result counts only if THIS run wrote it: the copy starts without any target/ folder. If your file reaches the test in none of the three
# runs, the lesson's own answer is run the same way: it passes = NOT SOLVED (your file keeps the test from running); it does not = this machine
# cannot run the check. Its folder in /tmp is removed at every exit.
# Needs: a Mac, JDK 25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=...), the unit's frozen tree before/ (-> ../c11-unit22/after). bash 3.2.
set -u
refuse() { echo "check.sh: $1. Nothing was judged." >&2; exit 2; }
HOW="from the unit folder: bash exercise/check.sh exercise/PlantedRailFlakeTest.java"
F="${1:-}"; [ -n "$F" ] || refuse "no answer file named ($HOW)"
[ -f "$F" ] && [ -r "$F" ] || refuse "cannot read the answer file '$F' ($HOW)"
LBL="${CHK_LABEL:-$(basename "$F")}"; U="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$U/before/pom.xml" ] || refuse "the lesson's tree is missing: before/ is a link to ../c11-unit22/after"
A="$(cd "$U/before/" && pwd -P)"
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u23.XXXXXX)" && [ -d "$P" ] || refuse "could not make a scratch folder in /tmp"; trap 'rm -rf "${P:?}"' EXIT; fi; export P
. "$U/harness/lib23.sh"; unset MAVEN_ARGS
[ -d "$SEED" ] || refuse "the course's offline Maven seed is missing; it is not in the repository; set SEED=<the folder m2-seed-c11-s1>"
seed23
rd=$(python3 -I "$U/harness/read23.py" "$F" 2>/dev/null); case "$rd" in "reading: "*) ;; *) refuse "cannot read the answer file '$F' as UTF-8 text";; esac
echo "$LBL file: $rd"
J=tiffinbox-web/src/test/java/harness23/PlantedRailFlakeTest.java
# tree NAME FILE — a copy of the lesson's tree without any target/ folder, FILE in the test's place (or no path at all); prints its path
tree() { local t; t=$(wtree "$1"); find "$t" -type d -name target -prune -exec rm -rf {} + ; rm -f "$t/$J"; cp "$2" "$t/$J" && cmp -s "$2" "$t/$J" && [ -f "$t/pom.xml" ] && [ -z "$(find "$t" -type d -name target)" ] && echo "$t"; }
# first LOG — why Maven stopped: its first error line that says something (the two header lines left out)
first() { grep -E '^\[(ERROR|FATAL)\]' "$P/logs/$1.log" | grep -vE 'Some problems were encountered|COMPILATION ERROR' | head -1 | grep . || head -1 "$P/logs/$1.log" | grep -v '^\[INFO\]'; }
# go TREE LABEL — one held run. n = tests reported, r = red ones, g = the gate line (yes / no; none = the test's body never started), b = BUILD SUCCESS lines
go() { local s; s=$(m23 "$1" "$2" -Dtest=PlantedRailFlakeTest -Dplant.k=3000 "$HA")
  n=$(echo "$s" | sed -n 's/^tests=\([0-9]*\) .*/\1/p'); n=${n:-0}; r=$(echo "$s" | sed -n 's/^tests=[0-9]* failures=\([0-9]*\) errors=\([0-9]*\) .*/\1+\2/p'); r=$(( ${r:-0} ))
  g=$(sed -n 's/.*the gate still held when the body ended: \([a-z]*\).*/\1/p' "$P/logs/$2.log" | sort -u | tail -1); g=${g:-none}; b=$(grep -c 'BUILD SUCCESS' "$P/logs/$2.log"); }
T=$(tree "check-$LBL" "$F") || refuse "could not copy the answer file '$F' into a clean copy of the lesson's tree"
red=0; tests=0; held=0; ran=0; why=""
for i in 1 2 3; do go "$T" "check-$LBL-$i"
  if [ "$n" = 0 ] || [ "$g" = none ]; then [ -n "$why" ] || why=$(first "check-$LBL-$i"); continue; fi
  ran=$((ran+1)); [ "$g" = yes ] && held=$((held+1))
  [ "$n" = 1 ] || { echo "$LBL file: run $i: wrong test count ($n) — excluded"; continue; }
  [ "$r" -gt 0 ] || [ "$b" = 1 ] || { echo "$LBL file: run $i: the test is green, the build is not — excluded"; continue; }
  tests=$((tests+1)); [ "$r" -gt 0 ] && red=$((red+1)); done
if [ $ran = 0 ]; then
  K=$(tree control "$U/harness/cause/PlantedRailFlakeTest.java") && go "$K" control && [ "$n $r $g $b" = "1 0 no 1" ] ||
    refuse "Maven did not reach the test, not even with the lesson's own answer (JAVA_HOME=$JAVA_HOME, SEED=$SEED${why:+; Maven: $(echo "$why" | cut -c1-240)})"
  echo "$LBL file: runs: with your file the test runs in none of the three; the lesson's own answer runs and is green${why:+. Maven: $(echo "$why" | cut -c1-240)}"
elif [ $ran != 3 ]; then refuse "only $ran of the three runs reached the test; run the check again${why:+ (Maven: $(echo "$why" | cut -c1-240))}"
else
  echo "$LBL file: runs: red $red of $tests · gate still held when the body ended: $held of $tests (under the hold: a test-harness gate holds the cooks; K = 3000, one test per run)"
  [ $red = 0 ] && [ $held != 0 ] && echo "$LBL file: green while the cooks were still held: the test does not wait for them"
fi
case "$rd" in "reading: clean"*) [ $tests = 3 ] && [ $red = 0 ] && [ $held = 0 ] && v=SOLVED || v="NOT SOLVED";; *) v="NOT SOLVED";; esac
echo "$LBL file: verdict: $v"
[ "$v" = SOLVED ]
