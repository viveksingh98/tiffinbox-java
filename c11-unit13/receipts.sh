#!/bin/bash
# c11-unit13/receipts.sh — Course 11 unit 13 "MockMvcTester and WebTestClient": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit13/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, openssl, lsof; no network; NO container: Docker is read only by `ps` / `volume ls` for the guard line.)
# A HARNESS unit: no anchor change. before = after = ../c11-unit08/after (units 10-12 keep no after/; there is no unit 09 folder and nothing
# here names one); c11-tiffinbox is not edited. The harness classes (harness/ev13h, package ev13h, outside com.tiffinbox: TiffinBoxApp's
# @ComponentScan("com.tiffinbox") cannot reach them; test classes, not configuration classes - S11.39) and the exercise answers (exercise/,
# copied as package ev13x.<answer>) go into a scratch copy only. ThreeClientsTest: ONE context (RANDOM_PORT) holding MockMvc, MockMvcTester,
# RestTestClient bound to the running server (the anchor's form) and RestTestClient bound to MockMvc; each red is its own method.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · clients (A/B/C + class lookups, 3 runs) · k (the number run + the string run) · t
# (TestRestTemplate, two set-ups) · w (WebTestClient at the pin + the compiler's line + the class path count) · exercise · stale · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u13.XXXXXX); export P; H="$U/harness"; export H
. "$H/lib13.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22220-22229 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u13\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard13.sh" > /dev/null || { bash "$H/guard13.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard13.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run/secrets"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit08/after "$P/h" 2>/dev/null || cp -R ../c11-unit08/after "$P/h"; find "$P/h" -maxdepth 2 -type d -name target -exec rm -rf {} +
TJ="$P/h/tiffinbox-web/src/test/java"
mkdir -p "$TJ/ev13h"; cp "$H"/ev13h/*.java "$TJ/ev13h/"
EXA=". solution also-solved-value-is-2 near-miss-value-2 near-miss-value-2.0 near-miss-tester-string"
for a in $EXA; do [ $a = . ] && k=broken || k=$(echo $a | tr -d '.-'); mkdir -p "$TJ/ev13x/$k"
  sed "s/^package ev13x;$/package ev13x.$k;/" "exercise/$a/MealsPerDayTest.java" > "$TJ/ev13x/$k/MealsPerDayTest.java"; done
PARTS="tree clients k t w exercise stale scan chk"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
SRCS="ev13h/ThreeClientsTest.java ev13h/TestRestTemplateAutoConfiguredTest.java ev13h/WebTestClientAtThePinTest.java ev13c/WebClientBuilderReference.java"
srcs_md5() { for f in $SRCS; do cat "$H/$f"; done | md5 -q | cut -c1-16; }
classes() { echo "CLASS md5 (first 8) $(for f in $SRCS; do printf '%s %s · ' "$(basename "$f")" "$(cmd5 "$H/$f")"; done)the same files as EV13a's runs: $([ "$(srcs_md5)" = "$EV13A" ] && echo yes || echo no)"; }
EV13A=1c62030125492ef2   # first 16 hex of md5(the four harness sources, concatenated) as EV13a ran them
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
ALLSRC() { cat "$H"/ev13h/*.java "$H"/ev13c/*.java exercise/MealsPerDayTest.java exercise/*/MealsPerDayTest.java; }
{ echo "unit 13 changes no anchor line: before = after = ../c11-unit08/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit08/after $(tree_md5 ../c11-unit08/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit08/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit08/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit08/after $(git rev-parse HEAD:c11-unit08/after 2>/dev/null) · equal: $([ "$(git rev-parse HEAD:c11-tiffinbox 2>/dev/null)" = "$(git rev-parse HEAD:c11-unit08/after 2>/dev/null)" ] && echo yes || echo no)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit08/after (ev13h/, ev13x/, ev13c/, ThreeClientsTest, MealsPerDayTest, WebTestClientAtThePinTest): $(find ../c11-tiffinbox ../c11-unit08/after -path '*/ev13h*' -o -path '*/ev13x*' -o -path '*/ev13c*' -o -name 'ThreeClientsTest*' -o -name 'MealsPerDayTest*' -o -name 'WebTestClientAtThePinTest*' | wc -l | tr -d ' ')"
  echo "the scratch copy vs ../c11-unit08/after: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | sed -E "s#$P/h/##; s#\.\./c11-unit08/after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/; s/^Files ([^ ]+) and .* differ$/~ \1/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "S11.39 harness / exercise files declaring a package com.tiffinbox or below: $(ALLSRC | /usr/bin/grep -cE '^package com\.tiffinbox') · configuration or component annotations in them (@Configuration, @TestConfiguration, @Component): $(ALLSRC | /usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component') · files added under the scratch copy's src/test/java/com/tiffinbox: $(diff -rq ../c11-unit08/after/tiffinbox-web/src/test/java/com/tiffinbox "$TJ/com/tiffinbox" | wc -l | tr -d ' ')"
  echo "harness package lines 'package ev13h;': $(cat "$H"/ev13h/*.java | /usr/bin/grep -cx 'package ev13h;') of $(ls "$H"/ev13h/*.java | wc -l | tr -d ' ') files · 'package ev13c;': $(cat "$H"/ev13c/*.java | /usr/bin/grep -cx 'package ev13c;') of $(ls "$H"/ev13c/*.java | wc -l | tr -d ' ') · exercise files 'package ev13x;': $(cat exercise/MealsPerDayTest.java exercise/*/MealsPerDayTest.java | /usr/bin/grep -cx 'package ev13x;') of $(ls exercise/MealsPerDayTest.java exercise/*/MealsPerDayTest.java | wc -l | tr -d ' ')"
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- clients: three runs of the harness (ev13h/**); clients, t and w are cut from the same runs
log mvc start
N=${N_MVC:-3}; k=1; while [ $k -le $N ]; do m13 "mvc-$k" 'ev13h/**'; body "mvc-$k" > "$P/mvc-$k.body"; k=$((k + 1)); done
same=yes; k=2; while [ $k -le $N ]; do cmp -s "$P/mvc-1.body" "$P/mvc-$k.body" || same=no; k=$((k + 1)); done
[ $same = yes ] || for k in $(seq 1 $N); do sed "s/^/run-varying mvc-$k: /" "$P/mvc-$k.body" >> "$U/.r-clients.run"; done
HDR() { bash "$H/guard13.sh"; classes; echo "MVC runs $N · the masked bodies identical in all $N: $same"; sed -n '1p' "$P/mvc-1.body" | sed 's/^/  /'; }
{ HDR
  echo "EXPECT (EV13a, printed before the lines): A MockMvc / RestTestClient (both bindings) JSON path \"\$[0].name\" expected:<Meera> but was:<Ravi> · MockMvcTester expected: \"Meera\" | but was: \"Ravi\" · B MockMvc / RestTestClient No value at JSON path \"\$[0].nam\" · MockMvcTester [JSON content] | Expecting: … | To match JSON path: | \"\$[0].nam\" · C MockMvc Status expected:<201> but was:<200> · RestTestClient Status expected:<201 CREATED> but was:<200 OK> · MockMvcTester [HTTP status code] | expected: 201 | but was: 200"
  /usr/bin/grep -E '^EV13 (G0|CLASS|SERVER|BIND|BINDINGS|JSONPATH|TYPED) |^SHAPE-FAIL|Tests run:.*ThreeClientsTest' "$P/mvc-1.body" | sed 's/^/  /'
  /usr/bin/grep -E '^(RED|FAILLINE|DETAIL) .*ThreeClientsTest\.[abc][0-9]' "$P/mvc-1.body" | sed 's/^/  /'; } > "$P/clients.txt" 2>&1; pub "$P/clients.txt" clients
{ HDR; echo "TESTRESTTEMPLATE — two set-ups, each on this tree's class path (Surefire's lines; T1 is its own class failing on purpose)"
  /usr/bin/grep -E '^EV13 T0b? |Tests run:.*TestRestTemplateAutoConfiguredTest|^CAUSE ' "$P/mvc-1.body" | sed 's/^/  /'
  /usr/bin/grep -E '^FAILLINE TestRestTemplateAutoConfiguredTest' "$P/mvc-1.body" | cut -c1-120 | sed 's/^/  /'
  echo "  T1 [TestRestTemplate, set-up: @AutoConfigureTestRestTemplate; this tree's class path] the context's root cause (Caused by, sort -u): $(/usr/bin/grep -E '^Caused by: java\.lang\.NoClassDefFoundError' "$P/logs/mvc-1.log" | LC_ALL=C sort -u | paste -sd'|' -)"
} > "$P/t.txt" 2>&1; pub "$P/t.txt" t
# ---- w: the compiler's line (a WebClient.Builder reference, compiled once, alone) and the test class path count (dependency:build-classpath)
mkdir -p "$TJ/ev13c"; cp "$H"/ev13c/*.java "$TJ/ev13c/"
{ bash "$H/guard13.sh"; echo "RUN w-compile test-compile only, with ev13c/WebClientBuilderReference.java added"; } > "$P/logs/w-compile.log"
(cd "$P/h" && MAVEN_OPTS="-Duser.home=$P/home" mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test-compile >> "$P/logs/w-compile.log" 2>&1 < /dev/null); echo "MAVEN-EXIT $?" >> "$P/logs/w-compile.log"
rm -rf "$TJ/ev13c" "$P/h/tiffinbox-web/target/test-classes/ev13c"
{ bash "$H/guard13.sh"; echo "RUN w-cp dependency:build-classpath, test scope"; } > "$P/logs/w-cp.log"
(cd "$P/h" && MAVEN_OPTS="-Duser.home=$P/home" mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am test-compile dependency:build-classpath -Dmdep.includeScope=test -Dmdep.outputFile=target/cp-test.txt >> "$P/logs/w-cp.log" 2>&1 < /dev/null); echo "MAVEN-EXIT $?" >> "$P/logs/w-cp.log"
CPF="$P/h/tiffinbox-web/target/cp-test.txt"
{ HDR; echo "WEBTESTCLIENT at the pin, nothing added to the build (the class lookups and Surefire's lines from the same runs)"
  /usr/bin/grep -E '^EV13 W[0-9] |Tests run:.*WebTestClientAtThePinTest|^FAILLINE WebTestClientAtThePinTest|^DETAIL .*WebTestClientAtThePinTest|^FRAME ' "$P/mvc-1.body" | sed 's/^/  /'
  echo "the compiler on a WebClient.Builder reference (w-compile, test-compile only): maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/w-compile.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/w-compile.log") · $(/usr/bin/grep -E '^\[ERROR\] .*WebClientBuilderReference\.java:\[[0-9]+,[0-9]+\] ' "$P/logs/w-compile.log" | LC_ALL=C sort -u | sed -E 's#^\[ERROR\] .*/(ev13c/[A-Za-z]+\.java)#\1#' | paste -sd'|' -)"
  echo "the test class path by command (w-cp: mvn -o dependency:build-classpath -Dmdep.includeScope=test, tiffinbox-web): maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/w-cp.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/w-cp.log") · entries $(tr ':' '\n' < "$CPF" 2>/dev/null | awk 'NF' | wc -l | tr -d ' ') · spring-webflux jars $(tr ':' '\n' < "$CPF" 2>/dev/null | /usr/bin/grep -c '/spring-webflux-') · spring-test / spring-web / resttestclient: $(tr ':' '\n' < "$CPF" 2>/dev/null | /usr/bin/grep -E '/(spring-test|spring-web|spring-boot-resttestclient)-[0-9]' | sed 's#.*/##' | LC_ALL=C sort | paste -sd' ' -)"
} > "$P/w.txt" 2>&1; pub "$P/w.txt" w
log mvc end
# ---- k + exercise: two more runs, each holding the K method AND every answer class: the API as it is (the number), the API changed (the string)
log exercise start
CHG='-Dspring.jackson.json.write.write-numbers-as-strings=true'
m13 x-number 'ev13x/**,ev13h.ThreeClientsTest#kNumberVersusString'; m13 x-string 'ev13x/**,ev13h.ThreeClientsTest#kNumberVersusString' "$CHG"
{ bash "$H/guard13.sh"; classes
  echo "K — the same calls on \$[0].mealsPerDay, each its own row, scoped per CALL. [number] = the API as it is (mvc-1, the first of the three runs; x-number agrees: $(cmp -s <(/usr/bin/grep -E '^EV13 K' "$P/mvc-1.body") <(/usr/bin/grep -E '^EV13 K' "$P/logs/x-number.log" | mask) && echo yes || echo no)); [string] = x-string, the API changed by $CHG (scratch only)"
  echo "K5's label (BLUE's NOTED half of RED #7): the probe printed 'value(2) on a string' for a call that ran value(2L) on \$[0].mealsPerDay; here K05 names the call it runs, and K06 runs what the old label said (value(2) on \$[0].name, a string)"
  for r in number string; do [ $r = number ] && f="$P/mvc-1.body" || f="$P/logs/x-string.log"
    echo "[$r] maven exit $([ $r = number ] && sed -n 's/^maven exit \([0-9]*\).*/\1/p' "$f" | head -1 || sed -n 's/^MAVEN-EXIT //p' "$f") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$([ $r = number ] && echo "$P/logs/mvc-1.log" || echo "$f")")"
    /usr/bin/grep -E '^EV13 K[0-9]+ ' "$f" | mask | sed "s/^EV13 /  [$r] /"; done; } > "$P/k.txt" 2>&1; pub "$P/k.txt" k
{ bash "$H/guard13.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "how the API is changed: $(sed -n 's/^CHANGED: //p' exercise/QUESTION.txt)"
  echo "answer files (md5 first 8): $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(cmd5 exercise/$a/MealsPerDayTest.java)"; done)"
  echo "lines differing (diff, '>' lines): solution vs shipped $(diff exercise/MealsPerDayTest.java exercise/solution/MealsPerDayTest.java | /usr/bin/grep -c '^>') (the client and the assertion) · also-solved-value-is-2 vs shipped $(diff exercise/MealsPerDayTest.java exercise/also-solved-value-is-2/MealsPerDayTest.java | /usr/bin/grep -c '^>') · near-miss-value-2 vs shipped $(diff exercise/MealsPerDayTest.java exercise/near-miss-value-2/MealsPerDayTest.java | /usr/bin/grep -c '^>') · near-miss-value-2.0 vs shipped $(diff exercise/MealsPerDayTest.java exercise/near-miss-value-2.0/MealsPerDayTest.java | /usr/bin/grep -c '^>') · near-miss-tester-string vs solution $(diff exercise/solution/MealsPerDayTest.java exercise/near-miss-tester-string/MealsPerDayTest.java | /usr/bin/grep -c '^>')"
  for r in number string; do echo "exercise run [$r]: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/x-$r.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/x-$r.log") · $(/usr/bin/grep -cE 'Tests run:.*-- in ev13x\.' "$P/logs/x-$r.log") classes ran · the JSON it served: $(/usr/bin/grep -oE '^EV13 K0 the JSON: \[\{"name":"Ravi","mealsPerDay":[^,]+' "$P/logs/x-$r.log" | sed 's/^EV13 K0 the JSON: //')"; done
  echo "the solution's red on the string, AssertJ's lines: $(/usr/bin/grep -A4 -E 'ev13x\.solution\.MealsPerDayTest\.ravisMealsPerDayIsTwo -- Time elapsed' "$P/logs/x-string.log" | /usr/bin/grep -E '^(expected| but was)' | paste -sd'|' -)"
  echo "the solution's assertion line (grep -n in exercise/solution): $(/usr/bin/grep -n 'isEqualTo(2);' exercise/solution/MealsPerDayTest.java | cut -d: -f1) · Surefire's FAILLINEs in the string run (one per red class): $(/usr/bin/grep -E '^\[ERROR\]   MealsPerDayTest\.ravisMealsPerDayIsTwo:[0-9]+' "$P/logs/x-string.log" | sed -E 's/^\[ERROR\]   //; s/ +$//' | LC_ALL=C sort | paste -sd'|' -)"
  for a in $EXA; do EXLOGS="$P/logs" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ bash "$H/stale13.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README
python3 -I -B "$H/readme13.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the test users' generated password shape, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the password gates (harness/secrets13u.py) over the same files"; python3 -I -B "$H/secrets13u.py" $fl 2>&1; echo "  secrets13u exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk13.py" "$U" > "$P/chk.txt" 2>&1; echo "chk13 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard13.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
