#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
# Course 10 (Spring Security — complete), unit 10 "HTTP Basic, and When It Is Acceptable" — the receipts. NO anchor change: before/ and
# after/ point at ../c10-unit09/after (unit 09's tree = c10-tiffinbox at 4ee14db); c10-tiffinbox is not touched (its git tree checked).
#   ./receipts.sh            every capture, each checked by harness/chk10.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 10 = 21490-21499): 21490 TiffinBox (the anchor's jar) · 21491 the plain relay · 21492 A TLS LISTENER ON THIS MAC (a
# Python stand-in, never TiffinBox) · 21493 the relay in front of it · 21498 the exercise · 21499 never bound. Everything on 127.0.0.1.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s2 (git-ignored). The default
# store (H2 in memory); the `disabled` beat alone runs two starts on an H2 FILE database in the run folder (a run flag,
# --tiffinbox.jdbc-url, never an anchor edit) so one row can be switched off between them. No container. TiffinBox runs under env -i.
# THE DEMO HEADER IS THE ONLY CREDENTIAL EVER SHOWN (S10.37): the fixture's `U10 header` and `U10 decoded` lines
# (spring-security-complete/_builders/c10-demo-values.txt, md5-pinned in gate v4 and harness/gate10.py), each printed on a line that
# carries "demo value, never valid", and the receipts prove the running TiffinBox refuses it. Only the demo header ever passes through a
# relay or reaches the TLS listener; the run's real credentials go to 127.0.0.1:21490 directly, and harness/gate10.py greps every relay
# and listener byte for them (computed in memory from the secrets files, never written) = 0, with a planted control = 1.
# Credentials: per run the shutdown token, Asha's and Ravi's passwords and the remember-me key generated (600 files), handed to curl on
# standard input or from a 600 file, never on a command line; the TLS listener's self-signed certificate and key generated per run under
# .harness/run/tls/secrets/ (600, git-ignored), never printed; every capture masked (harness/gate10.py) and scanned by gate v4 (unit 10)
# before it is published; the run's secrets, the relay bytes, the certificate and the key deleted at exit (the trap).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
export C10_BUILDERS=${C10_BUILDERS:-"$D/../../spring-security-complete/_builders"}
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  rm -rf "$H"/run "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, relays, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask10() { python3 -I -B harness/gate10.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib10.sh || die "harness/lib10.sh"
FIX=$(python3 -I -B harness/gate10.py fixture) || die "the gate v4 or its fixture is absent or not pinned"

echo "== c10-unit10 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands -----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(docker -H "unix://$HOME/.orbstack/run/docker.sock" ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
mkdir -p "$H/out" "$H/tmp" "$H/run"

# ---- the seed clone, the tree, the build ---------------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST=unix:///nonexistent/docker.sock \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "$@" ) > "$log" 2>&1; rc=$?; return $rc; }
capture_build() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit10/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit10/.harness/run/tls/secrets/tls.key" && echo yes || echo no) · a .key / .pem outside secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-unit10/harness/x.key" && git -C "$D" check-ignore -q "c10-unit10/harness/x.pem" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  echo "unit 09's tree (before/ = after/ -> ../c10-unit09/after): $(python3 -I -B harness/chk10.py hash before) · ../c10-tiffinbox: $(python3 -I -B harness/chk10.py hash ../c10-tiffinbox)"
  echo "c10-tiffinbox's git tree $(git -C "$D" rev-parse HEAD:c10-tiffinbox) · HEAD:c10-unit09/after $(git -C "$D" rev-parse HEAD:c10-unit09/after) · its status lines $(git -C "$D" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  rm -rf $H/trees; mkdir -p $H/trees; cp -R after/ $H/trees/after; rm -rf $H/trees/after/target $H/trees/after/*/target
  local rc; gwait "the build" > /dev/null; mb after "$H/build-after.log" clean package -DskipTests; rc=$?
  echo "-- after (mvn -o clean package -DskipTests): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-after.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-after.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "build"
  rm -rf "$H/x"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/after" > /dev/null || die "extract"
  local ja=$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
  echo "BOOT-INF/lib: $(unzip -l $ja | $G -c 'BOOT-INF/lib/.*\.jar$') · Spring Security jars: $(unzip -l $ja | $G -oE 'spring-security-(web|config)-[0-9.]+\.jar' | sort | paste -sd' ' -) · H2: $(unzip -l $ja | $G -oE 'BOOT-INF/lib/h2-[0-9.]+\.jar' | sed 's#BOOT-INF/lib/##')"
  local sec=after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
  echo "the anchor's chain (TiffinBoxSecurity.java): httpBasic(Customizer.withDefaults()) $($G -c 'httpBasic(Customizer.withDefaults())' $sec) · formLogin $($G -c 'formLogin(' $sec) · a csrf( line in main sources $($G -rc 'csrf(' after/tiffinbox-web/src/main/java | awk -F: '{s+=$2} END {print s}') · ignoringRequestMatchers $($G -rc 'ignoringRequestMatchers' after/tiffinbox-web/src/main/java | awk -F: '{s+=$2} END {print s}')"; }

