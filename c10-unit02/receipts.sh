#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 02 "One Dependency, Everything Changes" — the receipts. The first anchor change:
# spring-boot-starter-security (+ its test starter), the tests signed in with the session's CSRF token, the ITs on 127.0.0.1:21890-21894.
#   ./receipts.sh            every capture, each checked by harness/chk02.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone: the broken stop, the solution and the two refused stops, under bash AND zsh -f
# Ports (§P, unit 02 = 21410-21419): 21410 after/ · 21412 after/ again (the API surface's second start, R.597) · 21416 before/ · 21417
# Chrome's DevTools · 21418 the exercise · 21419 never bound (the census's foreign Origin names it); the anchor's ITs 21890-21894 during
# `verify` only. Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s1 (git-ignored).
# No container is started by name (Testcontainers names its own, during `verify`); no image is pulled. Every TiffinBox runs under env -i.
# Credentials: the shutdown token generated per JVM (600), Boot's generated password read off its own log line into a 600 file, the CSRF
# token read off /login's hidden field into a 600 file — each handed to curl on standard input or from a 600 file, never on a command line;
# every capture masked by shape (harness/gate02.py = gate v3's masks) and scanned by the gate before it is published.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s1"}; M2="$U/.m2-demo"
PIDS=""; CHROME_PID=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS $CHROME_PID; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS $CHROME_PID; do kill -9 $p 2>/dev/null; done
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/*/generated "$H"/tmp "$H/chrome" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, Chrome, Testcontainers, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask02() { python3 -I -B harness/gate02.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib02.sh || die "harness/lib02.sh"

echo "== c10-unit02 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), the lock's what:, foreign containers, the bands ----------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
echo "  the factory lock: $($G -E "^(what|holder):" "$D/../../spring-boot/.factory-lock" 2>/dev/null | paste -sd' ' - | cut -c1-140)"
# mine PID: PID is this receipt or one of its own subshells (its parent chain reaches $$) - never counted as another runner
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  [ -f "$D/../../spring-boot/.factory-lock" ] && [ -n "${SHOWLOCK:-}" ] && echo "  the lock's what: $($G -E '^what:' "$D/../../spring-boot/.factory-lock" | cut -c1-120)"
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (runner check self-tested; runners 0, c9u*/c10* containers 0, listeners 20400-21999 0)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
mkdir -p "$H/out" "$H/tmp" "$H/run" "$H/home"

# ---- the seed clone and the build ------------------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
echo "  .m2-demo: a cp -c clone of m2-seed-c10-s1, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit02/.m2-demo/x" && echo yes || echo no)"
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST="${MB_DOCKER:-unix:///nonexistent/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "-DargLine=-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8" "$@" ) > "$log" 2>&1; rc=$?
  echo "  mvn -o $* on $tree: exit $rc · Downloading lines $($G -c 'Downloading from' "$log")"; return $rc; }
