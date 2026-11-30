#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
# Course 10 (Spring Security — complete), unit 03 "The Filter Chain, Printed" — the receipts. NO anchor change: before/ and after/ point at
# ../c10-unit02/after (unit 02's tree = c10-tiffinbox at 9391d7d); c10-tiffinbox is not touched (its git tree checked).
#   ./receipts.sh            every capture, each checked by harness/chk03.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 03 = 21420-21429): 21420 the TRACE JVM · 21421 the Course 9 / encode-url JVM (DEBUG) · 21428 the exercise · 21429 never
# bound. Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s1 (git-ignored). No store,
# no container. Every TiffinBox runs under env -i.
# THE HAZARD (S10.25): the TRACE log holds live session ids. The raw log lives only in the git-ignored .harness/run/, is counted by shape by
# harness/chk03.py leaks (counts only, never a value), masked by shape before anything is printed or hashed, and DELETED at exit with the
# run's secrets (Boot's generated password, the jar, the CSRF header, the shutdown token — each a 600 file, never on a command line).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s1"}; M2="$U/.m2-demo"
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  rm -rf "$H"/run "$H"/tmp 2>/dev/null; rm -f "$H"/out/*-raw.txt "$H"/out/tracebody.txt "$H"/out/probefilters.txt 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, raw logs, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask03() { python3 -I -B harness/gate03.py mask "$H/run" | python3 -I -B harness/chk03.py vol | sed "s#$U#<unit>#g"; }
. harness/lib03.sh || die "harness/lib03.sh"

echo "== c10-unit03 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s1, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit03/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit03/.harness/run/trace/jvm.log" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  echo "unit 02's tree (before/ = after/ -> ../c10-unit02/after): $(python3 -I -B harness/chk03.py hash before) · ../c10-tiffinbox: $(python3 -I -B harness/chk03.py hash ../c10-tiffinbox)"
  echo "c10-tiffinbox's git tree $(git -C "$D" rev-parse HEAD:c10-tiffinbox) · HEAD:c10-unit02/after $(git -C "$D" rev-parse HEAD:c10-unit02/after) · its status lines $(git -C "$D" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  rm -rf $H/trees; mkdir -p $H/trees; cp -R after/ $H/trees/u02after; rm -rf $H/trees/*/target $H/trees/*/*/target
  local rc; gwait "the build" > /dev/null; mb u02after "$H/build-u02after.log" clean package -DskipTests; rc=$?
  echo "-- u02after (mvn -o clean package -DskipTests): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-u02after.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-u02after.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "build"
  rm -rf "$H/x"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/u02after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/u02after" > /dev/null || die "extract"
  local ja=$H/trees/u02after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
  echo "BOOT-INF/lib: $(unzip -l $ja | $G -c 'BOOT-INF/lib/.*\.jar$') · Spring Security jars: $(unzip -l $ja | $G -oE 'spring-security-[a-z]+-[0-9.]+\.jar' | sort | paste -sd' ' -)"; }

XA="$U/$H/x/u02after"; HB="$U/$H/harness-classes"; PWF=""
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10probe/ProbeBase.java 2>&1 | head -5
  [ -f "$HB/c10probe/ProbeBase.class" ] || die "the harness did not compile"; echo "  the harness compiled: ProbeBase $(md5 -q harness/src/c10probe/ProbeBase.java) (never in the jar)"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; }
ln_() { wc -l < "$JV" | tr -d ' '; }

