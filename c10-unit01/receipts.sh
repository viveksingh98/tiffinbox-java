#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 01 "The Threat Model First" — the receipts. NO anchor change: before/ and after/ point at
# ../c10-unit02/before (the set-up tree, c10-tiffinbox at the set-up commit 5b6ea72); c10-tiffinbox is not touched (its git tree checked).
#   ./receipts.sh            every capture, each checked by harness/chk01.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 01 = 21400-21409): 21400 the set-up tree (H2) · 21401 PostgreSQL (c10u01-pg) · 21402 the second run (the set-up tree on
# PostgreSQL by URL; the API surface's second start) · 21408 the exercise · 21409 never bound (the census's foreign Origin names it).
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s1 (git-ignored). One container,
# c10u01-pg, from the image already present (--pull never), removed with its volume at the end. Every TiffinBox runs under env -i.
# Credentials: the shutdown token generated per JVM (600, a config-tree file), a wrong token generated beside it (600), the PostgreSQL
# password generated per run (600; to the container by --env-file, to TiffinBox as the config tree's spring/datasource/password) — each
# handed over from a 600 file, never on a command line; every capture masked (harness/gate01.py = gate v3's masks) and scanned before it
# is published.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s1"}; M2="$U/.m2-demo"
PGIMG=postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873; PGC=c10u01-pg
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  dk rm -fv $PGC >/dev/null 2>&1; rm -rf "$H"/run/*/secrets "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, c10u01-pg, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask01() { python3 -I -B harness/gate01.py mask "$H/run" | python3 -I -B harness/chk01.py vol | sed "s#$U#<unit>#g"; }
. harness/lib01.sh || die "harness/lib01.sh"

echo "== c10-unit01 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands -----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -vx "${OWNPG:-none}" || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | $G -vx "${OWNPORT:-0}" | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (runner check self-tested; runners 0, foreign c9u*/c10* containers 0, foreign listeners 20400-21999 0)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
mkdir -p "$H/out" "$H/tmp" "$H/run"

# ---- the seed clone, the trees, the builds -------------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST=unix:///nonexistent/docker.sock \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "$@" ) > "$log" 2>&1; rc=$?; return $rc; }
ext() { rm -rf "$H/x/$2"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/$1/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/$2" > /dev/null || die "extract $1"; }
capture_build() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s1, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit01/.m2-demo/x" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  rm -rf $H/tmp/setup; mkdir -p $H/tmp/setup; git -C "$D" archive 5b6ea72 c10-tiffinbox | tar -x -C $H/tmp/setup
  echo "the set-up tree (before/ = after/ -> ../c10-unit02/before): $(python3 -I -B harness/chk01.py hash before) · the set-up commit 5b6ea72's c10-tiffinbox: $(python3 -I -B harness/chk01.py hash $H/tmp/setup/c10-tiffinbox)"
  echo "c10-tiffinbox's git tree $(git -C "$D" rev-parse HEAD:c10-tiffinbox) · HEAD:c10-unit02/after $(git -C "$D" rev-parse HEAD:c10-unit02/after) · its status lines $(git -C "$D" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  echo "U02's after/ (the exercise's solution): $(python3 -I -B harness/chk01.py hash ../c10-unit02/after) · ../c10-tiffinbox: $(python3 -I -B harness/chk01.py hash ../c10-tiffinbox)"
  rm -rf $H/trees; mkdir -p $H/trees; cp -R before/ $H/trees/setup; cp -R ../c10-unit02/after/ $H/trees/u02after; rm -rf $H/trees/*/target $H/trees/*/*/target
  local t rc; for t in setup u02after; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" clean package -DskipTests; rc=$?
    echo "-- $t (mvn -o clean package -DskipTests): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "build $t"; done
  ext setup setup; ext u02after u02after
  local js=$H/trees/setup/tiffinbox-web/target/tiffinbox-web-1.0.0.jar ja=$H/trees/u02after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
  echo "BOOT-INF/lib: the set-up jar $(unzip -l $js | $G -c 'BOOT-INF/lib/.*\.jar$') · U02's after jar $(unzip -l $ja | $G -c 'BOOT-INF/lib/.*\.jar$')"
  echo "Spring Security jars in the set-up jar: $(unzip -l $js | $G -cE 'BOOT-INF/lib/spring-security-')"; }

