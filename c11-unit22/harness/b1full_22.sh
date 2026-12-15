#!/bin/bash
# B1 FULL SCOPE (S11.5, unit 18's b1full_18.sh form, ORCHESTRATOR RULING 11, pre-registered in harness/b1full-record.txt's EXPECT line before
# run 1): every class on the shared @TiffinBoxSpringTest key - the edit's CustomerFieldsTest and the 21 classes it shares that context with
# (harness/b1f-classes.txt = unit 18's list, re-derived on the re-frozen after/ test sources: @TiffinBoxSpringTest with no key-changing
# annotation = the same 22). Package runner (Surefire default-test), offline, Docker at no socket. usage: S=<scratch> b1full_22.sh TREE FIRST LAST
# (TREE = a copy of after/ without target/; two queues ran runs 1-15 and 16-30 on two copies, side by side).
S="${S:?the scratch folder holding TREE, the seed m2/, logs/}"; H="$(cd "$(dirname "$0")" && pwd)"; CL=$(cat "$H/b1f-classes.txt"); n=$(echo "$CL" | tr ',' '\n' | wc -l | tr -d ' ')
T=$1; A=$2; Z=$3
for i in $(seq $A $Z); do
  L="$S/logs/b1f-$i.log"
  (cd "$S/$T" && JAVA_HOME=/opt/homebrew/opt/openjdk@25 PATH="/opt/homebrew/opt/openjdk@25/bin:$PATH" DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true MAVEN_OPTS="-Duser.home=$S/home -Duser.language=en -Duser.country=US" \
    mvn -o -B "-Dmaven.repo.local=$S/m2" -pl tiffinbox-web -am test -Dtest="$CL" -Dsurefire.failIfNoSpecifiedTests=false "-DargLine=-Duser.language=en -Duser.country=US" > "$L" 2>&1 < /dev/null); rc=$?
  res=$(python3 -I -c "
import sys,glob,xml.etree.ElementTree as E
t=f=e=c=0; ft=ff=0
for x in glob.glob(sys.argv[1]+'/TEST-*.xml'):
  r=E.parse(x).getroot(); c+=1; t+=int(r.get('tests')); f+=int(r.get('failures')); e+=int(r.get('errors'))
  if x.endswith('CustomerFieldsTest.xml'): ft=int(r.get('tests')); ff=int(r.get('failures'))+int(r.get('errors'))
print(c,t,f,e,ft,ff)" "$S/$T/tiffinbox-web/target/surefire-reports")
  set -- $res; cen=$(/usr/bin/grep -o 'context cache: [0-9]* contexts loaded' "$L" | tail -1)
  if [ $rc = 0 ] && [ "$1" = "$n" ] && [ "$3" = 0 ] && [ "$4" = 0 ] && [ "$5" = 5 ] && [ "$6" = 0 ]; then v=green; else v=RED; fi
  echo "b1full run $i: $v · maven $rc · classes $1 · tests $2 · F $3 · E $4 · the fields test tests $5 red $6 · $cen · Downloading from $(/usr/bin/grep -c 'Downloading from' "$L")"
  rm -rf "$S/$T/tiffinbox-web/target/surefire-reports"
done
