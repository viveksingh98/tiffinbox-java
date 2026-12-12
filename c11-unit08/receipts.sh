#!/bin/bash
# c11-unit08/receipts.sh — Course 11 unit 08 "@ServiceConnection": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit08/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, patch, openssl, curl, lsof; Docker on OrbStack with the six IT images present BY DIGEST;
#   no network, no image pull; ports 22170-22179 free.)
# An ANCHOR-CHANGE unit, test code only: before = ../c11-unit07/after (no copy kept here); after/ = before + harness/edit/apply08.sh =
# ../c11-tiffinbox byte for byte: ONE new file, tiffinbox-web/src/test/java/devtime/TestTiffinBoxApp.java (the dev-time app, package devtime,
# outside com.tiffinbox). Captures (.r-<name>.out, md5 in receipts.md5): tree (the trees, the git id of before, the diff of record re-made and
# counted, apply08 on a fresh copy) · p0 (harness/p0_08.sh: P0 package stays Docker-free + its plant, J1, B1) · wirings (harness/wirings_08.sh:
# W1-W3 one @DataJpaTest three ways, W3 + the check, C1 the six ITs' ConnectionDetails beans) · d1 (harness/d1_08.sh: the dev-time app on
# 127.0.0.1:22170, health, SIGTERM) · exercise (exercise/check.sh: broken, step 1, solution, the other wiring, two near misses) · stale
# (harness/stale08.sh) · scan (harness/scan.sh + its plants, the secrets gates incl. the PostgreSQL-password and password-field gates) · chk
# (harness/chk08.py, each check red on its own plant). Timing, load and the run-varying kill counts go to .r-<name>.run, never into a capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path in their command line), removes this run's containers by
# its OWN Testcontainers session ids ($P/sessions.txt: every id a census line printed or a window created; never another container), kills a
# listener on 22170-22179 started from the scratch folder, and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u08.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
cleanup() { for p in $(lsof -nP -t -iTCP:22170-22179 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1
  for id in $(sort -u "$P/sessions.txt" 2>/dev/null | /usr/bin/grep -E '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'); do
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u08\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
vary() { [ -s "$P/varying.txt" ] && sed "s/^/run-varying (never in a capture): /" "$P/varying.txt" >> "$U/.r-$1.run"; : > "$P/varying.txt"; }
[ "${CONTAINERS:-1}" = 1 ] && rm -f "$U"/.r-*.run
bash "$H/guard08.sh" > /dev/null || { bash "$H/guard08.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; : > "$P/sessions.txt"; : > "$P/varying.txt"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
for t in before after; do s=after; [ $t = before ] && s=../c11-unit07/after
  cp -c -R "$s" "$P/$t" 2>/dev/null || cp -R "$s" "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
# the LABELLED copy h: after/ + harness/ev08h (package ev08h, outside com.tiffinbox) + the census listener ev08h.Ev08Census
cp -c -R "$P/after" "$P/h" 2>/dev/null || cp -R "$P/after" "$P/h"; mkdir -p "$P/h/tiffinbox-web/src/test/java/ev08h"; cp "$H"/ev08h/*.java "$P/h/tiffinbox-web/src/test/java/ev08h/"
sed -i '' 's/^org\.springframework\.test\.context\.TestExecutionListener=com\.tiffinbox\.web\.ContextCacheReport$/&,ev08h.Ev08Census/' "$P/h/tiffinbox-web/src/test/resources/META-INF/spring.factories"
PARTS="tree p0 wirings d1 exercise stale scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
mkdir -p "$P/dd"; ln -s "$U/../c11-unit07/after" "$P/dd/before"; ln -s "$U/after" "$P/dd/after"
dd() { (cd "$P/dd" && diff -ruN --exclude=target before after | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/'); }
A=after/tiffinbox-web/src/test/java/devtime/TestTiffinBoxApp.java
{ echo "before = ../c11-unit07/after (no copy kept here: $(ls -d before 2>/dev/null | wc -l | tr -d ' ') before/ folder) · its git tree id at HEAD: HEAD:c11-unit07/after $(git rev-parse HEAD:c11-unit07/after 2>/dev/null)"
  echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit07/after $(tree_md5 ../c11-unit07/after) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before -> after/ (diff -ruN, header dates cut, counted here):"
  echo "  the same bytes as harness/edit/u08-edit-set.diff: $(dd | cmp -s - "$H/edit/u08-edit-set.diff" && echo yes || echo no)"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^@@ -0,0 ')"
  for f in $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | LC_ALL=C sort); do
    echo "    $f: +$(diff -uN "../c11-unit07/after/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^\+[^+]') -$(diff -uN "../c11-unit07/after/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^-[^-]')$([ -f "../c11-unit07/after/$f" ] || echo ' (new file)')"; done
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml')"
  echo "  in after/: the dev app's package line 'package devtime;' $(/usr/bin/grep -cx 'package devtime;' $A) · files under com/tiffinbox naming TestTiffinBoxApp $(/usr/bin/grep -rl TestTiffinBoxApp after/tiffinbox-web/src after/tiffinbox-core/src | /usr/bin/grep -c '/com/tiffinbox/') · annotation lines @ServiceConnection $(/usr/bin/grep -cE '^[[:space:]]*@ServiceConnection$' $A) · @TestConfiguration $(/usr/bin/grep -cE '^[[:space:]]*@TestConfiguration\(proxyBeanMethods = false\)$' $A) · the dated Javadoc 'Course 11, unit 08' $(/usr/bin/grep -c 'Course 11, unit 08 (2026-12-12)' $A) · its install line $(/usr/bin/grep -c 'after the parent and core are installed' $A)"
  echo "  Flyway migrations in after/ (V*.sql under tiffinbox-core/src/main/resources/db/migration): $(ls after/tiffinbox-core/src/main/resources/db/migration/V*.sql | wc -l | tr -d ' ')"
  echo "  harness files under after/ and ../c11-tiffinbox (ev08h/, ev08x/, census/, Ev08*): $(find after ../c11-tiffinbox -path '*/ev08h*' -o -path '*/ev08x*' -o -path '*/test/java/census*' -o -name 'Ev08*' | wc -l | tr -d ' ')"
  cp -c -R ../c11-unit07/after "$P/apply" 2>/dev/null || cp -R ../c11-unit07/after "$P/apply"; find "$P/apply" -maxdepth 2 -type d -name target -exec rm -rf {} +
  echo "  harness/edit/apply08.sh on a fresh copy of ../c11-unit07/after: $(bash "$H/edit/apply08.sh" "$P/apply" 2>&1) · the result = after/ byte for byte: $(diff -r --exclude=target "$P/apply" after > /dev/null 2>&1 && echo yes || echo no) · applied a second time: $(bash "$H/edit/apply08.sh" "$P/apply" > /dev/null 2>&1 && echo applied || echo refused)"
  echo "  the LABELLED copy h vs after/: $(diff -rq --exclude=target after "$P/h" | wc -l | tr -d ' ') entries differ (ev08h/ added; spring.factories + ev08h.Ev08Census)"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# CONTAINERS=0 re-runs only the parts without a container (tree, stale, README, scan, chk) and keeps the four container captures as filed
if [ "${CONTAINERS:-1}" = 1 ]; then
for n in p0 wirings d1; do log $n "start (load1 at the part's start; the band is read here, never in the capture)"
  bash "$H/${n}_08.sh" > "$P/$n.txt" 2>&1 < /dev/null; echo "${n}_08 exit $?" >> "$P/$n.txt"; pub "$P/$n.txt" $n; log $n "end · $(paste -sd' ' "$P/loads.txt" 2>/dev/null)"; : > "$P/loads.txt"; vary $n; done
log exercise start
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" (the answer runs as WiringIT alone on a copy of the LABELLED tree; the check reads the check's presence, Surefire's XML, the database that answered AND the PostgreSQL starts by the run's own session - never the exit alone)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\""
  bash exercise/check.sh "$U/exercise" broken; bash exercise/check.sh "$U/exercise/step1" step1; bash exercise/check.sh "$U/exercise/solution" solution
  bash exercise/check.sh "$U/exercise/alt-dynamic" alt-dynamic; bash exercise/check.sh "$U/exercise/near-miss-delete" near-miss-delete; bash exercise/check.sh "$U/exercise/near-miss-mode" near-miss-mode
  echo "this run's Maven logs: $(ls "$P"/logs/*.log 2>/dev/null | wc -l | tr -d ' ') · lines 'Downloading from' in them: $(cat "$P"/logs/*.log 2>/dev/null | /usr/bin/grep -c 'Downloading from')"
  echo "this run's sessions, all removed: left $(n=0; for id in $(sort -u "$P/sessions.txt" | /usr/bin/grep -E '^[0-9a-f-]{36}$'); do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$id" | wc -l))); done; echo $n)"
} > "$P/exercise.txt" 2>&1 < /dev/null; pub "$P/exercise.txt" exercise; log exercise end; vary exercise
fi
# ---- stale readers
{ echo "== readers of what unit 08 adds or names: the ConnectionDetails bean names, spring-boot:test-run, 22508, TestTiffinBoxApp / devtime, c11-tiffinbox itself"
  bash "$H/stale08.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme08.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  ed=$(cd "$U" && dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/#../c11-tiffinbox/#' | tr '\n' ' ')
  bash "$H/scan.sh" $fl $ed 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets08.py) over the same files"; python3 -I -B "$H/secrets08.py" $fl $ed 2>&1; echo "  secrets08 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk08.py" "$U" > "$P/chk.txt" 2>&1; echo "chk08 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
