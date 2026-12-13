#!/bin/bash
# c11-unit14/receipts.sh — Course 11 unit 14 "The Persistence Layer": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit14/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, patch, openssl, lsof; Docker on OrbStack with postgres:18-alpine present locally (E14-C only); no network, no image pull.)
# An ANCHOR-CHANGE unit, test code only: before = ../c11-unit08/after (units 10-13 are harness units and keep no after/; no copy kept here);
# after/ = before + harness/edit/apply14.sh = ../c11-tiffinbox byte for byte: ONE new file, tiffinbox-web/src/test/java/com/tiffinbox/web/
# CustomerQueryCountTest.java (the N+1 guard on the suite's shared full context, @TiffinBoxSpringTest + @Transactional; a test class, not a
# @Configuration / @Component - S11.39). Everything else (E14-R/F/N/S/C, the planted N+1, RANDOM_PORT, PostgreSQL, the exercise answers) is a
# LABELLED harness in a scratch copy: harness/ev14h (package ev14h, outside com.tiffinbox) and harness/web/Ev14hPortTxTest.java, the ONE
# harness class that sits in com.tiffinbox.web because it needs the package-private SignedIn / TestUsers (a test class, no @Configuration /
# @Component; the run prints how many Ev14h* beans the app's context holds: 0). The exercise answers go in as package ev14x.<answer>.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · p0 (P0 before / after / plant, the guard alone, the restore plant, J1) · harness (H2:
# E14-R/F/N/P/S/C) · pg (E14-C on PostgreSQL, EVENTS by the run's own session id) · exercise · stale · b1 (S11.5's full-scope batch: a separate
# recorded part, harness/b1full-record.txt, hashed here, NOT re-run by this script - unit 07's form) · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path), removes this run's containers by its OWN Testcontainers
# session ids, and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u14.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"; export DK
. "$H/lib14.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22230-22239 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1
  for id in $(sort -u "$P/sessions.txt" 2>/dev/null | /usr/bin/grep -E '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'); do
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u14\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard14.sh" > /dev/null || { bash "$H/guard14.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard14.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run/secrets"; chmod 700 "$P/run"; : > "$P/sessions.txt"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
for t in before after; do s=after; [ $t = before ] && s=../c11-unit08/after
  cp -c -R "$s" "$P/$t" 2>/dev/null || cp -R "$s" "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
