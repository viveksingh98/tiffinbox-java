#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
# Course 10 (Spring Security — complete), unit 05 "Authentication vs Authorization vs Accounting" — the receipts. NO anchor change: before/
# and after/ point at ../c10-unit04/after (unit 04's tree = c10-tiffinbox at a1dcb60); c10-tiffinbox is not touched (its git tree checked).
#   ./receipts.sh            every capture, each checked by harness/chk05.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 05 = 21440-21449): 21440 every TiffinBox of the captures, one at a time · 21448 the exercise · 21449 never bound.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s1 (git-ignored). No store, no
# container. Every TiffinBox runs under env -i.
# THE HARNESS (labelled, never TiffinBox's): harness/src/c10u05/U05Events.java — an event listener printing each Spring Security event's
# CLASS and the principal's NAME (never the credentials, never the details: they carry the session id), and, behind a flag, the
# SpringAuthorizationEventPublisher bean; harness/src/c10u05/U05Method.java — one @PreAuthorize handler (method security is unit 31's).
# Credentials: per JVM the shutdown token, Asha's and Ravi's passwords and the WRONG password generated (600 files; the first three in the
# config tree TiffinBox reads), handed to curl on standard input, never on a command line; every capture masked by shape (harness/gate05.py
# = gate v3's masks + the run's own values) and scanned by the gate before it is published; the run's secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s1"}; M2="$U/.m2-demo"
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  rm -rf "$H"/run "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask05() { python3 -I -B harness/gate05.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib05.sh || die "harness/lib05.sh"

echo "== c10-unit05 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
  if [ -z "$hit" ]; then echo "  guard before $1: clean (runner check self-tested; runners 0, foreign c9u*/c10* containers 0, foreign listeners 20400-21999 0)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
mkdir -p "$H/out" "$H/tmp" "$H/run"

# ---- the seed clone, the tree, the build ---------------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST=unix:///nonexistent/docker.sock \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "$@" ) > "$log" 2>&1; rc=$?; return $rc; }
capture_build() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s1, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit05/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit05/.harness/run/three/jvm.log" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  echo "unit 04's tree (before/ = after/ -> ../c10-unit04/after): $(python3 -I -B harness/chk05.py hash before) · ../c10-tiffinbox: $(python3 -I -B harness/chk05.py hash ../c10-tiffinbox)"
  echo "c10-tiffinbox's git tree $(git -C "$D" rev-parse HEAD:c10-tiffinbox) · HEAD:c10-unit04/after $(git -C "$D" rev-parse HEAD:c10-unit04/after) · its status lines $(git -C "$D" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  rm -rf $H/trees; mkdir -p $H/trees; cp -R after/ $H/trees/u04after; rm -rf $H/trees/u04after/target $H/trees/u04after/*/target
  local rc; gwait "the build" > /dev/null; mb u04after "$H/build-u04after.log" clean package -DskipTests; rc=$?
  echo "-- u04after (mvn -o clean package -DskipTests): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-u04after.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-u04after.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "build"
  rm -rf "$H/x"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/u04after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/u04after" > /dev/null || die "extract"
  local ja=$H/trees/u04after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
  echo "BOOT-INF/lib: $(unzip -l $ja | $G -c 'BOOT-INF/lib/.*\.jar$') · Spring Security jars: $(unzip -l $ja | $G -oE 'spring-security-[a-z]+-[0-9.]+\.jar' | sort | paste -sd' ' -)"
  echo "the chain's source (after/'s TiffinBoxSecurity.java): /revenue with hasAuthority(\"OWNER\") $($G -c '"/revenue", "/kitchen", "/dashboard", "/actuator/\*\*").hasAuthority("OWNER")' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · ERROR dispatch permitted $($G -c 'dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · a security-event publisher or listener, or @PreAuthorize, in TiffinBox's main sources: $($G -rlE 'AuthorizationEventPublisher|AuthenticationEventPublisher|security\.authentication\.event|security\.authorization\.event|AuthenticationSuccessEvent|AuthorizationDeniedEvent|@PreAuthorize|EnableMethodSecurity' after/tiffinbox-web/src/main/java after/tiffinbox-core/src/main/java | wc -l | tr -d ' ') files"; }

