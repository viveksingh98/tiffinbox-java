#!/bin/bash
# lib12.sh — Course 11 unit 12: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder; the scratch tree is $P/h) and
# H (this folder). NO container: DOCKER_HOST points nowhere for the test JVM.
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
# m12 NAME TESTS [argLine extra…] — offline Maven on $P/h, the run's own repo clone, JDK 25, en-US, Surefire's default-test execution (the
# unit's classes are *Test, no container). The log starts with the guard's lines (every log). Exit code in MAVEN-EXIT.
m12() { local n=$1 tests=$2; shift 2; local log="$P/logs/$n.log"
  { bash "$H/guard12.sh" 2>&1; echo "RUN $n execution=default-test tests=$tests extra=$*"; } > "$log"
  (cd "$P/h" && MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test-compile surefire:test@default-test -Dtest="$tests" \
       -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical \
       -DargLine="-Duser.language=en -Duser.country=US -Duser.home=$P/home $*" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; return $rc; }
# mask — the run-varying values in EV12 lines, each by its shape: the context id (hex), the port (digits), the session id (32 upper hex),
# Boot's error timestamp (ISO). Anything of the same key left unmasked afterwards is printed as SHAPE-FAIL by shape().
mask() { sed -E 's/ctx=[0-9a-f]{1,8} /ctx=<ctx> /g; s/(127\.0\.0\.1|localhost):[0-9]{2,5}\//\1:<port>\//g; s/JSESSIONID=[0-9A-F]{32}/JSESSIONID=<masked>/g; s/"timestamp":"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z"/"timestamp":"<masked>"/g'; }
shape() { /usr/bin/grep -nE 'ctx=[^<]|(127\.0\.0\.1|localhost):[^<]|JSESSIONID=[^<]|"timestamp":"[^<]' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
# body NAME — what cannot vary in a run: maven exit, Downloading from, the EV12 lines masked, per-class Tests run (elapsed cut), the reds by
# method and Surefire's summary FAILLINE for each (read, not typed). Never a time, a port, a session id or the load.
body() { local log="$P/logs/$1.log"
  echo "maven exit $(sed -n 's/^MAVEN-EXIT //p' "$log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$log")"
  /usr/bin/grep -E '^EV12' "$log" | mask; /usr/bin/grep -E '^EV12' "$log" | mask | shape
  /usr/bin/grep -E 'Tests run:.*-- in ' "$log" | sed -E 's/, Time elapsed: [0-9.,]+ s//; s/^\[(INFO|ERROR|WARNING)\] //'
  /usr/bin/grep -E '<<< (FAILURE|ERROR)!$' "$log" | /usr/bin/grep -v 'Tests run' | sed -E 's/ -- Time elapsed: [0-9.,]+ s//; s/^\[ERROR\] /RED /' | LC_ALL=C sort
  /usr/bin/grep -E '^\[ERROR\]   [A-Za-z]+\.[a-zA-Z0-9]+:[0-9]+' "$log" | sed -E 's/^\[ERROR\]   /FAILLINE /' | LC_ALL=C sort | cut -c1-300; }