GUARDF=tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerQueryCountTest.java
REPOF=tiffinbox-core/src/main/java/com/tiffinbox/CustomerEntityRepository.java
# the plant (S11: a check that CAN fail): the entity graph on findAllByOrderByNameAsc removed (src/main, scratch only)
cp -c -R "$P/after" "$P/plant" 2>/dev/null || cp -R "$P/after" "$P/plant"
perl -0pi -e 's/\@EntityGraph\(attributePaths = "pauses"\)\n(\s*List<CustomerEntity> findAllByOrderByNameAsc\(\);)/\/\/ ev14 PLANT: entity graph removed\n$1/' "$P/plant/$REPOF"
# the restore plant: the guard's finally without stats.setStatisticsEnabled(wasOn) (statistics left ON after the guard)
cp -c -R "$P/after" "$P/rp" 2>/dev/null || cp -R "$P/after" "$P/rp"
perl -pi -e 's/^(\s*)stats\.setStatisticsEnabled\(wasOn\);$/$1\/\/ ev14 PLANT: the restore removed/' "$P/rp/$GUARDF"
# the LABELLED copy h: after/ + harness/ev14h + harness/web/Ev14hPortTxTest (com.tiffinbox.web) + the exercise answers as ev14x.<answer>
cp -c -R "$P/after" "$P/h" 2>/dev/null || cp -R "$P/after" "$P/h"; TJ="$P/h/tiffinbox-web/src/test/java"
mkdir -p "$TJ/ev14h"; cp "$H"/ev14h/*.java "$TJ/ev14h/"; cp "$H/web/Ev14hPortTxTest.java" "$TJ/com/tiffinbox/web/"
EXA=". solution also-solved-save-and-flush near-miss-flush-outside near-miss-save-and-flush-hibernate-type near-miss-clear-in-the-assertion near-miss-clear-no-flush"
for a in $EXA; do [ $a = . ] && k=broken || k=$(echo $a | tr -d '.-'); mkdir -p "$TJ/ev14x/$k"
  sed "s/^package ev14x;$/package ev14x.$k;/" "exercise/$a/CustomerRenameTest.java" > "$TJ/ev14x/$k/CustomerRenameTest.java"; done
PARTS="tree p0 harness pg exercise stale b1 scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
mkdir -p "$P/dd"; ln -s "$U/../c11-unit08/after" "$P/dd/before"; ln -s "$U/after" "$P/dd/after"
dd() { (cd "$P/dd" && diff -ruN --exclude=target before after | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/'); }
A="after/$GUARDF"
HSRC() { cat "$H"/ev14h/*.java "$H"/web/*.java exercise/CustomerRenameTest.java exercise/*/CustomerRenameTest.java; }
{ echo "before = ../c11-unit08/after (no copy kept here: $(ls -d before 2>/dev/null | wc -l | tr -d ' ') before/ folder; c11-unit10..13/after present: $(ls -d ../c11-unit1[0-3]/after 2>/dev/null | wc -l | tr -d ' '))"
  echo "git tree ids at HEAD: HEAD:c11-unit08/after $(git rev-parse HEAD:c11-unit08/after 2>/dev/null)"
  echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit08/after $(tree_md5 ../c11-unit08/after) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before -> after/ (diff -ruN, header dates cut, counted here):"
  echo "  the same bytes as harness/edit/u14-edit-set.diff: $(dd | cmp -s - "$H/edit/u14-edit-set.diff" && echo yes || echo no)"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^@@ -0,0 ')"
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml') · the new file: $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##')"
  echo "  the guard class (after/): md5 $(md5 -q "$A") · annotation lines before 'class CustomerQueryCountTest': $(awk '/^class CustomerQueryCountTest/{exit} /^@/{printf "%s ", $0}' "$A")· @Configuration / @TestConfiguration / @Component lines: $(/usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component' "$A") · the dated Javadoc 'Course 11, unit 14 (2026-12-13)' $(/usr/bin/grep -c 'Course 11, unit 14 (2026-12-13)' "$A") · assertions: the restore $(/usr/bin/grep -c 'as("Hibernate statistics put back as found").isEqualTo(wasOn)' "$A") · prepareStatementCount 1 $(/usr/bin/grep -c 'assertThat(prepared).isEqualTo(1L)' "$A")"
  cp -c -R ../c11-unit08/after "$P/apply" 2>/dev/null || cp -R ../c11-unit08/after "$P/apply"; find "$P/apply" -maxdepth 2 -type d -name target -exec rm -rf {} +
  echo "  harness/edit/apply14.sh on a fresh copy of ../c11-unit08/after: $(bash "$H/edit/apply14.sh" "$P/apply" 2>&1) · the result = after/ byte for byte: $(diff -r --exclude=target "$P/apply" after > /dev/null 2>&1 && echo yes || echo no) · applied a second time: $(bash "$H/edit/apply14.sh" "$P/apply" > /dev/null 2>&1 && echo applied || echo refused)"
  echo "S11.39 harness / exercise sources declaring package com.tiffinbox or below: $(HSRC | /usr/bin/grep -cE '^package com\.tiffinbox') (labelled: $(/usr/bin/grep -lE '^package com\.tiffinbox' "$H"/web/*.java "$H"/ev14h/*.java exercise/CustomerRenameTest.java exercise/*/CustomerRenameTest.java 2>/dev/null | sed "s#^$U/##" | paste -sd' ' -)) · configuration or component annotation lines in them (@Configuration, @TestConfiguration, @Component): $(HSRC | /usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component')"
  echo "harness package lines 'package ev14h;': $(cat "$H"/ev14h/*.java | /usr/bin/grep -cx 'package ev14h;') of $(ls "$H"/ev14h/*.java | wc -l | tr -d ' ') files · exercise files 'package ev14x;': $(cat exercise/CustomerRenameTest.java exercise/*/CustomerRenameTest.java | /usr/bin/grep -cx 'package ev14x;') of $(ls exercise/CustomerRenameTest.java exercise/*/CustomerRenameTest.java | wc -l | tr -d ' ')"
  echo "harness files under after/ and ../c11-tiffinbox (ev14h/, ev14x/, Ev14h*): $(find after ../c11-tiffinbox -path '*/ev14h*' -o -path '*/ev14x*' -o -name 'Ev14h*' | wc -l | tr -d ' ')"
  echo "the LABELLED copy h vs after/: $(diff -rq --exclude=target after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target after "$P/h" | sed -E "s#$P/h/##; s#after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "the plant copy vs after/ (src/main, the entity graph): $(diff -r --exclude=target after "$P/plant" | /usr/bin/grep -E '^[<>]' | sed 's/^/  /' | paste -sd'|' -)"
  echo "the restore-plant copy vs after/: $(diff -r --exclude=target after "$P/rp" | /usr/bin/grep -E '^[<>]' | paste -sd'|' -)"
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- p0: the guard in the DEFAULT execution (clean package, Docker REACHABLE), its plant, the guard alone, the restore plant, J1
log p0 start
win() { local lab=$1 s=$2 u=$(( $3 + 3 )); while [ "$(date +%s)" -le "$u" ]; do sleep 1; done
  local n=$($DK events --since "$s" --until "$u" --filter type=container --filter label=org.testcontainers=true --format x | wc -l | tr -d ' ')
  echo "EVENTS $lab (Testcontainers-labelled container events in the run's window, any session): lines $n · image pull events $($DK events --since "$s" --until "$u" --filter type=image --filter event=pull --format x | wc -l | tr -d ' ')"; }
