#!/bin/bash
# c11-unit01/receipts.sh — Course 11 unit 01 "What @SpringBootTest Actually Starts": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit01/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, lsof, jcmd (the JDK's), openssl. No container, no Docker, no network.)
# A HARNESS unit: no anchor change. before/ = after/ = ../c11-unit02/after (the frozen-tree scheme for a no-change unit, S11.8: no copy is
# kept here); c11-tiffinbox is not edited. Captures (.r-<name>.out, md5 in receipts.md5): tree (the trees' content hashes and git tree ids;
# no harness file in the anchor) · core (harness/core01.sh: the census of the one-annotation MOCK probe, RANDOM_PORT, NONE refused,
# useMainMethod ALWAYS refused, FeedTest, FullStackTest — beans, mocks, condition report, filter beans by one named method, the bind matched
# before masking, virtual threads at rest, the outbound sampler; the two plants; the source lines the unit cites) · exercise (exercise/check.sh:
# broken, solution, two near misses) · stale (harness/stale01.sh) · scan (harness/scan.sh + its plants, the secrets gates) · chk (harness/chk01.py,
# each check red on its own plant). Timing and load go to .r-<name>.run, never into a capture. Interrupt-safe: the trap stops this run's
# JVMs (by the scratch path in their command line) and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u01.XXXXXX); export P; H="$U/harness"; export H
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u01\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard01.sh" > /dev/null || { bash "$H/guard01.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit02/after "$P/after" 2>/dev/null || cp -R ../c11-unit02/after "$P/after"; find "$P/after" -maxdepth 2 -type d -name target -exec rm -rf {} +
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 01 changes no anchor line: before/ = after/ = ../c11-unit02/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit02/after $(tree_md5 ../c11-unit02/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit02/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit02/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit02/after $(git rev-parse HEAD:c11-unit02/after 2>/dev/null)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit02/after (census/, probe01/, Probe*, Plant*): $(find ../c11-tiffinbox ../c11-unit02/after -path '*/census/*' -o -path '*/probe01/*' -o -name 'Probe*' -o -name 'Plant*' | wc -l | tr -d ' ')"
  echo "a qualifying timing file for unit 01 (u01.timing under testing-spring-apps/_research, RE-MEASURE -> TIMING TRIES): $(find "$(dirname "$SEED")" -name 'u01.timing' 2>/dev/null | wc -l | tr -d ' ') found"
  echo "the copy this run builds on vs ../c11-unit02/after: $(diff -rq --exclude=target ../c11-unit02/after "$P/after" | wc -l | tr -d ' ') differing files"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- core
log core start; bash "$H/core01.sh" > "$P/core.txt" 2>&1; echo "core01 exit $?" >> "$P/core.txt"; pub "$P/core.txt" core
log core "end · the outbound sampler (RED #7, logged here, never hashed): census run pid(s) $(/usr/bin/grep -o 'sampler-pid=[0-9]*' "$P/logs/census.log" | sort -u | cut -d= -f2 | paste -sd, -) samples $(/usr/bin/grep -o 'fork so far [0-9]*)' "$P/logs/census.log" | tail -1 | tr -dc 0-9) · plants run pid(s) $(/usr/bin/grep -o 'sampler-pid=[0-9]*' "$P/logs/plants.log" | sort -u | cut -d= -f2 | paste -sd, -) samples $(/usr/bin/grep -o 'fork so far [0-9]*)' "$P/logs/plants.log" | tail -1 | tr -dc 0-9)"
# ---- exercise (four answers side by side, each its own folder; printed in a fixed order)
log exercise start
for v in broken solution near-miss-mock near-miss-security-only; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
  ( o=$(bash exercise/check.sh "$d" "$v" 2>&1); echo "$v: rc $? · $o" > "$P/ex-$v.txt" ) & done; wait
{ echo "EXERCISE — exercise/check.sh: \"Make ProbeEnvNoneTest load: give it a context that needs no web server.\" (the answer runs alone on a copy of ../c11-unit02/after + the census; the check reads the class's webEnvironment, Surefire's XML, the census's context class and web server)"
  for v in broken solution near-miss-mock near-miss-security-only; do cat "$P/ex-$v.txt"; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ echo "== readers of what unit 01 names (stale forms), repository at HEAD + the Course 11 folder + the factory's tools by name"
  bash "$H/stale01.sh" "$P/logs/census.log"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme01.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: this run's generated values, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  fl=$(cd "$U" && { ls .r-tree.out .r-core.out .r-exercise.out .r-stale.out README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 (harness/secrets01.py) over the same files"; python3 -I -B "$H/secrets01.py" $fl 2>&1; echo "  secrets01 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk01.py" "$U" > "$P/chk.txt" 2>&1; echo "chk01 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in tree core exercise stale scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
