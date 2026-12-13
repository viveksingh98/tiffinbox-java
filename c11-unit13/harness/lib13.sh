#!/bin/bash
# lib13.sh — Course 11 unit 13: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder; the scratch tree is $P/h) and
# H (this folder). NO container: DOCKER_HOST points nowhere for the test JVM. Unit 12's lib12.sh, its names changed, plus detail() (AssertJ's
# multi-line messages, which Surefire's one-line summary cuts) and the mask of an object's identity hash (@<hash>).
# m13 NAME TESTS [argLine extra…] — offline Maven on $P/h, the run's own repo clone, JDK 25, en-US, Surefire's default-test execution.
m13() { local n=$1 tests=$2; shift 2; local log="$P/logs/$n.log"
  { bash "$H/guard13.sh" 2>&1; echo "RUN $n execution=default-test tests=$tests extra=$*"; } > "$log"
  (cd "$P/h" && MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test-compile surefire:test@default-test -Dtest="$tests" \
       -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical \
       -DargLine="-Duser.language=en -Duser.country=US -Duser.home=$P/home $*" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; return $rc; }
# mask — the run-varying values, each by its shape: the context id (hex), the port (digits), an object's identity hash (@hex).
mask() { sed -E 's/ctx=[0-9a-f]{1,8}( |$)/ctx=<ctx>\1/g; s/(127\.0\.0\.1|localhost):[0-9]{2,5}\//\1:<port>\//g; s/(Configuration|ClassLoaders\$AppClassLoader)@[0-9a-f]{4,8}/\1@<hash>/g'; }
shape() { /usr/bin/grep -nE 'ctx=[^<]|(127\.0\.0\.1|localhost):[^<]|(Configuration|AppClassLoader)@[^<]' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
# detail NAME — for each failing method of the run: its header (elapsed cut) and its message lines up to the first stack frame, joined by ' | '
detail() { awk '/<<< (FAILURE|ERROR)!$/ && !/Tests run/ { if (h!="") print h " :: " m; h=$0; m=""; c=1; next }
  c==1 && /^\tat / { print h " :: " m; h=""; c=0; next } c==1 { gsub(/[ \t]+$/, ""); if ($0!="") m = (m=="" ? $0 : m " | " $0) }
  END { if (h!="") print h " :: " m }' "$P/logs/$1.log" | sed -E 's/ -- Time elapsed: [0-9.,]+ s//; s/^\[ERROR\] /DETAIL /' | mask | LC_ALL=C sort | cut -c1-600; }
# body NAME — what cannot vary in a run: maven exit, Downloading from, the EV13 lines masked, per-class Tests run (elapsed cut), the reds by
# method, Surefire's summary FAILLINE for each and the DETAIL lines (read, not typed). Never a time, a port or the load.
body() { local log="$P/logs/$1.log"
  echo "maven exit $(sed -n 's/^MAVEN-EXIT //p' "$log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$log")"
  /usr/bin/grep -E '^EV13' "$log" | mask; /usr/bin/grep -E '^EV13' "$log" | mask | shape
  /usr/bin/grep -E 'Tests run:.*-- in ' "$log" | sed -E 's/, Time elapsed: [0-9.,]+ s//; s/^\[(INFO|ERROR|WARNING)\] //'
  /usr/bin/grep -E '<<< (FAILURE|ERROR)!$' "$log" | /usr/bin/grep -v 'Tests run' | sed -E 's/ -- Time elapsed: [0-9.,]+ s//; s/^\[ERROR\] /RED /' | LC_ALL=C sort
  /usr/bin/grep -E '^\[ERROR\]   [A-Za-z]+\.[a-zA-Z0-9]+[:» ]' "$log" | sed -E 's/^\[ERROR\]   /FAILLINE /; s/ +$//' | mask | LC_ALL=C sort | cut -c1-300
  detail "$1"
  /usr/bin/grep -E '^Caused by: java\.lang\.(NoClassDefFoundError|ClassNotFoundException): ' "$log" | LC_ALL=C sort -u | sed 's/^/CAUSE /'
  awk '/^java\.lang\.IllegalStateException: To use WebTestClient/ {w=1; next} w && /^[[:space:]]+at org\.springframework\.test\.web\.reactive\.server\.DefaultWebTestClientBuilder\.<init>/ {sub(/^[[:space:]]+at /, ""); print; w=0}' "$log" | LC_ALL=C sort | uniq -c | sed -E 's/^ *([0-9]+) /FRAME (×\1, the first DefaultWebTestClientBuilder frame under each such error) /'; }