# ---- the baselines: the four set-up surfaces, each in a fresh JVM (R.595) -------------------------------------------------------------
XS="$U/$H/x/setup"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -d "$HB" -cp "$XS/tiffinbox-web-1.0.0.jar:$XS/lib/*" harness/src/c10probe/ProbeBase.java harness/src/c10probe/ProbeRows.java 2>&1 | head -5
  [ -f "$HB/c10probe/ProbeRows.class" ] || die "the harness did not compile"; echo "  the harness compiled: ProbeBase $(md5 -q harness/src/c10probe/ProbeBase.java) · ProbeRows $(md5 -q harness/src/c10probe/ProbeRows.java) (never in the jar)"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; }
capture_baselines() {
  gwait "the seven"; tb bseven 21400 "$XS"; seven 21400 $H/run/bseven/secrets/tiffinbox/shutdown-token $H/out/seven.txt; sleep 1
  kill -0 $(cat $H/run/bseven/pid) 2>/dev/null && termstop bseven 21400 >/dev/null; wait $(cat $H/run/bseven/pid) 2>/dev/null; forget $(cat $H/run/bseven/pid)
  gwait "the old surface"; CPX=$HB tb bolds 21400 "$XS" $EXP --spring.main.sources=c10probe.ProbeBase; oldsurf 21400 $H/out/oldsurface.txt
  $CURL -q -s --max-time 5 -H 'Accept: text/html' http://127.0.0.1:21400/dashboard | $G -oE '/css/tiffinbox-[0-9a-f]+\.css' | head -1 > $H/css-path; termstop bolds 21400
  gwait "the pages"; CPX=$HB tb bpages 21400 "$XS" $EXP --spring.main.sources=c10probe.ProbeBase; CQ=-q; pages 21400 $H/out/pages.txt; termstop bpages 21400
  gwait "the API surface (start A)"; tb bapia 21400 "$XS" $EXP; CQ=-q; apisurf 21400 $H/out/api-21400.txt; termstop bapia 21400
  gwait "the API surface (start B)"; tb bapib 21402 "$XS" $EXP; CQ=-q; apisurf 21402 $H/out/api-21402.txt; termstop bapib 21402; }

