#!/bin/bash
# c11-unit06/receipts.sh — Course 11 unit 06 "Docker for Testers": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit06/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, unzip, openssl; Docker on OrbStack with postgres:18-alpine present BY DIGEST; no network,
#   no image pull.)
# A HARNESS unit, Section 2's first: no anchor change. before/ = after/ = ../c11-unit04/after (the frozen-tree scheme for a no-change unit,
# S11.8: no copy is kept here); c11-tiffinbox is not edited. Captures (.r-<name>.out, md5 in receipts.md5): tree (the trees' hashes; no harness
# file in the anchor) · life (harness/life06.sh: C1-C3 on a held PostgreSQL, K1 the SIGKILLed fork's leftover, C4 rm -fv by session id, L1 the
# normal exit, R1 Ryuk) · exercise (exercise/check.sh: broken, solution, the near miss) · stale (harness/stale06.sh) · scan (harness/scan.sh +
# its plants, the secrets gates incl. the PostgreSQL password gate) · chk (harness/chk06.py, each check red on its own plant).
# Timing and load go to .r-<name>.run, never into a capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path in their command line), removes this run's containers by
# its OWN Testcontainers session ids (every 'U06LIFE … session <id>' line in this run's logs + $P/sessions.txt; never the org.testcontainers=true
# label, never another container), removes a volume only if its name was read off one of this run's own containers and nothing uses it, and
# deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u06.XXXXXX); export P; H="$U/harness"; export H; V="$P/v-tree"; export V
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1
  ids=$( { cat "$P/sessions.txt" 2>/dev/null; cat "$P"/logs/*.log 2>/dev/null | /usr/bin/grep -oE '^U06LIFE [a-z]+ session [0-9a-f-]{36}' | awk '{print $4}'; } | sort -u)
  for id in $ids; do c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  for v in $(sort -u "$P/volumes.txt" 2>/dev/null); do $DK volume inspect "$v" > /dev/null 2>&1 && $DK volume rm "$v" > /dev/null 2>&1; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u06\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard06.sh" > /dev/null || { bash "$H/guard06.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; : > "$P/sessions.txt"; : > "$P/volumes.txt"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit04/after "$V" 2>/dev/null || cp -R ../c11-unit04/after "$V"; find "$V" -maxdepth 2 -type d -name target -exec rm -rf {} +
mkdir -p "$V/tiffinbox-web/src/test/java/u06"; cp "$H/u06/U06LifecycleIT.java" "$V/tiffinbox-web/src/test/java/u06/"
PARTS="tree life exercise stale scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 06 changes no anchor line: before/ = after/ = ../c11-unit04/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit04/after $(tree_md5 ../c11-unit04/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit04/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit04/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit04/after $(git rev-parse HEAD:c11-unit04/after 2>/dev/null)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit04/after (U06LifecycleIT*, a u06/ folder): $(find ../c11-tiffinbox ../c11-unit04/after -name 'U06LifecycleIT*' -o -type d -name u06 | wc -l | tr -d ' ')"
  echo "the LABELLED copy this run builds on vs ../c11-unit04/after: $(diff -rq --exclude=target ../c11-unit04/after "$V" | wc -l | tr -d ' ') entry differs (the harness folder u06/ added: $(ls "$V/tiffinbox-web/src/test/java/u06" | tr '\n' ' '))"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- life (K1, C1-C4, L1, R1: containers on, its own part)
log life "start (load1 at the part's start; the band is read here, never in the capture)"
bash "$H/life06.sh" > "$P/life.txt" 2>&1; echo "life06 exit $?" >> "$P/life.txt"; pub "$P/life.txt" life; log life end
# ---- exercise (X1: a fresh leftover per answer; the check reads the leftover count AND the volume count)
log exercise start
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" (each answer gets its own leftover: U06LifecycleIT#hold, the fork SIGKILLed; the check reads the leftover count by the run's session AND the volume count, never the exit alone)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\""
  bash exercise/check.sh solution; bash exercise/check.sh near-miss-rm-f
  echo "this run's Maven logs: $(ls "$P"/logs/*.log 2>/dev/null | wc -l | tr -d ' ') · lines 'Downloading from' in them: $(cat "$P"/logs/*.log 2>/dev/null | /usr/bin/grep -c 'Downloading from')"
  echo "this run's sessions, all removed: $(n=0; for id in $(sort -u "$P/sessions.txt"); do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$id" | wc -l))); done; echo "left $n of $(sort -u "$P/sessions.txt" | awk 'NF' | wc -l | tr -d ' ') sessions")"
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ echo "== readers of what unit 06 names: Course 5's two Docker units, Course 7 U39's Ryuk sentence, Course 8's container units, the anchor README's Ryuk paragraph"
  bash "$H/stale06.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme06.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + this unit's PostgreSQL-password gate (harness/secrets06.py) over the same files"; python3 -I -B "$H/secrets06.py" $fl 2>&1; echo "  secrets06 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk06.py" "$U" > "$P/chk.txt" 2>&1; echo "chk06 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
