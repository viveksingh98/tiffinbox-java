#!/bin/bash
# lib11.sh — Course 11 unit 11: sourced by receipts.sh and exercise/check.sh's caller (never run alone). Needs P (the receipt's scratch
# folder; the scratch tree is $P/h), H (this folder), RID (this run's own id: the census container's name and label start with it).
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
SOCK="unix://$HOME/.orbstack/run/docker.sock"
# m11 NAME EXECUTION TESTS [argLine extra…] — offline Maven on $P/h, the run's own repo clone, JDK 25, en-US, Ryuk off, reuse unset. The log
# starts with the guard's lines (every log); START / END epochs go to NAME.t, never into a capture. Testcontainers' session ids of the
# containers CREATED in the run's window (Docker's events) go to $P/sessions.txt for the trap (the guard proved no other runner).
m11() { local n=$1 exe=$2 tests=$3; shift 3; local log="$P/logs/$n.log"
  { bash "$H/guard11.sh" 2>&1; echo "RUN $n execution=$exe tests=$tests extra=$(echo "$*" | sed -E 's/(pass)(word)=[^ ]+/\1\2=<pw>/g')"; } > "$log"
  local t0; t0=$(date +%s); echo "START $t0" > "$P/logs/$n.t"
  (cd "$P/h" && DOCKER_HOST=$SOCK MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test-compile surefire:test@$exe -Dtest="$tests" \
       -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical \
       -DargLine="-Duser.language=en -Duser.country=US -Duser.home=$P/home $*" >> "$log" 2>&1 < /dev/null); local rc=$?
  local t1; t1=$(( $(date +%s) + 2 )); echo "END $t1" >> "$P/logs/$n.t"; echo "MAVEN-EXIT $rc" >> "$log"
  while [ "$(date +%s)" -le "$t1" ]; do sleep 1; done
  $DK events --since "$t0" --until "$t1" --filter type=container --filter event=create --filter label=org.testcontainers.sessionId \
     --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}' 2>/dev/null >> "$P/sessions.txt"
  echo "PULLS $($DK events --since "$t0" --until "$t1" --filter type=image --filter event=pull --format x 2>/dev/null | wc -l | tr -d ' ')" >> "$log"
  return $rc; }
# body NAME — what cannot vary in a run: maven exit, Downloading from, image pulls (Docker's events), the class md5s, the EV11* lines with
# ports masked (shape asserted: digits only, else SHAPE-FAIL), the per-class Tests run lines with the elapsed field cut, the red tests and
# their failure lines. Never a time, a port, an id, a pid or the load.
body() { local log="$P/logs/$1.log"
  echo "maven exit $(sed -n 's/^MAVEN-EXIT //p' "$log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$log") · image pulls $(sed -n 's/^PULLS //p' "$log")"
  /usr/bin/grep -E '^EV11' "$log" | sed -E 's/(localhost|127\.0\.0\.1):[0-9]+([/;?])/\1:<port>\2/g'
  /usr/bin/grep -E '^EV11' "$log" | sed -E 's/(localhost|127\.0\.0\.1):[0-9]+([/;?])//g' | /usr/bin/grep -qE '(localhost|127\.0\.0\.1):[^<]' && echo "SHAPE-FAIL a port that is not digits"
  /usr/bin/grep -E 'Tests run:.*-- in ' "$log" | sed -E 's/, Time elapsed: [0-9.,]+ s//; s/^\[(INFO|ERROR|WARNING)\] //'
  /usr/bin/grep -E '<<< (FAILURE|ERROR)!$' "$log" | /usr/bin/grep -v 'Tests run' | sed -E 's/ -- Time elapsed: [0-9.,]+ s//; s/^\[ERROR\] /RED /'
  /usr/bin/grep -E '^\[ERROR\]   [A-Za-z]+\.[a-zA-Z]+:[0-9]+' "$log" | sed -E 's/^\[ERROR\]   /FAILLINE /' | cut -c1-300
  /usr/bin/grep -E '^(org\.opentest4j\.AssertionFailedError|java\.lang\.AssertionError): ' "$log" | sed -E 's/^/ASSERT /' | LC_ALL=C sort | uniq -c | sed -E 's/^ *([0-9]+) /ASSERT×\1 /; s/ASSERT×([0-9]+) ASSERT /ASSERT×\1 /'
  /usr/bin/grep -E '^ but was: ' "$log" | LC_ALL=C sort | uniq -c | sed -E 's/^ *([0-9]+) /but-was ×\1 /'; }