ext() { rm -rf "$H/x/$2"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/$1/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/$2" > /dev/null || die "extract $1"; }
# surefire's XML: tests / failures per module and the classes that failed (with the first message of the first failure)
sf() { python3 -I -B harness/chk02.py surefire "$H/trees/$1"; }

capture_tests() { local O=$H/out/tests.txt
  echo "== the trees (harness/tree02.py)"; python3 -I -B harness/tree02.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree02.py hash before) · the set-up commit's c10-tiffinbox: $(rm -rf $H/tmp/setup; mkdir -p $H/tmp/setup; git -C "$D" archive 5b6ea72 c10-tiffinbox | tar -x -C $H/tmp/setup; python3 -I -B harness/tree02.py hash $H/tmp/setup/c10-tiffinbox)"
  echo "after/: $(python3 -I -B harness/tree02.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree02.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree02.py diffstat before after
  python3 -I -B harness/tree02.py csrfgrep after
  for t in before A B after P; do gwait "the build of $t"; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package > "$H/tmp/mb.txt"; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t; done
  ext before before; ext after after
  echo "BOOT-INF/lib: before $(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · after $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$')"
  diff <(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) <(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) | $G '^[<>]' | sed 's/^/   /'
  # the ITs on 21890-21894: one verify on a copy of after/ (the anchor's own sources, nothing rebound), the bindings printed beside each IT's line
  for p in 21890 21891 21892 21893 21894; do [ "$(listeners $p)" = 0 ] || die "$p is bound before verify"; done
  echo "-- verify (after/, the five ITs' own bindings; Testcontainers on OrbStack, Ryuk off, images present only)"
  local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  rm -rf "$H/trees/V"; cp -R "$H/trees/after" "$H/trees/V"
  ( while sleep 2; do dk ps --filter label=org.testcontainers=true --format '{{.Image}} {{.Ports}}' | sed 's/@sha256:[0-9a-f]*//; s/:[0-9a-z.-]* / /'; done ) > "$H/tmp/vports.raw" 2>/dev/null & local poll=$!
  gwait "verify"; MB_DOCKER=$DH mb V "$H/build-verify.log" clean verify > "$H/tmp/mb.txt"; local vrc=$?
  kill $poll 2>/dev/null; wait $poll 2>/dev/null
  echo "verify: exit $vrc · Downloading lines $($G -c 'Downloading from' "$H/build-verify.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-verify.log" | sed 's/\[INFO\] //')"
  $G -E '^\[(INFO|WARNING|ERROR)\] Tests run:' "$H/build-verify.log" | $G -v ' -- in ' | sed 's/^\[[A-Z]*\] /   /'
  $G -E 'Tests run:.* -- in com\.tiffinbox.*IT$' "$H/build-verify.log" | sed -E 's/, Time elapsed: [0-9.]+ s//; s/^\[[A-Z]*\] /   /' | sort
  echo "   the ITs' own binding lines:"; $G -hoE 'IT BINDINGS .*' "$H/build-verify.log" | sed -E 's/[0-9a-f]{12,64}/<id>/g' | sort -u | cut -c1-160 | sed 's/^/     /'
  echo "   containers seen by docker ps (polled every 2 s; a short-lived one can be missed, so never hashed): $(sort -u "$H/tmp/vports.raw" | $G -oE '127\.0\.0\.1:2189[0-9]' | sort -u | paste -sd' ' -)" >&2
  echo "   bound off 127.0.0.1: $(sort -u "$H/tmp/vports.raw" | $G -cE '0\.0\.0\.0|:::' ) · after: listeners 21890-21894 $(for p in 21890 21891 21892 21893 21894; do listeners $p; done | paste -sd+ - | bc) · Testcontainers left $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"
}

# ---- the JVM captures (each surface in its own fresh JVM, R.595) ------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10probe/ProbeBase.java 2>&1 | head -5
  [ -f "$HB/c10probe/ProbeBase.class" ] || die "ProbeBase did not compile"; echo "  the harness's ProbeBase compiled (md5 of its source $(md5 -q harness/src/c10probe/ProbeBase.java), never in the jar)"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; PWF=$H/run/$1/secrets/generated; JAR=$H/run/$1/secrets/jar; }

capture_start() { gwait "start"; CPX=$HB tb start 21410 "$XA" $EXP $SEC --spring.main.sources=c10probe.ProbeBase --debug; setjv start
  genpw "$JV" "$PWF"
  python3 -I - "$JV" <<'PY'
import re,sys
t=open(sys.argv[1],encoding='utf-8').read()
m=re.search(r'^\S+\s+(\w+)\s+\d+\s+---\s+\[[^\]]*\]\s+(\S+)\s*:\s*\n?\n?Using generated security password: (\S+)',t,re.M)
print(f"the generated-password line: level {m.group(1)} · logger {m.group(2)} · text: Using generated security password: <secret> · the value {len(m.group(3))} characters, read into a 600 file · its occurrences in the JVM log: {t.count(m.group(3))}")
PY
  echo "secrets/generated: mode $(stat -f %Lp "$PWF")"
  echo "one chain: $($G -cE 'DefaultSecurityFilterChain +: Will secure any request with filters' "$JV") 'Will secure' line · filters in it: $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | sed 's/.*filters: //' | tr ',' '\n' | $G -c .)"
  $G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | sed 's/^/   /'
  echo "the condition report's security lines:"
  $G -E '^ +(ManagementWebSecurityAutoConfiguration|ServletWebSecurityAutoConfiguration\.SecurityFilterChainConfiguration|UserDetailsServiceAutoConfiguration|SecurityFilterAutoConfiguration)( matched)?:' "$JV" | sed 's/^ */   /' | sort -u
  echo "the servlet filters (the harness's ProbeBase):"; $G -oE 'PROBE filter order=[^ ]+ name=[^ ]+' "$JV" | sort -t= -k2 -n | sed 's/^/   /'
  $G -oE 'PROBE multipart .*' "$JV" | sed 's/^/   /'
  termstop start 21410; }

