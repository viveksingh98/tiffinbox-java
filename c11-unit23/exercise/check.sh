#!/bin/bash
# check.sh FILE — Course 11 unit 23's exercise check. FILE = your PlantedRailFlakeTest.java. It runs your file three times in fresh test runs
# UNDER THE HOLD (a test-harness gate holds the cooks for a lower bound longer than the planted sleep; K = 3000) on a COPY of the anchor, and reads
# each run's gate line. The held runs' colour ALONE cannot tell a wait longer than the hold from a barrier (a longer wait is green under it), so:
# THE WAITS ARE TEXT: harness/read23.py reads the file, helper methods too, and refuses a wait by the clock (a sleep, a call with a time, a poll loop
# …), a repeat and a rerun, each by name, also when the barrier is there: the sentence then says to remove it.
# THE BARRIER IS THE RUN, whatever its spelling, and never text: the rail in the copy says at every count whether its close() had returned.
# The three runs add no wait to your code. Only if they are green and no wait is named, further held runs ask, one question each:
#   early (only if the test also counted before the close): those counts one too few. Red = the result hangs on one of them, no barrier; green = only looked at.
#   orders (only if orders were placed on another thread than the test's): that thread stops 30 s before its first order, and before the last of all.
#   late  (only if the rail was closed, or counted, on another thread than the test's): close() starts 30 s late. A test that goes on
#         meanwhile did not wait for that thread (red by a time limit of its own, JUnit's or AssertJ's, is no fault here). LIMIT OF THESE TWO: a bet read23.py has no name for, longer than those 30 s, passes.
#   short (always): the counts after the close one too few. Your test must go red, or it no longer checks the count.
# SOLVED (exit 0) only when all of that holds; it takes four Maven runs, up to seven with early / orders / late. NOT SOLVED (exit 1) otherwise (rulings 19, 20,
# 112, 113). A file that writes the check's own lines, or looks for its settings, can still forge a SOLVED. Reads result lines, never one exit.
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
trap 'exit 130' INT   # Ctrl-C ends the check: no message, no verdict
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
# tree NAME FILE — a copy of the lesson's tree without any target/ folder, FILE in the test's place, the rail traced; prints its path (rc 3: the rail could not be traced)
tree() { local t; t=$(wtree "$1"); find "$t" -type d -name target -prune -exec rm -rf {} + ; rm -f "${t:?}/${J:?}"; cp "$2" "$t/$J" && cmp -s "$2" "$t/$J" && [ -f "$t/pom.xml" ] && [ -z "$(find "$t" -type d -name target)" ] || return 1
  python3 -I "$U/harness/read23.py" --trace "$t/$Q" || return 3; echo "$t"; }
# first LOG — why Maven stopped: its first error line that says something (the two header lines left out)
first() { grep -E '^\[(ERROR|FATAL)\]' "$P/logs/$1.log" | grep -vE 'Some problems were encountered|COMPILATION ERROR' | head -1 | grep . || head -1 "$P/logs/$1.log" | grep -v '^\[INFO\]'; }
# result LABEL SUMMARY — n = tests reported, r = red ones, g = the gate line (yes / no; none = the test's body never started or never ended), b = BUILD
# SUCCESS lines, z = the time limit stopped the run; w = the lines of the test's own body, between the gate's two lines; the counts in it: c0 = before the
# rail was closed, c1 = after it, c2 = after it but on another thread (closed or counted there), c3 = orders placed on another thread, cz = after it, no order cooked, ca = on a rail the test did not make
result() { local l="$P/logs/$1.log" w; n=$(echo "$2" | sed -n 's/^tests=\([0-9]*\) .*/\1/p'); n=${n:-0}; r=$(echo "$2" | sed -n 's/^tests=[0-9]* failures=\([0-9]*\) errors=\([0-9]*\) .*/\1+\2/p'); r=$(( ${r:-0} ))
  g=$(sed -n 's/.*the gate still held when the body ended: \([a-z]*\).*/\1/p' "$l" | sort -u | tail -1); g=${g:-none}; b=$(grep -c 'BUILD SUCCESS' "$l")
  w=$(sed -n '/HOLD23 gate on: /,/ the gate still held when the body ended: /p' "$l" | grep -o 'TRACE23 .*'); cnt() { echo "$w" | grep -cE "TRACE23 count of $1"; }
  c0=$(cnt '-?[0-9]+ before the rail was closed'); c1=$(cnt '[1-9][0-9]* after the rail was closed$'); c2=$(cnt '[1-9][0-9]* after the rail was closed on another thread')
  c3=$(echo "$w" | grep -c 'orders placed on another thread'); cz=$(cnt '0 after the rail was closed'); ca=$(cnt '[0-9]+ on a rail the test did not make'); z=$(grep -c 'There was a timeout in the fork' "$l"); return 0; }
RUN="-Dtest=PlantedRailFlakeTest -Dplant.k=3000"
go() { result "$2" "$(m23 "$1" "$2" $RUN -Dsurefire.timeout=120 "$HA")"; }   # go TREE LABEL — one held run
# ask QUESTION SETTING LIMIT — one more held run of the answer with one setting of the trace (its own Maven line: m23 also writes the receipt's list of anchor hashes); refuses if the test was not reached
ask() { local l="check-$LBL-$1"; rm -rf "${T:?}"/tiffinbox-*/target/surefire-reports; ( cd "$T" && mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test -DfailIfNoTests=false -Dsurefire.failIfNoSpecifiedTests=false $RUN -Dsurefire.timeout="$3" "$2" "$HA" ) > "$P/logs/$l.log" 2>&1
  result "$l" "$(python3 -I "$U/harness/sf23.py" "$T/tiffinbox-web/target/surefire-reports")"
  [ "$z" != 0 ] || { [ "$n" = 1 ] && [ "$g" != none ]; } || refuse "one of the further runs ($1) did not reach the test; run the check again"; }
