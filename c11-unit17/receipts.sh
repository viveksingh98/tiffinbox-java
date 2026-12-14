#!/bin/bash
# c11-unit17/receipts.sh — Course 11 unit 17 "Async, Scheduled and Event Code": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit17/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, patch, openssl, lsof; Docker is only READ (P0 runs with it reachable: 0 Testcontainers events); no container, no network, no pull.)
# An ANCHOR-CHANGE unit, test code only: before = ../c11-unit14/after (units 15 and 16 are harness units and keep no after/; no copy kept here);
# after/ = before + harness/edit/apply17.sh = ../c11-tiffinbox byte for byte: THREE new files in tiffinbox-web/src/test/java - slice/
# FixedClockDataSlice.java (the data slice with a fixed DateTimeProvider, package slice like DataSlice), com/tiffinbox/FixedClockStampsTest.java
# and com/tiffinbox/web/CustomerAddedEventsTest.java (test classes, no @Configuration / @Component - S11.39). Everything else is a LABELLED
# harness in a scratch copy: harness/ev17h (package ev17h: the two method orders' orderer, the shipped slice's stamps, the scan check),
# harness/ev17y (the exercise's leftovers check) and the exercise answers as package ev17x.<answer>, all outside com.tiffinbox.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · p0 (P0 before / after, J1) · events (E17-E in both method orders + the scan check + E17-C)
# · plants · census (@Scheduled / @Async, the after-commit listeners) · exercise · stale · b1 (S11.5's full-scope batch: a separate recorded part,
# harness/b1full-record.txt, hashed here, NOT re-run - unit 14's form) · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture (Awaitility's bound masked).
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder. No container is started.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u17.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"; export DK
. "$H/lib17.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22260-22269 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u17\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard17.sh" > /dev/null || { bash "$H/guard17.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard17.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cpt() { cp -c -R "$1" "$P/$2" 2>/dev/null || cp -R "$1" "$P/$2"; find "$P/$2" -maxdepth 2 -type d -name target -exec rm -rf {} +; }
cpt ../c11-unit14/after before; cpt after after
EV=tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerAddedEventsTest.java; ST=tiffinbox-web/src/test/java/com/tiffinbox/FixedClockStampsTest.java
SL=tiffinbox-web/src/test/java/slice/FixedClockDataSlice.java
# the LABELLED copy h: after/ + harness/ev17h (orders, the shipped slice's stamps, the scan check)
cpt after h; mkdir -p "$P/h/tiffinbox-web/src/test/java/ev17h"; cp "$H"/ev17h/*.java "$P/h/tiffinbox-web/src/test/java/ev17h/"
# the PLANTS (each a copy of h, ONE kind of change; S11: a check that CAN fail)
cpt "$P/h" p1; perl -pi -e 's/^(\s*)context\.addApplicationListener\(TESTS_LISTENER\);$/$1\/\/ ev17 PLANT (i): the test'"'"'s listener never registered/' "$P/p1/$EV"
perl -pi -e 's/^\@ContextConfiguration\(classes = FixedClockDataSlice\.class\)$/\@ContextConfiguration(classes = slice.DataSlice.class) \/\/ ev17 PLANT (ii): the shipped slice/' "$P/p1/$ST"
cpt "$P/h" p3; perl -pi -e 's/^(\s*)\@Transactional$/$1\/\/ ev17 PLANT (iii): the transactional test'"'"'s own transaction removed/' "$P/p3/$EV"
cpt "$P/h" p4; cat > "$P/p4/tiffinbox-web/src/test/java/com/tiffinbox/web/ScannedFixedClock.java" <<'JAVA'
package com.tiffinbox.web;

import java.util.Optional;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.auditing.DateTimeProvider;

/** ev17 PLANT (iv), scratch only: a fixed clock as a configuration INSIDE TiffinBoxApp's scan (S11.39 broken on purpose). */
@Configuration
class ScannedFixedClock {
    @Bean DateTimeProvider scannedFixedTime() { return () -> Optional.of(slice.FixedClockDataSlice.FIXED); }
}
JAVA
cpt "$P/h" p5; perl -pi -e 's/^(\s*)context\.removeApplicationListener\(TESTS_LISTENER\);$/$1\/\/ ev17 PLANT (v): the test'"'"'s listener never removed/' "$P/p5/$EV"
# EV17d (RED #237): a plant for each assert the five above do not redden - the recorded counts, the cleanup, the heard-0 with no wait (iii), after the rollback
cpt "$P/h" p6; perl -pi -e 's/^(\s*)(repo\.add\(new Customer\((COMMITTED|IN_TEST_TRANSACTION), 1, 100, "VEG"\)\);)$/$1$2 repo.add(new Customer($3 + " Twice", 1, 100, "VEG")); \/\/ ev17 PLANT (vi): a second publish in each test/' "$P/p6/$EV"
cpt "$P/h" p7; perl -pi -e 's/^(\s*)rows\.findByName\(COMMITTED\)\.ifPresent\(rows::delete\);$/$1\/\/ ev17 PLANT (vii): the committed test'"'"'s customer never removed/' "$P/p7/$EV"
cpt "$P/h" p8; perl -pi -e 's/TransactionPhase\.AFTER_COMMIT, \(Object payload\)/TransactionPhase.AFTER_COMPLETION, (Object payload) \/* ev17 PLANT (viii): heard after a rollback too *\//' "$P/p8/$EV"
# the exercise copies: x = after/ + the answers as ev17x.<k> + ev17y; c = the same with each answer's @Transactional / @Commit lines out (the control)
EXA=". solution also-flag-for-commit near-miss-no-cleanup near-miss-commit-annotation near-miss-longer-bound near-miss-sleep-then-assert near-miss-events-only"
KS=""; cpt after x; TJ="$P/x/tiffinbox-web/src/test/java"; mkdir -p "$TJ/ev17y"; cp "$H/ev17y/LeftoversTest.java" "$TJ/ev17y/"
for a in $EXA; do [ $a = . ] && k=broken || k=$(echo $a | tr -d '.-'); KS="$KS,$k"; mkdir -p "$TJ/ev17x/$k"
  sed "s/^package ev17x;$/package ev17x.$k;/" "exercise/$a/ListenerWaitTest.java" > "$TJ/ev17x/$k/ListenerWaitTest.java"; done; KS=${KS#,}
cpt "$P/x" c; for f in "$P"/c/tiffinbox-web/src/test/java/ev17x/*/ListenerWaitTest.java; do perl -ni -e 'print unless /^\s*\@(Transactional|Commit)\s*$/' "$f"; done
PARTS="tree p0 events plants census exercise stale b1 scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
mkdir -p "$P/dd"; ln -s "$U/../c11-unit14/after" "$P/dd/before"; ln -s "$U/after" "$P/dd/after"
dd() { (cd "$P/dd" && diff -ruN --exclude=target before after | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/'); }
HSRC() { cat "$H"/ev17h/*.java "$H"/ev17y/*.java exercise/ListenerWaitTest.java exercise/*/ListenerWaitTest.java; }
blob() { git hash-object "$1" 2>/dev/null | cut -c1-12; }
{ echo "before = ../c11-unit14/after (no copy kept here: $(ls -d before 2>/dev/null | wc -l | tr -d ' ') before/ folder; c11-unit15/after, c11-unit16/after present: $(ls -d ../c11-unit1[56]/after 2>/dev/null | wc -l | tr -d ' '))"
  echo "git tree ids at HEAD: HEAD:c11-unit14/after $(git rev-parse HEAD:c11-unit14/after 2>/dev/null)"
  echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit14/after $(tree_md5 ../c11-unit14/after) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before -> after/ (diff -ruN, header dates cut, counted here):"
  echo "  the same bytes as harness/edit/u17-edit-set.diff: $(dd | cmp -s - "$H/edit/u17-edit-set.diff" && echo yes || echo no)"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · non-blank added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · every added line (git numstat's count): $(dd | /usr/bin/grep -E '^\+' | /usr/bin/grep -cvE '^\+\+\+ ') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^@@ -0,0 ')"
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml') · the new files: $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "  untouched (git blob id, first 12, before = after): DataSlice $(blob ../c11-unit14/after/tiffinbox-web/src/test/java/slice/DataSlice.java) = $(blob after/tiffinbox-web/src/test/java/slice/DataSlice.java) · FeedTest $(blob ../c11-unit14/after/tiffinbox-web/src/test/java/com/tiffinbox/web/FeedTest.java) = $(blob after/tiffinbox-web/src/test/java/com/tiffinbox/web/FeedTest.java) · TiffinBoxApp $(blob ../c11-unit14/after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxApp.java) = $(blob after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxApp.java) · CustomerBills $(blob ../c11-unit14/after/tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerBills.java) = $(blob after/tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerBills.java) · TiffinBoxSecurity $(blob ../c11-unit14/after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) = $(blob after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java)"
  for f in $SL $ST $EV; do echo "  $(basename $f) (after/): annotation lines before its class: $(awk '/^(public )?(final )?class /{exit} /^@/{printf "%s ", $1}' "after/$f")· @Configuration / @TestConfiguration / @Component lines: $(/usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component' "after/$f") · package $(sed -n 's/^package \(.*\);$/\1/p' "after/$f") · the dated Javadoc 'Course 11, unit 17 (2026-12-14)' $(/usr/bin/grep -c 'Course 11, unit 17 (2026-12-14)' "after/$f")"; done
  wts() { echo "await calls $(cat "$@" | /usr/bin/grep -c 'await(') · atMost calls $(cat "$@" | /usr/bin/grep -c 'atMost(') · Thread.sleep calls $(cat "$@" | /usr/bin/grep -c 'Thread\.sleep(') · ConditionTimeoutException $(cat "$@" | /usr/bin/grep -c 'ConditionTimeoutException')"; }
  echo "WAITS in this unit's three shipped anchor files (after/, every line): $(wts after/$SL after/$ST after/$EV) - no shipped anchor test waits out a bound"
  mkdir -p "$P/pw"; perl -pe 'if (!$d && s/^(\s*)(assertThat\(heardSinceThisTestBegan\(\)\)\.isZero\(\);)$/$1$2\n$1catchThrowable(() -> await().atMost(Duration.ofSeconds(1)).until(() -> heardSinceThisTestBegan() == 1)); \/\/ ev17 PLANT (ix): the EV17c wait put back/) { $d = 1 }' "after/$EV" > "$P/pw/$(basename $EV)"
  echo "WAITS the same count with the EV17c wait put back (plant ix, a scratch copy of the events test): $(wts after/$SL after/$ST "$P/pw/$(basename $EV)") · lines changed $(diff "after/$EV" "$P/pw/$(basename $EV)" | /usr/bin/grep -c '^>')"
  cpt ../c11-unit14/after apply
  echo "  harness/edit/apply17.sh on a fresh copy of ../c11-unit14/after: $(bash "$H/edit/apply17.sh" "$P/apply" 2>&1) · the result = after/ byte for byte: $(diff -r --exclude=target "$P/apply" after > /dev/null 2>&1 && echo yes || echo no) · applied a second time: $(bash "$H/edit/apply17.sh" "$P/apply" > /dev/null 2>&1 && echo applied || echo refused)"
  echo "S11.39 harness / exercise sources declaring package com.tiffinbox or below: $(HSRC | /usr/bin/grep -cE '^package com\.tiffinbox') · configuration or component annotation lines in them: $(HSRC | /usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component')"
  echo "harness packages: ev17h $(cat "$H"/ev17h/*.java | /usr/bin/grep -cx 'package ev17h;') of $(ls "$H"/ev17h/*.java | wc -l | tr -d ' ') files · ev17y $(cat "$H"/ev17y/*.java | /usr/bin/grep -cx 'package ev17y;') of $(ls "$H"/ev17y/*.java | wc -l | tr -d ' ') · exercise 'package ev17x;' $(cat exercise/ListenerWaitTest.java exercise/*/ListenerWaitTest.java | /usr/bin/grep -cx 'package ev17x;') of $(ls exercise/ListenerWaitTest.java exercise/*/ListenerWaitTest.java | wc -l | tr -d ' ')"
  echo "harness files under after/ and ../c11-tiffinbox (ev17h/, ev17x/, ev17y/): $(find after ../c11-tiffinbox -path '*/ev17[hxy]*' | wc -l | tr -d ' ')"
  echo "the LABELLED copy h vs after/: $(diff -rq --exclude=target after "$P/h" | sed -E "s#$P/h/##; s#after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/' | LC_ALL=C sort | paste -sd' ' -)"
  for p in p1 p3 p4 p5 p6 p7 p8; do echo "plant copy $p vs h: $(diff -r --exclude=target "$P/h" "$P/$p" | /usr/bin/grep -E '^[<>]|^Only in' | sed -E "s#$P/##g" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/' | paste -sd'|' -)"; done
  echo "the control copy c vs x: lines taken out $(diff -r "$P/x/tiffinbox-web/src/test/java/ev17x" "$P/c/tiffinbox-web/src/test/java/ev17x" | /usr/bin/grep -c '^<') (each an @Transactional / @Commit line: $(diff -r "$P/x/tiffinbox-web/src/test/java/ev17x" "$P/c/tiffinbox-web/src/test/java/ev17x" | /usr/bin/grep '^<' | sort | uniq -c | sed 's/^ *//' | paste -sd' ' -)) · lines added 0: $(diff -r "$P/x/tiffinbox-web/src/test/java/ev17x" "$P/c/tiffinbox-web/src/test/java/ev17x" | /usr/bin/grep -c '^>')"
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
  echo "dur11 (testing-spring-apps/_builders/dur11.py, read-only) over the edit set and the exercise sources: comment lines with a duration word $(python3 -I -B "$H/dur17.py" comments after/$SL after/$ST after/$EV exercise/ListenerWaitTest.java exercise/*/ListenerWaitTest.java) · code lines carrying a harness literal (the wait's bound calls, the stamp type of java.time - listed by file:line, masked on any panel): $(python3 -I -B "$H/dur17.py" code after/$SL after/$ST after/$EV exercise/ListenerWaitTest.java exercise/*/ListenerWaitTest.java)"
} > "$P/tree.txt" 2>&1; mask < "$P/tree.txt" > "$P/tree.m"; shape < "$P/tree.m" >> "$P/tree.m"; pub "$P/tree.m" tree; log tree end
# ---- p0: the DEFAULT execution before / after (clean package, Docker REACHABLE), J1
log p0 start
win() { local lab=$1 s=$2 u=$(( $3 + 3 )); while [ "$(date +%s)" -le "$u" ]; do sleep 1; done
  local n=$($DK events --since "$s" --until "$u" --filter type=container --filter label=org.testcontainers=true --format x | wc -l | tr -d ' ')
  echo "EVENTS $lab (Testcontainers-labelled container events in the run's window, any session): lines $n · image pull events $($DK events --since "$s" --until "$u" --filter type=image --filter event=pull --format x | wc -l | tr -d ' ')"; }
pkg() { local lab=$1 t=$2; local s=$(( $(date +%s) - 1 )); m17 $t $lab on clean package -DargLine="-Duser.language=en -Duser.country=US"; local u=$(date +%s)
  xmlsave $lab $t; python3 -I -B "$H/sum17.py" "$P/xml/$lab" $lab "$P/logs/$lab.log" | mask; win $lab $s $u
  [ -f "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo "$lab: jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" || echo "$lab: NO jar"; }
{ echo "Docker reachable for P0: $($DK version --format 'server {{.Server.Version}}' 2>&1 | /usr/bin/grep -c '^server ') (1 = yes)"
  echo "EXPECT p0-before (printed before the run): maven 0 · 52 classes · 193 tests (unit 14's after) · 0 F / 0 E · census 15 · events 0 · jar"; pkg p0-before before
  echo "EXPECT p0-after: maven 0 · 54 classes · 196 tests · 0 F / 0 E · census 16 = 15 + 1 (the fixed-clock slice is a key of its own; the events test takes the shared @TiffinBoxSpringTest key: 17 would mean it took its own) · events 0 · jar md5 = p0-before's"; pkg p0-after after
  echo "census delta: $(/usr/bin/grep -oE "^p0-before: census .*'context cache: [0-9]+" "$P/p0.part" 2>/dev/null | /usr/bin/grep -oE '[0-9]+$')"
  echo "J1 — the jar (test sources never enter it): before / after built twice more each (clean package -DskipTests, Docker off)"
  for t in before after; do for b in 2 3; do m17 $t j1-$t-$b off clean package -DskipTests > /dev/null; echo "J1 $t build $b: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/j1-$t-$b.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/j1-$t-$b.log") · jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 2>/dev/null || echo none)"; done; done
} > "$P/p0.txt" 2>&1
b=$(/usr/bin/grep -oE "^p0-before: census .*'context cache: [0-9]+" "$P/p0.txt" | /usr/bin/grep -oE '[0-9]+$'); a=$(/usr/bin/grep -oE "^p0-after: census .*'context cache: [0-9]+" "$P/p0.txt" | /usr/bin/grep -oE '[0-9]+$')
sed -i.bak "s/^census delta: .*$/CENSUS contexts before $b -> after $a (+$(( ${a:-0} - ${b:-0} ))): the fixed-clock slice's own key/" "$P/p0.txt"
shape < "$P/p0.txt" > "$P/p0.shape"; cat "$P/p0.shape" >> "$P/p0.txt"; pub "$P/p0.txt" p0; log p0 end
# ---- events: E17-E in BOTH method orders (a JUnit configuration parameter; the anchor class unchanged) + the scan check + E17-C
log events start
EVT='CustomerAddedEventsTest,FixedClockStampsTest,Ev17hScanCheckTest,Ev17hShippedSliceStampsTest'
m17 h ev-a off test -Dtest="$EVT" -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical '-DargLine=-Duser.language=en -Duser.country=US -Djunit.jupiter.testmethod.order.default=org.junit.jupiter.api.MethodOrderer$MethodName'; xmlsave ev-a h
m17 h ev-b off test -Dtest="$EVT" -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical '-DargLine=-Duser.language=en -Duser.country=US -Djunit.jupiter.testmethod.order.default=ev17h.ReverseMethodName'; xmlsave ev-b h
{ echo "EXPECT (EV17a; EV17d: no wait in either test, printed before the lines): both orders · the committed test recorded 1 · heard since this test began 1 · the test's listener ran on the test's own thread true · cleanup back true · the transactional test recorded 1 · heard 0 (asserted, no wait) · after the rollback heard 0 · the test's listener left 0 · scan 0 / 0 / 0, the only transactional listener CustomerFeed's · the shipped slice DIFFERENT · the fixed-clock slice 2026-01-01T00:00:00Z ×4"
  for r in ev-a ev-b; do o=MethodName; [ $r = ev-b ] && o=ReverseMethodName
    echo "[$r] method order $o · maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/$r.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/$r.log") · the order the two tests ran in: $(/usr/bin/grep -oE '^U17 EVENTS the (committed|transactional) test: recorded' "$P/logs/$r.log" | sed -E 's/^U17 EVENTS (the [a-z]+ test): recorded/\1/' | paste -sd'>' -)"
    /usr/bin/grep -E '^(U17 |(EVSCAN|EVSTAMPS) )' "$P/logs/$r.log" | /usr/bin/grep -v 'first row createdAt <' | mask | sed "s/^/[$r] /"
    python3 -I -B "$H/rows17.py" "$P/xml/$r" | mask | sed "s/^/[$r] /"; done
  for r in ev-a ev-b; do /usr/bin/grep -E '^U17 EVENTS' "$P/logs/$r.log" | mask | LC_ALL=C sort > "$P/$r.ev"; done
  echo "the two orders' U17 EVENTS lines (sorted) equal: $(cmp -s "$P/ev-a.ev" "$P/ev-b.ev" && echo yes || echo no) · lines $(wc -l < "$P/ev-a.ev" | tr -d ' ')"
  echo "which listener (read from the source, lesson 18; file:line of the METHOD - its @TransactionalEventListener is the line above, as .r-census.out gives it): $(cd after && /usr/bin/grep -rnE -B0 -A2 '^\s*@TransactionalEventListener' --include=*.java tiffinbox-*/src/main | /usr/bin/grep -E 'void [a-z]+\(CustomerAdded' | sed -E 's/^(.*\.java)-([0-9]+)-.*void ([a-z]+)\(CustomerAdded.*/\1:\2 \3(CustomerAdded)/' | paste -sd' ' -)"
} > "$P/events.txt" 2>&1; shape < "$P/events.txt" > "$P/events.shape"; cat "$P/events.shape" >> "$P/events.txt"; pub "$P/events.txt" events; log events end
# ---- plants
log plants start
m17 p1 plant-1 off test -Dtest='CustomerAddedEventsTest,FixedClockStampsTest' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave plant-1 p1
for p in 3 6 7 8; do m17 p$p plant-$p off test -Dtest='CustomerAddedEventsTest' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave plant-$p p$p; done
for p in 4 5; do m17 p$p plant-$p off test -Dtest='CustomerAddedEventsTest,Ev17hScanCheckTest' -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave plant-$p p$p; done
{ echo "EXPECT: (i) the test's listener never registered -> the committed test RED (its heard assert: expected 1, was 0), its line heard 0 · (ii) the fixed-clock test on the shipped slice -> RED, machine date-times (masked) · (iii) the transactional test's own transaction removed -> the transactional test RED (its heard-0 assert, no wait), its line heard 1 · (iv) a @Configuration fixed clock inside com.tiffinbox.web -> the scan check RED · (v) the test's listener never removed -> the class's own check RED and the scan check RED · (vi) a second publish in each test -> BOTH tests RED on their recorded-count asserts (expected 1, was 2) · (vii) the committed test's customer never removed -> the committed test RED on its cleanup check, its cleanup line false · (viii) the test's listener on AFTER_COMPLETION -> the transactional test RED on its after-rollback assert, that line heard 1, the committed test GREEN · (ix, static, tree part) the EV17c wait put back -> the WAITS count 1"
  for p in 1 3 4 5 6 7 8; do echo "plant-$p: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/plant-$p.log") (red on purpose) · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/plant-$p.log")"
    /usr/bin/grep -E '^(U17 EVENTS the (committed|transactional) test(:|.s cleanup:|, after the test.s rollback:)|U17 EVENTS the test.s listener left|EVSCAN )' "$P/logs/plant-$p.log" | mask | sed "s/^/[plant-$p] /"
    python3 -I -B "$H/rows17.py" "$P/xml/plant-$p" | mask | sed "s/^/[plant-$p] /"; done
} > "$P/plants.txt" 2>&1; shape < "$P/plants.txt" > "$P/plants.shape"; cat "$P/plants.shape" >> "$P/plants.txt"; pub "$P/plants.txt" plants; log plants end
# ---- census: @Scheduled / @Async on this tree, the after-commit listeners of CustomerAdded and their profiles
{ echo "the command: grep -rnE '^[[:space:]]*@<A>\\b' --include=*.java after/*/src/main (an annotation USE: the line starts with it) and grep -rnE '@<A>\\b' for every mention (after/ = ../c11-tiffinbox)"
  for A in Scheduled Async EnableScheduling EnableAsync; do echo "@$A: annotation lines $(/usr/bin/grep -rnE "^[[:space:]]*@$A\b" --include=*.java after/*/src/main | wc -l | tr -d ' ') · mentions inside comments $(/usr/bin/grep -rnE "@$A\b" --include=*.java after/*/src/main | /usr/bin/grep -E ':[0-9]+:[[:space:]]*(\*|//|/\*)' | wc -l | tr -d ' ')$(/usr/bin/grep -rnE "@$A\b" --include=*.java after/*/src/main | /usr/bin/grep -E ':[0-9]+:[[:space:]]*(\*|//|/\*)' | sed -E 's#^after/[^:]*/([A-Za-z]+\.java):([0-9]+):.*# (\1:\2, a comment)#' | paste -sd' ' -) · other lines $(/usr/bin/grep -rnE "@$A\b" --include=*.java after/*/src/main | /usr/bin/grep -vE ':[0-9]+:[[:space:]]*(\*|//|/\*|@)' | wc -l | tr -d ' ')"; done
  echo "executor services on virtual threads (NOT @Async; nothing claimed about them here): $(/usr/bin/grep -rlE 'newVirtualThreadPerTaskExecutor' --include=*.java after/*/src/main | sed 's#^after/##' | LC_ALL=C sort | paste -sd' ' -)"
  echo "@TransactionalEventListener methods on CustomerAdded in src/main, with their class's @Profile:"
  for f in $(/usr/bin/grep -rlE 'void [a-z]+\(CustomerAdded ' --include=*.java after/*/src/main | LC_ALL=C sort); do
    n=$(/usr/bin/grep -nE '^\s*@TransactionalEventListener' "$f" | head -1 | cut -d: -f1)
    echo "  ${f#after/}:$n $(sed -n "${n}p" "$f" | sed 's/^ *//') · the class's profile: $(/usr/bin/grep -oE '^@Profile\("[a-z]+"\)' "$f" || echo none)"; done
  echo "in the test's context (the scan check, events part): $(/usr/bin/grep -h 'EVSCAN transactional listeners' .r-events.out | head -1 | sed -E 's/^\[ev-a\] //')"
} > "$P/census.txt" 2>&1; pub "$P/census.txt" census
# ---- exercise: the answers as written (x) and the control without the test transaction (c); ev17y prints what each left behind
log exercise start
for r in x c; do m17 $r ex-$r off test -Dtest='ev17x/**,ev17y.LeftoversTest' -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical "-DargLine=-Duser.language=en -Duser.country=US -Dev17x.answers=$KS"; xmlsave ex-$r $r; done
mkdir -p "$P/exx"; python3 -I -B "$H/rows17.py" "$P/xml/ex-x" ev17x. > "$P/exx/as-written.rows"; python3 -I -B "$H/rows17.py" "$P/xml/ex-c" ev17x. > "$P/exx/control.rows"
cp "$P/logs/ex-x.log" "$P/exx/as-written.log"; cp "$P/logs/ex-c.log" "$P/exx/control.log"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(cmd5 exercise/$a/ListenerWaitTest.java)"; done)"
  echo "lines differing from the shipped test (diff, '>' lines): $(for a in $EXA; do [ $a = . ] && continue; printf '%s %s · ' $a "$(diff exercise/ListenerWaitTest.java exercise/$a/ListenerWaitTest.java | /usr/bin/grep -c '^>')"; done)"
  for r in x c; do echo "exercise run [$([ $r = x ] && echo as written || echo no test transaction)]: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/ex-$r.log") (red answers on purpose) · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/ex-$r.log") · answer classes in the XML $(ls "$P/xml/ex-$r"/TEST-ev17x.*.xml 2>/dev/null | wc -l | tr -d ' ') · $(/usr/bin/grep -E '^EV17Y after the harness cleanup' "$P/logs/ex-$r.log")"; done
  sed 's/^ROW /[as written] /' "$P/exx/as-written.rows" | mask; sed 's/^ROW /[no test transaction] /' "$P/exx/control.rows" | mask
  /usr/bin/grep -E '^EV17X ' "$P/exx/as-written.log" | mask | sed 's/^/[as written] /'; /usr/bin/grep -E '^EV17X ' "$P/exx/control.log" | mask | sed 's/^/[no test transaction] /'
  for a in $EXA; do EXX="$P/exx" bash exercise/check.sh "exercise/$a" | mask; done
} > "$P/exercise.txt" 2>&1; shape < "$P/exercise.txt" > "$P/exercise.shape"; cat "$P/exercise.shape" >> "$P/exercise.txt"; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ bash "$H/stale17.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- b1: S11.5's batch, full scope (unit 14's ORCHESTRATOR RULING 1 form): recorded once as harness/b1full-record.txt, hashed here, not re-run
{ echo "B1 (S11.5, full scope: unit 17's new test classes + every class on the shared key, N = 30, package runner, pre-registered) - a separate recorded part (unit 14's form), NOT re-run by this script"
  echo "record harness/b1full-record.txt md5 $(md5 -q "$H/b1full-record.txt" 2>/dev/null || echo MISSING) · runs listed $(/usr/bin/grep -c '^b1full run ' "$H/b1full-record.txt" 2>/dev/null)"
  /usr/bin/grep -E '^(# |EXPECT|B1FULL tally)' "$H/b1full-record.txt" 2>/dev/null | sed -E 's/ · machine time.*$//'
  echo "runs green with the four U17 lines and 2 contexts: $(/usr/bin/grep -cE '^b1full run [0-9]+: green · maven 0 · classes 22 · tests [0-9]+ · F 0 · E 0 · U17 lines committed/transactional/rollback/stamps 1/1/1/1 · context cache: 2 contexts loaded · Downloading from 0$' "$H/b1full-record.txt" 2>/dev/null)"
} > "$P/b1.txt" 2>&1; pub "$P/b1.txt" b1
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme17.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl after/$SL after/$ST after/$EV 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets17.py) over the same files"; python3 -I -B "$H/secrets17.py" $fl after/$SL after/$ST after/$EV 2>&1; echo "  secrets17 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk17.py" "$U" > "$P/chk.txt" 2>&1; echo "chk17 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard17.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
