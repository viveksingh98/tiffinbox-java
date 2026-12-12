#!/bin/bash
# c11-unit07/receipts.sh — Course 11 unit 07 "A Real Postgres Per Suite": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit07/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, patch, openssl; Docker on OrbStack with the six IT images present BY DIGEST; no network,
#   no image pull.)
# An ANCHOR-CHANGE unit, test code only (Section 2's first): before = ../c11-unit04/after (units 05 and 06 keep no after/; no copy is kept
# here); after/ = before + harness/edit/apply07.sh = ../c11-tiffinbox byte for byte. Captures (.r-<name>.out, md5 in receipts.md5): tree (the
# trees, the git id of before, the diff of record re-made and counted by command, apply07 on a fresh copy) · verify (harness/verify07.sh: S1
# clean verify before / after, starts by Docker's events per session; J1 the jar 3 x 2) · orders (harness/orders07.sh: S1b both class orders,
# S2 one container for two classes, S3 its events) · shapes (harness/shapes07.sh: T1 the stale trap, the singleton, the @TestConfiguration
# shape, the first try without @ServiceConnection, F1-F3) · exercise (exercise/check.sh: broken, solution, two near misses) · stale
# (harness/stale07.sh) · scan (harness/scan.sh + its plants, the secrets gates incl. the PostgreSQL password gate) · chk (harness/chk07.py,
# each check red on its own plant). Timing, load and the run-varying kill counts go to .r-<name>.run, never into a capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path in their command line), removes this run's containers by
# its OWN Testcontainers session ids ($P/sessions.txt: every id a census line printed or a verify window created; never the
# org.testcontainers=true label, never another container), and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u07.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1
  for id in $(sort -u "$P/sessions.txt" 2>/dev/null | /usr/bin/grep -E '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'); do
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u07\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
vary() { [ -s "$P/varying.txt" ] && sed "s/^/run-varying (never in a capture): /" "$P/varying.txt" >> "$U/.r-$1.run"; : > "$P/varying.txt"; }
[ "${CONTAINERS:-1}" = 1 ] && rm -f "$U"/.r-*.run
bash "$H/guard07.sh" > /dev/null || { bash "$H/guard07.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs"; : > "$P/sessions.txt"; : > "$P/varying.txt"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
for t in before after; do s=after; [ $t = before ] && s=../c11-unit04/after
  cp -c -R "$s" "$P/$t" 2>/dev/null || cp -R "$s" "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
# the LABELLED copy h: after/ + harness/ev07h (package ev07h, outside com.tiffinbox) + the census listener; h0 = h without SharedPostgres's @ServiceConnection
cp -c -R "$P/after" "$P/h" 2>/dev/null || cp -R "$P/after" "$P/h"; mkdir -p "$P/h/tiffinbox-web/src/test/java/ev07h"; cp "$H"/ev07h/*.java "$P/h/tiffinbox-web/src/test/java/ev07h/"
SF="$P/h/tiffinbox-web/src/test/resources/META-INF/spring.factories"
sed -i '' 's/^org\.springframework\.test\.context\.TestExecutionListener=com\.tiffinbox\.web\.ContextCacheReport$/&,ev07h.Ev07Census/' "$SF"
cp -c -R "$P/h" "$P/h0" 2>/dev/null || cp -R "$P/h" "$P/h0"; sed -i '' '/^    @ServiceConnection$/d' "$P/h0/tiffinbox-web/src/test/java/slice/SharedPostgres.java"
PARTS="tree verify orders shapes exercise stale scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
mkdir -p "$P/dd"; ln -s "$U/../c11-unit04/after" "$P/dd/before"; ln -s "$U/after" "$P/dd/after"
dd() { (cd "$P/dd" && diff -ruN --exclude=target before after | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/'); }
{ echo "before = ../c11-unit04/after (no copy kept here: $(ls -d before 2>/dev/null | wc -l | tr -d ' ') before/ folder) · its git tree id at HEAD: HEAD:c11-unit04/after $(git rev-parse HEAD:c11-unit04/after 2>/dev/null)"
  echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit04/after $(tree_md5 ../c11-unit04/after) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before -> after/ (diff -ruN, header dates cut, counted here):"
  echo "  the same bytes as harness/edit/u07-edit-set.diff: $(dd | cmp -s - "$H/edit/u07-edit-set.diff" && echo yes || echo no)"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^@@ -0,0 ')"
  for f in $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | LC_ALL=C sort); do
    echo "    $f: +$(diff -uN "../c11-unit04/after/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^\+[^+]') -$(diff -uN "../c11-unit04/after/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^-[^-]')$([ -f "../c11-unit04/after/$f" ] || echo ' (new file)')"; done
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml')"
  echo "  in after/: @Container on SharedPostgres $(/usr/bin/grep -cE '^[[:space:]]*@Container' after/tiffinbox-web/src/test/java/slice/SharedPostgres.java) · @ServiceConnection on SharedPostgres $(/usr/bin/grep -cx '    @ServiceConnection' after/tiffinbox-web/src/test/java/slice/SharedPostgres.java) · @ImportTestcontainers(SharedPostgres.class) $(/usr/bin/grep -rlx '@ImportTestcontainers(SharedPostgres.class)' after --include='*.java' | wc -l | tr -d ' ') classes · the S11.31 assertion in CustomerAggregatesIT $(/usr/bin/grep -c 'assertThat(md.getDatabaseProductName()).isEqualTo("PostgreSQL");' after/tiffinbox-web/src/test/java/com/tiffinbox/jdbc/CustomerAggregatesIT.java)"
  echo "  harness files under after/ and ../c11-tiffinbox (ev07h/, ev07x/, Ev07Census*, PostgresBase*): $(find after ../c11-tiffinbox -path '*/ev07h*' -o -path '*/ev07x*' -o -name 'Ev07Census*' -o -name 'PostgresBase*' | wc -l | tr -d ' ')"
  cp -c -R ../c11-unit04/after "$P/apply" 2>/dev/null || cp -R ../c11-unit04/after "$P/apply"; find "$P/apply" -maxdepth 2 -type d -name target -exec rm -rf {} +
  echo "  harness/edit/apply07.sh on a fresh copy of ../c11-unit04/after: $(bash "$H/edit/apply07.sh" "$P/apply" 2>&1) · the result = after/ byte for byte: $(diff -r --exclude=target "$P/apply" after > /dev/null 2>&1 && echo yes || echo no) · applied a second time: $(bash "$H/edit/apply07.sh" "$P/apply" > /dev/null 2>&1 && echo applied || echo refused)"
  B1F="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/ev07-2026-12-12/wip/captures/b1-batch30.txt"
  echo "B1 (S11.5's pre-registered batch, filed by lane EV07a, NOT re-run here): B1 filed capture md5 $(md5 -q "$B1F" 2>/dev/null || echo missing) · runs $(/usr/bin/grep -c '^run [0-9]*: ' "$B1F" 2>/dev/null) · as expected (maven exit 0 · 2 classes · 5 tests · 0 failures · 0 errors · 2 contexts · fingerprints distinct 1 · postgres create=1 start=1 · left 0) $(/usr/bin/grep -E '^run [0-9]+: maven exit 0 · 2 classes · 5 tests · 0 failures · 0 errors · 0 skipped · context cache: 2 contexts loaded .* · fingerprints distinct 1 · postgres create=1 postgres destroy=1 postgres die=1 postgres kill=[12] postgres start=1 · left 0$' "$B1F" 2>/dev/null | wc -l | tr -d ' ') · the shared container's kill events: 2 in $(/usr/bin/grep -c 'postgres kill=2 ' "$B1F" 2>/dev/null) runs, 1 in $(/usr/bin/grep -c 'postgres kill=1 ' "$B1F" 2>/dev/null) runs"
  echo "  the LABELLED copies vs after/: h $(diff -rq --exclude=target after "$P/h" | wc -l | tr -d ' ') entries differ (ev07h/ added, spring.factories + ev07h.Ev07Census) · h0 vs h $(diff -rq "$P/h" "$P/h0" | wc -l | tr -d ' ') file differs (SharedPostgres.java without @ServiceConnection)"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# CONTAINERS=0 re-runs only the parts without a container (tree, stale, README, scan, chk) and keeps the four container captures as filed
if [ "${CONTAINERS:-1}" = 1 ]; then
# ---- verify (S1 + J1)
log verify "start (load1 at the part's start; the band is read here, never in the capture)"
bash "$H/verify07.sh" > "$P/verify.txt" 2>&1; echo "verify07 exit $?" >> "$P/verify.txt"; pub "$P/verify.txt" verify; log verify "end · $(paste -sd' ' "$P/loads.txt" 2>/dev/null)"; vary verify
# ---- orders (S1b, S2, S3)
log orders start; bash "$H/orders07.sh" > "$P/orders.txt" 2>&1; echo "orders07 exit $?" >> "$P/orders.txt"; pub "$P/orders.txt" orders; log orders end; vary orders
# ---- shapes (T1, singleton, third shape, first try, F1-F3)
log shapes start; bash "$H/shapes07.sh" > "$P/shapes.txt" 2>&1; echo "shapes07 exit $?" >> "$P/shapes.txt"; pub "$P/shapes.txt" shapes; log shapes end; vary shapes
# ---- exercise (X1: each answer its own copy; the check reads the result AND the start count AND the class count)
log exercise start
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" (the answer runs as FirstIT,SecondIT on a copy of the LABELLED tree; the check reads Surefire's XML, the refusal lines AND the PostgreSQL starts by the run's own session - never the exit alone)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\""
  bash exercise/check.sh "$U/exercise" broken; bash exercise/check.sh "$U/exercise/solution" solution
  bash exercise/check.sh "$U/exercise/near-miss-own" near-miss-own; bash exercise/check.sh "$U/exercise/near-miss-delete" near-miss-delete
  echo "this run's Maven logs: $(ls "$P"/logs/*.log 2>/dev/null | wc -l | tr -d ' ') · lines 'Downloading from' in them: $(cat "$P"/logs/*.log 2>/dev/null | /usr/bin/grep -c 'Downloading from')"
  echo "this run's sessions, all removed: $(n=0; for id in $(sort -u "$P/sessions.txt" | /usr/bin/grep -E '^[0-9a-f-]{36}$'); do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$id" | wc -l))); done; echo "left $n of $(sort -u "$P/sessions.txt" | awk 'NF' | wc -l | tr -d ' ') sessions")"
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end; vary exercise
fi
# ---- stale readers
{ echo "== readers of what unit 07 moves: the two PostgreSQL ITs' @Container fields, printBindings, the ConnectionDetails bean names, c11-tiffinbox itself"
  bash "$H/stale07.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme07.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  ed=$(cd "$U" && dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/#../c11-tiffinbox/#' | tr '\n' ' ')
  bash "$H/scan.sh" $fl $ed 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate (harness/secrets07.py) over the same files"; python3 -I -B "$H/secrets07.py" $fl $ed 2>&1; echo "  secrets07 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk07.py" "$U" > "$P/chk.txt" 2>&1; echo "chk07 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
