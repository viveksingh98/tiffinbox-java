#!/bin/bash
# lib17.sh — Course 11 unit 17: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder), H (this folder), DK.
# m17 TREE NAME DOCKER(on|off) GOALS... — offline Maven on $P/TREE with the run's own repo clone, JDK 25, en-US. DOCKER off points the JVM at
# no socket; on = OrbStack's socket, Ryuk off (unit 08's form). The log is $P/logs/NAME.log, closed by MAVEN-EXIT.
m17() { local t=$1 n=$2 dk=$3; shift 3; local log="$P/logs/$n.log" dh=unix:///nonexistent/docker.sock
  [ "$dk" = on ] && dh="unix://$HOME/.orbstack/run/docker.sock"
  { bash "$H/guard17.sh" 2>&1; echo "RUN $n tree=$t docker=$dk goals=$*"; } > "$log"
  (cd "$P/$t" && DOCKER_HOST="$dh" TESTCONTAINERS_RYUK_DISABLED=true MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am "$@" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; return $rc; }
# xmlsave NAME TREE — keep a run's Surefire XML (the next run on the same tree overwrites target/)
xmlsave() { mkdir -p "$P/xml/$1"; cp "$P/$2"/tiffinbox-web/target/surefire-reports/TEST-*.xml "$P/xml/$1/" 2>/dev/null; }
# mask — run-varying values by their shape: Surefire's elapsed time; Awaitility's timeout text (the condition's class and the bound - lesson 24:
# the class is what the receipt stands on); every ISO date-time EXCEPT the fixed-clock slice's literal 2026-01-01T00:00:00Z (the shipped slice's
# stamps and plant (ii)'s red carry the machine's clock); the U14 guard's order-dependent customer / pause-day counts (unit 14's mask).
mask() { sed -E 's/2026-01-01T00:00:00Z/@FIXED@/g; s/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?Z/<machine date-time>/g; s/@FIXED@/2026-01-01T00:00:00Z/g; s/Condition with Lambda expression in [A-Za-z0-9_.$]+ was not fulfilled within [0-9]+ (seconds|milliseconds)\./Condition with <condition> was not fulfilled within <bound>./g; s/(U14 GUARD findAllByOrderByNameAsc) · customers [0-9]+ · pause days [0-9]+/\1 · customers <n> · pause days <d>/; s/Duration\.of(Seconds|Millis)\([0-9]+\)/Duration.of\1(<bound>)/g; s/ -- Time elapsed: [0-9.,]+ s//; s/, Time elapsed: [0-9.,]+ s//'; }
# shape — a value the mask should have caught and did not (a line left with a bound, a lambda's class, a machine date-time or a guard count)
shape() { sed 's/2026-01-01T00:00:00Z//g' | /usr/bin/grep -nE 'Duration\.of(Seconds|Millis)\([0-9]|fulfilled within [0-9]|Lambda expression in|[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:|U14 GUARD .*customers [0-9]|Time elapsed' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