# ---- the TRACE run: one JVM, the receipt's own request list (fixed, so the counts are the list's) ----------------------------------------
capture_trace() { gwait "the TRACE JVM"; CPX=$HB tb trace 21420 "$XA" $TRACE --spring.main.sources=c10probe.ProbeBase; setjv trace
  local S=$H/run/trace/secrets BB=http://127.0.0.1:21420 w p; PWF=$S/generated; genpw "$JV" "$PWF"; JAR=$S/jar; (umask 077; : > "$JAR"); p=$(cat $H/run/trace/pid)
  local N0 N1 N2 N3 N4 N5
  N0=$(ln_); w=$($CURL -q -sS -o /dev/null -w '%{http_code}' $BB/customers); sleep 0.3; N1=$(ln_)
  echo "(1) anonymous GET /customers -> $w"
  w=$(cred | $CURL -q -sS -K - -c $JAR -b $JAR -o /dev/null -w '%{http_code}' $BB/customers); sleep 0.3; N2=$(ln_)
  echo "(2) signed in (Boot's user, Basic, a 600 jar) GET /customers -> $w"
  w=$(cred | $CURL -q -sS -K - -c $JAR -b $JAR -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Zed","mealsPerDay":1,"pricePerMeal":1,"mealType":"VEG"}' $BB/customers); sleep 0.3; N3=$(ln_)
  echo "(3) refused: signed in POST /customers with no CSRF token -> $w"
  echo "    the session's CSRF token from /login into a 600 header file$(tokhdr $JAR $S/csrfhdr $BB/login)"
  N3b=$(ln_); w=$(cred | $CURL -q -sS -K - -c $JAR -b $JAR -H @$S/csrfhdr -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Yash","mealsPerDay":1,"pricePerMeal":1,"mealType":"VEG"}' $BB/customers); sleep 0.3; N4=$(ln_)
  echo "(4) the token's write (so the token meets the log): signed in + the session's CSRF token POST /customers -> $w"
  (umask 077; printf 'X-Shutdown-Token: %s\n' "$(cat $S/tiffinbox/shutdown-token)" > $S/stophdr)
  w=$(cred | $CURL -q -sS -K - -c $JAR -b $JAR -H @$S/stophdr -o /dev/null -w '%{http_code}' -X POST $BB/shutdown); sleep 0.5; N5=$(ln_)
  echo "(5) the shutdown token's request (so it meets the log): signed in + X-Shutdown-Token, no CSRF token, POST /shutdown -> $w · still running: $(kill -0 $p 2>/dev/null && echo yes || echo no)"
  termstop trace 21420
  echo "Boot's graceful lines: $($G -oE 'Commencing graceful shutdown|Graceful shutdown complete' "$JV" | paste -sd'|' -)"
  echo "$N0 $N1 $N2 $N3 $N3b $N4 $N5" > $H/tmp/marks
  # the counts BEFORE anything is masked — values read from the 600 files, compared in memory, printed as counts only
  python3 -I -B harness/chk03.py leaks "$JV" "$S" > $H/out/leaks-raw.txt || die "the leak count"
  # the published view: security lines per request, masked by shape (gate v3 + the run's own values), per-start values masked (chk03 vol)
  python3 -I -B harness/chk03.py trace "$JV" "$S" $N0 $N1 $N2 $N3 $N3b $N4 $N5 > $H/out/tracebody.txt || die "the trace view"
  $G -E 'PROBE filter order=' "$JV" | sed -E 's/^.*(PROBE filter)/\1/' > $H/out/probefilters.txt; }

capture_filters() {
  echo "the servlet filters, registered — the harness bean (ProbeBase: ServletContextInitializerBeans, sorted as Boot sorts them), the TRACE JVM:"
  python3 -I -B harness/chk03.py filters $H/out/probefilters.txt
  echo "TiffinBox's own servlet filters in its sources (after/, main code: a class that extends a *Filter or implements Filter):"
  ( cd after && $G -rlE 'extends [A-Za-z]*Filter\b|implements (jakarta\.servlet\.)?Filter\b' --include='*.java' . | $G -v '/test/' | sort | sed 's/^/   /' )
  echo "   registered by a FilterRegistrationBean with setOrder: $( cd after && $G -rlE 'FilterRegistrationBean<' --include='*.java' . | $G -v '/test/' | sort | xargs -n1 basename | paste -sd' ' - )"
  echo "the ORDER constants: $( cd after && $G -rhoE 'static final int ORDER = [^;]+' --include='*.java' . | sort | paste -sd'|' - )"
  echo "a resolving filter (Course 6's — C10-11): classes named *Resolv* in after/'s main code $( cd after && find . -path '*/main/*' -name '*Resolv*.java' | wc -l | tr -d ' ') · registered filters named *resolv* $($G -ci 'name=[^ ]*resolv' $H/out/probefilters.txt)"; }

# ---- Course 9's share and the encode-url beat: one DEBUG JVM (U02's level), the harness's handler witness ----------------------------
capture_course9() { gwait "the Course 9 JVM"; CPX=$HB tb c9 21421 "$XA" $SEC --spring.main.sources=c10probe.ProbeBase; setjv c9
  local S=$H/run/c9/secrets BB=http://127.0.0.1:21421 K=c10u03-key-1 j0 w et; PWF=$S/generated; genpw "$JV" "$PWF"; (umask 077; cred > $S/user.rc)
  { echo "the key, stored signed in: Boot's user + the session's CSRF token$(tokhdr $S/jar-s $S/hdr-s $BB/login)"
    j0=$(ln_); w=$($CURL -q -sS -K $S/user.rc -b $S/jar-s -c $S/jar-s -H @$S/hdr-s -H "Idempotency-Key: \"$K\"" -X POST -o $H/tmp/b1 -w '%{http_code}' "$BB/api/v1/customers/Meera/pauses?days=2"); sleep 0.2
    echo "(a) POST /api/v1/customers/Meera/pauses?days=2, Idempotency-Key \"$K\" -> $w · the answer's members $(python3 -I -c "import json,sys;print(sorted(json.load(open(sys.argv[1]))))" $H/tmp/b1) · handler-ran $(tail -n +$((j0+1)) "$JV" | $G -c 'PROBE handler-ran CustomerPauses')"
    echo "an anonymous session's CSRF token$(tokhdr $S/jar-a $S/hdr-a $BB/login)"
    j0=$(ln_); w=$($CURL -q -sS -b $S/jar-a -c $S/jar-a -H @$S/hdr-a -H "Idempotency-Key: \"$K\"" -X POST -D $H/tmp/h2 -o $H/tmp/b2 -w '%{http_code} %{size_download}' "$BB/api/v1/customers/Meera/pauses?days=2"); sleep 0.2
    echo "(b) the same key replayed ANONYMOUSLY with the anonymous session's token -> $w · WWW-Authenticate $(tr -d '\r' < $H/tmp/h2 | $G -ci '^WWW-Authenticate') · the stored answer in the body $($G -c '"id"' $H/tmp/b2) · handler-ran $(tail -n +$((j0+1)) "$JV" | $G -c 'PROBE handler-ran')"; dec $j0
    j0=$(ln_); w=$($CURL -q -sS -H "Idempotency-Key: \"$K\"" -X POST -o $H/tmp/b3 -w '%{http_code} %{size_download}' "$BB/api/v1/customers/Meera/pauses?days=2"); sleep 0.2
    echo "(c) the same key replayed anonymously, NO token -> $w · the stored answer in the body $($G -c '"id"' $H/tmp/b3) · handler-ran $(tail -n +$((j0+1)) "$JV" | $G -c 'PROBE handler-ran')"; dec $j0
    echo "the servlet order: the chain's DelegatingFilterProxy at $($G -oE 'PROBE filter order=-?[0-9]+ name=springSecurityFilterChain' $H/out/probefilters.txt | $G -oE '=-?[0-9]+' | head -1 | tr -d =), the key filter at $($G -oE 'PROBE filter order=-?[0-9]+ name=idempotencyKeyFilter' $H/out/probefilters.txt | $G -oE '=-?[0-9]+' | head -1 | tr -d =) (lower runs first)"
    echo "C10-17 (U03's share): Course 9's ETag beside Spring Security's no-store, signed in (Boot's user, the .rc file on curl's -K):"
    hd() { tr -d '\r' < $H/tmp/c17.h | $G -iE '^(HTTP/|Cache-Control|ETag|Pragma|Expires)' | sed -E 's/^(Expires): .*/\1: <masked>/' | paste -sd'|' -; }
    $CURL -q -sS -K $S/user.rc -D $H/tmp/c17.h -o /dev/null "$BB/api/v1/customers/Ravi"; echo "   GET /api/v1/customers/Ravi: $(hd)"; et=$(tr -d '\r' < $H/tmp/c17.h | $G -i '^ETag:' | cut -d' ' -f2-)
    $CURL -q -sS -K $S/user.rc -D $H/tmp/c17.h -o /dev/null -H "If-None-Match: $et" "$BB/api/v1/customers/Ravi"; echo "     again, If-None-Match its ETag: $(hd)"
    echo "   which component wrote which header, and when: UNMEASURED here (no capture reads the order of the writes) — U39 decides it"; } > $H/out/course9-raw.txt
  { echo "server.servlet.session.tracking-modes in after/'s application.yaml: $($G -E '^ *tracking-modes:' after/tiffinbox-web/src/main/resources/application.yaml | sed 's/^ *//')"
    echo "DisableEncodeUrlFilter's place in the chain (the TRACE run): $($G -oE 'DisableEncodeUrlFilter \([0-9]+/[0-9]+\)' $H/out/tracebody.txt | head -1)"
    $CURL -q -sS -D $H/tmp/e.h -o /dev/null -H 'Accept: text/html' $BB/dashboard
    echo "anonymous GET /dashboard (Accept: text/html) -> $(tr -d '\r' < $H/tmp/e.h | head -1 | cut -d' ' -f2) · Location: $(tr -d '\r' < $H/tmp/e.h | $G -i '^Location:' | cut -d' ' -f2- | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/') · Set-Cookie JSESSIONID $(tr -d '\r' < $H/tmp/e.h | $G -ci '^Set-Cookie: JSESSIONID=')"
    $CURL -q -sS -D $H/tmp/e.h -o $H/tmp/e.b $BB/login
    echo "anonymous GET /login -> $(tr -d '\r' < $H/tmp/e.h | head -1 | cut -d' ' -f2) · Set-Cookie JSESSIONID $(tr -d '\r' < $H/tmp/e.h | $G -ci '^Set-Cookie: JSESSIONID=') · its form's action: $($G -oE '<form [^>]*action="[^"]*"' $H/tmp/e.b | $G -oE 'action="[^"]*"' | head -1)"
    echo "';jsessionid=' (any case) in those two answers' headers and bodies: $(cat $H/tmp/e.h $H/tmp/e.b | $G -ci ';jsessionid=')"; } > $H/out/encodeurl-raw.txt
  termstop c9 21421 > /dev/null; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v c; for sh in bash "zsh -f"; do for v in broken solution refused; do
      case $v in broken) c="";; solution) c=exercise/solution/ExerciseChain.java;; refused) c=exercise/refused/ExerciseChain.java;; esac
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh $v <u02after> 21428${c:+ $c}"; $sh exercise/check.sh "$XA" 21428 $H/run/ex $c 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask03 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk03.py check "$n" "$H/out/$n.m" || die "chk03 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/u02after" ] || die "run ./receipts.sh first (it builds .harness/x/)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

