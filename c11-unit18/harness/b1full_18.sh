#!/bin/bash
# B1 FULL SCOPE (S11.5, unit 14's ORCHESTRATOR RULING 1 form, pre-registered): unit 18's new test class (GetPathSweepTest, on the shared
# @TiffinBoxSpringTest key: census +0) + every class on that key (read off the test sources: @TiffinBoxSpringTest with no key-changing
# annotation = 22 incl. the sweep). Package runner (Surefire default-test), N = 30, Docker off, offline.
S="${S:?the scratch folder holding the tree b1f/ (= after/, no target/), the seed m2/, logs/ and b1f-classes.txt}"; H="$(cd "$(dirname "$0")" && pwd)"; CL=$(cat "$S/b1f-classes.txt"); n=$(echo "$CL" | tr ',' '\n' | wc -l | tr -d ' ')
SW='^U18 SWEEP GET or no-method-condition mapping x pattern pairs 27 · distinct paths 25 · asked anonymously 25 · 401 x23 · other \{/actuator/health=200, /actuator/health/\*\*=404\} · allow-list \{/actuator/health=.*/actuator/health/\*\*=.*\}$'
echo "EXPECT b1full: 30 runs of $n classes [$CL] · each run maven 0 · every class 0 F 0 E · the U18 SWEEP line 'pairs 27 · distinct paths 25 · asked anonymously 25 · 401 x23 · other {/actuator/health=200, /actuator/health/**=404} · allow-list {the two, with reasons}' · U17 committed/transactional/rollback lines 1/1/1 · census 1 context"
g=0; r=0; t0=$(date +%s)
for i in $(seq 1 30); do
  "$H/b1mvn18.sh" b1f b1f-$i off -pl tiffinbox-web -am test -Dtest="$CL" -Dsurefire.failIfNoSpecifiedTests=false "-DargLine=-Duser.language=en -Duser.country=US" >/dev/null 2>&1; rc=$?
  res=$(python3 -I -c "
import sys,glob,xml.etree.ElementTree as E
t=f=e=c=0
for x in glob.glob(sys.argv[1]+'/TEST-*.xml'):
  r=E.parse(x).getroot(); c+=1; t+=int(r.get('tests')); f+=int(r.get('failures')); e+=int(r.get('errors'))
print(c,t,f,e)" "$S/b1f/tiffinbox-web/target/surefire-reports")
  set -- $res; L="$S/logs/b1f-$i.log"
  c0=$(/usr/bin/grep -cE "$SW" "$L")
  c1=$(/usr/bin/grep -c '^U17 EVENTS the committed test: recorded 1 · heard since this test began 1$' "$L"); c2=$(/usr/bin/grep -c '^U17 EVENTS the transactional test: recorded 1 · heard since this test began 0$' "$L")
  c3=$(/usr/bin/grep -c "^U17 EVENTS the transactional test, after the test's rollback: heard since this test began 0 · its customer in the database false$" "$L")
  cen=$(/usr/bin/grep -o 'context cache: [0-9]* contexts loaded' "$L" | tail -1)
  if [ $rc = 0 ] && [ "$1" = "$n" ] && [ "$3" = 0 ] && [ "$4" = 0 ] && [ "$c0$c1$c2$c3" = 1111 ]; then g=$((g+1)); v=green; else r=$((r+1)); v=RED; fi
  echo "b1full run $i: $v · maven $rc · classes $1 · tests $2 · F $3 · E $4 · U18 sweep line $c0 · U17 lines committed/transactional/rollback $c1/$c2/$c3 · $cen · Downloading from $(/usr/bin/grep -c 'Downloading from' "$L")"
  rm -rf "$S/b1f/tiffinbox-web/target/surefire-reports"
done
echo "B1FULL tally: green $g / red $r of 30 · classes $n · machine time (run-varying, never in a capture) $(( $(date +%s) - t0 )) s"
