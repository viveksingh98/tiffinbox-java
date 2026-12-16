#!/bin/bash
# lib09.sh — Course 11 unit 09: sourced by receipts.sh (never run alone; unit 11's lib11.sh, its own names). Needs P (the receipt's scratch
# folder; the scratch tree is $P/h), H (this folder), RID (this run's own id).
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
SOCK="unix://$HOME/.orbstack/run/docker.sock"
# m09 NAME TESTS — offline Maven on $P/h (the container-tests execution), the run's own repo clone, JDK 25, en-US, Ryuk off, reuse unset,
# user.home = $P/home for Maven AND the test JVM. The log starts with the guard's lines; START / END epochs go to NAME.t, never into a
# capture. Testcontainers' session ids of the containers CREATED in the run's window (Docker's events) go to $P/sessions.txt for the trap;
# the window's create / destroy / pull counts go into the log (EVENTS line) - a run with no EVENTS line is void (S11.29).
m09() { local n=$1 tests=$2; local log="$P/logs/$n.log"
  { bash "$H/guard09.sh" 2>&1; echo "RUN $n execution=container-tests tests=$tests"; } > "$log"
  rm -rf "$P/h/tiffinbox-web/target/surefire-reports-it"; local t0; t0=$(date +%s); echo "START $t0" > "$P/logs/$n.t"
  (cd "$P/h" && DOCKER_HOST=$SOCK MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test-compile surefire:test@container-tests -Dtest="$tests" \
       -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical \
       -DargLine="-Duser.language=en -Duser.country=US -Duser.home=$P/home" >> "$log" 2>&1 < /dev/null); local rc=$?
  local t1; t1=$(( $(date +%s) + 3 )); echo "END $t1" >> "$P/logs/$n.t"; echo "MAVEN-EXIT $rc" >> "$log"
  python3 -I -B "$H/sf09.py" "$P/h/tiffinbox-web/target/surefire-reports-it" > "$P/logs/$n.sf" 2>&1
  while [ "$(date +%s)" -le "$t1" ]; do sleep 1; done
  $DK events --since "$t0" --until "$t1" --filter type=container --filter event=create --filter label=org.testcontainers.sessionId \
     --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}' 2>/dev/null >> "$P/sessions.txt"
  local ev; ev=$($DK events --since "$t0" --until "$t1" --filter type=container --filter label=org.testcontainers.sessionId --format '{{.Action}} {{.Actor.Attributes.image}}' 2>/dev/null)
  echo "EVENTS create $(echo "$ev" | /usr/bin/grep -c '^create ') · start $(echo "$ev" | /usr/bin/grep -c '^start ') · destroy $(echo "$ev" | /usr/bin/grep -c '^destroy ') · by image (create): $(echo "$ev" | awk '$1=="create"{print $2}' | sed -E 's/@sha256:.*//; s#.*/##' | LC_ALL=C sort | uniq -c | awk '{printf "%s %s; ", $2, $1}')" >> "$log"
  echo "PULLS $($DK events --since "$t0" --until "$t1" --filter type=image --filter event=pull --format x 2>/dev/null | wc -l | tr -d ' ')" >> "$log"
  return $rc; }
# body NAME — what cannot vary in a run: maven exit, Downloading from, image pulls, the EVENTS line, the EV09* lines with ports masked
# (shape asserted), and Surefire's own XML per class (sf09.py: counts, red tests, their Caused-by lines).
body() { local log="$P/logs/$1.log"
  echo "maven exit $(sed -n 's/^MAVEN-EXIT //p' "$log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$log") · image pulls $(sed -n 's/^PULLS //p' "$log")"
  /usr/bin/grep -E '^EVENTS ' "$log" || echo "EVENTS line missing - this run is VOID (S11.29)"
  /usr/bin/grep -E '^EV09' "$log" | sed -E 's/(localhost|127\.0\.0\.1):[0-9]+/\1:<port>/g' | LC_ALL=C sort
  /usr/bin/grep -E '^EV09' "$log" | sed -E 's/(localhost|127\.0\.0\.1):[0-9]+//g' | /usr/bin/grep -qE '(localhost|127\.0\.0\.1):[^<]' && echo "SHAPE-FAIL a port that is not digits"
  cat "$P/logs/$1.sf"; }
