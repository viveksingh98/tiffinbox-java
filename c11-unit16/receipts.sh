#!/bin/bash
# c11-unit16/receipts.sh — Course 11 unit 16 "Testing HTTP Clients": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit16/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, openssl, lsof; no network; NO container: Docker is read only by `ps` / `volume ls` for the guard line; NO WireMock.)
# A HARNESS unit (the fallback form, ⚑S3-5): no anchor change. before = after = ../c11-unit15/after's anchor = ../c11-unit14/after (unit 14
# moved the anchor; units 15 and 16 keep no after/; c11-tiffinbox is not edited). The harness classes (harness/ev16h: MockServerTest,
# LoopbackServerTest, ComponentsOnlyTest, Lines; harness/ev16t: NoConfigurationTest — packages ev16h / ev16t, outside com.tiffinbox, S11.39) and
# the exercise answers (exercise/, copied as package ev16x.<answer>) go into the CLIENT module's test tree of a scratch copy only.
# The two sides, one plain name each (lesson 21): "the mock server" = Spring's MockRestServiceServer; "the loopback server" = the JDK's
# com.sun.net.httpserver.HttpServer bound on 127.0.0.1 with port 0 inside the test JVM (the port read back and printed masked <port>).
# Captures (.r-<name>.out, md5 in receipts.md5): tree · layout (L) · mock (M) · socket (S) · table (T) · journal (H, N runs) · exercise ·
# names (lesson 20) · stale · scan · chk. Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. The client's
# read limit and the loopback server's hold are harness literals: never printed. Nothing assumes HEAD~1.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u16.XXXXXX); export P; H="$U/harness"; export H; A="$(cd ../c11-unit14/after && pwd)"; export A
. "$H/lib16.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22250-22259 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u16\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard16.sh" > /dev/null || { bash "$H/guard16.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard16.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run/secrets" "$P/xml"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R "$A" "$P/h" 2>/dev/null || cp -R "$A" "$P/h"; find "$P/h" -maxdepth 2 -type d -name target -exec rm -rf {} +
TJ="$P/h/tiffinbox-client/src/test/java"
mkdir -p "$TJ/ev16h" "$TJ/ev16t"; cp "$H"/ev16h/*.java "$TJ/ev16h/"; cp "$H"/ev16t/*.java "$TJ/ev16t/"
EXA=". solution also-rest-client-exception also-cause-io-exception also-io-error-words near-miss-socket-cause-class near-miss-root-cause-socket-timeout near-miss-exactly-rest-client-exception"
for a in $EXA; do [ $a = . ] && k=broken || k=$(echo $a | tr -d '.-'); mkdir -p "$TJ/ev16x/$k"
  sed "s/^package ev16x;$/package ev16x.$k;/" "exercise/$a/TransportFailureTest.java" > "$TJ/ev16x/$k/TransportFailureTest.java"; done
PARTS="tree layout mock socket table journal exercise names stale scan chk"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
SRCS="ev16h/Lines.java ev16h/MockServerTest.java ev16h/LoopbackServerTest.java ev16h/ComponentsOnlyTest.java ev16t/NoConfigurationTest.java"
srcs_md5() { for f in $SRCS; do cat "$H/$f"; done | md5 -q | cut -c1-16; }
classes() { echo "CLASS md5 (first 8) $(for f in $SRCS; do printf '%s %s · ' "$(basename "$f")" "$(cmd5 "$H/$f")"; done)the five together (first 16) $(srcs_md5)"; }
ALLSRC() { cat "$H"/ev16h/*.java "$H"/ev16t/*.java exercise/TransportFailureTest.java exercise/*/TransportFailureTest.java; }
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 16 changes no anchor line: before = after = ../c11-unit14/after (unit 15 kept no after/ either; in this folder $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit14/after $(tree_md5 ../c11-unit14/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit14/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit14/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit14/after $(git rev-parse HEAD:c11-unit14/after 2>/dev/null) · equal: $([ "$(git rev-parse HEAD:c11-tiffinbox 2>/dev/null)" = "$(git rev-parse HEAD:c11-unit14/after 2>/dev/null)" ] && echo yes || echo no)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit14/after (ev16h/, ev16t/, ev16x/, MockServerTest, LoopbackServerTest, TransportFailureTest): $(find ../c11-tiffinbox ../c11-unit14/after -path '*/ev16[htx]*' -o -name 'MockServerTest*' -o -name 'LoopbackServerTest*' -o -name 'TransportFailureTest*' | wc -l | tr -d ' ')"
  echo "the scratch copy vs ../c11-unit14/after: $(diff -rq --exclude=target ../c11-unit14/after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target ../c11-unit14/after "$P/h" | sed -E "s#$P/h/##; s#\.\./c11-unit14/after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/; s/^Files ([^ ]+) and .* differ$/~ \1/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "S11.39 harness / exercise files declaring a package com.tiffinbox or below: $(ALLSRC | /usr/bin/grep -cE '^package com\.tiffinbox') · configuration or component annotations in them (@SpringBootConfiguration, @Configuration, @TestConfiguration, @Component): $(ALLSRC | /usr/bin/grep -cE '^[[:space:]]*@(SpringBoot|Test)?Configuration\b|^[[:space:]]*@Component\b') (nested in MockServerTest and ComponentsOnlyTest, package ev16h) · files added under the scratch copy's src/test/java/com/tiffinbox: $(diff -rq "$A/tiffinbox-client/src/test/java/com/tiffinbox" "$TJ/com/tiffinbox" | wc -l | tr -d ' ')"
  echo "harness package lines: 'package ev16h;' $(cat "$H"/ev16h/*.java | /usr/bin/grep -cx 'package ev16h;') of $(ls "$H"/ev16h/*.java | wc -l | tr -d ' ') files · 'package ev16t;' $(cat "$H"/ev16t/*.java | /usr/bin/grep -cx 'package ev16t;') of $(ls "$H"/ev16t/*.java | wc -l | tr -d ' ') · exercise files 'package ev16x;' $(cat exercise/TransportFailureTest.java exercise/*/TransportFailureTest.java | /usr/bin/grep -cx 'package ev16x;') of $(ls exercise/TransportFailureTest.java exercise/*/TransportFailureTest.java | wc -l | tr -d ' ')"
  echo "S11.6 a literal port in the harness / exercise sources (InetSocketAddress with a number other than 0, or host:digits): $(ALLSRC | /usr/bin/grep -cE 'InetSocketAddress\([^,]+, *[1-9][0-9]*\)|(127\.0\.0\.1|localhost):[0-9]') · InetSocketAddress(\"127.0.0.1\", 0) lines: $(ALLSRC | /usr/bin/grep -cE 'InetSocketAddress\("127\.0\.0\.1", 0\)')"
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- the runs: N runs, each the whole harness + every exercise answer class in one Maven run of the client module
log runs start
N=${N_RUNS:-3}; k=1
while [ $k -le $N ]; do m16 "run-$k"; body "run-$k" > "$P/run-$k.body"; rows "run-$k" > "$P/run-$k.rows"
  /usr/bin/grep -E '^EV16R ' "$P/logs/run-$k.log" | sed "s/^/run-$k: /" >> "$U/.r-words.run"; k=$((k + 1)); done
sed -E 's/^ROW run-1 /ROW /' "$P/run-1.rows" > "$P/rows.r1"; same=yes; k=2
while [ $k -le $N ]; do sed -E 's/^ROW run-[0-9]+ /ROW /' "$P/run-$k.rows" | cmp -s - "$P/rows.r1" || same=no
  /usr/bin/grep -E '^EV16 [MS]' "$P/run-$k.body" | cmp -s - <(/usr/bin/grep -E '^EV16 [MS]' "$P/run-1.body") || same=no; k=$((k + 1)); done
[ $same = yes ] || for k in $(seq 1 $N); do sed "s/^/run-varying run-$k: /" "$P/run-$k.rows" >> "$U/.r-runs.run"; done
log runs end
B1="$P/run-1.body"; R1="$P/run-1.rows"
ev() { /usr/bin/grep -E "^EV16 $1" "$B1" | sed 's/^/  /'; }
rowof() { /usr/bin/grep -E "^ROW run-1 $1 " "$R1" | sed -E 's/^ROW run-1 //'; }
runline() { echo "runs: $N · the $N runs give the same ROW and EV16 lines: $same · maven exit / Downloading from / java listeners left, per run: $(k=1; while [ $k -le $N ]; do printf 'run-%s %s/%s/%s · ' $k "$(sed -n 's/^MAVEN-EXIT //p' "$P/logs/run-$k.log")" "$(/usr/bin/grep -c 'Downloading from' "$P/logs/run-$k.log")" "$(sed -n 's/^LISTENERS-AFTER //p' "$P/logs/run-$k.log")"; k=$((k + 1)); done)"; }
# ---- layout (L)
{ bash "$H/guard16.sh"; classes; runline
  echo "LAYOUT — @RestClientTest in tiffinbox-client (run 1, per METHOD from Surefire's XML)"
  echo "  the search: @SpringBootConfiguration / @SpringBootApplication in tiffinbox-client — committed sources (src/): $(/usr/bin/grep -rlE '@SpringBootConfiguration|@SpringBootApplication' "$A/tiffinbox-client/src" | wc -l | tr -d ' ') files · generated sources after the run (target/generated-sources): $(/usr/bin/grep -rlE '@SpringBootConfiguration|@SpringBootApplication' "$P/h/tiffinbox-client/target/generated-sources" 2>/dev/null | wc -l | tr -d ' ') files · main source folder src/main present: $([ -d "$A/tiffinbox-client/src/main" ] && echo yes || echo no) · the harness's own (nested, ev16h): $(cat "$H"/ev16h/*.java | /usr/bin/grep -cE '^[[:space:]]*@SpringBootConfiguration')"
  echo "  the client: ApiApi is generated — $(cd "$P/h" && find tiffinbox-client/target/generated-sources -name ApiApi.java | head -1) · its method one(): $(/usr/bin/grep -hE 'ResponseEntity<Customer> one\(' $(find "$P/h/tiffinbox-client/target/generated-sources" -name ApiApi.java) | sed -E 's/^[[:space:]]+//' | head -1)"
  echo "  L1 @RestClientTest with no configuration of its own (ev16t.NoConfigurationTest): $(rowof 'ev16t\.NoConfigurationTest#[A-Za-z]*' | sed -E 's/^[^]]*\] //')"
  echo "  L2 a nested @SpringBootConfiguration, no @Import, @RestClientTest(components = CustomerReader.class) (ev16h.ComponentsOnlyTest): $(rowof 'ev16h\.ComponentsOnlyTest#componentsAlone' | sed -E 's/^[^]]*\] //')"
  echo "  L3 the fix — a nested @SpringBootConfiguration with @Import(CustomerReader.class) (ev16h.MockServerTest): $(rowof 'ev16h\.MockServerTest#theMockServer' | sed -E 's/^[^]]*\] //')"
  ev 'L3 '
  echo "  the request factory on each side, by class name:"; ev 'M0 '; ev 'S0 the loopback server.s client'
} > "$P/layout.txt" 2>&1; pub "$P/layout.txt" layout
# ---- mock (M)
{ bash "$H/guard16.sh"; runline
  echo "MOCK — $MOCK_NAME (MockRestServiceServer bound by @RestClientTest), rows M1..M6 as run 1 printed them (each: the exception's class and text, then the Spring frame that raised it and its cause)"
  ev 'M[1-6] '
  echo "  the test that holds them: $(rowof 'ev16h\.MockServerTest#theMockServer' | sed -E 's/^[^]]*\] //')"
} > "$P/mock.txt" 2>&1; pub "$P/mock.txt" mock
# ---- socket (S)
{ bash "$H/guard16.sh"; runline
  echo "SOCKET — $SOCK_NAME (the JDK's com.sun.net.httpserver.HttpServer, port 0 on 127.0.0.1), rows S0..S4 as run 1 printed them"
  ev 'S0 JDK'; ev 'S0 the loopback server bound'; ev 'S[1-4] '; ev 'S0 after stop'; ev 'S4R '
  SW=$(/usr/bin/grep -oE 'from the jar spring-web-[0-9.]+\.jar' "$B1" | head -1 | sed 's/from the jar //'); SWJ=$(find "$P/m2/org/springframework/spring-web" -name "$SW" | head -1)
  echo "  who writes the words after the URL (javap -c on $SW, the jar the run printed: JdkClientHttpRequest\$TimeoutHandler.handleCancellationException): $(javap -c -p -classpath "$SWJ" 'org.springframework.http.client.JdkClientHttpRequest$TimeoutHandler' 2>/dev/null | /usr/bin/grep -oE 'class java/net/http/HttpTimeoutException|Method java/util/concurrent/CancellationException\.getMessage|Method java/net/http/HttpTimeoutException\."<init>":\(Ljava/lang/String;\)V' | paste -sd'|' -) - it wraps the CancellationException's own message (where that message is written: NOT MEASURED)"
  echo "  the cancellation's words after the URL are masked <the cancellation's words> in every capture: they vary run to run (their counts per run: .r-words.run, not hashed)"
  echo "  S5 (a body shorter than its Content-Length after a stop) stays DROPPED: not distinct (the probe and BLUE printed the same 'Request cancelled' line) - not run here"
  echo "  java listeners of this receipt's runs left after each run (lsof, by the scratch path): $(k=1; while [ $k -le $N ]; do printf 'run-%s %s · ' $k "$(sed -n 's/^LISTENERS-AFTER //p' "$P/logs/run-$k.log")"; k=$((k + 1)); done)listeners in this unit's band 22250-22259 now: $(lsof -nP -iTCP:22250-22259 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' ')"
  echo "  the test that holds them: $(rowof 'ev16h\.LoopbackServerTest#theLoopbackServer' | sed -E 's/^[^]]*\] //')"
} > "$P/socket.txt" 2>&1; pub "$P/socket.txt" socket
# ---- table (T): per row, the mock's text vs the loopback server's, compared by command (class and text, the side's label cut)
txt() { /usr/bin/grep -E "^EV16 $1 [^:]* :: " "$B1" | head -1 | sed -E 's/^EV16 [^:]* :: //'; }
cmp2() { a=$(txt "$2"); b=$(txt "$3"); [ -n "$a" ] && [ -n "$b" ] || { echo "  ROW $1 | MISSING a capture: mock [$a] · socket [$b]"; return; }
  ca=${a%%:*}; cb=${b%%:*}; ce=$([ "$ca" = "$cb" ] && echo yes || echo no)
  if [ "$a" = "$b" ]; then echo "  ROW $1 | SAME | class equal $ce · text equal yes | mock $2: $a | socket $3: $b"; else echo "  ROW $1 | DIFFERENT | class equal $ce · text equal no | mock $2: $a | socket $3: $b"; fi; }
frame() { /usr/bin/grep -E "^EV16 $1 [^:]* :: raised in " "$B1" | head -1 | sed -E 's/^EV16 [^:]* :: raised in //; s/ · cause .*//'; }
cause() { /usr/bin/grep -E "^EV16 $1 [^:]* :: raised in " "$B1" | head -1 | sed -E 's/.* · cause //'; }
{ runline
  echo "TABLE — the same situations on $MOCK_NAME and $SOCK_NAME (run 1), compared by command: SAME = the class and the text are equal byte for byte; DIFFERENT = they are not"
  cmp2 "the expected request" M1 S1
  cmp2 "a 503" M4 S2
  cmp2 "a malformed body" M5 S3
  cmp2 "the client stops reading (mock: withException; socket: the server holds the answer)" M6 S4
  echo "  mock-only rows (no socket sibling - the mock server's own checks): M2 unexpected request · M3 verify()"
  echo "  WHO RAISED the 503 and the malformed-body rows (the first Spring frame, each side): 503 mock $(frame M4) · socket $(frame S2) · malformed mock $(frame M5) · socket $(frame S3) - RestClient's own handling after a response exists, the same code on both sides: these rows show the CLIENT's handling, not how close the mock is to a server"
  echo "  the causes - 503: mock $(cause M4) · socket $(cause S2) · malformed: mock $(cause M5) · socket $(cause S3)"
  echo "  WHO RAISED the stop-reading row: mock $(frame M6) · socket $(frame S4); the causes: mock $(cause M6) · socket $(cause S4); the text after the URL - mock: the test's own words (withException), socket: the cancellation's words, passed on by spring-web"
} > "$P/table.txt" 2>&1; pub "$P/table.txt" table
# ---- journal (H): the header KEYS each side saw, in each of the N runs
{ runline
  echo "JOURNAL — the header keys each side saw for GET /api/v1/customers/Ravi (S1 / M1), per run; counted by the harness (TreeMap size), never typed"
  k=1; while [ $k -le $N ]; do
    echo "  run-$k mock:   $(/usr/bin/grep -E '^EV16 M journal ' "$P/run-$k.body" | head -1 | sed -E 's/.* · (keys .*)$/\1/')"
    echo "  run-$k socket: $(/usr/bin/grep -E '^EV16 S journal the loopback server saw GET /api/v1/customers/Ravi ' "$P/run-$k.body" | head -1 | sed -E 's/.* · (keys .*)$/\1/')"; k=$((k + 1)); done
  ms=$(k=1; while [ $k -le $N ]; do /usr/bin/grep -E '^EV16 M journal ' "$P/run-$k.body" | head -1 | sed -E 's/.* · keys [0-9]+ (\[[^]]*\]).*/\1/'; k=$((k + 1)); done | sort -u | wc -l | tr -d ' ')
  ss=$(k=1; while [ $k -le $N ]; do /usr/bin/grep -E '^EV16 S journal the loopback server saw GET /api/v1/customers/Ravi ' "$P/run-$k.body" | head -1 | sed -E 's/.* · keys [0-9]+ (\[[^]]*\]).*/\1/'; k=$((k + 1)); done | sort -u | wc -l | tr -d ' ')
  echo "  distinct key sets across the $N runs: mock $ms · socket $ss (1 = the same set every run)"
  echo "  every socket request of run 1 (S1..S4) saw the same key set: $(/usr/bin/grep -E '^EV16 S journal ' "$B1" | sed -E 's/.* · keys [0-9]+ (\[[^]]*\]).*/\1/' | sort -u | wc -l | tr -d ' ') distinct set(s) over $(/usr/bin/grep -cE '^EV16 S journal ' "$B1") requests"
  echo "  the keys on the socket side and not on the mock side: $(comm -13 <(/usr/bin/grep -E '^EV16 M journal ' "$B1" | head -1 | sed -E 's/.* · keys [0-9]+ \[([^]]*)\].*/\1/' | tr ',' '\n' | sed 's/^ //' | sort) <(/usr/bin/grep -E '^EV16 S journal the loopback server saw GET /api/v1/customers/Ravi ' "$B1" | head -1 | sed -E 's/.* · keys [0-9]+ \[([^]]*)\].*/\1/' | tr ',' '\n' | sed 's/^ //' | sort) | paste -sd',' - | sed 's/,/, /g')"
  echo "  what made the upgrade offer, read from run 1 (lesson 18: this module's class path, this JDK):"; ev 'S0 JDK'; ev 'S0 the loopback server.s client'
  echo "  the mock side's request object: $(/usr/bin/grep -E '^EV16 M journal ' "$B1" | head -1 | sed -E 's/.* as ([^ ]+) · .*/\1/') - the request never reaches an HTTP client"
} > "$P/journal.txt" 2>&1; pub "$P/journal.txt" journal
# ---- exercise
{ bash "$H/guard16.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(cmd5 exercise/$a/TransportFailureTest.java)"; done)"
  echo "lines differing from the shipped file (diff, '<' and '>' lines): $(for a in $EXA; do [ $a = . ] && continue; printf '%s %s · ' $a "$(diff exercise/TransportFailureTest.java exercise/$a/TransportFailureTest.java | /usr/bin/grep -cE '^[<>]')"; done)"
  echo "the one line each answer holds in checkTheFailure: $(for a in $EXA; do printf '%s: %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(/usr/bin/grep -E 'assertThatThrownBy\(call\)' exercise/$a/TransportFailureTest.java | sed -E 's/^[[:space:]]+//')"; done)"
  for a in $EXA; do EXROWS="$P" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise
# ---- names (lesson 20) and stale readers
{ bash "$H/names16.sh"; } > "$P/names.txt" 2>&1; pub "$P/names.txt" names
{ bash "$H/stale16.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README
python3 -I -B "$H/readme16.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the password gates (harness/secrets16u.py) over the same files"; python3 -I -B "$H/secrets16u.py" $fl 2>&1; echo "  secrets16u exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk16.py" "$U" > "$P/chk.txt" 2>&1; echo "chk16 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard16.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
