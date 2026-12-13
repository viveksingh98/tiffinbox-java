#!/bin/bash
# B1 FULL SCOPE (S11.5 per ORCHESTRATOR RULING 1, pre-registered): the guard + every class on its context key (@TiffinBoxSpringTest, no
# key-changing annotation; read off the test sources and the census: context 1 created by DefaultLogoutTest), package runner (Surefire
# default-test), N = 30, Docker off.
S=${S:?the scratch folder holding harness/, the tree b1f/, the seed m2/ and logs/ - EV14b ran it in its own scratch}; CL=$(cat $S/b1f-classes.txt); n=$(echo "$CL" | tr ',' '\n' | wc -l | tr -d ' ')
echo "EXPECT b1full: 30 runs of $n classes [$CL] · each run maven 0 · every class 0 F 0 E · guard line prepareStatementCount 1 · census 1 context"
g=0; r=0; t0=$(date +%s)
for i in $(seq 1 30); do
  $S/harness/b1mvn14.sh b1f b1f-$i off -pl tiffinbox-web -am test -Dtest="$CL" -Dsurefire.failIfNoSpecifiedTests=false -DargLine="-Duser.language=en -Duser.country=US" >/dev/null 2>&1; rc=$?
  res=$(python3 -I -c "
import sys,glob,xml.etree.ElementTree as E
t=f=e=c=0
for x in glob.glob(sys.argv[1]+'/TEST-*.xml'):
  r=E.parse(x).getroot(); c+=1; t+=int(r.get('tests')); f+=int(r.get('failures')); e+=int(r.get('errors'))
print(c,t,f,e)" $S/b1f/tiffinbox-web/target/surefire-reports)
  set -- $res; line=$(/usr/bin/grep -o 'prepareStatementCount [0-9]*' $S/logs/b1f-$i.log | head -1); cen=$(/usr/bin/grep -o 'context cache: [0-9]* contexts loaded' $S/logs/b1f-$i.log | tail -1)
  if [ $rc = 0 ] && [ "$1" = "$n" ] && [ "$3" = 0 ] && [ "$4" = 0 ] && [ "$line" = "prepareStatementCount 1" ]; then g=$((g+1)); v=green; else r=$((r+1)); v=RED; fi
  echo "b1full run $i: $v · maven $rc · classes $1 · tests $2 · F $3 · E $4 · $line · $cen · Downloading from $(/usr/bin/grep -c 'Downloading from' $S/logs/b1f-$i.log)"
done
echo "B1FULL tally: green $g / red $r of 30 · classes $n · machine time (run-varying, never in a capture) $(( $(date +%s) - t0 )) s"