XA="$U/$H/x/u04after"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u05/U05Events.java harness/src/c10u05/U05Method.java 2>&1 | head -5
  [ -f "$HB/c10u05/U05Events.class" ] && [ -f "$HB/c10u05/U05Method.class" ] || die "the harness did not compile"
  echo "  the harness compiled: U05Events $(md5 -q harness/src/c10u05/U05Events.java) · U05Method $(md5 -q harness/src/c10u05/U05Method.java) (never in the jar)"; }

# ---- three GETs of /revenue on one JVM, three witnesses each; then accounting per Basic request; then the meter ---------------------
capture_three() { local O=$H/out/three-raw.txt B=$H/out/basic-raw.txt M=$H/out/meter-raw.txt BB=http://127.0.0.1:21440
  gwait "the three" > /dev/null; CPX=$HB tb three 21440 "$XA" $SEC $EXP --spring.main.sources=c10u05.U05Events > /dev/null
  local e0; e0=$(wc -l < "$JV")
  { echo "ONE JVM (after/ = unit 04's chain; the harness listener beside it, no publisher bean): three GETs of /revenue"
    q "wrong password (user Asha, a generated wrong password) GET /revenue" wrong $BB/revenue
    q "Ravi (CUSTOMER) GET /revenue" Ravi $BB/revenue
    q "Asha (OWNER) GET /revenue" Asha $BB/revenue
    echo "THE NUMBERS over the three-request run (the listener's lines): failure $(tail -n +$((e0+1)) "$JV" | $G -c 'C10U05 event AuthenticationFailure') · success $(tail -n +$((e0+1)) "$JV" | $G -c 'C10U05 event AuthenticationSuccessEvent') · denied $(tail -n +$((e0+1)) "$JV" | $G -c 'C10U05 event AuthorizationDeniedEvent') · granted $(tail -n +$((e0+1)) "$JV" | $G -c 'C10U05 event AuthorizationGrantedEvent')"
    echo "the ERROR dispatches after the 401 and the 403: $(tail -n +$((e0+1)) "$JV" | $G -c 'Securing GET /error') secured, denied events on them $(tail -n +$((e0+1)) "$JV" | $G -A3 'Securing GET /error' | $G -c 'AuthorizationDeniedEvent')"; } > "$O" 2>&1
  { echo "ACCOUNTING PER REQUEST (the same JVM, after the three): Asha GET /revenue three times with HTTP Basic"
    local e1 i s n=0; e1=$(wc -l < "$JV")
    for i in 1 2 3; do q "Asha #$i, no cookie jar" Asha $BB/revenue; done
    echo "no cookie jar: requests 3 · AuthenticationSuccessEvent $(tail -n +$((e1+1)) "$JV" | $G -c 'C10U05 event AuthenticationSuccessEvent')"
    local JAR=$H/run/three/secrets/jar; (umask 077; : > "$JAR"); e1=$(wc -l < "$JV")
    for i in 1 2 3; do q "Asha #$i, one cookie jar (600) kept across the three" Asha $BB/revenue -c "$JAR" -b "$JAR"; done
    echo "one cookie jar: requests 3 · AuthenticationSuccessEvent $(tail -n +$((e1+1)) "$JV" | $G -c 'C10U05 event AuthenticationSuccessEvent') · cookies the server set in the jar $($G -vc '^#\|^$' "$JAR")"; } > "$B" 2>&1
  { echo "THE METER (the same JVM, after the three and the six): Asha GET /actuator/prometheus — Spring Security's observation families; NAMES and COUNTS only, never a duration (S9.9)"
    who Asha | $CURL -q -sS -K - -o $H/tmp/prom.txt --max-time 10 $BB/actuator/prometheus
    python3 -I -B harness/chk05.py meter $H/tmp/prom.txt
    echo "the receipt's own request list before the scrape: 1 wrong password + 1 Ravi + 1 Asha + 6 Asha (Basic) = 9 sign-ins (1 refused, 8 accepted); the scrape's own sign-in is the 9th accepted"; } > "$M" 2>&1
  rm -f $H/tmp/prom.txt; termstop three 21440 >> "$O"; }

