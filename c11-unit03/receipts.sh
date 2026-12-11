#!/bin/bash
# c11-unit03/receipts.sh — Course 11 unit 03 "Every Slice, Compared": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit03/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, lsof, unzip, openssl; Docker on OrbStack for the b2 part ONLY (B2=0 leaves it out);
#   no network.)
# A HARNESS unit: no anchor change. before/ = after/ = ../c11-unit02/after (the frozen-tree scheme for a no-change unit, S11.8: no copy is
# kept here); c11-tiffinbox is not edited. Captures (.r-<name>.out, md5 in receipts.md5): tree (the trees' content hashes and git tree ids;
# no harness file in the anchor) · core (harness/core03.sh: BLOCK 1, "the bare slice annotation on this class path" - the two reference
# rows, one bare probe per slice, the tree's own TiffinBoxWebTest labelled, @RestClientTest in tiffinbox-client; the .imports reads; the
# S11.21 bean check; the source lines the unit cites; NO container) · b2 (harness/b2_03.sh: BLOCK 2, "the tree's own slice tests" -
# RedisDatastoreIT, MongoDatastoreIT, ElasticsearchIT with their containers, labelled; its own part, so the container-free parts stay
# apart) · exercise (exercise/check.sh: broken, solution, two near misses) · stale (harness/stale03.sh) · scan (harness/scan.sh + its plants,
# the secrets gates) · chk (harness/chk03.py, each check red on its own plant). Timing and load go to .r-<name>.run, never into a capture.
# Interrupt-safe: the trap stops this run's JVMs (by the scratch path in their command line), removes the b2 part's containers by its own
# Testcontainers session ids, and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u03.XXXXXX); export P; H="$U/harness"; export H
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null
  if [ -s "$P/b2.ports.raw" ]; then for id in $(cut -d'|' -f3 "$P/b2.ports.raw" | awk 'NF' | sort -u); do
    c=$(docker -H "unix://$HOME/.orbstack/run/docker.sock" ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && docker -H "unix://$HOME/.orbstack/run/docker.sock" rm -fv $c > /dev/null 2>&1; done; fi
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u03\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard03.sh" > /dev/null || { bash "$H/guard03.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit02/after "$P/after" 2>/dev/null || cp -R ../c11-unit02/after "$P/after"; find "$P/after" -maxdepth 2 -type d -name target -exec rm -rf {} +
PARTS="tree core exercise stale scan chk"; [ "${B2:-1}" = 1 ] && PARTS="tree core b2 exercise stale scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 03 changes no anchor line: before/ = after/ = ../c11-unit02/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit02/after $(tree_md5 ../c11-unit02/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit02/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit02/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit02/after $(git rev-parse HEAD:c11-unit02/after 2>/dev/null)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit02/after (census/, probe03/, Probe*, CustomerJsonTest*): $(find ../c11-tiffinbox ../c11-unit02/after -path '*/census/*' -o -path '*/probe03/*' -o -name 'Probe*' -o -name 'CustomerJsonTest*' | wc -l | tr -d ' ')"
  echo "the copy this run builds on vs ../c11-unit02/after: $(diff -rq --exclude=target ../c11-unit02/after "$P/after" | wc -l | tr -d ' ') differing files"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- core (BLOCK 1, no container)
log core start; bash "$H/core03.sh" > "$P/core.txt" 2>&1; echo "core03 exit $?" >> "$P/core.txt"; pub "$P/core.txt" core; log core end
# ---- b2 (BLOCK 2, containers on; its own part)
if [ "${B2:-1}" = 1 ]; then log b2 "start (load1 at the build's start, S11.26: the band is read here, never in the capture)"
  bash "$H/b2_03.sh" > "$P/b2.txt" 2>&1; echo "b2_03 exit $?" >> "$P/b2.txt"; pub "$P/b2.txt" b2; log b2 "end · $(cat "$P/loads.txt" 2>/dev/null)"; fi
# ---- exercise (four answers side by side, each its own folder; printed in a fixed order)
log exercise start
for v in broken solution near-miss-short-token near-miss-no-round-trip; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
  ( o=$(bash exercise/check.sh "$d" "$v" 2>&1); echo "$v: rc $? · $o" > "$P/ex-$v.txt" ) & done; wait
{ echo "EXERCISE — exercise/check.sh: \"Make this @JsonTest load.\" (the answer, CustomerJsonTest, runs alone on a copy of ../c11-unit02/after; the check reads Surefire's XML AND both round-trip lines, byte for byte - never the exit alone, RED #20)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\""
  for v in broken solution near-miss-short-token near-miss-no-round-trip; do cat "$P/ex-$v.txt"; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ echo "== readers of what unit 03 names (stale forms): the census table, the S1 brief's pre-boundary figures, the units called back by title, the factory's tools by name"
  bash "$H/stale03.sh" "$P/logs/web.log" "$U/.r-core.out"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme03.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: this run's generated values, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 (harness/secrets03.py) over the same files"; python3 -I -B "$H/secrets03.py" $fl 2>&1; echo "  secrets03 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk03.py" "$U" > "$P/chk.txt" 2>&1; echo "chk03 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
