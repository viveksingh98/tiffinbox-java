#!/bin/bash
# c11-unit22/receipts.sh — Course 11 unit 22 "Test Data: Builders and the Shared-Fixture Problem": the unit's runs of record (bash 3.2 and 5.x).
#   bash c11-unit22/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, patch, openssl, lsof; no container, no network, no pull - Docker is pointed at no socket in every run.)
# An ANCHOR-CHANGE unit, test code only: before = ../c11-unit18/after (no copy kept here); after/ = before + harness/edit/apply22.sh =
# ../c11-tiffinbox byte for byte: ONE new file tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerBuilder.java (a test-data builder) and
# CustomerFieldsTest.java rewritten (its three list tests make, assert on and remove two customers of their own). Everything else is a LABELLED
# harness on a scratch copy: harness/witness (package harness22, outside com.tiffinbox) and harness/plants/plant22.sh (each line it adds says
# "ev22 PLANT" or "ev22 NEAR MISS").
# Captures (.r-<name>.out, md5 in receipts.md5): tree · p0 (P0 before / after, census, J1) · seeds (the order record's first red seed and first
# green seed, once each on before/ and once each on after/ - ORCHESTRATOR RULINGS 9-10: the seeds are read off the hashed record, never typed,
# never found by shuffling) · witness (rows, contexts and
# writer classes on before/ and after/; the fields test's list at its turn, two feed-before-fields green seeds) · census · plants (the seed plants
# and the exercise's near misses: a separate RECORDED part, harness/plants-record.txt, hashed here, NOT re-run) · exercise · order (the N = 30
# alternated batch: a separate RECORDED part, harness/order-record.txt, hashed here, NOT re-run) · b1 (S11.5's batch: a RECORDED part,
# harness/b1full-record.txt, hashed here, NOT re-run) · stale · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder. No container is started.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u22.XXXXXX); export P; H="$U/harness"; export H
. "$H/lib22.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22310-22319 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u22\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard22.sh" > /dev/null || { bash "$H/guard22.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard22.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run" "$P/xml"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cpt() { cp -c -R "$1" "$P/$2" 2>/dev/null || cp -R "$1" "$P/$2"; find "$P/$2" -maxdepth 2 -type d -name target -exec rm -rf {} +; }
B4=../c11-unit18/after
cpt $B4 before; cpt after after; cpt $B4 wb; cpt after wa
bash "$H/plants/plant22.sh" witness "$P/wb" > /dev/null; bash "$H/plants/plant22.sh" witness "$P/wa" > /dev/null
REC="$H/order-record.txt"
# the seeds: the FIRST red and the FIRST green run of the record's before/ side, read off the record (never typed)
RS=$(/usr/bin/grep -E '^ob-[0-9]+ .* RED ' "$REC" | head -1 | /usr/bin/grep -oE 'seed [0-9]+' | cut -d' ' -f2)
GS=$(/usr/bin/grep -E '^ob-[0-9]+ .* green ' "$REC" | head -1 | /usr/bin/grep -oE 'seed [0-9]+' | cut -d' ' -f2)
# ruling 6: the two EV22a runs green although the feed test ran before the fields test (named in EV22a-NOTE; witnessed here)
W1=8107334545194291; W2=8107344293076333
RO=-Dsurefire.runOrder=random; NF="-DfailIfNoTests=false -Dmaven.test.failure.ignore=true"
PARTS="tree p0 seeds witness census plants exercise order b1 stale scan chk"
SRC=tiffinbox-web/src/test/java/com/tiffinbox/web; BLD=$SRC/CustomerBuilder.java; FLD=$SRC/CustomerFieldsTest.java
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
mkdir -p "$P/dd"; ln -s "$U/$B4" "$P/dd/before"; ln -s "$U/after" "$P/dd/after"
dd() { (cd "$P/dd" && diff -ruN --exclude=target before after | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/'); }
blob() { git hash-object "$1" 2>/dev/null | cut -c1-12; }
{ echo "before = ../c11-unit18/after (no copy kept here: $(ls -d before 2>/dev/null | wc -l | tr -d ' ') before/ folder)"
  echo "git tree ids at HEAD: HEAD:c11-unit18/after $(git rev-parse HEAD:c11-unit18/after 2>/dev/null)"
  echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit18/after $(tree_md5 $B4) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before -> after/ (diff -ruN, header dates cut, counted here):"
  echo "  the same bytes as harness/edit/u22-edit-set.diff: $(dd | cmp -s - "$H/edit/u22-edit-set.diff" && echo yes || echo no)"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · every added line: $(dd | /usr/bin/grep -E '^\+' | /usr/bin/grep -cvE '^\+\+\+ ') · every removed line: $(dd | /usr/bin/grep -E '^-' | /usr/bin/grep -cvE '^--- ') · new files: $(dd | /usr/bin/grep -c '^@@ -0,0 ')"
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml') · the files: $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "  file md5: CustomerBuilder.java $(md5 -q after/$BLD) · CustomerFieldsTest.java $(md5 -q after/$FLD)"
  printf "  untouched (git blob id, first 12, before = after):"
  for f in tiffinbox-web/src/test/java/com/tiffinbox/web/FeedTest.java tiffinbox-web/src/test/java/com/tiffinbox/web/UsersTableTest.java tiffinbox-web/src/test/java/com/tiffinbox/web/TiffinBoxSpringTest.java tiffinbox-core/src/main/resources/db/migration/V2__seed.sql tiffinbox-core/src/main/resources/db/migration/V8__app_user.sql tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxApp.java tiffinbox-web/src/test/resources/META-INF/spring.factories; do
    n=$(basename $f); printf " %s %s = %s ·" "$n" "$(blob $B4/$f)" "$(blob after/$f)"; done; echo
  echo "  CustomerBuilder.java (after/): Spring stereotype / configuration annotation lines: $(/usr/bin/grep -cE '^[[:space:]]*@(Component|Service|Repository|Controller|RestController|Configuration|TestConfiguration|Bean)\b' after/$BLD) · package $(sed -n 's/^package \(.*\);$/\1/p' after/$BLD) · test sources only: $(ls after/tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerBuilder.java 2>/dev/null | wc -l | tr -d ' ') under src/main · the dated Javadoc 'Course 11, unit 22 (2026-12-15)' $(/usr/bin/grep -c 'Course 11, unit 22 (2026-12-15)' after/$BLD)"
  cpt after pc; bash "$H/plants/plant22.sh" component "$P/pc" > /dev/null
  echo "  S11.39 plant (@Component put on the builder, a scratch copy): Spring stereotype / configuration annotation lines: $(/usr/bin/grep -cE '^[[:space:]]*@(Component|Service|Repository|Controller|RestController|Configuration|TestConfiguration|Bean)\b|^@org\.springframework\.stereotype\.' "$P/pc/$BLD") (the check can fail)"
  echo "  CustomerFieldsTest.java: annotation lines before its class, before -> after: $(awk '/^(public )?(final )?class /{exit} /^@/{printf "%s ", $1}' $B4/$FLD)-> $(awk '/^(public )?(final )?class /{exit} /^@/{printf "%s ", $1}' after/$FLD)· @Test methods $(/usr/bin/grep -c '@Test' $B4/$FLD) -> $(/usr/bin/grep -c '@Test' after/$FLD) · @Test in CustomerBuilder.java $(/usr/bin/grep -c '@Test' after/$BLD) · the dated Javadoc 'Course 11, unit 22 (2026-12-15)' $(/usr/bin/grep -c 'Course 11, unit 22 (2026-12-15)' after/$FLD)"
  echo "  the seed's four names asserted in CustomerFieldsTest.java, before -> after: $(/usr/bin/grep -cE '"Meera|Meera\\"' $B4/$FLD) -> $(/usr/bin/grep -cE '"Meera|Meera\\"' after/$FLD) lines naming Meera · its own rows: aCustomer() calls $(/usr/bin/grep -c 'aCustomer()' after/$FLD), repository.add calls $(/usr/bin/grep -c 'repository.add(' after/$FLD), the @AfterEach that removes them $(/usr/bin/grep -c '@AfterEach' after/$FLD)"
  echo "  lesson 34 in the edit set's own comments: a refused sentence (order no longer / does not matter, in any order, order-independent) $(cat after/$BLD after/$FLD | /usr/bin/grep -ciE 'order (no longer|does not|doesn.t) matter|in any order|order-independent') · 'still shared' lines $(cat after/$BLD after/$FLD | /usr/bin/grep -ciE 'still shared|is still shared') · 'still be stale' lines $(cat after/$BLD after/$FLD | /usr/bin/grep -ci 'still be stale')"
  cpt $B4 apply
  echo "  harness/edit/apply22.sh on a fresh copy of ../c11-unit18/after: $(bash "$H/edit/apply22.sh" "$P/apply" 2>&1) · the result = after/ byte for byte: $(diff -r --exclude=target "$P/apply" after > /dev/null 2>&1 && echo yes || echo no) · applied a second time: $(bash "$H/edit/apply22.sh" "$P/apply" > /dev/null 2>&1 && echo applied || echo refused)"
  echo "S11.39 harness sources declaring package com.tiffinbox or below: $(cat "$H"/witness/*.java | /usr/bin/grep -cE '^package com\.tiffinbox') · harness22 package lines $(cat "$H"/witness/*.java | /usr/bin/grep -cx 'package harness22;') of $(ls "$H"/witness/*.java | wc -l | tr -d ' ') files"
  echo "harness files under after/ and ../c11-tiffinbox (harness22/, 'ev22 PLANT', 'ev22 NEAR MISS'): $(find after ../c11-tiffinbox -path '*/harness22*' | wc -l | tr -d ' ') folders · $(/usr/bin/grep -rlE 'ev22 (PLANT|NEAR MISS)' after ../c11-tiffinbox 2>/dev/null | wc -l | tr -d ' ') files"
  echo "the LABELLED witness copies vs their trees: wb vs ../c11-unit18/after $(diff -rq --exclude=target $B4 "$P/wb" | sed -E "s#$P/wb/?##; s#\.\./c11-unit18/after/?##" | LC_ALL=C sort | paste -sd'|' -) · wa vs after/ $(diff -rq --exclude=target after "$P/wa" | sed -E "s#$P/wa/?##; s#after/?##" | LC_ALL=C sort | paste -sd'|' -)"
  echo "a unit 19, 20 or 21 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt exercise/*.sh 2>/dev/null | /usr/bin/grep -cE 'c11-unit(19|2[01])')"
  echo "dur11 (testing-spring-apps/_builders/dur11.py, read-only) over the edit set: comment lines with a duration word $(python3 -I -B "$H/dur22.py" comments after/$BLD after/$FLD) · code lines (identifiers included) $(python3 -I -B "$H/dur22.py" code after/$BLD after/$FLD)"
} > "$P/tree.txt" 2>&1; mask < "$P/tree.txt" > "$P/tree.m"; shape < "$P/tree.m" >> "$P/tree.m"; pub "$P/tree.m" tree; log tree end
# ---- p0 + seeds + witness: three lanes in parallel (each lane sequential on its own trees)
log p0 start
laneA() { m22 before p0-before clean package > /dev/null; xmlsave p0-before before
  for b in 2 3; do m22 before j1-before-$b clean package -DskipTests > /dev/null; md5 -q "$P/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" > "$P/logs/j1-before-$b.jar" 2>/dev/null; done
  m22 before red-b-1 test $NF $RO -Dsurefire.runOrder.random.seed=$RS > /dev/null; xmlsave red-b-1 before
  m22 before green-b-1 test $NF $RO -Dsurefire.runOrder.random.seed=$GS > /dev/null; xmlsave green-b-1 before; }
laneB() { m22 after p0-after clean package > /dev/null; xmlsave p0-after after
  for b in 2 3; do m22 after j1-after-$b clean package -DskipTests > /dev/null; md5 -q "$P/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" > "$P/logs/j1-after-$b.jar" 2>/dev/null; done
  m22 after red-a-1 test $NF $RO -Dsurefire.runOrder.random.seed=$RS > /dev/null; xmlsave red-a-1 after
  m22 after green-a-1 test $NF $RO -Dsurefire.runOrder.random.seed=$GS > /dev/null; xmlsave green-a-1 after; }
laneC() { m22 wb wit-b test $NF > /dev/null; xmlsave wit-b wb; m22 wa wit-a test $NF > /dev/null; xmlsave wit-a wa
  m22 wb wit-s1 test $NF $RO -Dsurefire.runOrder.random.seed=$W1 > /dev/null; xmlsave wit-s1 wb; m22 wb wit-s2 test $NF $RO -Dsurefire.runOrder.random.seed=$W2 > /dev/null; xmlsave wit-s2 wb; }
laneA & laneB & laneC & wait
pk() { local n=$1 t=$2; echo "$n: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/$n.log") · $(python3 -I -B "$H/rows22.py" "$P/xml/$n" total) · census '$(/usr/bin/grep -oE 'context cache: [0-9]+ contexts loaded' "$P/logs/$n.log" | tail -1)' · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/$n.log") · Surefire reports for CustomerBuilder $(ls "$P/xml/$n" | /usr/bin/grep -c CustomerBuilder)"
  /usr/bin/grep -qE '^\[INFO\] BUILD SUCCESS' "$P/logs/$n.log" && echo "$n: BUILD SUCCESS" || echo "$n: BUILD NOT SUCCESS"
  [ -f "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo "$n: jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 2>/dev/null)" || echo "$n: NO jar"; }
{ echo "EXPECT p0-before (printed before the run): maven 0 · classes 55 · tests 197 (unit 18's after, READ) · 0 F / 0 E · census 16 · jar"
  echo "EXPECT p0-after: maven 0 · classes 55 · tests 197 (the builder holds no @Test: Surefire writes no report for it, so the class count does not move; the fields test keeps its 5 tests) · 0 F / 0 E · census 16 -> 16 (the fields test keeps the shared @TiffinBoxSpringTest key: 17 would mean a new context) · jar md5 = p0-before's"
  pk p0-before before; pk p0-after after
  echo "J1 — the jar (test sources never enter it): before / after built twice more each (clean package -DskipTests)"
  for t in before after; do for b in 2 3; do echo "J1 $t build $b: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/j1-$t-$b.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/j1-$t-$b.log") · jar md5 $(cat "$P/logs/j1-$t-$b.jar" 2>/dev/null || echo none)"; done; done
} > "$P/p0.txt" 2>&1
b=$(/usr/bin/grep -oE "^p0-before: .*census 'context cache: [0-9]+" "$P/p0.txt" | /usr/bin/grep -oE '[0-9]+$'); a=$(/usr/bin/grep -oE "^p0-after: .*census 'context cache: [0-9]+" "$P/p0.txt" | /usr/bin/grep -oE '[0-9]+$')
echo "CENSUS contexts before ${b:-none} -> after ${a:-none} (+$(( ${a:-0} - ${b:-0} ))): the fields test on the shared key, the builder no context" >> "$P/p0.txt"
echo "JAR md5 distinct values over the six builds (p0 + J1, before and after): $( { /usr/bin/grep -oE '^p0-(before|after): jar md5 [0-9a-f]+' "$P/p0.txt" | awk '{print $NF}'; /usr/bin/grep -oE '^J1 .* jar md5 [0-9a-f]+' "$P/p0.txt" | awk '{print $NF}'; } | sort -u | wc -l | tr -d ' ') of $( { /usr/bin/grep -oE '^p0-(before|after): jar md5 [0-9a-f]+' "$P/p0.txt"; /usr/bin/grep -oE '^J1 .* jar md5 [0-9a-f]+' "$P/p0.txt"; } | wc -l | tr -d ' ') builds" >> "$P/p0.txt"
shape < "$P/p0.txt" > "$P/p0.shape"; cat "$P/p0.shape" >> "$P/p0.txt"; pub "$P/p0.txt" p0; log p0 end
# ---- seeds: the record's first red seed and first green seed, once each on before/ and on after/ (rulings 9-10)
log seeds start
{ echo "SEEDS read off harness/order-record.txt (md5 $(md5 -q "$REC" 2>/dev/null || echo MISSING)): the first before/ run marked RED -> seed $RS · the first before/ run marked green -> seed $GS"
  echo "EXPECT: seed $RS red on before/ (the fields test's three list tests, the feed test before the fields test), green on after/ in the same class order; seed $GS green on before/ and on after/ (the GREEN control)"
  for n in red-b-1 red-a-1 green-b-1 green-a-1; do runline $n | mask; python3 -I -B "$H/rows22.py" "$P/xml/$n" assert | awk 'NF' | mask | sed "s/^/  [$n] /"; done
} > "$P/seeds.txt" 2>&1; shape < "$P/seeds.txt" > "$P/seeds.shape"; cat "$P/seeds.shape" >> "$P/seeds.txt"; pub "$P/seeds.txt" seeds; log seeds end
# ---- witness (ruling 2: the writer count is the witness's; ruling 6: the two feed-before-fields greens)
SR=$(/usr/bin/grep -c "^INSERT INTO customer " "$B4"/tiffinbox-core/src/main/resources/db/migration/V2__seed.sql)
{ echo "the seed's customer rows (INSERT INTO customer lines in V2__seed.sql): $SR · the witness: harness/witness/FixtureWitness.java (package harness22), registered in the copy's test spring.factories (no context key changes)"
  for n in wit-b wit-a wit-s1 wit-s2; do runline $n | mask; python3 -I -B "$H/witness22.py" "$P/logs/$n.log" $SR | mask | sed "s/^/  [$n] /"; done
  r6=""; for n in wit-s1 wit-s2; do l=$(runline $n | head -1); a=$(python3 -I -B "$H/witness22.py" "$P/logs/$n.log" $SR | /usr/bin/grep '^AT ')
    if echo "$l" | /usr/bin/grep -q ' · F 0 · E 0 · .*: the feed test before the fields test · ' && echo "$a" | /usr/bin/grep -qE 'Kavya rows [1-9].*cached list: [0-9]+ names, Kavya in it: no'; then
      r6="$r6$n explained by the witness (green, the feed test before the fields test, Kavya in the table, the fields test's context's list cached without her: read before her commit); "
    else r6="$r6$n not explained by the witness; "; fi; done
  echo "RULING6 $r6"
  echo "the witness's line count vs the classes run: $(for n in wit-b wit-a; do printf '%s %s of %s · ' $n "$(/usr/bin/grep -c 'FIXTURE22 ' "$P/logs/$n.log")" "$(wc -l < "$P/logs/$n.order" | tr -d ' ')"; done)classes without a FIXTURE22 line (before/, wit-b): $(for c in $(sed 's/.*\.//' "$P/logs/wit-b.order"); do /usr/bin/grep -q "FIXTURE22 $c |" "$P/logs/wit-b.log" || printf '%s ' $c; done)"
} > "$P/witness.txt" 2>&1; shape < "$P/witness.txt" > "$P/witness.shape"; cat "$P/witness.shape" >> "$P/witness.txt"; pub "$P/witness.txt" witness; log witness end
# ---- census: builders, object mothers, @Sql users, tests reading the seed's names (grep -F over the test sources, before / after)
{ echo "the command: grep -rlF -e <T> <tree>/*/src/test (files), before = ../c11-unit18/after, after = after/"
  for T in 'Builder aCustomer' 'class CustomerBuilder' 'ObjectMother' '@Sql' 'seedFirst' 'DirtiesContext' 'runOrder'; do
    echo "'$T': before files $(/usr/bin/grep -rlF -e "$T" $B4/*/src/test 2>/dev/null | wc -l | tr -d ' ') · after files $(/usr/bin/grep -rlF -e "$T" after/*/src/test 2>/dev/null | wc -l | tr -d ' ')"; done
  echo "'@Sql' files (after/): $(/usr/bin/grep -rlF -e '@Sql' after/*/src/test 2>/dev/null | sed 's#.*/##' | LC_ALL=C sort | paste -sd' ' -)"
  echo "a surefire runOrder in any anchor pom.xml (before / after): $(/usr/bin/grep -lF 'runOrder' $B4/pom.xml $B4/*/pom.xml 2>/dev/null | wc -l | tr -d ' ') / $(/usr/bin/grep -lF 'runOrder' after/pom.xml after/*/pom.xml 2>/dev/null | wc -l | tr -d ' ')"
} > "$P/census.txt" 2>&1; pub "$P/census.txt" census
# ---- plants: a RECORDED part (this lane's runs, x3 each), hashed here, NOT re-run
{ echo "PLANTS and NEAR MISSES - a separate RECORDED part (harness/plants-record.txt, written by EV22b from its own runs, x3 each, ruling 5), NOT re-run by this script"
  echo "record harness/plants-record.txt md5 $(md5 -q "$H/plants-record.txt" 2>/dev/null || echo MISSING) · run lines $(/usr/bin/grep -cE '^[a-z]+-[0-9]: maven exit' "$H/plants-record.txt" 2>/dev/null)"
  cat "$H/plants-record.txt" 2>/dev/null
} > "$P/plants.txt" 2>&1; pub "$P/plants.txt" plants
# ---- exercise: exercise/check.sh reads each answer's two lines (its result, its other line) from .r-seeds.out and .r-plants.out
{ echo "EXERCISE — \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "dur11 over QUESTION / SOLUTION: $(python3 -I -B "$H/dur22.py" text exercise/QUESTION.txt exercise/SOLUTION.txt)"
  for a in broken solution near-miss-dirties-context near-miss-order near-miss-rerun near-miss-filter; do bash exercise/check.sh $a "$U"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- order: the N = 30 alternated batch, recorded once as harness/order-record.txt, hashed here, not re-run
{ echo "ORDER BATCH (ruling 3) - a separate RECORDED part (unit 17's b1full-record form), NOT re-run by this script"
  echo "record harness/order-record.txt md5 $(md5 -q "$REC" 2>/dev/null || echo MISSING) · pre-registration harness/order-prereg.txt md5 $(md5 -q "$H/order-prereg.txt" 2>/dev/null || echo MISSING) · filed $(cat "$H/order-prereg.filed" 2>/dev/null)"
  echo "addendum harness/order-prereg-addendum.txt md5 $(md5 -q "$H/order-prereg-addendum.txt" 2>/dev/null || echo MISSING) · filed $(cat "$H/order-prereg-addendum.filed" 2>/dev/null)"
  echo "run lines: before $(/usr/bin/grep -cE '^ob-[0-9]+ ' "$REC") · after $(/usr/bin/grep -cE '^oa-[0-9]+ ' "$REC") · excluded $(/usr/bin/grep -c '^EXCLUDED ' "$REC")"
  /usr/bin/grep -E '^(o[ab]-[0-9]+ |EXCLUDED |TALLY|TWO-BY-TWO|BOUND|FISHER|REDS|DOES-NOT-RUN|RUNS)' "$REC"
  echo "re-derived here from the run lines: before red $(/usr/bin/grep -cE '^ob-[0-9]+ .* RED ' "$REC") of $(/usr/bin/grep -cE '^ob-[0-9]+ ' "$REC") · after red $(/usr/bin/grep -cE '^oa-[0-9]+ .* RED ' "$REC") of $(/usr/bin/grep -cE '^oa-[0-9]+ ' "$REC") · before red with the feed test before the fields test $(/usr/bin/grep -cE '^ob-[0-9]+ .* feed-before-fields RED ' "$REC") · before red with the fields test first $(/usr/bin/grep -cE '^ob-[0-9]+ .* fields-before-feed RED ' "$REC")"
  echo "the record's 'does not run' part: md5 $(sed -n '/^DOES-NOT-RUN/p' "$REC" | md5 -q)"
} > "$P/order.txt" 2>&1; pub "$P/order.txt" order
# ---- b1: S11.5's batch for this anchor change (ruling 11), recorded once as harness/b1full-record.txt, hashed here, not re-run
{ echo "B1 (S11.5, full scope: the fields test + every class it shares the @TiffinBoxSpringTest context with, N = 30, package runner, pre-registered) - a separate recorded part (unit 18's form), NOT re-run by this script"
  echo "record harness/b1full-record.txt md5 $(md5 -q "$H/b1full-record.txt" 2>/dev/null || echo MISSING) · runs listed $(/usr/bin/grep -c '^b1full run ' "$H/b1full-record.txt" 2>/dev/null)"
  /usr/bin/grep -E '^(# |EXPECT|B1FULL tally)' "$H/b1full-record.txt" 2>/dev/null
  echo "runs green with 22 classes, the fields test's 5 tests and 1 context: $(/usr/bin/grep -cE '^b1full run [0-9]+: green · maven 0 · classes 22 · tests [0-9]+ · F 0 · E 0 · the fields test tests 5 red 0 · context cache: 1 contexts loaded · Downloading from 0$' "$H/b1full-record.txt" 2>/dev/null)"
} > "$P/b1.txt" 2>&1; pub "$P/b1.txt" b1
# ---- stale readers
{ bash "$H/stale22.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme22.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl after/$BLD after/$FLD 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the password-field gate (harness/secrets22.py) over the same files"; python3 -I -B "$H/secrets22.py" $fl after/$BLD after/$FLD 2>&1; echo "  secrets22 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk22.py" "$U" > "$P/chk.txt" 2>&1; echo "chk22 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard22.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
