# lib23.sh — sourced by receipts.sh and exercise/check.sh (bash 3.2). Needs P (scratch dir), U (unit dir), A (the anchor c11-tiffinbox).
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
# HA = the held forcing condition (ruling 17): JUnit extension auto-detection on, the gate harness23.HoldTheCooks held for a lower bound
# (harness23.hold) longer than the planted sleep, ONE carrier for virtual threads (the cooks are virtual threads)
HA="-DargLine=-Duser.language=en -Duser.country=US -Djunit.jupiter.extensions.autodetection.enabled=true -Dharness23.hold=1000 -Djdk.virtualThreadScheduler.parallelism=1 -Djdk.virtualThreadScheduler.maxPoolSize=1"
seed23() { [ -d "$P/m2" ] || { cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"; }; mkdir -p "$P/home" "$P/logs"; }
# chash DIR — the content hash of a tree: md5 of its sorted per-file md5 list (target/ folders left out)
chash() { ( cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f") $f"; done | md5 -q ); }
# wtree NAME [FILE] — a COPY of the anchor with the harness23 sources (FILE replaces PlantedRailFlakeTest.java); prints its path
wtree() { local w="$P/work $1"; rm -rf "${w:?}"; mkdir -p "$w"; cp -R "$A" "$w/c11-tiffinbox"; mkdir -p "$w/c11-tiffinbox/tiffinbox-web/src/test/java/harness23"
  cp "$U"/harness/src/harness23/*.java "$w/c11-tiffinbox/tiffinbox-web/src/test/java/harness23/"; mkdir -p "$w/c11-tiffinbox/tiffinbox-web/src/test/resources/META-INF/services"
  cp "$U/harness/src/services/org.junit.jupiter.api.extension.Extension" "$w/c11-tiffinbox/tiffinbox-web/src/test/resources/META-INF/services/"; [ -n "${2:-}" ] && cp "$2" "$w/c11-tiffinbox/tiffinbox-web/src/test/java/harness23/PlantedRailFlakeTest.java"; echo "$w/c11-tiffinbox"; }
# m23 TREE LABEL ARGS... — one fresh Surefire fork; prints the XML summary line (sf23.py); appends the anchor's content hash after the run (ruling 14)
m23() { local t="$1" l="$2"; shift 2; rm -rf "$t"/tiffinbox-*/target/surefire-reports
  ( cd "$t" && mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test -DfailIfNoTests=false -Dsurefire.failIfNoSpecifiedTests=false "$@" ) > "$P/logs/$l.log" 2>&1
  echo "anchor after run $l content hash $(chash "$A")" >> "$P/anchor-runs.txt"
  python3 -I "$U/harness/sf23.py" "$t/tiffinbox-web/target/surefire-reports"; }
