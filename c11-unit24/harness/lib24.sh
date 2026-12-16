# lib24.sh — sourced by receipts.sh and exercise/check.sh (bash 3.2). Needs P (scratch dir), U (unit dir).
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="${DOCKER_HOST_24:-unix://$HOME/.orbstack/run/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
seed24() { [ -d "$P/m2" ] || { cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"; }; mkdir -p "$P/home" "$P/logs"; }
chash() { ( cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f") $f"; done | md5 -q ); }
# m24 TREE LABEL ARGS... — one offline Maven run, log $P/logs/LABEL.log, prints "LABEL rc=N"
m24() { local t="$1" l="$2"; shift 2; ( cd "$t" && mvn -o -B -Dmaven.repo.local="$P/m2" "$@" ) > "$P/logs/$l.log" 2>&1; echo "$l rc=$?"; }
# held TREE LABEL WATCHDOG ARGS... — m24 under a watchdog that stops ONLY this run's own process tree, by pid, deepest first
tree_pids() { local p=$1 c; for c in $(pgrep -P "$p"); do tree_pids "$c"; done; echo "$p"; }
held() { local t="$1" l="$2" w="$3"; shift 3; local s0=$(date +%s)
  ( cd "$t" && exec mvn -o -B -Dmaven.repo.local="$P/m2" "$@" ) > "$P/logs/$l.log" 2>&1 & local mp=$!
  while kill -0 $mp 2>/dev/null; do if [ $(( $(date +%s) - s0 )) -ge "$w" ]; then for q in $(tree_pids $mp); do kill -9 "$q" 2>/dev/null; done; echo "WATCHDOG stopped this run at $w s" >> "$P/logs/$l.log"; break; fi; sleep 1; done
  wait $mp 2>/dev/null; }
# sf DIR... — Surefire / Failsafe XML: per report folder "classes N tests N failures N errors N"
sf() { python3 -I "$U/harness/sf24.py" "$@"; }
