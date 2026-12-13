#!/bin/bash
# c11-unit12/receipts.sh — Course 11 unit 12 "MockMvc": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit12/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, openssl, lsof; no network; NO container: Docker is read only by `ps` / `volume ls` for the guard line.)
# A HARNESS unit: no anchor change. before = after = ../c11-unit08/after (units 10 and 11 keep no after/; there is no unit 09 folder and
# nothing here names one); c11-tiffinbox is not edited. The harness class (harness/ev12h, package ev12h, outside com.tiffinbox: TiffinBoxApp's
# @ComponentScan("com.tiffinbox") cannot reach it; it is a test class, not a configuration class - S11.39) and the exercise answers (exercise/,
# copied as package ev12x.<answer>) go into a scratch copy only. ONE context per class: MockMvc and the socket (RANDOM_PORT, the JDK's
# HttpClient) in the same class, the same request described once and sent both ways. The two server.compression keys are the HARNESS's.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · json (J + K, 3 runs) · rows (D1-D4 + the control, the same 3 runs) · exercise
# (exercise/check.sh: shipped, solution, three near misses; each run as shipped and with the same-site attribute removed) · stale · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u12.XXXXXX); export P; H="$U/harness"; export H
. "$H/lib12.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22210-22219 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u12\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard12.sh" > /dev/null || { bash "$H/guard12.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard12.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run/secrets"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit08/after "$P/h" 2>/dev/null || cp -R ../c11-unit08/after "$P/h"; find "$P/h" -maxdepth 2 -type d -name target -exec rm -rf {} +
TJ="$P/h/tiffinbox-web/src/test/java"
mkdir -p "$TJ/ev12h"; cp "$H"/ev12h/*.java "$TJ/ev12h/"
for a in broken:SessionCookieSameSiteTest.java solution:solution/SessionCookieSameSiteTest.java weakened:near-miss-weakened/SessionCookieSameSiteTest.java httponly:near-miss-httponly/SessionCookieSameSiteTest.java mockmvcexists:near-miss-mockmvc-exists/SessionCookieSameSiteTest.java; do
  k=${a%%:*}; f=${a#*:}; mkdir -p "$TJ/ev12x/$k"; sed "s/^package ev12x;$/package ev12x.$k;/" "exercise/$f" > "$TJ/ev12x/$k/SessionCookieSameSiteTest.java"; done
PARTS="tree json rows exercise stale scan chk"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
classes() { echo "CLASS md5 (first 8) MockMvcVsSocketTest.java $(cmd5 "$H/ev12h/MockMvcVsSocketTest.java") · the same file as EV12a's runs: $([ "$(md5 -q "$H/ev12h/MockMvcVsSocketTest.java" | cut -c1-16)" = "$EV12A" ] && echo yes || echo no)"; }
EV12A=e3b9f63d98ff8a18   # first 16 hex of md5(MockMvcVsSocketTest.java as EV12a ran it)
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 12 changes no anchor line: before = after = ../c11-unit08/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit08/after $(tree_md5 ../c11-unit08/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit08/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit08/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit08/after $(git rev-parse HEAD:c11-unit08/after 2>/dev/null) · equal: $([ "$(git rev-parse HEAD:c11-tiffinbox 2>/dev/null)" = "$(git rev-parse HEAD:c11-unit08/after 2>/dev/null)" ] && echo yes || echo no)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit08/after (ev12h/, ev12x/, MockMvcVsSocketTest, SessionCookieSameSiteTest): $(find ../c11-tiffinbox ../c11-unit08/after -path '*/ev12h*' -o -path '*/ev12x*' -o -name 'MockMvcVsSocketTest*' -o -name 'SessionCookieSameSiteTest*' | wc -l | tr -d ' ')"
  echo "the scratch copy vs ../c11-unit08/after: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | sed -E "s#$P/h/##; s#\.\./c11-unit08/after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/; s/^Files ([^ ]+) and .* differ$/~ \1/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "S11.39 harness / exercise files declaring a package com.tiffinbox or below: $(cat "$H"/ev12h/*.java exercise/SessionCookieSameSiteTest.java exercise/*/SessionCookieSameSiteTest.java | /usr/bin/grep -cE '^package com\.tiffinbox') · configuration or component annotations in them (@Configuration, @TestConfiguration, @Component): $(cat "$H"/ev12h/*.java exercise/SessionCookieSameSiteTest.java exercise/*/SessionCookieSameSiteTest.java | /usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component') · files added under the scratch copy's src/test/java/com/tiffinbox: $(diff -rq ../c11-unit08/after/tiffinbox-web/src/test/java/com/tiffinbox "$TJ/com/tiffinbox" | wc -l | tr -d ' ')"
  echo "harness package lines 'package ev12h;': $(cat "$H"/ev12h/*.java | /usr/bin/grep -cx 'package ev12h;') of $(ls "$H"/ev12h/*.java | wc -l | tr -d ' ') files · exercise files 'package ev12x;': $(cat exercise/SessionCookieSameSiteTest.java exercise/*/SessionCookieSameSiteTest.java | /usr/bin/grep -cx 'package ev12x;') of $(ls exercise/SessionCookieSameSiteTest.java exercise/*/SessionCookieSameSiteTest.java | wc -l | tr -d ' ')"
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
# ---- mvc: three runs of the one harness class; json and rows are cut from the same runs
log mvc start
N=${N_MVC:-3}; k=1; while [ $k -le $N ]; do m12 "mvc-$k" 'ev12h/**'; body "mvc-$k" > "$P/mvc-$k.body"; k=$((k + 1)); done
same=yes; k=2; while [ $k -le $N ]; do cmp -s "$P/mvc-1.body" "$P/mvc-$k.body" || same=no; k=$((k + 1)); done
[ $same = yes ] || for k in $(seq 1 $N); do sed "s/^/run-varying mvc-$k: /" "$P/mvc-$k.body" >> "$U/.r-json.run"; done
# one context, one request: the two sides of each D row, compared RAW (before masking) in every run: the same ctx id, the same req text
pairs() { local n=$1; for row in D1 D2 D3 D4; do
  a=$(/usr/bin/grep -E "^EV12 $row \[MockMvc\] " "$P/logs/$n.log" | sed -E 's/^.* (ctx=[0-9a-f]+) (req=[^·]+) ·.*$/\1 \2/')
  b=$(/usr/bin/grep -E "^EV12 $row \[socket\] " "$P/logs/$n.log" | sed -E 's/^.* (ctx=[0-9a-f]+) (req=[^·]+) ·.*$/\1 \2/')
  echo "$row $([ -n "$a" ] && [ "$a" = "$b" ] && echo yes || echo no)"; done; }
{ bash "$H/guard12.sh"; classes
  echo "EXPECT (EV12a 3/3, printed before the runs): J0 GREEN · FAILLINE j1 No value at JSON path \"\$[0].nam\" · j2 No value at JSON path \"\$[5].name\" · j3 JSON path \"\$[0].name\" expected:<Meera> but was:<Ravi> · K value(Object): \"2\" GREEN, \"02\" RED, 2 GREEN, 3 RED, 2L GREEN, 2.0 GREEN, 2.5 RED · value(Matcher): is(\"2\") RED, is(2) GREEN, equalTo(2) GREEN, equalTo(2L) RED, equalTo(3) RED"
  echo "MVC runs $N · the masked bodies identical in all $N: $same"
  sed -n '1p' "$P/mvc-1.body" | sed 's/^/  /'
  /usr/bin/grep -E '^EV12 (J|K)[0-9]+ |^FAILLINE |^RED |^SHAPE-FAIL|Tests run:' "$P/mvc-1.body" | sed 's/^/  /'; } > "$P/json.txt" 2>&1; pub "$P/json.txt" json
{ bash "$H/guard12.sh"; classes
  echo "EXPECT (EV12a 3/3): D1 MockMvc THREW ServletException … kitchen on fire · socket 500 keys [timestamp, status, error, path] · D2 (the harness's compression) MockMvc no Content-Encoding 140 bytes · socket gzip 101 bytes · D3 MockMvc 302 Location /login Set-Cookie [] · socket Location http://127.0.0.1:<port>/login JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax · D4 HEAD MockMvc 140 body bytes, Content-Length null · socket 0 bytes, Content-Length 140 · C1 equal yes · C2 only on the socket [content-encoding, transfer-encoding, vary]"
  echo "MVC runs $N (the same runs as .r-json.out) · the masked bodies identical in all $N: $same"
  for k in $(seq 1 $N); do echo "ROWS mvc-$k one context, one request (ctx id and request text equal on both sides, compared before masking): $(pairs "mvc-$k" | paste -sd' ' -)"; done
  /usr/bin/grep -E '^EV12 (D[1-4]S?|C[12]) |^SHAPE-FAIL' "$P/mvc-1.body" | sed 's/^/  /'; } > "$P/rows.txt" 2>&1; pub "$P/rows.txt" rows; log mvc end
# ---- exercise: every answer class, as shipped and with the same-site attribute removed (QUESTION.txt's REMOVED line)
log exercise start
m12 x-shipped 'ev12x/**'; m12 x-removed 'ev12x/**' '-Dserver.servlet.session.cookie.same-site='
{ bash "$H/guard12.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "how the attribute is removed: $(sed -n 's/^REMOVED: //p' exercise/QUESTION.txt)"
  echo "answer files (md5 first 8): shipped $(cmd5 exercise/SessionCookieSameSiteTest.java) · $(for d in solution near-miss-weakened near-miss-httponly near-miss-mockmvc-exists; do printf '%s %s · ' $d "$(cmd5 exercise/$d/SessionCookieSameSiteTest.java)"; done)"
  echo "lines differing (diff, '>' lines): solution vs shipped $(diff exercise/SessionCookieSameSiteTest.java exercise/solution/SessionCookieSameSiteTest.java | /usr/bin/grep -c '^>') (the transport) · near-miss-weakened vs solution $(diff exercise/solution/SessionCookieSameSiteTest.java exercise/near-miss-weakened/SessionCookieSameSiteTest.java | /usr/bin/grep -c '^>') · near-miss-httponly vs solution $(diff exercise/solution/SessionCookieSameSiteTest.java exercise/near-miss-httponly/SessionCookieSameSiteTest.java | /usr/bin/grep -c '^>') · near-miss-mockmvc-exists vs shipped $(diff exercise/SessionCookieSameSiteTest.java exercise/near-miss-mockmvc-exists/SessionCookieSameSiteTest.java | /usr/bin/grep -c '^>')"
  for r in shipped removed; do echo "exercise run [$r]: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/x-$r.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/x-$r.log") · $(/usr/bin/grep -cE 'Tests run:.*-- in ev12x\.' "$P/logs/x-$r.log") classes ran"; done
  echo "the solution's red with the attribute removed, AssertJ's lines (session id masked): $(/usr/bin/grep -A8 -E 'ev12x\.solution\.SessionCookieSameSiteTest\.theSessionCookieKeepsSameSite -- Time elapsed' "$P/logs/x-removed.log" | /usr/bin/grep -E '^(Expecting|to satisfy|to contain|  \[|  "SameSite)' | mask | paste -sd'|' -)"
  echo "the solution's assertion line (grep -n in exercise/solution): $(/usr/bin/grep -n 'assertThat(setCookie)' exercise/solution/SessionCookieSameSiteTest.java | cut -d: -f1) · Surefire's FAILLINEs in the removed run (simple class names; one per red class): $(/usr/bin/grep -E '^\[ERROR\]   SessionCookieSameSiteTest\.theSessionCookieKeepsSameSite:[0-9]+' "$P/logs/x-removed.log" | sed -E 's/^\[ERROR\]   //; s/ +$//' | LC_ALL=C sort -u | paste -sd'|' -)"
  for a in . solution near-miss-weakened near-miss-httponly near-miss-mockmvc-exists; do EXLOGS="$P/logs" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ bash "$H/stale12.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README
python3 -I -B "$H/readme12.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the test users' generated password shape, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the password gates (harness/secrets12u.py) over the same files"; python3 -I -B "$H/secrets12u.py" $fl 2>&1; echo "  secrets12u exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk12.py" "$U" > "$P/chk.txt" 2>&1; echo "chk12 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard12.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