capture_anon() { gwait "anon"; CPX=$HB tb anon 21410 "$XA" $EXP $SEC --spring.main.sources=c10probe.ProbeBase; setjv anon
  $CURL -q -s --max-time 5 "http://127.0.0.1:21410/actuator/mappings" > /dev/null
  # the stylesheet's path is read off before/'s anonymous dashboard page (U02's tree answers it 401): the set-up page names it
  [ -s $H/css-path ] || die "the stylesheet path was not read (before/'s page)"
  census 21410 "$H/out/anon-raw.txt"; HTML=1 census 21410 "$H/out/anonhtml-raw.txt"
  # the shutdown beat: the token alone (S10.27): REQUEST and ERROR decisions, then whether the JVM still runs
  local j0; j0=$(wc -l < "$JV"); (umask 077; printf 'X-Shutdown-Token: %s\n' "$(cat $H/run/anon/secrets/tiffinbox/shutdown-token)" > $H/run/anon/secrets/stophdr)
  local w; w=$($CURL -q -sS -o $H/tmp/shut.b -D $H/tmp/shut.h -w '%{http_code}' -H @$H/run/anon/secrets/stophdr -X POST http://127.0.0.1:21410/shutdown); sleep 0.5
  { echo "== POST /shutdown with the token alone (header from a 600 file) -> $w"; tr -d '\r' < $H/tmp/shut.h | sed -E 's/^([Dd]ate): .*/\1: <masked>/; s/(JSESSIONID=)[^;]*/\1<session>/; s/^(Expires): .*/\1: <masked>/' | $G -v '^$'; echo "body bytes: $(wc -c < $H/tmp/shut.b | tr -d ' ')"
    dec $j0; echo "the JVM still running after it: $(kill -0 $(cat $H/run/anon/pid) 2>/dev/null && echo yes || echo no)"; } > "$H/out/shutdown-raw.txt"
  # the stop beat, part 1: Course 9's tbstop on this JVM (the token POST, then its SIGTERM at poll 120)
  c9tbstop anon 21410 > "$H/tmp/c9stop.txt"; sed -E 's/polls before the JVM was gone: [0-9]+/polls before the JVM was gone: <n>/' "$H/tmp/c9stop.txt" > "$H/out/stop-raw.txt"
  echo "Course 9's SIGTERM at poll 120 reached (the JVM outlived 119 polls of 0.05 s): $($G -c 'its recorded pid (SIGTERM)' "$H/out/stop-raw.txt")" >> "$H/out/stop-raw.txt"
  $G -cE 'Commencing graceful shutdown|Graceful shutdown complete' "$JV" | sed 's/^/graceful lines in that JVM'"'"'s log: /' >> "$H/out/stop-raw.txt"
  # part 2: Course 10's stop, SIGTERM first, on a fresh JVM
  gwait "stop"; tb stop10 21410 "$XA"; setjv stop10; termstop stop10 21410 >> "$H/out/stop-raw.txt"
  echo "Course 10's stop: $($G -oE 'Commencing graceful shutdown|Graceful shutdown complete' "$JV" | paste -sd'|' -) (Boot's lines, in its log)" >> "$H/out/stop-raw.txt"; }

capture_csrf() { gwait "csrf"; tb csrf 21410 "$XA" $SEC; setjv csrf; genpw "$JV" "$PWF"; local O=$H/out/csrf-raw.txt BB=http://127.0.0.1:21410 n0 w
  rows() { cred | $CURL -q -s --max-time 5 -K - $BB/customers | python3 -I -c "import json,sys;print(len(json.load(sys.stdin)))"; }
  post() { echo "{\"name\":\"$1\",\"mealsPerDay\":1,\"pricePerMeal\":100,\"mealType\":\"VEG\"}"; }
  { echo "-- obtain: GET /login with a fresh 600 jar$(csrf_obtain $BB/login "$JAR" $H/run/csrf/secrets/csrf)"
    echo "   the token file: mode $(stat -f %Lp $H/run/csrf/secrets/csrf) · of the measured shape (96 of [A-Za-z0-9_-]): $($G -cE "$CSHAPE" $H/run/csrf/secrets/csrf) · JSESSIONID in the jar: $($G -c JSESSIONID "$JAR")"
    echo "-- send (the same jar + X-CSRF-TOKEN from a 600 header file; Boot's user on standard input)"
    n0=$(rows); mark; w=$(csrf_write $H/run/csrf/secrets/csrf -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$(post Kiran)" $BB/customers); echo "(1) Boot's user + the jar + the token -> $w · rows $n0 -> $(rows)"; show
    n0=$(rows); mark; w=$(cred | $CURL -q -sS -K - -c "$JAR" -b "$JAR" -o /dev/null -D $H/tmp/w2.h -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$(post Lata)" $BB/customers); echo "(2) the same write, NO token (the credential unchanged) -> $w · WWW-Authenticate: $(tr -d '\r' < $H/tmp/w2.h | $G -i '^WWW-Authenticate' | cut -c19-60) · rows $n0 -> $(rows)"; show
    n0=$(rows); mark; w=$(csrf_write $H/run/csrf/secrets/csrf -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$(post Om)" $BB/customers); echo "(3) the same token again, a second write -> $w · rows $n0 -> $(rows)"; show
    printf 'name,mealsPerDay,pricePerMeal,mealType\nPooja,1,130,VEGAN\n' > $H/tmp/one.csv
    n0=$(rows); mark; w=$(csrf_write $H/run/csrf/secrets/csrf -o /dev/null -w '%{http_code}' -X POST -F "file=@$H/tmp/one.csv;type=text/csv;filename=one.csv" $BB/customers/import); echo "(4) the multipart import, the token as a header -> $w · rows $n0 -> $(rows)"; show
    echo "-- the client's own check: four plants (each must refuse, nothing sent)"
    cp $H/run/csrf/secrets/csrf $H/run/csrf/secrets/csrf.keep
    local plant rc a0 out; for plant in absent empty mode644 shape; do cp $H/run/csrf/secrets/csrf.keep $H/run/csrf/secrets/csrf; chmod 600 $H/run/csrf/secrets/csrf
      case $plant in absent) rm -f $H/run/csrf/secrets/csrf;; empty) : > $H/run/csrf/secrets/csrf;; mode644) chmod 644 $H/run/csrf/secrets/csrf;; shape) printf 'not a token!\n' > $H/run/csrf/secrets/csrf; chmod 600 $H/run/csrf/secrets/csrf;; esac
      a0=$(wc -l < "$AL"); out=$(csrf_write $H/run/csrf/secrets/csrf -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$(post Plant)" $BB/customers); rc=$?; sleep 0.2
      echo "plant $plant: exit $rc · '$out' · new access-log lines $(( $(wc -l < "$AL") - a0 ))"; done
    cp $H/run/csrf/secrets/csrf.keep $H/run/csrf/secrets/csrf; chmod 600 $H/run/csrf/secrets/csrf; rm -f $H/run/csrf/secrets/csrf.keep
    ( csrf_write $H/run/csrf/secrets/csrf -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$(post Rekha)" --limit-rate 1 $BB/customers > $H/tmp/psw.out ) & local cw=$!; sleep 0.6
    ps -axo args | $G -F -- '-H @' | $G -v grep > $H/tmp/ps.txt; wait $cw
    echo "ps during a write: curl lines $($G -c curl $H/tmp/ps.txt) · naming the header file's path $($G -c 'csrfhdr' $H/tmp/ps.txt) · holding the token's value $($G -cF "$(cat $H/run/csrf/secrets/csrf)" $H/tmp/ps.txt)"
  } > "$O" 2>&1
  termstop csrf 21410; }

# CURL_HOME's .curlrc (⚑2): Boot's user, an agent, the 600 jar, the CSRF header — exported ONLY inside the subshell that runs a surface
signed_rc() { local lab=$1; setjv $lab; genpw "$JV" "$PWF"; local CH=$H/run/$lab/secrets/curlhome XC=$H/run/$lab/xdg; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  csrf_obtain http://127.0.0.1:$2/login "$JAR" $H/run/$lab/secrets/csrf > /dev/null
  cred | $CURL -q -sS -K - -c "$JAR" -b "$JAR" -o /dev/null -H 'Accept: text/html' http://127.0.0.1:$2/customers/new
  (umask 077; printf 'user = "user:%s"\nuser-agent = "c10u02-curlrc"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(head -1 "$PWF")" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf)" > "$CH/.curlrc")
  echo "  .curlrc for $lab: mode $(stat -f %Lp "$CH/.curlrc")"; RC_HOME=$CH; RC_XDG=$XC; }
# C10-17 (U02's share): the stylesheet's year-long cache and its 304, and Course 9's ETag and its 304, under Spring Security's headers
c17() { local BB=http://127.0.0.1:$1 css lm et; css=$(cat $H/css-path)
  hd() { tr -d '\r' < $H/tmp/c17.h | $G -iE '^(HTTP/|Cache-Control|ETag|Last-Modified|Expires|Pragma)' | sed -E 's/^(Last-Modified|Expires): .*/\1: <masked>/' | paste -sd'|' -; }
  $CURL -sS -D $H/tmp/c17.h -o /dev/null "$BB$css"; echo "GET /css/tiffinbox-<md5>.css: $(hd)"; lm=$(tr -d '\r' < $H/tmp/c17.h | $G -i '^Last-Modified:' | cut -d' ' -f2-)
  $CURL -sS -D $H/tmp/c17.h -o /dev/null -H "If-Modified-Since: $lm" "$BB$css"; echo "  again, If-Modified-Since its Last-Modified: $(hd)"
  $CURL -sS -D $H/tmp/c17.h -o /dev/null "$BB/api/v1/customers/Ravi"; echo "GET /api/v1/customers/Ravi: $(hd)"; et=$(tr -d '\r' < $H/tmp/c17.h | $G -i '^ETag:' | cut -d' ' -f2-)
  $CURL -sS -D $H/tmp/c17.h -o /dev/null -H "If-None-Match: $et" "$BB/api/v1/customers/Ravi"; echo "  again, If-None-Match its ETag: $(hd)"; }
capture_signed() {
  gwait "seven signed"; tb sevens 21410 "$XA" $SEC; signed_rc sevens 21410; mark
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven 21410 $H/run/sevens/secrets/tiffinbox/shutdown-token $H/out/seven-signed.txt ); sleep 1
  { echo "the seven signed in (c5-unit11/curlset.sh unedited, through CURL_HOME's .curlrc): md5 $(md5 -q $H/out/seven-signed.txt) · requests $(wc -l < $H/out/seven-signed.txt | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u02-curlrc) · security lines naming Boot's user $(tail -n +$((J0+1)) "$JV" | $G -cE 'Username=user|principal=user|Principal=user')"
    echo "the seven's POST /shutdown stopped the JVM: $(i=0; while kill -0 $(cat $H/run/sevens/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/sevens/pid) 2>/dev/null && echo no || echo yes)"; cat $H/out/seven-signed.txt; } > $H/out/sevensigned-raw.txt
  kill -0 $(cat $H/run/sevens/pid) 2>/dev/null && termstop sevens 21410 > /dev/null; wait $(cat $H/run/sevens/pid) 2>/dev/null; forget $(cat $H/run/sevens/pid)
  gwait "old surface signed"; CPX=$HB tb olds 21410 "$XA" $EXP --spring.main.sources=c10probe.ProbeBase; signed_rc olds 21410
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf 21410 $H/out/oldsurface-signed.txt ); termstop olds 21410
  gwait "pages signed"; CPX=$HB tb pages 21410 "$XA" $EXP --spring.main.sources=c10probe.ProbeBase; signed_rc pages 21410
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages 21410 $H/out/pages-signed.txt; c17 21410 > $H/out/c17.txt ); termstop pages 21410
  gwait "API signed A"; tb apia 21410 "$XA" $EXP; signed_rc apia 21410
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21410 $H/out/api-signed-21410.txt ); termstop apia 21410
  gwait "API signed B"; tb apib 21412 "$XA" $EXP; signed_rc apib 21412
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21412 $H/out/api-signed-21412.txt ); termstop apib 21412
  # the anonymous seven: an empty CURL_HOME and XDG_CONFIG_HOME, the four default places printed
  gwait "seven anon"; tb sevena 21410 "$XA" $SEC; local EH=$H/run/sevena/emptyhome XE=$H/run/sevena/emptyxdg; mkdir -p "$EH" "$XE"
  { for f in "$EH/.curlrc" "$XE/curlrc" "$HOME/.curlrc" "$(dscl . -read /Users/$USER NFSHomeDirectory | awk '{print $2}')/.curlrc"; do [ -e "$f" ] && echo "PRESENT $(echo $f | sed "s#$U#<unit>#; s#$HOME#~#")" || echo "absent $(echo $f | sed "s#$U#<unit>#; s#$HOME#~#")"; done
    ( export CURL_HOME=$EH XDG_CONFIG_HOME=$XE; seven 21410 $H/run/sevena/secrets/tiffinbox/shutdown-token $H/out/seven-anon.txt )
    echo "the seven anonymous: md5 $(md5 -q $H/out/seven-anon.txt) · the JVM still running after its POST /shutdown: $(sleep 0.5; kill -0 $(cat $H/run/sevena/pid) 2>/dev/null && echo yes || echo no)"; cat $H/out/seven-anon.txt; } > $H/out/sevenanon-raw.txt
  termstop sevena 21410; }