XA="$U/$H/x/after"; BB=http://127.0.0.1:21490; SEC=--logging.level.org.springframework.security=DEBUG
st() { $CURL -q --http1.1 -sS --max-time 15 -o /dev/null -w '%{http_code}' "$@"; }
q() { $G -cE 'from app_user' "$JV"; }

# ---- the anchor: challenge · wire · tls · every · wrong · csrf (one TiffinBox on 21490, the default store) -------------------------
capture_anchor() { gwait "the anchor" > /dev/null; tb anchor 21490 "$XA" --logging.level.org.hibernate.SQL=DEBUG --logging.level.org.springframework.security=DEBUG > $H/tmp/up.txt || die "anchor"
  local R=$H/run/anchor; UDIR=$R/secrets/tiffinbox/users; TRY=$R/secrets/try; JV=$R/jvm.log; JAR=$R/secrets/jar; mkdir -p $R/secrets/demo
  python3 -I -B harness/gate10.py demo $R/secrets/demo; local DH=$R/secrets/demo/demo-header DC=$R/secrets/demo/asha-demo.cfg

  { echo "CHALLENGE — GET /revenue with no credential (TiffinBox, unit 09's tree, 127.0.0.1:21490)"
    $CURL -q --http1.1 -sS --max-time 15 -D $H/tmp/h -o $H/tmp/b -w '-> %{http_code} %{content_type}\n' $BB/revenue
    tr -d '\r' < $H/tmp/h | $G -iE '^(WWW-Authenticate|Set-Cookie):' | sed -E 's/(JSESSIONID=)[^;]*/\1<session>/'
    echo "WWW-Authenticate lines $($G -ci '^WWW-Authenticate:' $H/tmp/h) · body $(sed -E 's/"timestamp":"[^"]*"/"timestamp":"<date>"/' $H/tmp/b)"
    echo "the same with Accept: text/html (a browser's ask) -> $($CURL -q --http1.1 -sS --max-time 15 -H 'Accept: text/html' -o /dev/null -w '%{http_code} Location %{redirect_url}' $BB/revenue | sed -E 's/:21490/:<port>/')"; } > $H/out/challenge-raw.txt 2>&1

  { echo "WIRE — the demo values against the running TiffinBox (127.0.0.1:21490, direct)"
    echo "  the fixture's demo header (the user 'demo') GET /revenue -> $(st -H @$DH $BB/revenue)"
    echo "  Asha with the demo password GET /revenue -> $(st -K $DC $BB/revenue)"
    echo "  controls, this run's real credentials (generated, never printed, handed to curl on standard input, direct - never through a relay):"
    echo "    Asha GET /revenue -> $(WHO=Asha cred | st -K - $BB/revenue) · Ravi GET /api/v1/customers/Ravi -> $(WHO=Ravi cred | st -K - $BB/api/v1/customers/Ravi)"
    echo "PLAIN HTTP THROUGH A RELAY ON 127.0.0.1 (harness/relay10.py: 21491 -> 21490, the client's bytes copied to a 600 file) — the demo header only"
    python3 -I harness/relay10.py 21491 21490 $R/secrets/raw-plain.bin 1 & local rp=$!; PIDS="$PIDS $rp"; local i=0
    until [ "$(listeners 21491)" = 1 ]; do i=$((i+1)); [ $i -lt 100 ] || die "relay"; sleep 0.05; done
    echo "  via the relay, the demo header GET /revenue -> $(st -H @$DH http://127.0.0.1:21491/revenue)"; wait $rp; forget $rp
    echo "  the relay's file: mode $(stat -f %Lp $R/secrets/raw-plain.bin)"
    python3 -I -B harness/gate10.py wire $R/secrets/raw-plain.bin $H/run; } > $H/out/wire-raw.txt 2>&1

  { echo "TLS — the same demo header through a relay to A TLS LISTENER ON THIS MAC (harness/tls10.py, a Python stand-in, NOT TiffinBox; TiffinBox's own TLS is unit 40's)"
    local T=$H/run/tls/secrets; mkdir -p $T; chmod 700 $H/run/tls $T
    (umask 077; openssl req -x509 -newkey rsa:2048 -nodes -keyout $T/tls.key -out $T/tls.crt -days 1 -subj /CN=localhost -addext subjectAltName=DNS:localhost > /dev/null 2>&1) || die "openssl"
    echo "  a self-signed certificate and key generated for this run (openssl req -x509, RSA 2048, CN=localhost, 1 day) under .harness/run/tls/secrets/: modes $(stat -f %Lp $T/tls.crt) $(stat -f %Lp $T/tls.key) · git-ignored: $(git -C "$D" check-ignore -q "c10-unit10/$T/tls.key" && echo yes || echo no) · never printed"
    python3 -I harness/tls10.py 21492 $T/tls.crt $T/tls.key $T/tls-plain.bin & local tp=$!; PIDS="$PIDS $tp"; local i=0
    until [ "$(listeners 21492)" = 1 ]; do i=$((i+1)); [ $i -lt 100 ] || die "tls listener"; sleep 0.05; done
    python3 -I harness/relay10.py 21493 21492 $T/raw-tls.bin 1 & local rp=$!; PIDS="$PIDS $rp"; i=0
    until [ "$(listeners 21493)" = 1 ]; do i=$((i+1)); [ $i -lt 100 ] || die "tls relay"; sleep 0.05; done
    echo "  via the relay (21493 -> 21492), https, the demo header, curl trusting only this run's certificate -> $(st --cacert $T/tls.crt -H @$DH https://localhost:21493/revenue) (the TLS listener on this Mac answers 401 to everyone)"
    wait $rp; forget $rp; wait $tp; forget $tp
    python3 -I -B harness/gate10.py tls $T/raw-tls.bin $T/tls-plain.bin $H/run
    rm -f $T/tls.key $T/tls.crt $T/raw-tls.bin $T/tls-plain.bin
    echo "  the key, the certificate and both byte files deleted: $([ -z "$(ls -A $T)" ] && echo yes || echo no) · listeners 21491-21493 $(( $(listeners 21491) + $(listeners 21492) + $(listeners 21493) ))"; } > $H/out/tls-raw.txt 2>&1

  { echo "EVERY — Basic resends the password on every request: Asha GET /revenue twice (this run's credential, direct; app_user statements read off Hibernate's SQL log)"
    local n0 n1 n2 w1 w2 l0; n0=$(q); l0=$(wc -l < $JV)
    w1=$(WHO=Asha cred | $CURL -q --http1.1 -sS --max-time 15 -K - -D $H/tmp/h1 -o /dev/null -w '%{http_code}' $BB/revenue); sleep 0.3; n1=$(q)
    w2=$(WHO=Asha cred | $CURL -q --http1.1 -sS --max-time 15 -K - -D $H/tmp/h2 -o /dev/null -w '%{http_code}' $BB/revenue); sleep 0.3; n2=$(q)
    echo "  request 1 -> $w1 · app_user statements $((n1-n0)) · Set-Cookie lines $($G -ci '^Set-Cookie:' $H/tmp/h1)"
    echo "  request 2 -> $w2 · app_user statements $((n2-n1)) · Set-Cookie lines $($G -ci '^Set-Cookie:' $H/tmp/h2)"
    local c1 c2; c1=$($G -ci '^Set-Cookie:' $H/tmp/h1); c2=$($G -ci '^Set-Cookie:' $H/tmp/h2)
    echo "  requests with exactly 1 app_user statement: $(( ( (n1-n0) == 1 ) + ( (n2-n1) == 1 ) )) of 2 · requests that set a cookie: $(( (c1 > 0) + (c2 > 0) )) of 2"
    echo "  the statement (Hibernate's SQL log, the first one): $(tail -n +$((l0+1)) $JV | $G -m1 -E 'from app_user' | sed -E 's/^.*(select )/\1/' | cut -c1-160)"; } > $H/out/every-raw.txt 2>&1

  { echo "WRONG — Asha with a wrong password (generated for the attempt, 600) GET /revenue"
    local a0; a0=$(wc -l < $JV)
    echo "  -> $( (umask 077; mkdir -p $TRY; openssl rand -hex 16 > $TRY/wrong); printf 'user = "Asha:%s"\n' "$(cat $TRY/wrong)" | st -K - $BB/revenue)"
    sleep 0.3; echo "  the log: $(tail -n +$((a0+1)) $JV | $G -oE 'BadCredentialsException|DisabledException|Failed to authenticate since [^:]*' | sort -u | paste -sd' ' -)"; } > $H/out/wrong-raw.txt 2>&1

  { echo "CSRF — a Basic write: POST /customers (JSON) as Asha, this run's credential"
    local a0; a0=$(wc -l < $JV)
    echo "  without a CSRF token -> $(WHO=Asha cred | st -K - -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Kiran","mealsPerDay":1,"pricePerMeal":100,"mealType":"VEG"}' $BB/customers)"
    sleep 0.3; echo "  the log: $(tail -n +$((a0+1)) $JV | $G -oE 'Invalid CSRF token found for [^ ]*|Responding with 403 status code' | sed -E 's#:21490#:<port>#' | sort -u | paste -sd' ' -)"
    echo "  the CSRF client (S10.22): GET /login with a fresh 600 jar -> $(csrf_obtain $BB/login "$JAR" $R/secrets/csrf)"
    echo "  with the jar's session and its token (X-CSRF-TOKEN from the 600 file) -> $(WHO=Asha csrf_write $R/secrets/csrf -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Kiran","mealsPerDay":1,"pricePerMeal":100,"mealType":"VEG"}' $BB/customers)"
    echo "  then GET /api/v1/customers/Kiran as Asha -> $(WHO=Asha cred | st -K - $BB/api/v1/customers/Kiran)"
    rm -f $R/secrets/csrf2; local o rc; o=$(WHO=Asha csrf_write $R/secrets/csrf2 -o /dev/null -w '%{http_code}' -X POST $BB/customers); rc=$?; echo "  the CSRF client with no token file: $o (exit $rc)"; } > $H/out/csrf-raw.txt 2>&1
  termstop anchor 21490 >> $H/out/csrf-raw.txt; }

