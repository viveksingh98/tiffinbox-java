#!/bin/bash
# c11-unit04/receipts.sh — Course 11 unit 04 "Test Configuration and Bean Overrides": the unit's runs of record (bash 3.2 and 5.x). Run from
# anywhere: bash c11-unit04/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported below), mvn, the Course 11 seed
# m2-seed-c11-s1 (SEED=… to move it), python3, git, lsof, unzip, openssl, perl; Docker on OrbStack with the six IT images present BY DIGEST for
# the verify part ONLY (VERIFY=0 leaves it out); no network.)
# An ANCHOR-CHANGE unit, test code only: before/ = ../c11-unit02/after (the last frozen tree; unit 03 changed nothing); after/ = before/ +
# harness/edit/apply04.sh (TiffinBoxSpringTest.java added; ctx#1's 19 MOCK classes move from the plain @SpringBootTest line to it) =
# ../c11-tiffinbox byte for byte. Captures (.r-<name>.out, md5 in receipts.md5): build (the trees, their content hashes, the diff of record
# counted by command, no harness file in after/) · core (harness/core04.sh: the edit set re-made and compared, clean package of both trees,
# per class, the witness, the jar, the census on both trees; the LABELLED rows: overrides, profile, runner, the mask plant, the two exceptions,
# nested vs top-level @TestConfiguration, base / leak / test-yaml hide) · verify (harness/verify04.sh: clean verify WITH the six ITs on after/,
# its own part) · exercise (exercise/check.sh: broken, solution, the near miss) · scan (harness/scan.sh + its plants, the secrets gates) · chk
# (harness/chk04.py, each check red on its own plant). Timing and load go to .r-<name>.run, never into a capture. Interrupt-safe: the trap stops
# this run's JVMs (by the scratch path in their command line), removes the verify part's containers by its own Testcontainers session ids, and
# deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u04.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null
  for f in "$P"/v-*/ports.raw; do [ -s "$f" ] && for id in $(cut -d'|' -f3 "$f" | awk 'NF' | sort -u); do c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u04\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard04.sh" > /dev/null || { bash "$H/guard04.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
for t in after before; do cp -c -R "$U/$t" "$P/$t" 2>/dev/null || cp -R "$U/$t" "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
PARTS="build core exercise scan chk"; [ "${VERIFY:-1}" = 1 ] && PARTS="build core verify exercise scan chk"
# ---- build
log build start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
dd() { diff -ruN --exclude=target before after; }
{ echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = ../c11-unit02/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit02/after before > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list): before/ $(tree_md5 before) · ../c11-unit02/after $(tree_md5 ../c11-unit02/after) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^--- before/.*1970-01-01')"
  for f in $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | LC_ALL=C sort); do
    echo "    $f: +$(diff -uN "before/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml')"
  echo "  harness files under after/ and ../c11-tiffinbox (census/, harness04/, probe04/, Probe*, CustomerCacheTest*, tiffinbox-local.yaml, application-test.yaml): $(find after ../c11-tiffinbox -path '*/census/*' -o -path '*/harness04/*' -o -path '*/probe04/*' -o -name 'Probe*' -o -name 'CustomerCacheTest*' -o -name 'tiffinbox-local.yaml' -o -name 'application-test.yaml' | wc -l | tr -d ' ')"
  echo "  src/test/resources/application.yaml in after/: $(ls after/tiffinbox-web/src/test/resources/application.yaml 2>/dev/null | wc -l | tr -d ' ')"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core
log core start; bash "$H/core04.sh" > "$P/core.txt" 2>&1; echo "core04 exit $?" >> "$P/core.txt"; pub "$P/core.txt" core; log core end
# ---- verify (WIP-NOTE (10): containers on; its own part)
if [ "${VERIFY:-1}" = 1 ]; then log verify "start (load1 at the build's start, S11.26: the band is read here, never in the capture)"
  { echo "== verify: clean verify on after/ WITH the six ITs (127.0.0.1, host ports Docker picks) - harness/verify04.sh"
    bash "$H/verify04.sh" "$P/after" after; echo "  verify04 exit $?"; } > "$P/verify.txt" 2>&1; pub "$P/verify.txt" verify; log verify "end · $(cat "$P/loads.txt" 2>/dev/null)"; fi
# ---- exercise (three answers side by side, each its own folder; printed in a fixed order)
log exercise start
for v in broken solution near-miss-no-assertion; do if [ $v = broken ]; then d=exercise; else d=exercise/$v; fi
  ( o=$(bash exercise/check.sh "$d" "$v" 2>&1); echo "$v: rc $? · $o" > "$P/ex-$v.txt" ) & done; wait
{ echo "EXERCISE — exercise/check.sh: \"This test mocks the repository and asserts the cache. Fix it without removing the assertion.\" (the answer runs as CustomerCacheTest on a copy of after/; the check reads Surefire's XML, the EXERCISE line AND the assertion line in the source)"
  echo "the solution, in one sentence: \"$(cat exercise/SOLUTION.txt)\""
  for v in broken solution near-miss-no-assertion; do cat "$P/ex-$v.txt"; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme04.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: this run's generated values + the profile yaml's token, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f ! -name 'application-test.yaml' | LC_ALL=C sort; } | tr '\n' ' ')
  ed=$(cd "$U" && dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/#../c11-tiffinbox/#' | tr '\n' ' ')
  bash "$H/scan.sh" $fl $ed 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 (harness/secrets04.py) over the same files"; python3 -I -B "$H/secrets04.py" $fl $ed 2>&1; echo "  secrets04 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk04.py" "$U" > "$P/chk.txt" 2>&1; echo "chk04 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
