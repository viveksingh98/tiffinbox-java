#!/bin/bash
# c11-unit05/receipts.sh — Course 11 unit 05 "Choosing the Right Test": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit05/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, lsof, openssl; Docker on OrbStack with the six IT images present BY DIGEST for the
#   verify part ONLY (VERIFY=0 leaves it out); no network.)
# A HARNESS unit, the last of Section 1: no anchor change. before/ = after/ = ../c11-unit04/after (the frozen-tree scheme for a no-change
# unit, S11.8: no copy is kept here); c11-tiffinbox is not edited. Captures (.r-<name>.out, md5 in receipts.md5): tree (the trees' content
# hashes and git tree ids; no harness file in the anchor) · core (harness/core05.sh: L1 the layers of `package` read off the census, the
# layer table's plants, the S11.21 bean check; L3 by subject, a NAME rule; L4 the missing base; NO container) · verify (harness/verify05.sh:
# clean verify WITH the six ITs, containers on, loopback; L2 the layers of the container-tests execution; its own part) · exercise
# (exercise/check.sh: broken, solution, two near misses) · stale (harness/stale05.sh) · scan (harness/scan.sh + its plants, the secrets
# gates) · chk (harness/chk05.py, each check red on its own plant). Timing and load go to .r-<name>.run, never into a capture.
# Interrupt-safe: the trap stops this run's JVMs (by the scratch path in their command line), removes the verify part's containers by its
# own Testcontainers session ids, and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u05.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null
  for f in "$P"/v-*/ports.raw; do [ -s "$f" ] && for id in $(cut -d'|' -f3 "$f" | awk 'NF' | sort -u); do c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u05\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard05.sh" > /dev/null || { bash "$H/guard05.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit04/after "$P/after" 2>/dev/null || cp -R ../c11-unit04/after "$P/after"; find "$P/after" -maxdepth 2 -type d -name target -exec rm -rf {} +
[ "${VERIFY:-1}" = 1 ] || rm -f "$U/.r-verify.out"   # VERIFY=0: no verify capture of an earlier run may stand
PARTS="tree core exercise stale scan chk"; [ "${VERIFY:-1}" = 1 ] && PARTS="tree core verify exercise stale scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 05 changes no anchor line: before/ = after/ = ../c11-unit04/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit04/after $(tree_md5 ../c11-unit04/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit04/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit04/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit04/after $(git rev-parse HEAD:c11-unit04/after 2>/dev/null)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit04/after (census/, MonthlyBillTest*, layers05*, subject05*): $(find ../c11-tiffinbox ../c11-unit04/after -path '*/census/*' -o -name 'MonthlyBillTest*' -o -name 'layers05*' -o -name 'subject05*' | wc -l | tr -d ' ')"
  echo "the copy this run builds on vs ../c11-unit04/after: $(diff -rq --exclude=target ../c11-unit04/after "$P/after" | wc -l | tr -d ' ') differing files"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- core (L1, L3, L4; no container)
log core start; bash "$H/core05.sh" > "$P/core.txt" 2>&1; echo "core05 exit $?" >> "$P/core.txt"; pub "$P/core.txt" core; log core end
# ---- verify (L2: containers on; its own part, on its own LABELLED census copy)
if [ "${VERIFY:-1}" = 1 ]; then log verify "start (load1 at the build's start, S11.26: the band is read here, never in the capture)"
  V=$P/v-tree; cp -c -R "$P/after" "$V" 2>/dev/null || cp -R "$P/after" "$V"; VT=$V/tiffinbox-web/src/test; mkdir -p "$VT/java/census"; cp "$H/census/Census.java" "$VT/java/census/"
  sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$VT/resources/META-INF/spring.factories"; rm -f "$VT/resources/META-INF/spring.factories.bak"
  { echo "== L2 — verify: clean verify on a LABELLED census copy of ../c11-unit04/after WITH the six ITs (127.0.0.1, host ports Docker picks) - harness/verify05.sh"
    echo "  the census copy vs after/: $(diff -rq --exclude=target "$P/after" "$V" | wc -l | tr -d ' ') entries differ (java/census added, spring.factories changed: $(/usr/bin/grep -c 'ContextCacheReport,census.Census$' "$VT/resources/META-INF/spring.factories"))"
    bash "$H/verify05.sh" "$V" verify; echo "  verify05 exit $?"; } > "$P/verify.txt" 2>&1; pub "$P/verify.txt" verify; log verify "end · $(cat "$P/loads.txt" 2>/dev/null)"; fi
# ---- exercise (four answers side by side, each its own folder; printed in a fixed order)
log exercise start
for v in broken solution near-miss-no-assertion near-miss-deleted; do if [ $v = broken ]; then d=exercise; else d=exercise/$v; fi
  ( o=$(bash exercise/check.sh "$d" "$v" 2>&1); echo "$v: rc $? · $o" > "$P/ex-$v.txt" ) & done; wait
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" (the answer runs ALONE as MonthlyBillTest on a census copy of ../c11-unit04/after; the check reads Surefire's XML, the class's layer off its census context AND the assertion line in the source - never the exit alone, RED #20)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\""
  for v in broken solution near-miss-no-assertion near-miss-deleted; do cat "$P/ex-$v.txt"; done
  echo "this run's Maven logs (core, verify, exercise): $(ls "$P"/logs/*.log "$P"/v-*/build.log 2>/dev/null | wc -l | tr -d ' ') · lines 'Downloading from' in them: $(cat "$P"/logs/*.log "$P"/v-*/build.log 2>/dev/null | /usr/bin/grep -c 'Downloading from')"; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ echo "== readers of what unit 05 names (stale forms): the S1 brief's pre-boundary figures, Course 3's units called back by title, the 'test pyramid' wording, C11-7"
  bash "$H/stale05.sh" "$U/.r-core.out" "$( [ -f "$U/.r-verify.out" ] && [ "${VERIFY:-1}" = 1 ] && echo "$U/.r-verify.out")"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
VERIFY=${VERIFY:-1} python3 -I -B "$H/readme05.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 (harness/secrets05.py) over the same files"; python3 -I -B "$H/secrets05.py" $fl 2>&1; echo "  secrets05 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
VERIFY=${VERIFY:-1} python3 -I -B "$H/chk05.py" "$U" > "$P/chk.txt" 2>&1; echo "chk05 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
