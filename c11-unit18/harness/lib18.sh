#!/bin/bash
# lib17.sh — Course 11 unit 18: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder), H (this folder), DK.
# m17 TREE NAME DOCKER(on|off) GOALS... — offline Maven on $P/TREE with the run's own repo clone, JDK 25, en-US. DOCKER off points the JVM at
# no socket; on = OrbStack's socket, Ryuk off (unit 08's form). The log is $P/logs/NAME.log, closed by MAVEN-EXIT.
m18() { local t=$1 n=$2 dk=$3; shift 3; local log="$P/logs/$n.log" dh=unix:///nonexistent/docker.sock
  [ "$dk" = on ] && dh="unix://$HOME/.orbstack/run/docker.sock"
  { bash "$H/guard18.sh" 2>&1; echo "RUN $n tree=$t docker=$dk goals=$*"; } > "$log"
  (cd "$P/$t" && DOCKER_HOST="$dh" TESTCONTAINERS_RYUK_DISABLED=true MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am "$@" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; return $rc; }
# xmlsave NAME TREE — keep a run's Surefire XML (the next run on the same tree overwrites target/)
xmlsave() { mkdir -p "$P/xml/$1"; cp "$P/$2"/tiffinbox-web/target/surefire-reports/TEST-*.xml "$P/xml/$1/" 2>/dev/null; }
# mask — run-varying values by their shape: Surefire's elapsed time only (unit 18's lines carry no date-time, no bound, no order-dependent count -
# READ in EV18a: the plant's assertion text identical x3, the Nobody text identical x5).
mask() { sed -E 's/ -- Time elapsed: [0-9.,]+ s//; s/, Time elapsed: [0-9.,]+ s//; s/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?Z/<machine date-time>/g'; }
# shape — a value the mask should have caught and did not
shape() { /usr/bin/grep -nE '[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:|Time elapsed' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