# ---- the threats, on H2 (21400) and on PostgreSQL by URL (21402): one JVM per store, the harness's ProbeBase + ProbeRows ------------
rows_h2() { $CURL -q -s --max-time 5 "http://127.0.0.1:$TPORT/probe/rows"; }
psqlq() { dk exec $PGC psql -U tiffinbox -d tiffinbox -tAc "$1"; }
rows_pg() { echo "psql: $(psqlq "select 'customer '||(select count(*) from customer)||' · pause '||(select count(*) from pause)||' · idempotency_key '||(select count(*) from idempotency_key)") | harness: $(rows_h2)"; }
threats() { local db=$1 lab=$2 port=$3; shift 3; local BB=http://127.0.0.1:$port w w2 b1 b2 j0 r0 r1; TPORT=$port
  CPX=$HB tb $lab $port "$XS" $EXP --spring.main.sources=c10probe.ProbeBase,c10probe.ProbeRows "$@"; setjv $lab
  $CURL -q -s --max-time 5 -o $H/tmp/mappings-$lab.json "$BB/actuator/mappings"
  # the census: 42 requests, the rows after each
  { echo "rows before the census: $($ROWS)"; } > $H/tmp/c0.txt
  census $port $H/tmp/c1.txt; cat $H/tmp/c0.txt $H/tmp/c1.txt > $H/out/census-$db-raw.txt
  # the failure receipt: client A stores a keyed pause, client B (another agent, no cookie, no credential) replays A's key
  { echo "### $([ $db = h2 ] && echo H2 || echo PostgreSQL) (port $port)"; r0=$($ROWS); echo "rows before: $r0"
    j0=$(wc -l < "$JV"); w=$($CURL -q -sS -A client-A -D $H/tmp/ra.h -o $H/tmp/ra.b -w '%{http_code}' -X POST -H 'Idempotency-Key: "c10u01-replay-1"' "$BB/api/v1/customers/Priya/pauses?days=3"); sleep 0.2
    echo "client A (agent client-A) POST /api/v1/customers/Priya/pauses?days=3, Idempotency-Key \"c10u01-replay-1\" -> $w · handler-ran $(tail -n +$((j0+1)) "$JV" | $G -c 'PROBE handler-ran CustomerPauses') · rows after: $($ROWS)"
    echo "   Location: $(tr -d '\r' < $H/tmp/ra.h | $G -i '^Location:' | cut -d' ' -f2- | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/') · body: $(cat $H/tmp/ra.b)"
    j0=$(wc -l < "$JV"); w=$($CURL -q -sS -A client-B -D $H/tmp/rb.h -o $H/tmp/rb.b -w '%{http_code}' -X POST -H 'Idempotency-Key: "c10u01-replay-1"' "$BB/api/v1/customers/Priya/pauses?days=3"); sleep 0.2
    echo "client B (agent client-B) the same request, the same key -> $w · handler-ran $(tail -n +$((j0+1)) "$JV" | $G -c 'PROBE handler-ran CustomerPauses') · rows after: $($ROWS)"
    echo "   Location: $(tr -d '\r' < $H/tmp/rb.h | $G -i '^Location:' | cut -d' ' -f2- | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/') · body: $(cat $H/tmp/rb.b)"
    echo "   B's cookies: $(tr -d '\r' < $H/tmp/rb.h | $G -ci '^Set-Cookie') sent back, 0 sent · B's credentials: none (no Authorization header, no token) · the two bodies equal: $(cmp -s $H/tmp/ra.b $H/tmp/rb.b && echo yes || echo no)"
    tail -n 2 "$AL" | sed 's/^/   access: /'; } > $H/out/replay-$db-raw.txt
  # import: the limits off the harness bean, two lines, the over-limit file
  { echo "### $([ $db = h2 ] && echo H2 || echo PostgreSQL) (port $port)"; $G -oE 'PROBE multipart maxFileSize=[0-9]+ maxRequestSize=[0-9]+' "$JV" | sed 's/^/the harness bean (MultipartConfigElement): /'
    printf 'name,mealsPerDay,pricePerMeal,mealType\nYusuf,1,130,VEGAN\n' > $H/tmp/two.csv
    python3 -I -c "print('name,mealsPerDay,pricePerMeal,mealType'); [print(f'Big{i:07d},1,100,VEG') for i in range(60000)]" > $H/tmp/big.csv
    r0=$($ROWS); w=$($CURL -q -sS -o $H/tmp/i.b -w '%{http_code}' -X POST -F "file=@$H/tmp/two.csv;type=text/csv;filename=two.csv" "$BB/customers/import"); r1=$($ROWS)
    echo "POST /customers/import, two lines -> $w $(cat $H/tmp/i.b) · rows $(echo "$r0" | $G -oE 'customer [0-9]+' | tail -1) -> $(echo "$r1" | $G -oE 'customer [0-9]+' | tail -1)"
    r0=$($ROWS); w=$($CURL -q -sS -o $H/tmp/i.b -w '%{http_code}' -X POST -F "file=@$H/tmp/big.csv;type=text/csv;filename=big.csv" "$BB/customers/import"); r1=$($ROWS)
    echo "POST /customers/import, $(wc -c < $H/tmp/big.csv | tr -d ' ') B -> $w $(cat $H/tmp/i.b) · rows $(echo "$r0" | $G -oE 'customer [0-9]+' | tail -1) -> $(echo "$r1" | $G -oE 'customer [0-9]+' | tail -1)"; } > $H/out/import-$db-raw.txt
  # the feed: subscriber A first (an alarm of 6 s), then client B adds Wasim
  { echo "### $([ $db = h2 ] && echo H2 || echo PostgreSQL) (port $port)"; r0=$($ROWS)
    ( perl -e 'alarm 6; exec @ARGV' $CURL -q --noproxy '*' --http1.1 -sS -N -D $H/tmp/f.h -H 'Accept: text/event-stream' -A subscriber-A "$BB/customers/feed" > $H/tmp/f.b 2>/dev/null ) & local sp=$!
    sleep 1.5
    w=$($CURL -q -sS -o /dev/null -w '%{http_code}' -A client-B -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Wasim","mealsPerDay":1,"pricePerMeal":100,"mealType":"VEG"}' "$BB/customers")
    wait $sp 2>/dev/null
    echo "subscriber A (anonymous) -> $(tr -d '\r' < $H/tmp/f.h | head -1 | cut -d' ' -f2) $(tr -d '\r' < $H/tmp/f.h | $G -i '^Content-Type:' | cut -d' ' -f2)"
    echo "client B (anonymous) adds Wasim -> $w · rows $r0 -> $($ROWS)"
    echo "A's stream (6 s): $(tr -d '\r' < $H/tmp/f.b | tr '\n' '~')"; echo "Wasim in A's stream: $($G -c Wasim $H/tmp/f.b)"
    $G -E '"subscriber-A"|"client-B"' "$AL" | $G -E 'feed|POST /customers-' | sed 's/^/   access: /'; } > $H/out/feed-$db-raw.txt
  # the metrics: Prometheus to anyone, the route templates it names
  { echo "### $([ $db = h2 ] && echo H2 || echo PostgreSQL) (port $port)"
    echo "the exposure list: $($G -A3 'exposure:' before/tiffinbox-web/src/main/resources/application.yaml | $G -oE 'include: .*' | cut -d' ' -f2) (application.yaml) · this JVM: + mappings for the routes census ($EXP)"
    w=$($CURL -q -sS -o $H/tmp/prom.txt -w '%{http_code} %{content_type}' "$BB/actuator/prometheus"); echo "GET /actuator/prometheus (anonymous) -> $w"
    python3 -I -B harness/chk01.py prom $H/tmp/prom.txt; } > $H/out/metrics-$db-raw.txt
  # the shutdown: no token, a wrong token, the token (each from a 600 file)
  { echo "### $([ $db = h2 ] && echo H2 || echo PostgreSQL) (port $port)"; local S=$H/run/$lab/secrets p; p=$(cat $H/run/$lab/pid)
    w=$($CURL -q -sS -o $H/tmp/s.b -w '%{http_code}' -X POST "$BB/shutdown"); sleep 0.3; echo "(1) no token -> $w $(cat $H/tmp/s.b) · still running: $(kill -0 $p 2>/dev/null && echo yes || echo no)"
    (umask 077; printf 'X-Shutdown-Token: %s\n' "$(openssl rand -hex 16)" > $S/wronghdr)
    w=$($CURL -q -sS -o $H/tmp/s.b -w '%{http_code}' -H @$S/wronghdr -X POST "$BB/shutdown"); sleep 0.3; echo "(2) a wrong token (generated, a 600 header file) -> $w $(cat $H/tmp/s.b) · still running: $(kill -0 $p 2>/dev/null && echo yes || echo no)"
    (umask 077; printf 'X-Shutdown-Token: %s\n' "$(cat $S/tiffinbox/shutdown-token)" > $S/stophdr)
    w=$($CURL -q -sS -o $H/tmp/s.b -w '%{http_code}' -H @$S/stophdr -X POST "$BB/shutdown"); local i=0; while kill -0 $p 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done
    echo "(3) the token (TiffinBox's own, a 600 header file) -> $w $(cat $H/tmp/s.b) · gone: $(kill -0 $p 2>/dev/null && echo no || echo yes)"
    echo "   Boot's lines in its log: $($G -oE 'Commencing graceful shutdown|Graceful shutdown complete' "$JV" | paste -sd'|' -)"; } > $H/out/shutdown-$db-raw.txt
  wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); [ "$(listeners $port)" = 0 ] || die "$lab still listening"; }