capture_before() {
  gwait "before seven"; tb bseven 21416 "$XB"; seven 21416 $H/run/bseven/secrets/tiffinbox/shutdown-token $H/out/seven-before.txt; sleep 1
  kill -0 $(cat $H/run/bseven/pid) 2>/dev/null && termstop bseven 21416 >/dev/null; wait $(cat $H/run/bseven/pid) 2>/dev/null; forget $(cat $H/run/bseven/pid)
  gwait "before old surface"; CPX=$HB tb bolds 21416 "$XB" $EXP --spring.main.sources=c10probe.ProbeBase; oldsurf 21416 $H/out/oldsurface-before.txt
  $CURL -q -s --max-time 5 -H 'Accept: text/html' http://127.0.0.1:21416/dashboard | $G -oE '/css/tiffinbox-[0-9a-f]+\.css' | head -1 > $H/css-path; termstop bolds 21416
  gwait "before pages"; CPX=$HB tb bpages 21416 "$XB" $EXP --spring.main.sources=c10probe.ProbeBase; CQ=-q; pages 21416 $H/out/pages-before.txt; termstop bpages 21416
  gwait "before API"; tb bapi 21416 "$XB" $EXP; CQ=-q; apisurf 21416 $H/out/api-before.txt; termstop bapi 21416; }