capture_build > $H/out/build-raw.txt 2>$H/out/build-err.txt || { cat $H/out/build-err.txt; die "build"; }; $G -E '^(--|BOOT-INF|unit 02|c10-tiffinbox)' $H/out/build-raw.txt; pub build $H/out/build-raw.txt
compile_harness
capture_trace > $H/out/trace-log.txt 2>&1 || { tail -5 $H/out/trace-log.txt; die "the TRACE run"; }
{ cat $H/out/trace-log.txt | $G -vE '^  (guard|trace up)'; cat $H/out/tracebody.txt; } > $H/out/trace-raw.txt; pub trace $H/out/trace-raw.txt
pub leaks $H/out/leaks-raw.txt
capture_filters > $H/out/filters-raw.txt; pub filters $H/out/filters-raw.txt
capture_course9 > $H/out/c9-log.txt 2>&1 || { tail -5 $H/out/c9-log.txt; die "the Course 9 run"; }
pub course9 $H/out/course9-raw.txt; pub encodeurl $H/out/encodeurl-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate03.py plant "$H/run"; echo "chk03's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk03.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# the secrets gate over every capture about to be published, with the run's own values still on disk (S10.6)
python3 -I -B harness/gate03.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "unit02-after-tree $(python3 -I -B harness/chk03.py hash after)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the raw TRACE log and the run's secrets deleted at exit"
