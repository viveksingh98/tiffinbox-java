# lib20.sh — sourced by receipts.sh and exercise/check.sh (bash 3.2). Needs P (scratch dir), U (unit dir). Unit 19's lib19.sh; changed: every
# Maven run goes inside harness/loopback-only.sb (this Mac only, no name lookup), and wtree makes unit 20's labelled harness tree.
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="${DOCKER_HOST_20:-unix://$HOME/.orbstack/run/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s4}"
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
ARGLINE="${ARGLINE:--Duser.language=en -Duser.country=US}"
chash() { ( cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f") $f"; done | md5 -q ); }
# repo LABEL — a fresh copy of the seed for one run
repo() { rm -rf "$P/m2-$1"; cp -c -R "$SEED" "$P/m2-$1" 2>/dev/null || cp -R "$SEED" "$P/m2-$1"; mkdir -p "$P/home" "$P/logs"; }
# m20k TREE REPOLABEL LOGLABEL ARGS... — one offline Maven run on an existing repo copy, inside the sandbox, log $P/logs/LOGLABEL.log, prints "LOGLABEL rc=N"
m20k() { local t="$1" l="$2" k="$3"; shift 3; ( cd "$t" && /usr/bin/sandbox-exec -f "$U/harness/loopback-only.sb" mvn -o -B -Dmaven.repo.local="$P/m2-$l" "-DargLine=$ARGLINE" "$@" ) > "$P/logs/$k.log" 2>&1 < /dev/null; echo "$k rc=$?"; }
# m20 TREE LABEL ARGS... — the same on its own fresh repo copy, removed after the run
m20() { local t="$1" l="$2"; shift 2; repo "$l"; m20k "$t" "$l" "$l" "$@"; rm -rf "$P/m2-$l"; }
# btree NAME — a plain copy of before/ at "$P/work NAME/c11-tiffinbox" (a path with a space), printed
btree() { local w="$P/work $1"; rm -rf "$w"; mkdir -p "$w"; cp -R "$U/before/" "$w/c11-tiffinbox"; echo "$w/c11-tiffinbox"; }
# wtree NAME [VARIANT...] — the labelled harness tree (a copy of before/ + harness/mktree20.py), printed; what the script said: $P/vary-NAME.txt
wtree() { local n="$1" t; shift; t=$(btree "$n"); python3 -I "$U/harness/mktree20.py" "$t" "$@" > "$P/vary-$n.txt" 2>&1; echo "$t"; }
sf() { python3 -I "$U/harness/sf20.py" "$@"; }
PACT=tiffinbox-client/target/pacts/tiffinbox-client-tiffinbox.json
