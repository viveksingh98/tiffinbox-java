# lib19.sh — sourced by receipts.sh and exercise/check.sh (bash 3.2). Needs P (scratch dir), U (unit dir). Unit 24's lib24.sh, with
# unit 19's seed (m2-seed-c11-s4: the Course 11 seed with Stubborn Contract 0.2.5's closure) and -DargLine repeating the POMs' value (S11.20).
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="${DOCKER_HOST_19:-unix://$HOME/.orbstack/run/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s4}"
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
ARGLINE="${ARGLINE:--Duser.language=en -Duser.country=US}"
chash() { ( cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f") $f"; done | md5 -q ); }
# repo LABEL — a fresh copy of the seed for one run (each run its own: a run that installs never feeds another)
repo() { rm -rf "$P/m2-$1"; cp -c -R "$SEED" "$P/m2-$1" 2>/dev/null || cp -R "$SEED" "$P/m2-$1"; mkdir -p "$P/home" "$P/logs"; }
# m19 TREE LABEL ARGS... — one offline Maven run on its own repo copy, log $P/logs/LABEL.log, prints "LABEL rc=N"
m19() { local t="$1" l="$2"; shift 2; repo "$l"; ( cd "$t" && mvn -o -B -Dmaven.repo.local="$P/m2-$l" "-DargLine=$ARGLINE" "$@" ) > "$P/logs/$l.log" 2>&1; echo "$l rc=$?"; }
# m19k TREE LABEL ARGS... — the same, on the repo copy m19 left for LABEL (no new copy: a second run that reads what the first installed)
m19k() { local t="$1" l="$2" k="$3"; shift 3; ( cd "$t" && mvn -o -B -Dmaven.repo.local="$P/m2-$l" "-DargLine=$ARGLINE" "$@" ) > "$P/logs/$k.log" 2>&1; echo "$k rc=$?"; }
# wtree NAME — a fresh copy of after/ at "$P/work NAME/c11-tiffinbox" (a path with a space), printed
wtree() { local w="$P/work $1"; rm -rf "$w"; mkdir -p "$w"; cp -R "$U/after/" "$w/c11-tiffinbox"; echo "$w/c11-tiffinbox"; }
sf() { python3 -I "$U/harness/sf19.py" "$@"; }
