# lib25.sh - sourced by receipts.sh and exercise/check.sh (bash 3.2). Needs P (scratch dir, no space in it), U (unit dir). From unit 21's lib21.sh; changed: the
# seed is found beside the repository (no absolute path), a run prints its own block, and wfroot / wfrun make and run a sealed copy for the workflow.
export JAVA_HOME="${JAVA_HOME_25:-/opt/homebrew/opt/openjdk@25}"
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="${DOCKER_HOST_25:-unix://$HOME/.orbstack/run/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true
SEED="${SEED:-$U/../../../testing-spring-apps/_research/m2-seed-c11-s4}"   # the Course 11 seed, beside the deliverables repository
[ -d "$SEED" ] || { echo "lib25: no seed at the default place; set SEED=<the folder m2-seed-c11-s4>" >&2; exit 2; }
SEED="$(cd "$SEED" && pwd)"; export C11_BUILDERS="${C11_BUILDERS:-$SEED/../../_builders}"
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"; unset MAVEN_ARGS
mkdir -p "$P/home" "$P/logs"
repo() { rm -rf "$P/m2-$1"; cp -c -R "$SEED" "$P/m2-$1" 2>/dev/null || cp -R "$SEED" "$P/m2-$1"; }
cnt() { python3 -I "$U/harness/count25.py" "$@"; }
# copytree NAME [VARIANT] - a copy of before/ in a path with a space, planted when a variant is named; prints its path (a failed plant prints a path that does not exist)
copytree() { local w="$P/work $1" t; rm -rf "$w"; mkdir -p "$w"; t="$w/c11-tiffinbox"; cp -R "$U/before/" "$t"; if [ -n "${2:-}" ]; then python3 -I "$U/harness/plant25.py" "$t" "$2" > "$P/plant-$1.txt" 2>&1 || t="$P/no-tree-$1"; fi; echo "$t"; }
# m25 TREE NAME REPO SANDBOX ARGS... - one offline Maven run on an existing repository copy; log $P/logs/NAME.log; prints "exit N"
m25() { local t="$1" n="$2" r="$3" s="$4"; shift 4; ( cd "$t" && /usr/bin/sandbox-exec -D HOMEDIR="$HOME" -f "$U/harness/$s.sb" mvn -o -B -Dmaven.repo.local="$P/m2-$r" "$@" ) > "$P/logs/$n.log" 2>&1 < /dev/null; echo "exit $?"; }
says() { echo "BUILD SUCCESS lines $(grep -c '^\[INFO\] BUILD SUCCESS' "$P/logs/$1.log") · Testcontainers named in the log: $(grep -qi testcontainers "$P/logs/$1.log" && echo yes || echo no) · fork-limit lines $(grep -c 'There was a timeout in the fork' "$P/logs/$1.log")"; }
contexts() { grep -oE 'context cache: [0-9]+ contexts loaded' "$1" | awk '{print $3}' | awk 'NR>1 && $1<p {printf "%s ", p} {p=$1} END {print p}'; }
# wfroot NAME [VARIANT] - "$P/wf NAME/tiffinbox-java": a sealed copy (no .git, no remote) of the four folders the workflow names; the variant is planted in its c11-unit21/after
wfroot() { local q="$P/wf $1/tiffinbox-java"; rm -rf "$P/wf $1"; mkdir -p "$q" "$P/wf $1/runner temp" "$P/wf $1/logs"; for x in 19 20 21 25; do cp -R "$U/../c11-unit$x" "$q/"; done; find "$q" -type d -name target -prune -exec rm -rf {} +
  if [ -n "${2:-}" ]; then python3 -I "$U/harness/plant25.py" "$q/c11-unit21/after" "$2" > "$P/plant-wf-$1.txt" 2>&1 || q="$P/no-tree-$1"; fi; echo "$q"; }
# wfrun NAME REPO FILE [--built] - the workflow FILE on the sealed copy NAME; ADDED FROM THE ENVIRONMENT, no run: line edited: MAVEN_ARGS (-o, the repository copy), RUNNER_TEMP, the sandbox
wfrun() { local q="$P/wf $1/tiffinbox-java"; ( cd "$q" && export MAVEN_ARGS="-o -Dmaven.repo.local=$P/m2-$2" RUNNER_TEMP="$P/wf $1/runner temp" WF_LOGS="$P/wf $1/logs" && /usr/bin/sandbox-exec -f "$U/harness/loopback-only.sb" python3 -I "$U/harness/workflow25.py" "$3" --run "$q" ${4:-} ); echo "workflow exit $?"; }
# creates SINCE - containers created since SINCE (epoch seconds) from the four images this tree's tests name, from Docker's own events
creates() { docker events --since "$1" --until "$(date +%s)" --filter type=container --filter event=create --format '{{.Actor.Attributes.image}}' | grep -E 'postgres@sha256:77f58511|redis@sha256:7958cfbb|mongo@sha256:05b334b0|elasticsearch@sha256:fb7f2d0d' | sed -E 's/@sha256.*//; s#.*/##' | sort | uniq -c | awk '{n+=$1; printf "%s %s · ", $2, $1} END {print "in all " n+0}'; }
