#!/bin/bash
# check.sh POMFILE — Course 11 unit 24's exercise check. POMFILE = your tiffinbox-web/pom.xml. The question: this build never finishes —
# one test's context waits on a bean that never arrives (harness24.PlantedContextHangTest). Make the NIGHTLY build fail it, without touching
# the test. The check has TWO halves (lesson 40): (1) the READING — the effective POM read with and without -Pnightly: a fork limit
# (surefire.timeout or forkedProcessTimeoutInSeconds) in the active model ONLY with -Pnightly, no <activation>, the profile not active by
# default, the limit at most 120 (so the check's held run can wait it out); (2) the HELD RUN — the planted context-load hang under -Pnightly
# on a copy of the frozen tree with your POM, a watchdog of limit + 90 s (60 s when no limit is read): "There was a timeout in the fork"
# must appear AND the build must say BUILD FAILURE (BLUE-24, RED #308: a build that ignores the failure did not fail it). SOLVED (exit 0) only
# when the reading is clean AND the held run is stopped by the fork limit AND fails the build; else NOT SOLVED (exit 1). Reads result lines.
# NO VERDICT (exit 2, one message) when nothing was judged: no answer it can read or copy, no offline Maven seed, a Maven that cannot run, or a
# watchdog that fired before the planted test had started. The copy starts without any target/ folder. If Maven cannot read your POM, or your
# held run ends by itself (no fork limit, no watchdog), the lesson's own answer (exercise/answers/SOLUTION-A.pom.xml) is run the same way: it passes =
# NOT SOLVED (your POM is the reason); it does not = this machine cannot run the check. Its folder in /tmp is removed at every exit.
# Needs: a Mac, JDK 25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=...), the frozen tree ../before/ (-> ../c11-unit22/after). bash 3.2.
set -u
refuse() { echo "check.sh: $1. Nothing was judged." >&2; exit 2; }
HOW="from the unit folder: bash exercise/check.sh YOUR-pom.xml, a changed copy of exercise/answers/QUESTION.pom.xml"
F="${1:-}"; [ -n "$F" ] || refuse "no answer file named ($HOW)"
[ -f "$F" ] && [ -r "$F" ] || refuse "cannot read the answer file '$F' ($HOW)"
LBL="${CHK_LABEL:-$(basename "$F")}"; U="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$U/before/pom.xml" ] || refuse "the lesson's tree is missing: before/ is a link to ../c11-unit22/after"
A="$(cd "$U/before/" && pwd -P)"
# at every exit: stop the held Maven run if one is still going (only this check's own processes, by pid), then remove the folder
clean() { local c q; for c in $(jobs -p); do for q in $(tree_pids "$c"); do kill -9 "$q" 2>/dev/null; done; done; rm -rf "${P:?}"; }
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u24.XXXXXX)" && [ -d "$P" ] || refuse "could not make a scratch folder in /tmp"; trap clean EXIT; fi; export P
. "$U/harness/lib24.sh"; unset MAVEN_ARGS
[ -d "$SEED" ] || refuse "the course's offline Maven seed is missing; it is not in the repository; set SEED=<the folder m2-seed-c11-s1>"
seed24
# tree NAME POM — a copy of the frozen tree without any target/ folder, POM and the planted test in place (or no path at all); prints its path
tree() { local w="$P/work $1" t d; t="$w/c11-tiffinbox"; d="$t/tiffinbox-web/src/test/java/harness24"; rm -rf "${w:?}"; mkdir -p "$w"; cp -R "$A" "$t"
  find "$t" -type d -name target -prune -exec rm -rf {} + ; rm -f "$t/tiffinbox-web/pom.xml"; mkdir -p "$d"; cp "$U/harness/src/harness24/PlantedContextHangTest.java" "$d/"
  cp "$2" "$t/tiffinbox-web/pom.xml" && cmp -s "$2" "$t/tiffinbox-web/pom.xml" && [ -f "$t/pom.xml" ] && [ -f "$d/PlantedContextHangTest.java" ] && [ -z "$(find "$t" -type d -name target)" ] && echo "$t"; }