pkg() { local lab=$1 t=$2; local s=$(( $(date +%s) - 1 )); m14 $t $lab on clean package -DargLine="-Duser.language=en -Duser.country=US"; local u=$(date +%s)
  xmlsave $lab $t; python3 -I -B "$H/sum14.py" "$P/xml/$lab" $lab "$P/logs/$lab.log" | p0mask; win $lab $s $u
  [ -f "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo "$lab: jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" || echo "$lab: NO jar"; }
alone() { local lab=$1 t=$2; m14 $t $lab off clean test -Dtest=CustomerQueryCountTest -Dsurefire.failIfNoSpecifiedTests=false -DargLine="-Duser.language=en -Duser.country=US"
  xmlsave $lab $t; python3 -I -B "$H/sum14.py" "$P/xml/$lab" $lab "$P/logs/$lab.log" | /usr/bin/grep -v ': census' | p0mask; }
{ echo "Docker reachable for P0: $($DK version --format 'server {{.Server.Version}}' 2>&1 | /usr/bin/grep -c '^server ') (1 = yes)"
  echo "EXPECT p0-before (printed before the run): maven 0 · 51 classes · 192 tests · 0 F / 0 E · census 15 · events 0 · jar"; pkg p0-before before
  echo "EXPECT p0-after: maven 0 · 52 classes · 193 tests · 0 F / 0 E · census 15 (16 = the +0 claim DEAD) · guard prepareStatementCount 1 · events 0 · jar md5 = p0-before's"; pkg p0-after after
  echo "EXPECT p0-plant: the guard RED 'expected: 1L but was: <customers + 1>L', the only failure · maven 1 · census 15 · events 0 · no jar"; pkg p0-plant plant
  pl=$(/usr/bin/grep -oE '^U14 GUARD findAllByOrderByNameAsc · customers [0-9]+' "$P/logs/p0-plant.log" | awk '{print $NF}'); was=$(python3 -I -B "$H/sum14.py" "$P/xml/p0-plant" p0-plant "$P/logs/p0-plant.log" | /usr/bin/grep -oE 'expected: 1L but was: [0-9]+L' | head -1 | /usr/bin/grep -oE '[0-9]+L$' | tr -d L)
  echo "p0-plant: the red's 'but was' = the same run's guard customers + 1 (one statement for the customers, one per customer for her pauses): $([ -n "$pl" ] && [ -n "$was" ] && [ "$was" = $((pl + 1)) ] && echo yes || echo no) · the red's prepareStatementCount = the same run's guard line's: $(/usr/bin/grep -q "prepareStatementCount $was " "$P/logs/p0-plant.log" && echo yes || echo no)"
  echo "EXPECT p0-alone: the guard ALONE (Surefire default-test, Docker off): 1 test green · prepareStatementCount 1 (its customer count differs from the package run's: order-dependent, never a fixed number)"; alone p0-alone after
  echo "EXPECT p0-restore: the restore removed: the guard alone RED '[Hibernate statistics put back as found] expected: false but was: true'"; alone p0-restore rp
  echo "J1 — the jar (test sources never enter it): before / after built twice more each (clean package -DskipTests, Docker off)"
  for t in before after; do for b in 2 3; do m14 $t j1-$t-$b off clean package -DskipTests > /dev/null; echo "J1 $t build $b: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/j1-$t-$b.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/j1-$t-$b.log") · jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 2>/dev/null || echo none)"; done; done
} > "$P/p0.txt" 2>&1; shape < "$P/p0.txt" > "$P/p0.shape"; cat "$P/p0.shape" >> "$P/p0.txt"; pub "$P/p0.txt" p0; log p0 end
# ---- harness (H2): E14-R/F/N/P/S/C + the exercise's taken run in ONE Surefire run; the exercise's free run after it
log harness start
m14 h hx-taken off test -Dtest='ev14h.Ev14DataTest,ev14h.Ev14SqlTest,ev14h.Ev14CounterTest,com.tiffinbox.web.Ev14hPortTxTest,ev14x/**' -Dsurefire.failIfNoSpecifiedTests=false -DargLine="-Duser.language=en -Duser.country=US"; xmlsave hx-taken h
m14 h hx-free off test -Dtest='ev14x/**' -Dsurefire.failIfNoSpecifiedTests=false -DargLine="-Duser.language=en -Duser.country=US -Dev14x.to=Nobody"; xmlsave hx-free h
{ echo "maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/hx-taken.log") (red methods on purpose: c2, f2, f3 and exercise answers; results read per method) · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/hx-taken.log")"
  echo "EXPECT (EV14a, printed before the lines): R 4 -> 5 -> 4 · F no flush green, flush ConstraintViolationException [23505-…], INSERT twin RED at save() DataIntegrityViolationException · N 5 -> 5, cleaned to 4 · P 201, row survives the rollback, cleaned, TomcatWebServer, 0 Ev14h beans · S [Sql Class] / [Sql Method] / [Sql Class, Sql Method] / [] · C H2 graph prepare 1 query 1, findAll+getPauses prepare 41 query 1, red 'expected: 1L but was: 41L'"
  /usr/bin/grep -E '^EV14(S|C|P)? ' "$P/logs/hx-taken.log" | mask | cut -c1-400
  echo "EV14F the database's own code in f2's message (read from the run, not typed): $(/usr/bin/grep -E '^EV14 f2RenameToATakenNameFlush RED ' "$P/logs/hx-taken.log" | /usr/bin/grep -oE '\[23505-[0-9]+\]' | sort -u | paste -sd' ' -) · the exception class: $(/usr/bin/grep -E '^EV14 f2RenameToATakenNameFlush RED ' "$P/logs/hx-taken.log" | awk '{print $4}' | sed 's/:$//' | sort -u)"
  python3 -I -B "$H/rows14.py" "$P/xml/hx-taken" ev14h. com.tiffinbox.web.Ev14h | mask
} > "$P/harness.txt" 2>&1; shape < "$P/harness.txt" > "$P/harness.shape"; cat "$P/harness.shape" >> "$P/harness.txt"; pub "$P/harness.txt" harness; log harness end
# ---- pg: E14-C on PostgreSQL (local image only, Ryuk off), EVENTS by the run's own session id, removed, counted
log pg start
{ v0=$($DK volume ls -q | wc -l | tr -d ' '); echo "volumes at start (this run's window): <v> (equal at the end: see below)"
  echo "EXPECT pg: PostgreSQL 18.x printed and asserted · p1 entity graph prepareStatementCount 1 · queryExecutionCount read · p2 planted RED 'expected: 1L but was: 41L' · 1 container by the session's events · 0 left · 0 pulls"
  s=$(( $(date +%s) - 1 )); m14 h pg on test -Dtest=ev14h.Ev14PgTest -Dsurefire.failIfNoSpecifiedTests=false -DargLine="-Duser.language=en -Duser.country=US"; u=$(( $(date +%s) + 3 )); xmlsave pg h
  while [ "$(date +%s)" -le "$u" ]; do sleep 1; done
  /usr/bin/grep -oE 'EV14PG session [0-9a-f-]{36}' "$P/logs/pg.log" | awk '{print $3}' | sort -u >> "$P/sessions.txt"
  echo "pg: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/pg.log") (p2 red on purpose) · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/pg.log") · sessions printed: $(sort -u "$P/sessions.txt" | wc -l | tr -d ' ')"
  for id in $(sort -u "$P/sessions.txt"); do
    $DK events --since $s --until $u --filter type=container --filter label=org.testcontainers.sessionId=$id --format '{{.Action}}|{{.Actor.Attributes.image}}' > "$P/ev-$id"
    echo "EVENTS pg session <sid> (shape uuid: $(echo $id | /usr/bin/grep -cE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')): create $(/usr/bin/grep -c '^create|' "$P/ev-$id") start $(/usr/bin/grep -c '^start|' "$P/ev-$id") die $(/usr/bin/grep -c '^die|' "$P/ev-$id") destroy $(/usr/bin/grep -c '^destroy|' "$P/ev-$id") · image $(awk -F'|' '$1=="create"{print $2}' "$P/ev-$id" | sort -u | sed -E 's/(@sha256:[0-9a-f]{12})[0-9a-f]+/\1…/')"
    echo "pg: kill events (run-varying with Ryuk off, never a capture number): see .r-pg.run"; echo "pg kill events $(/usr/bin/grep -c '^kill|' "$P/ev-$id")" > "$P/varying.txt"
    c=$($DK ps -aq --filter label=org.testcontainers.sessionId=$id); echo "pg: left by the session before removal: $(echo $c | wc -w | tr -d ' ')"; [ -n "$c" ] && $DK rm -fv $c > /dev/null
    echo "pg: docker ps -a by the session after: $($DK ps -aq --filter label=org.testcontainers.sessionId=$id | wc -l | tr -d ' ')"; done
  echo "pg: image pull events in the window $($DK events --since $s --until $u --filter type=image --filter event=pull --format x | wc -l | tr -d ' ') · volumes at the end = at the start: $([ "$($DK volume ls -q | wc -l | tr -d ' ')" = "$v0" ] && echo yes || echo no)"
  /usr/bin/grep -E '^EV14C ' "$P/logs/pg.log" | mask
  python3 -I -B "$H/rows14.py" "$P/xml/pg" ev14h. | mask
} > "$P/pg.txt" 2>&1; shape < "$P/pg.txt" > "$P/pg.shape"; cat "$P/pg.shape" >> "$P/pg.txt"; pub "$P/pg.txt" pg; [ -s "$P/varying.txt" ] && sed 's/^/run-varying (never in a capture): /' "$P/varying.txt" >> "$U/.r-pg.run"; log pg end
# ---- exercise
log exercise start
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(cmd5 exercise/$a/CustomerRenameTest.java)"; done)"
  echo "lines differing from the shipped test (diff, '>' lines): $(for a in $EXA; do [ $a = . ] && continue; printf '%s %s · ' $a "$(diff exercise/CustomerRenameTest.java exercise/$a/CustomerRenameTest.java | /usr/bin/grep -c '^>')"; done)"
  for r in taken free; do echo "exercise run [$r]: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/hx-$r.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/hx-$r.log") · answer classes in the XML $(ls "$P/xml/hx-$r"/TEST-ev14x.*.xml 2>/dev/null | wc -l | tr -d ' ')"; done
  python3 -I -B "$H/rows14.py" "$P/xml/hx-taken" ev14x. | sed 's/^ROW /[taken] /'
  python3 -I -B "$H/rows14.py" "$P/xml/hx-free" ev14x. | sed 's/^ROW /[free] /'
  mkdir -p "$P/exx"; ln -s "$P/xml/hx-taken" "$P/exx/taken"; ln -s "$P/xml/hx-free" "$P/exx/free"
  for a in $EXA; do EXXML="$P/exx" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ bash "$H/stale14.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- b1: S11.5's batch, full scope (ORCHESTRATOR RULING 1): recorded once as harness/b1full-record.txt, hashed here, not re-run
{ echo "B1 (S11.5, full scope: the guard + every class on its context key, N = 30, package runner, pre-registered) - a separate recorded part (unit 07's form), NOT re-run by this script"
  echo "record harness/b1full-record.txt md5 $(md5 -q "$H/b1full-record.txt" 2>/dev/null || echo MISSING) · runs listed $(/usr/bin/grep -c '^b1full run ' "$H/b1full-record.txt" 2>/dev/null)"
  /usr/bin/grep -E '^(EXPECT|B1FULL tally)' "$H/b1full-record.txt" 2>/dev/null | sed -E 's/ · machine time.*$//'
  echo "runs green with prepareStatementCount 1 and 1 context: $(/usr/bin/grep -cE '^b1full run [0-9]+: green · maven 0 · classes 20 · tests [0-9]+ · F 0 · E 0 · prepareStatementCount 1 · context cache: 1 contexts loaded · Downloading from 0$' "$H/b1full-record.txt" 2>/dev/null)"
} > "$P/b1.txt" 2>&1; pub "$P/b1.txt" b1
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme14.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl after/$GUARDF 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets14.py) over the same files"; python3 -I -B "$H/secrets14.py" $fl after/$GUARDF 2>&1; echo "  secrets14 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk14.py" "$U" > "$P/chk.txt" 2>&1; echo "chk14 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard14.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