capture_key() { gwait "key"; CPX=$HB tb key 21410 "$XA" $SEC --spring.main.sources=c10probe.ProbeBase; setjv key; genpw "$JV" "$PWF"; local BB=http://127.0.0.1:21410 i K j0 w O=$H/out/key-raw.txt SS=$H/run/key/secrets
  (umask 077; cred > $SS/user.rc)
  tok() { (umask 077; : > $1); $CURL -q -sS -c $1 -b $1 -o $H/tmp/l.b $BB/login
    python3 -I -c "import re,sys,os;m=re.findall(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+m[0]+'\n')" $H/tmp/l.b $2; rm -f $H/tmp/l.b; }
  { for i in 1 2 3; do K="c10u02-key-$i"
    tok $SS/jar-s $SS/hdr-s
    j0=$(wc -l < "$JV"); w=$($CURL -q -sS -K $SS/user.rc -b $SS/jar-s -c $SS/jar-s -H @$SS/hdr-s -H "Idempotency-Key: \"$K\"" -X POST -o $H/tmp/b1 -w '%{http_code}' "$BB/api/v1/customers/Meera/pauses?days=2"); sleep 0.2
    echo "#$i Boot's user + the token, key stored: $w · the answer's members $(python3 -I -c "import json,sys;print(sorted(json.load(open(sys.argv[1]))))" $H/tmp/b1) · handler-ran lines $(tail -n +$((j0+1)) "$JV" | $G -c 'PROBE handler-ran CustomerPauses')"
    tok $SS/jar-a $SS/hdr-a
    j0=$(wc -l < "$JV"); w=$($CURL -q -sS -b $SS/jar-a -c $SS/jar-a -H @$SS/hdr-a -H "Idempotency-Key: \"$K\"" -X POST -D $H/tmp/h2 -o $H/tmp/b2 -w '%{http_code} %{size_download}' "$BB/api/v1/customers/Meera/pauses?days=2"); sleep 0.2
    echo "#$i the same key replayed ANONYMOUSLY with an anonymous session's CSRF token: $w · WWW-Authenticate $(tr -d '\r' < $H/tmp/h2 | $G -ci '^WWW-Authenticate') · the stored answer in the body $($G -c '"id"' $H/tmp/b2)"; dec $j0
    j0=$(wc -l < "$JV"); w=$($CURL -q -sS -H "Idempotency-Key: \"$K\"" -X POST -o $H/tmp/b3 -w '%{http_code} %{size_download}' "$BB/api/v1/customers/Meera/pauses?days=2"); sleep 0.2
    echo "#$i the same key replayed anonymously, NO token: $w · the stored answer in the body $($G -c '"id"' $H/tmp/b3)"; dec $j0
  done; } > "$O"
  termstop key 21410; }