# ---- the harness pair: a request rule vs a @PreAuthorize handler, without / with the publisher bean ---------------------------------
capture_publisher() { local O=$H/out/publisher-raw.txt BB=http://127.0.0.1:21440
  { echo "THE HARNESS PAIR (labelled; never TiffinBox's): after/'s jar + U05Events + U05Method (one @PreAuthorize(\"hasAuthority('OWNER')\") handler,"
    echo "GET /c10u05/owner-only) — Ravi x3 and Asha x3 on it and on /revenue (TiffinBox's request rule), a fresh JVM per mode:"
    local mode lab extra who route i e0 codes body
    for mode in nobean bean; do lab=pub-$mode; extra=""; [ $mode = bean ] && extra=--c10u05.authz-events=true
      gwait "publisher $mode" > /dev/null; CPX=$HB tb $lab 21440 "$XA" --spring.main.sources=c10u05.U05Events,c10u05.U05Method $extra > /dev/null
      echo "-- $mode: SpringAuthorizationEventPublisher beans $([ $mode = bean ] && echo '1 (the harness flag --c10u05.authz-events=true)' || echo '0')"
      for who in Ravi Asha; do for route in /c10u05/owner-only /revenue; do e0=$(wc -l < "$JV"); codes=""
        for i in 1 2 3; do codes="$codes $(who $who | $CURL -q -sS -K - -o $H/tmp/p.b -w '%{http_code}' --max-time 10 $BB$route)"; done; sleep 0.3
        body=""; [ "$route" = /c10u05/owner-only ] && [ $who = Asha ] && body=" · body \"$(head -c 40 $H/tmp/p.b)\""
        echo "($mode) $who GET $route x3 ->$codes · events: $(evc $e0)$body"; done; done
      termstop $lab 21440; done; } > "$O" 2>&1; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "the solution = after/'s TiffinBoxSecurity.java with one comment line added: $(sed 2d exercise/solution/TiffinBoxSecurity.java | cmp -s - after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java && echo yes || echo no) · broken vs solution: $(diff exercise/solution/TiffinBoxSecurity.java exercise/TiffinBoxSecurity.java | $G -c '^[<>]') lines different · refused vs solution: $(diff exercise/solution/TiffinBoxSecurity.java exercise/refused/TiffinBoxSecurity.java | $G -c '^[<>]')"
    local sh s; for sh in bash "zsh -f"; do for s in exercise/TiffinBoxSecurity.java exercise/solution/TiffinBoxSecurity.java exercise/refused/TiffinBoxSecurity.java; do
      gwait "exercise $s" > /dev/null; echo "-- $sh exercise/check.sh <u04after> 21448 <run> $s"; $sh exercise/check.sh "$XA" 21448 $H/run/ex $s 2>&1; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask05 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk05.py check "$n" "$H/out/$n.m" || die "chk05 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XA" ] || die "run ./receipts.sh first (it builds .harness/x/u04after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

capture_build > $H/out/build-raw.txt 2>&1; cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt
compile_harness
capture_three; pub three $H/out/three-raw.txt; pub basic $H/out/basic-raw.txt; pub meter $H/out/meter-raw.txt
capture_publisher; pub publisher $H/out/publisher-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate05.py plant "$H/run"; echo "chk05's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk05.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk05.py plantself $H/out/plants.m || die "a plant of the plants check passed"
# the secrets gate over every capture about to be published, with the run's own values still on disk (S10.6)
python3 -I -B harness/gate05.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "unit04-after-tree $(python3 -I -B harness/chk05.py hash after)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