T=$(tree "check-$LBL" "$F" 2>/dev/null); case $? in 0) ;; 3) refuse "the rail in the copy of the lesson's tree could not be traced: is before/ the lesson's own tree?";; *) refuse "could not copy the answer file '$F' into a clean copy of the lesson's tree";; esac
red=0; tests=0; held=0; ran=0; why=""; slow=0; many=0; bars=""; m0=0; m2=0; m3=0
for i in 1 2 3; do go "$T" "check-$LBL-$i"
  if [ "$n" = 0 ] || [ "$g" = none ]; then [ -n "$why" ] || why=$(first "check-$LBL-$i"); [ "$z" = 0 ] || { slow=1; break; }; continue; fi
  ran=$((ran+1)); [ "$n" = 1 ] || { many=$n; break; }; [ "$g" = yes ] && held=$((held+1))
  if [ $((c1+c2)) -gt 0 ]; then if [ $((c0+c2)) = 0 ]; then x=yes; else x=maybe; fi; elif [ "$c0" -gt 0 ]; then x=no; elif [ "$cz" -gt 0 ]; then x=zero; elif [ "$ca" -gt 0 ]; then x=app; else x=none; fi
  bars="$bars $x"; [ "$c0" -le $m0 ] || m0=$c0; m2=$((m2+c2)); m3=$((m3+c3))
  [ "$r" -gt 0 ] || [ "$b" = 1 ] || { say "run $i: the test is green, the build is not — excluded"; continue; }
  tests=$((tests+1)); [ "$r" -gt 0 ] && red=$((red+1)); done
bar=unknown; v="NOT SOLVED"; M="${why:+ (Maven: $(echo "$why" | cut -c1-240))}"
if [ $many != 0 ]; then bar=many; say "runs: $many tests ran where the check needs exactly one, the planted test: nothing was counted; leave one test in the file"
elif [ $ran = 0 ]; then
  K=$(tree control "$U/harness/cause/PlantedRailFlakeTest.java" 2>/dev/null) && go "$K" control && [ "$n $r $g $b $c0" = "1 0 no 1 0" ] ||
    refuse "Maven did not reach the test, not even with the lesson's own answer (JAVA_HOME=$JAVA_HOME, SEED=$SEED)$M"
  if [ $slow = 1 ]; then say "runs: with your file the test does not end in 120 s; the lesson's own answer ends and is green"
  else say "runs: with your file the test runs in none of the three; the lesson's own answer runs and is green$M"; fi
elif [ $ran != 3 ]; then refuse "only $ran of the three runs reached the test; run the check again$M"
else
  for x in no zero app none maybe yes; do case "$bars " in *" $x "*) bar=$x; break;; esac; done   # the worst of the three
  say "runs: red $red of $tests · gate still held when the body ended: $held of $tests (under the hold: a test-harness gate holds the cooks; K = 3000, one test per run)"
  [ $red != 0 ] || [ $held = 0 ] || say "green while the cooks were still held: the test does not wait for them"
  [ $red = 0 ] || [ $bar != yes ] || say "red although the rail was closed before the count: were all orders placed before it closed, and is the assertion right?"
fi
ends() { [ "$z" = 0 ] || refuse "one of the further runs ($1) did not end; run the check again"; }
LIMIT='execution timed out after [0-9]+ ms|execution exceeded timeout of [0-9]+ ms|\(\) timed out after [0-9]|to be completed within'   # a limit of the test's own (JUnit, AssertJ)
own() { grep -qE "$LIMIT" "$P/logs/check-$LBL-$1.log"; }
named() { case "$(reading maybe)" in "reading: NOT CLEAN"*) ;; *) false;; esac; }
if [ $tests = 3 ] && [ $red = 0 ] && [ $held = 0 ] && { [ $bar = yes ] || [ $bar = maybe ]; } && ! named; then
  if [ $m0 != 0 ]; then ask early -Dtrace23.short=before 120; [ "$r" = 0 ] && [ "$z" = 0 ] || bar=early; fi
  if [ $bar != early ] && [ $m3 != 0 ]; then ask orders -Dtrace23.orders=30 240; ends orders; [ "$r" = 0 ] || own orders || bar=orders; fi
  if [ $bar != early ] && [ $bar != orders ] && [ $m2 != 0 ]; then ask late -Dtrace23.late=30 180; ends late
    if [ "$r" = 0 ]; then [ "$c0" -le $m0 ] || bar=late; else own late || bar=late; fi; fi
  if [ $bar = yes ] || [ $bar = maybe ]; then bar=yes; ask short -Dtrace23.short=after 120
    if [ "$r" -gt 0 ]; then v=SOLVED; elif [ "$z" != 0 ]; then say "when the rail counts one order too few the test does not end: it cannot go red"; else say "green when the rail counts one order too few: the test no longer checks the count"; fi; fi
fi
rd=$(reading $bar); case "$rd" in "reading: "*) ;; *) refuse "the reading of the answer file failed";; esac
case "$rd" in "reading: clean"*) ;; *) v="NOT SOLVED";; esac
echo "$LBL file: $rd"; printf '%s' "$OUT"
echo "$LBL file: verdict: $v"
[ "$v" = SOLVED ]