capture_browser() { local CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" O=$H/out/browser-raw.txt
  if [ ! -x "$CH" ] || ! node --version > /dev/null 2>&1; then echo "the browser: Chrome or node absent - carried" > "$O"; return; fi
  [ "$(md5 -q harness/cdp.mjs)" = 481f48365d9aca78f621acd4fb061039 ] || die "harness/cdp.mjs is not Course 6 U23's"
  gwait "browser"; tb browser 21410 "$XA" $SEC; setjv browser; rm -rf "$H/chrome"; mkdir -p "$H/chrome"
  # Course 6 U23's flag set (S10.30 / R.601), this unit's profile and DevTools port (21417)
  "$CH" --headless=new --user-data-dir="$U/$H/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1' --remote-debugging-address=127.0.0.1 --remote-debugging-port=21417 --log-net-log="$U/$H/chrome/netlog.json" about:blank > "$H/chrome/chrome.out" 2>&1 &
  CHROME_PID=$!
  { echo "Chrome: $("$CH" --version | sed 's/ *$//') (headless, Course 6 U23's flags: dead proxy 127.0.0.1:9, resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1, its own profile)"
    node harness/cdp.mjs 21417 open http://127.0.0.1:21410/dashboard $H/chrome/ev1.json 2>&1 | sed -E 's/127\.0\.0\.1:21410/127.0.0.1:<port>/g' | cut -c1-200
    node harness/cdp.mjs 21417 close > /dev/null 2>&1; local i=0; while kill -0 $CHROME_PID 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill $CHROME_PID 2>/dev/null; wait $CHROME_PID 2>/dev/null; CHROME_PID=""
    python3 -I -B harness/chk02.py cdp $H/chrome/ev1.json | $G -v favicon | sort -u
    python3 -I -B harness/chk02.py netlog $H/chrome/netlog.json 21410 > $H/out/netlog-full.txt
    sed -E 's#to another host [1-9][0-9]* \(hosts: [^)]*\)#to another host: present, not 0 (the count and the hosts in .harness/out/netlog-full.txt, never hashed)#' $H/out/netlog-full.txt
    { echo "TiffinBox's access log for the visit (never hashed: Chrome's last requests can land after it is read):"; sed -E 's/"Mozilla[^"]*"/"<Chrome UA>"/' "$AL"; } >> $H/out/netlog-full.txt; } > "$O" 2>&1
  termstop browser 21410; }

