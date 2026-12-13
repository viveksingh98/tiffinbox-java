#!/bin/bash
# c11-unit15/receipts.sh — Course 11 unit 15 "Mocks vs Fakes in Service Tests": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit15/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, patch, the Course 11 seed m2-seed-c11-s1 (SEED=… to
#   move it), python3, git, openssl, lsof; no network; NO container: Docker is read only by `ps` / `volume ls` for the guard line.)
# A HARNESS unit: no anchor change. before = after = ../c11-unit14/after (unit 14 moved the anchor; c11-tiffinbox is not edited). The harness
# classes (harness/ev15h, package ev15h, outside com.tiffinbox - S11.39: TiffinBoxApp's @ComponentScan("com.tiffinbox") cannot reach them; the
# one @Configuration is MockFakeTest's nested CachedWithFake, a harness context of its own) and the exercise answers (exercise/, copied as
# package ev15x.<answer>) go into a scratch copy only. THE THREE PLANTS (harness/plants/*.diff: P1 swap, P2 no Sort, P3 no @CacheEvict) are
# applied to the scratch copy's CustomerRepository.java by `patch`, one at a time, and the file is put back from the anchor after each.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · table (4 columns x 9 tests, per METHOD from Surefire's XML) · proxy · fake · w (the
# Mockito self-attach warning + the POMs) · c3 (Course 3's line + each cell's agreement) · exercise · stale · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture. Nothing assumes HEAD~1.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u15.XXXXXX); export P; H="$U/harness"; export H; A="$(cd ../c11-unit14/after && pwd)"; export A
. "$H/lib15.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22240-22249 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u15\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard15.sh" > /dev/null || { bash "$H/guard15.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard15.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run/secrets" "$P/xml"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R "$A" "$P/h" 2>/dev/null || cp -R "$A" "$P/h"; find "$P/h" -maxdepth 2 -type d -name target -exec rm -rf {} +
TJ="$P/h/tiffinbox-web/src/test/java"
mkdir -p "$TJ/ev15h"; cp "$H"/ev15h/*.java "$TJ/ev15h/"
EXA=". solution also-arg-that near-miss-entity-equals near-miss-captor-name-only near-miss-any-entity-class near-miss-no-more-interactions"
for a in $EXA; do [ $a = . ] && k=broken || k=$(echo $a | tr -d '.-'); mkdir -p "$TJ/ev15x/$k"
  sed "s/^package ev15x;$/package ev15x.$k;/" "exercise/$a/SwapTest.java" > "$TJ/ev15x/$k/SwapTest.java"; done
PARTS="tree table proxy fake w c3 exercise stale scan chk"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
SRCS="ev15h/MockFakeTest.java ev15h/FakeCustomers.java ev15h/FakeDivergencesTest.java plants/p1-swap.diff plants/p2-nosort.diff plants/p3-noevict.diff"
srcs_md5() { for f in $SRCS; do cat "$H/$f"; done | md5 -q | cut -c1-16; }
classes() { echo "CLASS md5 (first 8) $(for f in $SRCS; do printf '%s %s · ' "$(basename "$f")" "$(cmd5 "$H/$f")"; done)the same files as EV15c's runs (EV15a's + the RED-U15 #205 rename and one println): $([ "$(srcs_md5)" = "$EV15C" ] && echo yes || echo no)"; }
EV15C=9b8063cbe7443602   # first 16 hex of md5(the six harness sources, concatenated in SRCS order) as EV15c ran them (EV15a's: 34d9e0371d50da12)
ALLSRC() { cat "$H"/ev15h/*.java exercise/SwapTest.java exercise/*/SwapTest.java; }
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 15 changes no anchor line: before = after = ../c11-unit14/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit14/after $(tree_md5 ../c11-unit14/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit14/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit14/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit14/after $(git rev-parse HEAD:c11-unit14/after 2>/dev/null) · equal: $([ "$(git rev-parse HEAD:c11-tiffinbox 2>/dev/null)" = "$(git rev-parse HEAD:c11-unit14/after 2>/dev/null)" ] && echo yes || echo no)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit14/after (ev15h/, ev15x/, MockFakeTest, FakeCustomers, SwapTest): $(find ../c11-tiffinbox ../c11-unit14/after -path '*/ev15h*' -o -path '*/ev15x*' -o -name 'MockFakeTest*' -o -name 'FakeCustomers*' -o -name 'SwapTest*' | wc -l | tr -d ' ')"
  echo "the scratch copy vs ../c11-unit14/after (before any plant): $(diff -rq --exclude=target ../c11-unit14/after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target ../c11-unit14/after "$P/h" | sed -E "s#$P/h/##; s#\.\./c11-unit14/after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/; s/^Files ([^ ]+) and .* differ$/~ \1/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "S11.39 harness / exercise files declaring a package com.tiffinbox or below: $(ALLSRC | /usr/bin/grep -cE '^package com\.tiffinbox') · configuration or component annotations in them (@Configuration, @TestConfiguration, @Component): $(ALLSRC | /usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component') (MockFakeTest's nested CachedWithFake, package ev15h) · files added under the scratch copy's src/test/java/com/tiffinbox: $(diff -rq "$A/tiffinbox-web/src/test/java/com/tiffinbox" "$TJ/com/tiffinbox" | wc -l | tr -d ' ')"
  echo "harness package lines 'package ev15h;': $(cat "$H"/ev15h/*.java | /usr/bin/grep -cx 'package ev15h;') of $(ls "$H"/ev15h/*.java | wc -l | tr -d ' ') files · exercise files 'package ev15x;': $(cat exercise/SwapTest.java exercise/*/SwapTest.java | /usr/bin/grep -cx 'package ev15x;') of $(ls exercise/SwapTest.java exercise/*/SwapTest.java | wc -l | tr -d ' ')"
  for p in p1-swap p2-nosort p3-noevict; do echo "plant $p: the filed diff's changed lines $(/usr/bin/grep -cE '^[-+][^-+]' "$H/plants/$p.diff") ('-' $(/usr/bin/grep -cE '^-[^-]' "$H/plants/$p.diff"), '+' $(/usr/bin/grep -cE '^\+[^+]' "$H/plants/$p.diff")) · the file it touches: $(sed -n 's/^+++ b\///p' "$H/plants/$p.diff")"; done
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- the runs: 4 columns (clean, P1, P2, P3) x N runs each; every run holds the 9 tests, the fake's divergence test and every answer class
log runs start
N=${N_TABLE:-3}; COLS="clean p1-swap p2-nosort p3-noevict"
for c in $COLS; do k=1; while [ $k -le $N ]; do plant $c > "$P/plant-$c-$k.txt" 2>&1
    echo "PLANTED $c run $k: CustomerRepository.java vs the anchor's: $(diff "$A/$CR" "$P/h/$CR" | /usr/bin/grep -cE '^[<>]') lines differ$(cat "$P/plant-$c-$k.txt")" >> "$P/planted.txt"
    m15 "$c-$k" 'ev15h/**,ev15x/**'; body "$c-$k" > "$P/$c-$k.body"; rows "$c-$k" > "$P/$c-$k.rows"; k=$((k + 1)); done
  plant clean; done
echo "PUT BACK after the last run: CustomerRepository.java = the anchor's: $(cmp -s "$A/$CR" "$P/h/$CR" && echo yes || echo no)" >> "$P/planted.txt"
for c in $COLS; do sed -E 's/^ROW [a-z0-9-]+-1 /ROW /' "$P/$c-1.rows" > "$P/$c.r1"; same=yes; k=2; while [ $k -le $N ]; do
    sed -E 's/^ROW [a-z0-9-]+-[0-9]+ /ROW /' "$P/$c-$k.rows" | cmp -s - "$P/$c.r1" || same=no; k=$((k + 1)); done; echo "$same" > "$P/$c.same"
  sed -E "s/^ROW $c-1 /ROW $c-1 /" "$P/$c-1.rows" > "$P/$c.rows"
  [ $same = yes ] || for k in $(seq 1 $N); do sed "s/^/run-varying $c-$k: /" "$P/$c-$k.rows" >> "$U/.r-table.run"; done; done
log runs end
cell() { /usr/bin/grep -E "^ROW $1-1 ev15h\.MockFakeTest#$2 " "$P/$1.rows" | sed -nE 's/.*\] (GREEN|RED).*/\1/p' | head -1; }
METHODS="t1MockVerifyAny t1MockCaptor t1Fake t2MockSortedStub t2Fake t3Mock t3Fake t4PlainNewFake t4ContextFake"
{ bash "$H/guard15.sh"; classes
  echo "TABLE — 4 columns (clean, P1 swap, P2 no Sort, P3 no @CacheEvict) x $(echo $METHODS | wc -w | tr -d ' ') tests of ev15h.MockFakeTest, $N runs per column; every cell read per METHOD from Surefire's XML (rows15.py); the $N runs of each column give the same rows: $(for c in $COLS; do printf '%s %s · ' $c "$(cat "$P/$c.same")"; done)"
  cat "$P/planted.txt" | sed 's/^/  /'
  echo "the hazard - Surefire's console line credits the methods to the @Nested class; its XML names each method's own class (clean run 1):"
  /usr/bin/grep -E '^CONSOLE .*ev15h\.MockFakeTest' "$P/clean-1.body" | sed 's/^/  /'
  echo "  XML: file TEST-ev15h.MockFakeTest.xml holds $(/usr/bin/grep -c 'ev15h\.MockFakeTest#' "$P/clean.rows") methods: classname ev15h.MockFakeTest $(/usr/bin/grep -c 'xml classname ev15h\.MockFakeTest ·' "$P/clean.rows") · classname ev15h.MockFakeTest\$InAContext $(/usr/bin/grep -c 'xml classname ev15h\.MockFakeTest\$InAContext ·' "$P/clean.rows")"
  for m in $METHODS; do printf '  CELL %-48s | clean %-5s | P1 swap %-5s | P2 no Sort %-5s | P3 no evict %-5s | %s\n' "$(style $m)" "$(cell clean $m)" "$(cell p1-swap $m)" "$(cell p2-nosort $m)" "$(cell p3-noevict $m)" "$m"; done
  for c in $COLS; do g=0; r=0; for m in $METHODS; do [ "$(cell $c $m)" = GREEN ] && g=$((g + 1)) || r=$((r + 1)); done
    echo "  COLUMN $c: green $g · red $r$( [ $c != clean ] && [ $r = 0 ] && echo ' · NO RED SIBLING')"; done
  echo "the reds, each its own failure line (DETAIL: AssertJ's multi-line message joined by ' | ', from the XML):"
  for c in $COLS; do /usr/bin/grep -E "^ROW $c-1 ev15h\.MockFakeTest#" "$P/$c.rows" | /usr/bin/grep '\] RED ' | while read -r l; do m=$(echo "$l" | sed -E 's/^ROW [^ ]+ ev15h\.MockFakeTest#([A-Za-z0-9]+) .*/\1/')
      echo "  RED $c · $(style $m) · $m :: $(echo "$l" | sed -E 's/.*\] RED [A-Z]+ ([^ ]+) :: /\1 :: /')"; done; done
  echo "  WHY p2-nosort · t2MockSortedStub is red, as the test printed it (P2 run 1): $(/usr/bin/grep -E '^EV15 T2 mock: ' "$P/p2-nosort-1.body" | head -1)"
  echo "maven exit / Downloading from per run: $(for c in $COLS; do k=1; while [ $k -le $N ]; do printf '%s-%s %s/%s · ' $c $k "$(sed -n 's/^MAVEN-EXIT //p' "$P/logs/$c-$k.log")" "$(/usr/bin/grep -c 'Downloading from' "$P/logs/$c-$k.log")"; k=$((k + 1)); done; done)"
} > "$P/table.txt" 2>&1; pub "$P/table.txt" table
# ---- proxy: the bean's class in the context and in plain new (clean run 1 and P3 run 1), the cache manager, and the source lines
{ bash "$H/guard15.sh"
  echo "PROXY — what is proxied, by which annotation, read from the sources (grep -n) and printed by the harness itself"
  echo "source: $(echo $CR | sed 's#.*/##') in ../c11-unit14/after (grep -n): $(/usr/bin/grep -nE '^@Component|^public class CustomerRepository|^[[:space:]]*@(Cacheable|CacheEvict|Caching|Transactional)\(' "$A/$CR" | sed -E 's/^([0-9]+):[[:space:]]*/\1:/' | paste -sd'|' -)"
  echo "the harness context's own configuration (grep -n in harness/ev15h/MockFakeTest.java): $(/usr/bin/grep -nE '^[[:space:]]*@(EnableCaching|Configuration|SpringJUnitConfig)|return new (ConcurrentMapCacheManager|CustomerRepository)\(' "$H/ev15h/MockFakeTest.java" | sed -E 's/^([0-9]+):[[:space:]]*/\1:/' | paste -sd'|' -)"
  echo "TiffinBoxApp's @EnableCaching (the app's, NOT used by the harness context; grep -n): $(/usr/bin/grep -nE '^@EnableCaching' "$A/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxApp.java" | paste -sd'|' -)"
  for c in clean p3-noevict; do echo "[$c run 1]"; /usr/bin/grep -E '^EV15 T4 ' "$P/$c-1.body" | sed 's/^/  /'; done
  echo "plain new prints no proxy class: $(/usr/bin/grep -cE '^EV15 T4 plain new: .*SpringCGLIB' "$P/clean-1.body") · the context prints one: $(/usr/bin/grep -cE '^EV15 T4 context: bean class .*\$\$SpringCGLIB\$\$' "$P/clean-1.body")"
  echo "P3's red in the context: $(/usr/bin/grep -E '^ROW p3-noevict-1 ev15h\.MockFakeTest#t4ContextFake ' "$P/p3-noevict.rows" | sed -E 's/.*\] (RED|GREEN)/\1/')"
} > "$P/proxy.txt" 2>&1; pub "$P/proxy.txt" proxy
# ---- fake: its divergence list, printed by the harness (S11.43)
{ bash "$H/guard15.sh"
  echo "FAKE — harness/ev15h/FakeCustomers.java: the divergences, each DONE to the fake and its answer printed (FakeDivergencesTest, clean run 1); the $N clean runs agree: $(cat "$P/clean.same")"
  /usr/bin/grep -E '^EV15 FAKE ' "$P/clean-1.body" | sed 's/^/  /'
  echo "  the test's own result: $(/usr/bin/grep -E '^ROW clean-1 ev15h\.FakeDivergencesTest#' "$P/clean.rows" | sed -E 's/.*\] (GREEN|RED.*)/\1/')"
  echo "  ORDER the T2 fake test cannot fail on order: it adds the names in name order (grep -n in MockFakeTest.java, t2Fake: $(awk '/void t2Fake\(/{f=1} f&&/repo\.add\(/{sub(/^[ \t]+/,""); print NR":"$0} f&&/^    }$/{exit}' "$H/ev15h/MockFakeTest.java" | paste -sd'|' -)) and the fake keeps insertion order (grep -n in FakeCustomers.java: $(/usr/bin/grep -nE 'rows\.add\(e\);|case "findAll" ->' "$H/ev15h/FakeCustomers.java" | sed -E 's/^([0-9]+):[[:space:]]*/\1:/' | paste -sd'|' -))"
  echo "  the methods the fake answers (grep -n 'case \"' in FakeCustomers.java): $(/usr/bin/grep -nE 'case "[A-Za-z]+" ->' "$H/ev15h/FakeCustomers.java" | sed -E 's/^([0-9]+):[[:space:]]*case "([A-Za-z]+)".*/\1:\2/' | paste -sd' ' -) · default: $(/usr/bin/grep -nE 'default -> throw new UnsupportedOperationException' "$H/ev15h/FakeCustomers.java" | cut -d: -f1)"
} > "$P/fake.txt" 2>&1; pub "$P/fake.txt" fake
# ---- w: the Mockito self-attach warning, per run; the POMs read
{ bash "$H/guard15.sh"
  echo "W — the Mockito self-attach warning as it prints NOW (clean run 1, the scratch path masked), and its count in every run of this receipt"
  /usr/bin/grep -E '^Mockito is currently self-attaching|^WARNING: (A Java agent|If a serviceability|Dynamic loading)' "$P/logs/clean-1.log" | sed -E 's#/[^ ()]*/m2/#<m2>/#' | sed 's/^/  /'
  echo "  per run (grep -c): $(for c in $COLS; do k=1; while [ $k -le $N ]; do printf '%s-%s %s · ' $c $k "$(/usr/bin/grep -c '^Mockito is currently self-attaching' "$P/logs/$c-$k.log")"; k=$((k + 1)); done; done)"
  echo "  test JVMs per run: Surefire's forkCount is not set in the POMs ($(cat "$A"/pom.xml "$A"/*/pom.xml | /usr/bin/grep -c 'forkCount')) - its default, one JVM per run; ROW classes run in each: $(/usr/bin/grep -c '^ROW' "$P/clean.rows") methods"
  echo "the POMs, read (grep -n argLine / javaagent / mockito / byte-buddy): $(for f in "$A"/pom.xml "$A"/*/pom.xml; do /usr/bin/grep -nE 'argLine|javaagent|mockito|byte-buddy' "$f" | sed -E "s#^#${f#$A/}:#; s/[[:space:]]+/ /g"; done | paste -sd'|' -)"
  echo "javaagent lines in the POMs: $(cat "$A"/pom.xml "$A"/*/pom.xml | /usr/bin/grep -c 'javaagent') · -javaagent in argLine: NOT MEASURED (a POM change; the quoting for a path with a space unproven) - CARRIED"
} > "$P/w.txt" 2>&1; pub "$P/w.txt" w
# ---- c3: Course 3's line and each plant row against it (derived from the table's cells)
C3B="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/build-and-test/scripts-and-decks/15-mockito-sharp-edges.md"
{ echo "C3 — Course 3 U15 *Mockito's Sharp Edges* (LIVE), the line byte-exact (grep -nF):"
  /usr/bin/grep -nF '> "A mock can only tell you the code does what you think. A fake can tell you it works."' "$C3B" | sed 's/^/  build-and-test\/scripts-and-decks\/15-mockito-sharp-edges.md:/'
  p1v=$(cell p1-swap t1MockVerifyAny); p1f=$(cell p1-swap t1Fake); p1c=$(cell p1-swap t1MockCaptor)
  p2f=$(cell p2-nosort t2Fake); p2m=$(cell p2-nosort t2MockSortedStub); p3p=$(cell p3-noevict t4PlainNewFake); p3c=$(cell p3-noevict t4ContextFake)
  echo "P1 swap: mock verify(save(any())) $p1v · fake read back $p1f · mock ArgumentCaptor $p1c -> $([ "$p1v $p1f" = 'GREEN RED' ] && echo 'AGREES with the line (the mock that checks only the call is green; the fake is red); scope: a mock that checks the argument (the captor) is red too' || echo 'DOES NOT match the planned cells')"
  echo "P2 no Sort: fake $p2f · mock sorted stub $p2m -> $([ "$p2f $p2m" = 'GREEN RED' ] && echo 'NEEDS A SCOPED SENTENCE: here the fake misses the bug and the mock catches it, because this fake ignores Sort (its divergence D1): A fake that does not keep a rule cannot catch its breach.' || echo 'DOES NOT match the planned cells')"
  echo "P3 no @CacheEvict: plain new + fake $p3p · Spring context + fake $p3c -> $([ "$p3p $p3c" = 'GREEN RED' ] && echo 'NEEDS A SCOPED SENTENCE: neither double sees it outside Spring; only the context, where the cache proxy wraps CustomerRepository, goes red' || echo 'DOES NOT match the planned cells')"
} > "$P/c3.txt" 2>&1; pub "$P/c3.txt" c3
# ---- exercise
{ bash "$H/guard15.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(cmd5 exercise/$a/SwapTest.java)"; done)"
  echo "lines differing (diff, '<' and '>' lines): $(for a in $EXA; do [ $a = . ] && continue; b=.; [ $a = near-miss-captor-name-only ] && b=solution; printf '%s vs %s %s · ' $a "$([ $b = . ] && echo shipped || echo $b)" "$(diff exercise/$b/SwapTest.java exercise/$a/SwapTest.java | /usr/bin/grep -cE '^[<>]')"; done)"
  echo "CustomerEntity declares equals (grep -c 'boolean equals' in ../c11-unit14/after): $(/usr/bin/grep -c 'boolean equals' "$A/tiffinbox-core/src/main/java/com/tiffinbox/CustomerEntity.java")"
  for a in $EXA; do EXROWS="$P" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise
# ---- stale readers
{ bash "$H/stale15.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README
python3 -I -B "$H/readme15.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the password gates (harness/secrets15u.py) over the same files"; python3 -I -B "$H/secrets15u.py" $fl 2>&1; echo "  secrets15u exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk15.py" "$U" > "$P/chk.txt" 2>&1; echo "chk15 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard15.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