capture_h2() { gwait "the threats on H2"; ROWS=rows_h2; threats h2 th2 21400; ROWS=""; }
capture_pg() { local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  gwait "the PostgreSQL container"; mkdir -p $H/run/pg/secrets; chmod 700 $H/run/pg/secrets
  (umask 077; openssl rand -hex 16 > $H/run/pg/secrets/password; printf 'POSTGRES_PASSWORD=%s\n' "$(cat $H/run/pg/secrets/password)" > $H/run/pg/secrets/env)
  dk run -d --pull never --name $PGC -p 127.0.0.1:21401:5432 --env-file $H/run/pg/secrets/env -e POSTGRES_DB=tiffinbox -e POSTGRES_USER=tiffinbox $PGIMG > /dev/null || die "c10u01-pg"
  OWNPG=$PGC; OWNPORT=21401
  local i=0; until dk exec $PGC pg_isready -U tiffinbox -h 127.0.0.1 > /dev/null 2>&1; do i=$((i+1)); [ $i -lt 120 ] || die "c10u01-pg not ready"; sleep 0.5; done; sleep 1
  echo "c10u01-pg: $(psqlq 'select version()' | cut -d' ' -f1-2) · image present, --pull never ($(dk image inspect $PGIMG --format '{{index .RepoTags 0}}')) · the password: generated, 600, by --env-file · $PGC $(dk port $PGC 5432 | sed 's/^/5432\/tcp -> /')"
  gwait "the threats on PostgreSQL"; ROWS=rows_pg; TBPW=$H/run/pg/secrets/password threats pg tpg 21402 "--tiffinbox.jdbc-url=jdbc:postgresql://127.0.0.1:21401/tiffinbox?user=tiffinbox"; ROWS=""
  echo "this run's PostgreSQL (c10u01-pg): $(dk port $PGC 5432 | sed 's/^/5432\/tcp -> /')" > $H/tmp/pgport.txt
  dk rm -fv $PGC > /dev/null; OWNPG=""; OWNPORT=""
  echo "c10u01-pg removed with its volume · containers c10u01-* left $(dk ps -aq --filter name=c10u01- | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"; }

