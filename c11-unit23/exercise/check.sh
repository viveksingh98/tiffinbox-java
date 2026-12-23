#!/bin/bash
# check.sh FILE — Course 11 unit 23's exercise check. FILE = your PlantedRailFlakeTest.java. It runs your file three times in fresh test runs
# UNDER THE HOLD (a test-harness gate holds the cooks for a lower bound longer than the planted sleep; K = 3000) on a COPY of the anchor, and reads
# each run's gate line. The held runs' colour ALONE cannot tell a wait longer than the hold from a barrier (a longer wait is green under it), so the
# rail in the copy also says, at every count, whether its close() had returned: THAT is the barrier, whatever its spelling, and never the text of
# your file. harness/read23.py then READS the file for the bets it knows by name (a listed wait, a repeat, a rerun). Last, one more held run in
# which the rail counts one order too few: your test must go red, or it no longer checks the count.
# SOLVED (exit 0) only when the reading is clean AND the three held runs are green with the gate released AND the wrong count is caught. NOT SOLVED
# (exit 1) otherwise (ruling 19, BLUE-23 ruling 20, RULING 112). Reads result lines, never one exit.
# NO VERDICT (exit 2, ONE message) when nothing was judged: no answer it can read or copy, no offline Maven seed, or a Maven that never reached the
# test. A result counts only if THIS run wrote it: the copy starts without any target/ folder. If your file reaches the test in none of the three
# runs (or does not end in 120 s), the lesson's own answer is run the same way: it passes = NOT SOLVED (your file keeps the test from running); it
# does not = this machine cannot run the check. All lines are printed at the end. Its folder in /tmp is removed when it ends, also after Ctrl-C or
# a plain kill (bash 3.2 may first wait for the Maven run it is in); after kill -9 it stays.
# Needs: a Mac, JDK 25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=...), the unit's frozen tree before/ (-> ../c11-unit22/after). P=FOLDER (used by
# receipts.sh): an existing folder to work in, which is kept. bash 3.2.
set -u
refuse() { echo "check.sh: $1. Nothing was judged." >&2; exit 2; }
HOW="from the unit folder: bash exercise/check.sh exercise/PlantedRailFlakeTest.java"
F="${1:-}"; [ -n "$F" ] || refuse "no answer file named ($HOW)"
[ -f "$F" ] && [ -r "$F" ] || refuse "cannot read the answer file '$F' ($HOW)"
LBL="${CHK_LABEL:-$(basename "$F")}"; U="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$U/before/pom.xml" ] || refuse "the lesson's tree is missing: before/ is a link to ../c11-unit22/after"
for f in lib23.sh read23.py sf23.py cause/PlantedRailFlakeTest.java src/harness23/HoldTheCooks.java; do [ -r "$U/harness/$f" ] || refuse "a file of the lesson is missing: harness/$f"; done
A="$(cd "$U/before/" && pwd -P)"
# when it ends, also by a signal: stop what is still running of this check (only its own children, by pid), then remove the folder
kids() { local c; for c in $(pgrep -P "$1"); do kids "$c"; echo "$c"; done; }
clean() { local i q; exec 2>/dev/null; for i in 1 2 3 4 5; do for q in $(kids $$); do kill -9 "$q"; done; rm -rf "${P:?}" && break; sleep 1; done; }
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u23.XXXXXX 2>/dev/null)" && [ -d "$P" ] || refuse "could not make a scratch folder in /tmp"; trap clean EXIT
else case "$P" in /*) [ -d "$P" ];; *) false;; esac || refuse "P is set to '$P', which is not the full path of an existing folder; unset P"; fi; export P
. "$U/harness/lib23.sh"; unset MAVEN_ARGS
[ -d "$SEED" ] || refuse "the course's offline Maven seed is missing; it is not in the repository; set SEED=<the folder m2-seed-c11-s1>"
seed23 2>/dev/null
reading() { python3 -I "$U/harness/read23.py" "$F" "$1" 2>/dev/null; }
case "$(reading unknown)" in "reading: "*) ;; *) refuse "cannot read the answer file '$F' as UTF-8 text";; esac
OUT=""; say() { OUT="$OUT$LBL file: $1
"; }
J=tiffinbox-web/src/test/java/harness23/PlantedRailFlakeTest.java; Q=tiffinbox-core/src/main/java/com/tiffinbox/OrderQueue.java
# tree NAME FILE — a copy of the lesson's tree without any target/ folder, FILE in the test's place, the rail traced (or no path at all); prints its path
tree() { local t; t=$(wtree "$1"); find "$t" -type d -name target -prune -exec rm -rf {} + ; rm -f "${t:?}/${J:?}"; cp "$2" "$t/$J" && cmp -s "$2" "$t/$J" && python3 -I "$U/harness/read23.py" --trace "$t/$Q" && [ -f "$t/pom.xml" ] && [ -z "$(find "$t" -type d -name target)" ] && echo "$t"; }
# first LOG — why Maven stopped: its first error line that says something (the two header lines left out)
first() { grep -E '^\[(ERROR|FATAL)\]' "$P/logs/$1.log" | grep -vE 'Some problems were encountered|COMPILATION ERROR' | head -1 | grep . || head -1 "$P/logs/$1.log" | grep -v '^\[INFO\]'; }
# result LABEL SUMMARY — n = tests reported, r = red ones, g = the gate line (yes / no; none = the test's body never started or never ended), b = BUILD
# SUCCESS lines, w = the lines of the test's own body, between the gate's two lines (the application runs a rail of its own while it starts), c0 / c1 =
# counts in it before / after the rail was closed (a count of no order at all is not one), z = the 120 s limit stopped the run
result() { local l="$P/logs/$1.log"; n=$(echo "$2" | sed -n 's/^tests=\([0-9]*\) .*/\1/p'); n=${n:-0}; r=$(echo "$2" | sed -n 's/^tests=[0-9]* failures=\([0-9]*\) errors=\([0-9]*\) .*/\1+\2/p'); r=$(( ${r:-0} ))
  g=$(sed -n 's/.*the gate still held when the body ended: \([a-z]*\).*/\1/p' "$l" | sort -u | tail -1); g=${g:-none}; b=$(grep -c 'BUILD SUCCESS' "$l")
  w=$(sed -n '/HOLD23 gate on: /,/ the gate still held when the body ended: /p' "$l")
  c0=$(echo "$w" | grep -c 'TRACE23 count of [0-9]* before the rail was closed'); c1=$(echo "$w" | grep -c 'TRACE23 count of [1-9][0-9]* after the rail was closed'); z=$(grep -c 'There was a timeout in the fork' "$l"); return 0; }
