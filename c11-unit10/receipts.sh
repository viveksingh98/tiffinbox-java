#!/bin/bash
# c11-unit10/receipts.sh — Course 11 unit 10 "Startup Cost, Reuse and Parallelism": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit10/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), python3, git, openssl, lsof; Docker on OrbStack with the six IT images present BY DIGEST; no network,
#   no image pull; port 22190 free; ~/.testcontainers.properties ABSENT (never created here, S11.28).)
# A HARNESS unit: no anchor change. before = after = ../c11-unit08/after (S11.8: no copy kept here; unit 09 is undecided and nothing here names
# a unit 09 folder as existing); c11-tiffinbox is not edited. The harness classes (harness/ev10h, package ev10h, outside com.tiffinbox) are
# copied into a scratch copy only. Captures (.r-<name>.out, md5 in receipts.md5): tree · reuse (harness/reuse_10.sh: R1-R4, L1, C1) · s1
# (harness/s1_10.sh: starts per clean verify, one fork) · par (harness/par_10.sh: P1-P4 by counts, each ALONE, ×3 where a run may vary) ·
# exercise (exercise/check.sh: the shipped broken answer, the solution, three near misses) · stale (harness/stale10.sh) · scan (harness/scan.sh +
# its plants, the secrets gates incl. the PostgreSQL-password gate) · chk (harness/chk10.py, each check red on its own plant).
# Timing, load, volume totals and every run-varying value (orders, which fork / build, failure counts) go to .r-<name>.run, never a capture.
# No duration in any capture; "startup cost" is only the lesson's name (S11.36).
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path in their command line), removes this run's containers by
# its OWN labels (c11.reuse=<RID>-… / c11.ev10=<RID>-…: a reused container carries no session label and survives a session sweep) and by its
# OWN Testcontainers session ids ($P/sessions.txt), never another container (R.722), and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
unset TESTCONTAINERS_REUSE_ENABLE
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u10.XXXXXX); export P; H="$U/harness"; export H
RID="u10r$(basename "$P" | cut -d. -f2 | tr 'A-Z' 'a-z')"; export RID
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
cleanup() { for p in $(lsof -nP -t -iTCP:22190-22199 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1
  for c in $($DK ps -a --format '{{.ID}}|{{.Label "c11.reuse"}}|{{.Label "c11.ev10"}}' | awk -F'|' -v r="$RID-" 'index($2, r) == 1 || index($3, r) == 1 {print $1}'); do $DK rm -fv "$c" > /dev/null 2>&1; done
  for id in $(sort -u "$P/sessions.txt" 2>/dev/null | /usr/bin/grep -E '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'); do
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u10\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g; s#$RID#<rid>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
vary() { [ -s "$P/varying.txt" ] && sed "s/^/run-varying (never in a capture): /" "$P/varying.txt" >> "$U/.r-$1.run"; : > "$P/varying.txt"; }
[ "${CONTAINERS:-1}" = 1 ] && rm -f "$U"/.r-*.run
bash "$H/guard10.sh" > /dev/null || { bash "$H/guard10.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs" "$P/home"; : > "$P/sessions.txt"; : > "$P/varying.txt"; cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
for t in b c h h2; do cp -c -R ../c11-unit08/after "$P/$t" 2>/dev/null || cp -R ../c11-unit08/after "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
for t in h h2; do mkdir -p "$P/$t/tiffinbox-web/src/test/java/ev10h"; cp "$H"/ev10h/*.java "$P/$t/tiffinbox-web/src/test/java/ev10h/"; done
PARTS="tree reuse s1 par exercise stale scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 10 changes no anchor line: before = after = ../c11-unit08/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit08/after $(tree_md5 ../c11-unit08/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit08/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit08/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit08/after $(git rev-parse HEAD:c11-unit08/after 2>/dev/null) · equal: $([ "$(git rev-parse HEAD:c11-tiffinbox 2>/dev/null)" = "$(git rev-parse HEAD:c11-unit08/after 2>/dev/null)" ] && echo yes || echo no)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit08/after (ev10h/, ReuseIT, P1StartupIT, P4PortIT): $(find ../c11-tiffinbox ../c11-unit08/after -path '*/ev10h*' -o -name 'ReuseIT*' -o -name 'P1StartupIT*' -o -name 'P4PortIT*' | wc -l | tr -d ' ')"
  echo "the LABELLED copies h / h2 vs ../c11-unit08/after: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | wc -l | tr -d ' ') / $(diff -rq --exclude=target ../c11-unit08/after "$P/h2" | wc -l | tr -d ' ') entry differs (the harness folder ev10h/ added: $(ls "$P/h/tiffinbox-web/src/test/java/ev10h" | tr '\n' ' '))· the copies b / c (S1, P2 / P3) differ in $(diff -rq --exclude=target ../c11-unit08/after "$P/b" | wc -l | tr -d ' ') / $(diff -rq --exclude=target ../c11-unit08/after "$P/c" | wc -l | tr -d ' ') entries"
  echo "harness package lines 'package ev10h;': $(cat "$H"/ev10h/*.java | /usr/bin/grep -cx 'package ev10h;') of $(ls "$H"/ev10h/*.java | wc -l | tr -d ' ') files · files naming com.tiffinbox in harness/ev10h: $(/usr/bin/grep -l 'com\.tiffinbox' "$H"/ev10h/*.java | wc -l | tr -d ' ')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# CONTAINERS=0 re-runs only the parts without a container (tree, stale, README, scan, chk) and keeps the four container captures as filed
if [ "${CONTAINERS:-1}" = 1 ]; then
for n in reuse s1 par; do log $n "start (load1 at the part's start; the band is read here, never in the capture)"
  { bash "$H/guard10.sh"; bash "$H/${n}_10.sh"; echo "${n}_10 exit $?"; } > "$P/$n.txt" 2>&1 < /dev/null; pub "$P/$n.txt" $n; log $n end; vary $n; done
log exercise start
{ bash "$H/guard10.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w; the check reads run 2's EVENTS create 0 by the answer's own label, the id equal to run 1's, and run 1's row read - never the exit alone)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  bash exercise/check.sh "$U/exercise" broken; bash exercise/check.sh "$U/exercise/solution" solution
  for nm in near-miss-noreuse near-miss-first-only near-miss-name; do bash exercise/check.sh "$U/exercise/$nm" $nm; done
  echo "this run's Maven logs: $(ls "$P"/logs/*.log 2>/dev/null | wc -l | tr -d ' ') · lines 'Downloading from' in them: $(cat "$P"/logs/*.log 2>/dev/null | /usr/bin/grep -c 'Downloading from')"
  echo "this run's containers left (labels of this run + its sessions): $($DK ps -a --format '{{.Label "c11.reuse"}}|{{.Label "c11.ev10"}}' | /usr/bin/grep -c "$RID-") + $(n=0; for id in $(sort -u "$P/sessions.txt" | /usr/bin/grep -E '^[0-9a-f-]{36}$'); do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$id" | wc -l))); done; echo $n) · ~/.testcontainers.properties: $([ -e "$HOME/.testcontainers.properties" ] && echo present || echo absent)"
} > "$P/exercise.txt" 2>&1 < /dev/null; pub "$P/exercise.txt" exercise; log exercise end; vary exercise
fi
# ---- stale readers
{ echo "== readers of what unit 10 names: TESTCONTAINERS_REUSE_ENABLE, withReuse, forkCount, a JUnit parallel key, 'port is already allocated', a start count of six for the anchor's verify"
  bash "$H/stale10.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme10.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done   # no case inside $( ): bash 3.2 misparses it
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets10.py) over the same files"; python3 -I -B "$H/secrets10.py" $fl 2>&1; echo "  secrets10 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk10.py" "$U" > "$P/chk.txt" 2>&1; echo "chk10 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