capture_stores() { local C=before/compose.yaml
  echo "compose.yaml: services $(sed -n '/^services:/,/^volumes:/p' $C | $G -cE '^  [a-z]+:$') · published ports $($G -cE '^ +- "[0-9.]*:?[0-9]+:[0-9]+"' $C) · on 127.0.0.1: $($G -cE '^ +- "127\.0\.0\.1:[0-9]+:[0-9]+"' $C) · elsewhere: $($G -E '^ +- "[0-9.]*:?[0-9]+:[0-9]+"' $C | $G -cv '"127\.0\.0\.1:')"
  $G -nE '^ +- "[0-9.]*:?[0-9]+:[0-9]+"' $C | sed 's/^/   compose.yaml:/'
  cat $H/tmp/pgport.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v x w; for sh in bash "zsh -f"; do for v in broken solution refused; do
      case $v in broken) x="$U/$H/x/setup"; w=auto;; solution) x="$U/$H/x/u02after"; w=auto;; refused) x="$U/$H/x/u02after"; w=anon;; esac
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh $v <$(basename "$x")> 21408 (writer $w)"; $sh exercise/check.sh "$x" 21408 $H/run/ex $w 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask01 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk01.py check "$n" "$H/out/$n.m" || die "chk01 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/u02after" ] || die "run ./receipts.sh first (it builds .harness/x/)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

capture_build > $H/out/build-raw.txt 2>$H/out/build-err.txt || { cat $H/out/build-err.txt; die "build"; }; cat $H/out/build-raw.txt | $G -E '^(--|BOOT-INF|the set-up|c10-tiffinbox)'; pub build $H/out/build-raw.txt
compile_harness
capture_baselines > $H/out/baselines-log.txt 2>&1
{ echo "the set-up tree's surfaces, each in a fresh JVM:"; echo "the seven $(md5 -q $H/out/seven.txt) · the old surface $(md5 -q $H/out/oldsurface.txt) ($($G -c '^== ' $H/out/oldsurface.txt) requests)"
  echo "Course 9's API surface: 21400 $(md5 -q $H/out/api-21400.txt) ($($G -c '^== ' $H/out/api-21400.txt) requests) · 21402 $(md5 -q $H/out/api-21402.txt) ($($G -c '^== ' $H/out/api-21402.txt) requests) · $(cmp -s $H/out/api-21400.txt $H/out/api-21402.txt && echo EQUAL || echo DIFFERENT)"
  cat $H/out/pages.txt; echo "the seven's lines:"; cat $H/out/seven.txt; } > $H/out/baselines-raw.txt; pub baselines $H/out/baselines-raw.txt
capture_h2 > $H/out/h2-log.txt 2>&1 || { tail -5 $H/out/h2-log.txt; die "the H2 run"; }
capture_pg > $H/out/pg-log.txt 2>&1 || { tail -5 $H/out/pg-log.txt; die "the PostgreSQL run"; }
$G -E '^c10u01-pg' $H/out/pg-log.txt
pub census-h2 $H/out/census-h2-raw.txt; pub census-pg $H/out/census-pg-raw.txt
{ python3 -I -B harness/chk01.py routes $H/tmp/mappings-th2.json; echo "the same rows on the PostgreSQL run: $(python3 -I -B harness/chk01.py routes $H/tmp/mappings-tpg.json | head -1)"
  python3 -I -B harness/chk01.py writes $H/tmp/mappings-th2.json "H2=$H/out/census-h2.m" "PostgreSQL=$H/out/census-pg.m"; } > $H/out/routes-raw.txt; pub routes $H/out/routes-raw.txt
for n in replay feed metrics shutdown; do cat $H/out/$n-h2-raw.txt $H/out/$n-pg-raw.txt > $H/out/$n-raw.txt; pub $n $H/out/$n-raw.txt; done
{ cat $H/out/import-h2-raw.txt $H/out/import-pg-raw.txt; echo "show-values in application.yaml and the JVMs' arguments: $( { cat before/tiffinbox-web/src/main/resources/application*.yaml; cat $H/run/*/cmd; } | $G -c 'show-values')"; } > $H/out/import-raw.txt; pub import $H/out/import-raw.txt
capture_stores > $H/out/stores-raw.txt; pub stores $H/out/stores-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate01.py plant "$H/run"; echo "chk01's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk01.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# the secrets gate over every capture about to be published, with the run's own values still on disk (S10.6)
python3 -I -B harness/gate01.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "set-up-tree $(python3 -I -B harness/chk01.py hash before)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