RUN="-Dtest=PlantedRailFlakeTest -Dplant.k=3000 -Dsurefire.timeout=120"
go() { result "$2" "$(m23 "$1" "$2" $RUN "$HA")"; }   # go TREE LABEL — one held run
# short TREE LABEL — the same held run, the rail counting one order too few (its own Maven line: m23 also writes the receipt's list of anchor hashes)
short() { rm -rf "${1:?}"/tiffinbox-*/target/surefire-reports; ( cd "$1" && mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test -DfailIfNoTests=false -Dsurefire.failIfNoSpecifiedTests=false $RUN -Dtrace23.short=1 "$HA" ) > "$P/logs/$2.log" 2>&1
  result "$2" "$(python3 -I "$U/harness/sf23.py" "$1/tiffinbox-web/target/surefire-reports")"; }
T=$(tree "check-$LBL" "$F" 2>/dev/null) || refuse "could not copy the answer file '$F' into a clean copy of the lesson's tree"
red=0; tests=0; held=0; ran=0; late=0; early=0; why=""; slow=0
for i in 1 2 3; do go "$T" "check-$LBL-$i"
  if [ "$n" = 0 ] || [ "$g" = none ]; then [ -n "$why" ] || why=$(first "check-$LBL-$i"); [ "$z" = 0 ] || { slow=1; break; }; continue; fi
  ran=$((ran+1)); [ "$g" = yes ] && held=$((held+1)); early=$((early+c0)); [ "$c1" -gt 0 ] && late=$((late+1))
  [ "$n" = 1 ] || { say "run $i: wrong test count ($n) — excluded"; continue; }
  [ "$r" -gt 0 ] || [ "$b" = 1 ] || { say "run $i: the test is green, the build is not — excluded"; continue; }
  tests=$((tests+1)); [ "$r" -gt 0 ] && red=$((red+1)); done
bar=unknown; v="NOT SOLVED"; M="${why:+ (Maven: $(echo "$why" | cut -c1-240))}"
if [ $ran = 0 ]; then
  K=$(tree control "$U/harness/cause/PlantedRailFlakeTest.java" 2>/dev/null) && go "$K" control && [ "$n $r $g $b $c0" = "1 0 no 1 0" ] ||
    refuse "Maven did not reach the test, not even with the lesson's own answer (JAVA_HOME=$JAVA_HOME, SEED=$SEED)$M"
  if [ $slow = 1 ]; then say "runs: with your file the test does not end in 120 s; the lesson's own answer ends and is green"
  else say "runs: with your file the test runs in none of the three; the lesson's own answer runs and is green$M"; fi
elif [ $ran != 3 ]; then refuse "only $ran of the three runs reached the test; run the check again$M"
else
  if [ $early != 0 ]; then bar=no; elif [ $late = 3 ]; then bar=yes; else bar=none; fi
  say "runs: red $red of $tests · gate still held when the body ended: $held of $tests (under the hold: a test-harness gate holds the cooks; K = 3000, one test per run)"
  [ $red != 0 ] || [ $held = 0 ] || say "green while the cooks were still held: the test does not wait for them"
fi
rd=$(reading $bar); case "$rd" in "reading: "*) ;; *) refuse "the reading of the answer file failed";; esac
case "$rd" in "reading: clean"*) if [ $tests = 3 ] && [ $red = 0 ] && [ $held = 0 ]; then
  short "$T" "check-$LBL-short"; if [ "$n" != 1 ] || [ "$g" = none ] || [ "$c1" = 0 ]; then refuse "the last run, with a wrong count, did not reach the test; run the check again"; elif [ "$r" -gt 0 ]; then v=SOLVED
  else say "green when the rail counts one order too few: the test no longer checks the count"; fi; fi;; esac
echo "$LBL file: $rd"; printf '%s' "$OUT"
echo "$LBL file: verdict: $v"
[ "$v" = SOLVED ]
