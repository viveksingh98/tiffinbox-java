# lib21.sh — sourced by receipts.sh, harness/batch21.sh and exercise/check.sh (bash 3.2). Needs P (scratch dir), U (unit dir). Unit 20's lib20.sh;
# changed: wtree makes a labelled copy of after/ (unit 21 is an anchor change), btree a plain copy of before/.
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="${DOCKER_HOST_21:-unix://$HOME/.orbstack/run/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s4}"
export C11_BUILDERS="${C11_BUILDERS:-$(dirname "$SEED")/../_builders}"   # the Course 11 builders folder (the secrets gates), beside the seed's
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
ARGLINE="${ARGLINE:--Duser.language=en -Duser.country=US}"
WT=tiffinbox-web/src/test/java/com/tiffinbox/web/ArchitectureTest.java
# repo LABEL — a fresh copy of the seed for one run
repo() { rm -rf "$P/m2-$1"; cp -c -R "$SEED" "$P/m2-$1" 2>/dev/null || cp -R "$SEED" "$P/m2-$1"; mkdir -p "$P/home" "$P/logs"; }
# m21k TREE REPOLABEL LOGLABEL ARGS... — one offline Maven run on an existing repo copy, inside the sandbox, log $P/logs/LOGLABEL.log, prints "LOGLABEL rc=N"
m21k() { local t="$1" l="$2" k="$3"; shift 3; ( cd "$t" && /usr/bin/sandbox-exec -f "$U/harness/loopback-only.sb" mvn -o -B -Dmaven.repo.local="$P/m2-$l" "-DargLine=$ARGLINE" "$@" ) > "$P/logs/$k.log" 2>&1 < /dev/null; echo "$k rc=$?"; }
# m21 TREE LABEL ARGS... — the same on its own fresh repo copy, removed after the run
m21() { local t="$1" l="$2"; shift 2; repo "$l"; m21k "$t" "$l" "$l" "$@"; rm -rf "$P/m2-$l"; }
# btree NAME — a plain copy of before/ at "$P/work NAME/c11-tiffinbox" (a path with a space), printed
btree() { local w="$P/work $1"; rm -rf "$w"; mkdir -p "$w"; cp -R "$U/before/" "$w/c11-tiffinbox"; echo "$w/c11-tiffinbox"; }
# wtree NAME [VARIANT...] — a copy of after/, with harness/mktree21.py's variants when named, printed; what the script said and its exit code: $P/vary-NAME.txt
# (a variant that fails prints a path that does not exist, so no build can run on an unplanted copy)
wtree() { local n="$1" w t rc; shift; w="$P/work $n"; rm -rf "$w"; mkdir -p "$w"; t="$w/c11-tiffinbox"; cp -R "$U/after/" "$t"; : > "$P/vary-$n.txt"; if [ $# -gt 0 ]; then python3 -I "$U/harness/mktree21.py" "$t" "$@" > "$P/vary-$n.txt" 2>&1; rc=$?; echo "mktree21 rc=$rc" >> "$P/vary-$n.txt"; [ $rc = 0 ] || t="$P/no-tree-$n"; fi; echo "$t"; }
sf() { python3 -I "$U/harness/sf21.py" "$@"; }
# one TREE REPOLABEL LOGLABEL TESTS [GOAL...] — the web module (and core) with only the named test classes; the build stops at a red test
one() { local t="$1" l="$2" k="$3" c="$4"; shift 4; [ $# -gt 0 ] || set -- clean test; m21k "$t" "$l" "$k" -pl tiffinbox-web -am "$@" "-Dtest=$c" -Dsurefire.failIfNoSpecifiedTests=false; }