# ---- disabled: one row switched off between two starts on an H2 file database (a run flag; the anchor's code unchanged) --------------
capture_disabled() { local DB=$H/run/dbfile URL="--tiffinbox.jdbc-url=jdbc:h2:file:./../dbfile/tb;DB_CLOSE_DELAY=-1"; mkdir -p $DB
  { echo "DISABLED — Ravi's row switched off (app_user.enabled = FALSE) between two starts on an H2 file database (--tiffinbox.jdbc-url, a run flag)"
    gwait "dis1" > /dev/null; tb dis1 21490 "$XA" "$URL" > $H/tmp/up.txt; sed 's/^ *//; s/^/  /' $H/tmp/up.txt
    UDIR=$H/run/dis1/secrets/tiffinbox/users; TRY=$H/run/dis1/secrets/try
    echo "  start 1: Ravi GET /api/v1/customers/Ravi -> $(WHO=Ravi cred | st -K - $BB/api/v1/customers/Ravi) · Asha GET /revenue -> $(WHO=Asha cred | st -K - $BB/revenue)"
    termstop dis1 21490 > $H/tmp/up.txt; sed 's/^ *//; s/^/  /' $H/tmp/up.txt
    echo "  H2's own shell (org.h2.tools.Shell from the anchor's lib/): $(cd $DB && java -cp "$(ls "$XA"/lib/h2-[0-9]*.jar)" org.h2.tools.Shell -url 'jdbc:h2:file:./tb' -user '' -password '' -sql "UPDATE app_user SET enabled = FALSE WHERE username = 'Ravi'" 2>&1 | tr -d '\r' | sed -E 's/, [0-9]+ ms\)/, <ms> ms)/' | paste -sd' ' -)"
    echo "  rows now: $(cd $DB && java -cp "$(ls "$XA"/lib/h2-[0-9]*.jar)" org.h2.tools.Shell -url 'jdbc:h2:file:./tb' -user '' -password '' -sql "SELECT username, enabled FROM app_user ORDER BY username" 2>&1 | tr -d '\r' | $G -E '^(Asha|Ravi|Meera|Sunil|Priya) ' | tr -s ' ' | paste -sd',' -)"
    gwait "dis2" > /dev/null; tb dis2 21490 "$XA" "$URL" $SEC > $H/tmp/up.txt; sed 's/^ *//; s/^/  /' $H/tmp/up.txt; JV=$H/run/dis2/jvm.log; local a0; a0=$(wc -l < $JV)
    echo "  start 2 (the same file, the same stored hashes; start 1's passwords): Ravi -> $(WHO=Ravi cred | st -K - $BB/api/v1/customers/Ravi) · Asha GET /revenue -> $(WHO=Asha cred | st -K - $BB/revenue)"
    sleep 0.3; echo "  the log for Ravi: $(tail -n +$((a0+1)) $JV | $G -oE 'DisabledException|User is disabled|BadCredentialsException' | sort -u | paste -sd' ' -)"
    termstop dis2 21490 > $H/tmp/up.txt; sed 's/^ *//; s/^/  /' $H/tmp/up.txt; } > $H/out/disabled-raw.txt 2>&1; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "broken vs solution: $(diff exercise/solution/post.sh exercise/post.sh | $G -c '^[<>]') lines different · refused/post.sh = the broken post.sh: $(cmp -s exercise/post.sh exercise/refused/post.sh && echo yes || echo no) · refused/TiffinBoxSecurity.java vs the anchor's: $(diff after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java exercise/refused/TiffinBoxSecurity.java | $G -c '^[<>]') lines added"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "the exercise" > /dev/null
      echo "-- $sh exercise/check.sh <after> 21498 <run> $v"; $sh exercise/check.sh "$XA" 21498 $H/run/ex $v 2>&1; echo "   exit $?"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask10 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk10.py check "$n" "$H/out/$n.m" || die "chk10 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XA" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

capture_build > $H/out/build-raw.txt 2>&1; cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt
capture_anchor
# the gate over the relay captures BEFORE the run's secrets go (S10.37: their real credentials must be 0 in every relay / listener capture)
for n in challenge wire tls every wrong csrf; do pub $n $H/out/$n-raw.txt; done
capture_disabled; pub disabled $H/out/disabled-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate10.py plant "$H/run"; echo "chk10's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk10.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk10.py plantself $H/out/plants.m || die "a plant of the plants check passed"
# the secrets gate v4 over every capture about to be published, with the run's own values still on disk (S10.6 / S10.37)
python3 -I -B harness/gate10.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "unit09-after-tree $(python3 -I -B harness/chk10.py hash after)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets, relay bytes, certificate and key deleted at exit"
