#!/bin/bash
# lib14.sh — Course 11 unit 14: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder), H (this folder), DK.
# m14 TREE NAME DOCKER(on|off) GOALS... — offline Maven on $P/TREE with the run's own repo clone, JDK 25, en-US. DOCKER off points the JVM at
# no socket; on = OrbStack's socket, Ryuk off (unit 08's form). The log is $P/logs/NAME.log, closed by MAVEN-EXIT.
m14() { local t=$1 n=$2 dk=$3; shift 3; local log="$P/logs/$n.log" dh=unix:///nonexistent/docker.sock
  [ "$dk" = on ] && dh="unix://$HOME/.orbstack/run/docker.sock"
  { bash "$H/guard14.sh" 2>&1; echo "RUN $n tree=$t docker=$dk goals=$*"; } > "$log"
  (cd "$P/$t" && DOCKER_HOST="$dh" TESTCONTAINERS_RYUK_DISABLED=true MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am "$@" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; return $rc; }
# xmlsave NAME TREE — keep a run's Surefire XML (the next run on the same tree overwrites target/)
xmlsave() { mkdir -p "$P/xml/$1"; cp "$P/$2"/tiffinbox-web/target/surefire-reports/TEST-*.xml "$P/xml/$1/" 2>/dev/null; }
# mask — run-varying values by their shape: a port, a Testcontainers session id, the guard's order-dependent customer / pause-day counts and
# its plant's order-dependent count (customers + 1; receipts.sh prints, unmasked-free, whether it equals the same run's customers + 1)
mask() { sed -E 's/(127\.0\.0\.1|localhost):[0-9]{2,5}/\1:<port>/g; s/session [0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/session <sid>/g; s/(U14 GUARD findAllByOrderByNameAsc) · customers [0-9]+ · pause days [0-9]+/\1 · customers <n> · pause days <d>/; s/(U14 GUARD .*prepareStatementCount )([0-9]{2,}|[02-9])( |$)/\1<n+1>\3/; s/ -- Time elapsed: [0-9.,]+ s//; s/, Time elapsed: [0-9.,]+ s//'; }
# shape — a value the mask should have caught and did not
shape() { /usr/bin/grep -nE '(127\.0\.0\.1|localhost):[0-9]|session [0-9a-f]{8}-|U14 GUARD .*customers [0-9]' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
# p0mask — mask + the guard plant's order-dependent red count (P0 only: the harness's E14-C reds, 41 on both databases, are fixed and shown)
p0mask() { mask | sed -E 's/expected: 1L( +)but was: [0-9]+L/expected: 1L\1but was: <n+1>L/g'; }