capture_exercise() { local O=$H/out/exercise-raw.txt XE="$U/$H/x/after"
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh s; for sh in bash "zsh -f"; do for s in exercise/stop.sh exercise/solution/stop.sh exercise/refused/kill9.sh exercise/refused/basic-no-csrf.sh; do
      gwait "exercise $s" > /dev/null; echo "-- $sh exercise/check.sh <after> 21418 $s"; $sh exercise/check.sh "$XE" 21418 $s $H/run/ex 2>&1 | $G -v 'Killed: 9' | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask02 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk02.py check "$n" "$H/out/$n.m" || die "chk02 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi; cat $H/out/tests-raw.txt | $G -E '^(--|the anchor|BOOT-INF|verify|before/|after/)' ; pub tests $H/out/tests-raw.txt
compile_harness
capture_before > $H/out/before-log.txt 2>&1
{ echo "before/ (the set-up tree, each surface in a fresh JVM on 21416):"; echo "the seven $(md5 -q $H/out/seven-before.txt) · the old surface $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · Course 9's API surface $(md5 -q $H/out/api-before.txt) ($($G -c '^== ' $H/out/api-before.txt) requests)"; cat $H/out/pages-before.txt; } > $H/out/before-raw.txt; pub before $H/out/before-raw.txt
capture_start > $H/out/start-log.txt 2>&1; mask02 < $H/run/start/jvm.log > $H/out/start-jvm.m; { cat $H/out/start-log.txt | $G -vE '^  (guard|start up|start stopped)'; } > $H/out/start-raw.txt; pub start $H/out/start-raw.txt
capture_anon > $H/out/anon-log.txt 2>&1; pub anon $H/out/anon-raw.txt; pub anonhtml $H/out/anonhtml-raw.txt; pub shutdown $H/out/shutdown-raw.txt; pub stop $H/out/stop-raw.txt
capture_csrf > $H/out/csrf-log.txt 2>&1; pub csrf $H/out/csrf-raw.txt
capture_signed > $H/out/signed-log.txt 2>&1
pub sevensigned $H/out/sevensigned-raw.txt; pub sevenanon $H/out/sevenanon-raw.txt
{ echo "after/ signed in (Boot's user through CURL_HOME's .curlrc, each surface in a fresh JVM):"
  echo "the old surface $(md5 -q $H/out/oldsurface-signed.txt) ($($G -c '^== ' $H/out/oldsurface-signed.txt) requests) against before/'s $(md5 -q $H/out/oldsurface-before.txt)"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-signed.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-signed.txt | sed 's/^/   before | after: /'
  echo "Course 9's API surface: start A 21410 $(md5 -q $H/out/api-signed-21410.txt) · start B 21412 $(md5 -q $H/out/api-signed-21412.txt) · $(cmp -s $H/out/api-signed-21410.txt $H/out/api-signed-21412.txt && echo EQUAL || echo DIFFERENT) · before/'s $(md5 -q $H/out/api-before.txt)"
  diff $H/out/api-before.txt $H/out/api-signed-21410.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the stylesheet and the ETag route, signed in (C10-17; the pages' JVM):"; sed 's/^/   /' $H/out/c17.txt
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_key > $H/out/key-log.txt 2>&1; pub key $H/out/key-raw.txt
capture_browser > $H/out/browser-log.txt 2>&1; pub browser $H/out/browser-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate02.py plant "$H/run"; echo "chk02's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk02.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# the secrets gate over every capture about to be published, with the run's own values still on disk (S10.6)
python3 -I -B harness/gate02.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) $H/out/start-jvm.m || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree02.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree02.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