# look TREE LABEL — the reading (rd); fails when Maven could not read the POM
look() { local t="$1" l="$2"; rd=""
  [ "$(m24 "$t" "$l-act0" -pl tiffinbox-web help:active-profiles)" = "$l-act0 rc=0" ] || { why=$(first "$l-act0"); return 1; }
  [ "$(m24 "$t" "$l-eff0" -pl tiffinbox-web help:effective-pom "-Doutput=$P/$l-eff0.xml")" = "$l-eff0 rc=0" ] || { why=$(first "$l-eff0"); return 1; }
  [ "$(m24 "$t" "$l-effP" -pl tiffinbox-web help:effective-pom -Pnightly "-Doutput=$P/$l-effP.xml")" = "$l-effP rc=0" ] || { why=$(first "$l-effP"); return 1; }
  rd=$(python3 -I "$U/harness/read24.py" "$P/$l-eff0.xml" "$P/$l-effP.xml" "$P/logs/$l-act0.log"); case "$rd" in "clean "*|"NOT CLEAN "*) ;; *) return 1;; esac; }
# hang TREE LABEL — the held run. st = fork limit lines, bf = BUILD FAILURE lines, wd = the watchdog fired, up = the planted test had started
hang() { local B g; B=$(echo "$rd" | sed -n 's/.*limit \([0-9]*\).*/\1/p'); [ -n "$B" ] && WD=$((B + 90)) || WD=60; g="$P/logs/$2-held.log"
  held "$1" "$2-held" "$WD" -pl tiffinbox-web -am test -Dsurefire.failIfNoSpecifiedTests=false -Pnightly -Dtest=PlantedContextHangTest
  st=$(grep -c 'There was a timeout in the fork' "$g"); bf=$(grep -c 'BUILD FAILURE' "$g"); wd=$(grep -c '^WATCHDOG stopped' "$g"); up=$(grep -c 'Running harness24.PlantedContextHangTest' "$g"); }
# first LOG — why Maven stopped: its first error line that says something (the two header lines left out)
first() { grep -E '^\[(ERROR|FATAL)\]' "$P/logs/$1.log" | grep -vE 'Some problems were encountered|COMPILATION ERROR' | head -1 | grep . || head -1 "$P/logs/$1.log" | grep -v '^\[INFO\]'; }
maven() { [ -n "$why" ] && echo "$1Maven: $(echo "$why" | cut -c1-240)"; }
# control WHAT — the lesson's own answer, run the same way: SOLVED, or this machine cannot run the check
control() { local K w="$why" x="$rd"; K=$(tree control "$U/exercise/answers/SOLUTION-A.pom.xml") && look "$K" control && [ "${rd%% *}" = clean ] && hang "$K" control && [ "$st" -ge 1 ] && [ "$bf" -ge 1 ] ||
  { why="$w"; refuse "$1, not even with the lesson's own answer (JAVA_HOME=$JAVA_HOME, SEED=$SEED$(maven '; '))"; }
  why="$w"; rd="$x"; }
T=$(tree "check-$LBL" "$F") || refuse "could not copy the answer file '$F' into a clean copy of the lesson's tree"
why=""; v="NOT SOLVED"
if ! look "$T" "ex-$LBL"; then control "Maven could not read the POM"; echo "$LBL file: reading: Maven cannot read this POM; it reads the lesson's own answer$(maven '. ')"
else
  echo "$LBL file: reading: $rd"; hang "$T" "ex-$LBL"; W1=$WD s=$st f=$bf; how='stopped by the fork limit'
  if [ "$st" = 0 ] && [ "$wd" = 1 ]; then how='NOT stopped by the build (stopped by the watchdog)'; [ "$up" -ge 1 ] || refuse "the watchdog ($WD s) stopped the held run before the planted test had started; run the check again when the machine is less busy"
  elif [ "$wd" = 1 ] && [ "$bf" = 0 ] && [ "${rd%% *}" = clean ]; then refuse "the watchdog ($WD s) stopped the held run before the build had ended; run the check again when the machine is less busy"
  elif [ "$st" = 0 ]; then how='NOT stopped by the fork limit (the build ended by itself)'
    [ "$up" -ge 1 ] || how="$how, the planted test was never started"
    why=$(first "ex-$LBL-held"); control "the held run ended by itself"; how="$how; the lesson's own answer is stopped by it$(maven '. ')"; fi
  echo "$LBL file: held run (the context-load hang, -Pnightly, watchdog $W1 s): $how · BUILD FAILURE $( [ "$f" -ge 1 ] && echo yes || echo no)"
  [ "${rd%% *}" = clean ] && [ "$s" -ge 1 ] && [ "$f" -ge 1 ] && v=SOLVED
fi
echo "$LBL file: verdict: $v"
[ "$v" = SOLVED ]
