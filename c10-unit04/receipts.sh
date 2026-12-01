#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 04 "SecurityFilterChain and the Lambda DSL" — the receipts. An anchor change: TiffinBox's own
# SecurityFilterChain (the lambda DSL, the error dispatch permitted), Asha (OWNER) and Ravi (CUSTOMER) in memory, {bcrypt}, their passwords
# from the config tree; the tests sign in as Asha.
#   ./receipts.sh            every capture, each checked by harness/chk04.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 04 = 21430-21439): 21430 after/ · 21432 after/ again (the API surface's second start, R.597) · 21433 a labelled harness
# variant (the S1 probe's U04Chain on before/'s jar: the loser without the ERROR rule, the ownership probe rule, CORS declared, ⚑3 (A)) ·
# 21436 before/ · 21438 the exercise · 21439 never bound (the census's foreign Origin names it); the anchor's ITs 21890-21894 during
# `verify` only. No PostgreSQL (21431 unused: no beat needs a store). Maven offline (-o) against .m2-demo, a `cp -c` clone of
# spring-security-complete/_research/m2-seed-c10-s1 (git-ignored). No container is started by name (Testcontainers names its own, during
# `verify`); no image is pulled. Every TiffinBox runs under env -i.
# Credentials: per JVM the shutdown token and Asha's and Ravi's passwords generated into its config tree (secrets/tiffinbox/..., 600);
# before/'s Boot user read off Boot's own log line into a 600 file; the CSRF token read off /login's hidden field into a 600 file — each
# handed to curl on standard input or from a 600 file, never on a command line; every capture masked by shape (harness/gate04.py = gate
# v3's masks + the run's own values) and scanned by the gate before it is published; the run's secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s1"}; M2="$U/.m2-demo"
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/*/generated "$H"/run/ex* "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, Testcontainers, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask04() { python3 -I -B harness/gate04.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib04.sh || die "harness/lib04.sh"

echo "== c10-unit04 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands ----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (runner check self-tested; runners 0, c9u*/c10* containers 0, listeners 20400-21999 0)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
mkdir -p "$H/out" "$H/tmp" "$H/run"

# ---- the seed clone, the trees, the builds -----------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST="${MB_DOCKER:-unix:///nonexistent/docker.sock}" TESTCONTAINERS_RYUK_DISABLED=true \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "-DargLine=-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8" "$@" ) > "$log" 2>&1; rc=$?
  return $rc; }
ext() { rm -rf "$H/x/$2"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/$1/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/$2" > /dev/null || die "extract $1"; }
sf() { python3 -I -B harness/chk04.py surefire "$H/trees/$1"; }

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s1, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit04/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit04/.harness/run/x/secrets/tiffinbox/users/asha" && echo yes || echo no) · c10-tiffinbox/secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/users/asha" && echo yes || echo no)"
  echo "== the trees (harness/tree04.py)"; python3 -I -B harness/tree04.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree04.py hash before) · ../c10-unit02/after: $(python3 -I -B harness/tree04.py hash ../c10-unit02/after)"
  echo "after/: $(python3 -I -B harness/tree04.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree04.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree04.py diffstat before after
  python3 -I -B harness/tree04.py csrfgrep after
  echo "the chain's source: SecurityFilterChain beans $($G -c 'SecurityFilterChain [a-zA-Z]*(HttpSecurity' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · dispatcherTypeMatchers(DispatcherType.ERROR).permitAll() $($G -c 'dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · csrf( $($G -c 'csrf(' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · cors( $($G -c 'cors(' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · a password or hash in the tree: $($G -rlE '\{bcrypt\}\$2|tiffinbox\.users\.(asha|ravi)\s*[:=]\s*\S' after --include='*.yaml' --include='*.properties' --include='*.java' | wc -l | tr -d ' ') files"
  for t in before A after P; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t; done
  ext before before; ext after after
  echo "BOOT-INF/lib: before $(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · after $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · lines different $(diff <(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) <(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) | $G -c '^[<>]')"
  for p in 21890 21891 21892 21893 21894; do [ "$(listeners $p)" = 0 ] || die "$p is bound before verify"; done
  echo "-- verify (after/, the five ITs' own bindings; Testcontainers on OrbStack, Ryuk off, images present only)"
  local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  rm -rf "$H/trees/V"; cp -R "$H/trees/after" "$H/trees/V"
  gwait "verify" > /dev/null; MB_DOCKER=$DH mb V "$H/build-verify.log" clean verify; local vrc=$?
  echo "verify: exit $vrc · Downloading lines $($G -c 'Downloading from' "$H/build-verify.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-verify.log" | sed 's/\[INFO\] //')"
  $G -E '^\[(INFO|WARNING|ERROR)\] Tests run:' "$H/build-verify.log" | $G -v ' -- in ' | sed 's/^\[[A-Z]*\] /   /'
  $G -E 'Tests run:.* -- in com\.tiffinbox.*IT$' "$H/build-verify.log" | sed -E 's/, Time elapsed: [0-9.]+ s//; s/^\[[A-Z]*\] /   /' | sort
  echo "   the ITs' own binding lines:"; $G -hoE 'IT BINDINGS .*' "$H/build-verify.log" | sed -E 's/[0-9a-f]{12,64}/<id>/g' | sort -u | cut -c1-160 | sed 's/^/     /'
  echo "   after: listeners 21890-21894 $(for p in 21890 21891 21892 21893 21894; do listeners $p; done | paste -sd+ - | bc) · Testcontainers left $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"
}

# ---- the JVM captures (each surface in its own fresh JVM, R.595) ------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -proc:none -d "$HB" -cp "$XB/tiffinbox-web-1.0.0.jar:$XB/lib/*" harness/src/c10probe/ProbeBase.java harness/src/c10probe/U04Chain.java 2>&1 | head -5
  [ -f "$HB/c10probe/ProbeBase.class" ] && [ -f "$HB/c10probe/U04Chain.class" ] || die "the harness classes did not compile"
  echo "  the harness compiled: ProbeBase (md5 $(md5 -q harness/src/c10probe/ProbeBase.java)) and the S1 probe's U04Chain (md5 $(md5 -q harness/src/c10probe/U04Chain.java)), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; PWF=$H/run/$1/secrets/generated; JAR=$H/run/$1/secrets/jar; UDIR=$H/run/$1/secrets/tiffinbox/users; }
# a labelled harness variant: the S1 probe's U04Chain (flags on its own command line) on before/'s jar (unit 02's tree: no chain of its own)
variant() { local lab=$1; shift; CPX=$HB tb $lab 21433 "$XB" $SEC --spring.main.sources=c10probe.U04Chain,c10probe.ProbeBase "--c10.pwdir=$U/$H/run/$lab/secrets/tiffinbox/users" "$@"; setjv $lab; }
# as_rc WHO LAB PORT: the .curlrc of ⚑2 for WHO (BLUE's u04r.sh as()): a fresh 600 jar, /login's token into a 600 file, user/agent/jar/header
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  [ "$who" = user ] && genpw "$JV" "$PWF"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u04-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
# one request with its decisions: q LABEL WHO(anon|Asha|Ravi|user|wrong) curl-args...
q() { local label=$1 who=$2; shift 2; local j0 a0 w; j0=$(wc -l < "$JV"); a0=$(wc -l < "$AL")
  case $who in anon) w=$($CURL -q -sS -D $H/tmp/q.h -o $H/tmp/q.b -w '%{http_code} %{content_type} %{size_download}' --max-time 10 "$@");;
    wrong) w=$(printf 'user = "Asha:wrong-%s"\n' "$(openssl rand -hex 4)" | $CURL -q -sS -K - -D $H/tmp/q.h -o $H/tmp/q.b -w '%{http_code} %{content_type} %{size_download}' --max-time 10 "$@");;
    *) w=$(WHO=$who cred | $CURL -q -sS -K - -D $H/tmp/q.h -o $H/tmp/q.b -w '%{http_code} %{content_type} %{size_download}' --max-time 10 "$@");; esac; sleep 0.2
  echo "== $label -> $w"; tr -d '\r' < $H/tmp/q.h | $G -iE '^(WWW-Authenticate|Location|Access-Control-[A-Za-z-]+|Set-Cookie)' | sed -E 's/(JSESSIONID=)[^;]*/\1<session>/; s/(127\.0\.0\.1):[0-9]+/\1:<port>/g; s/^/   /'
  echo "   body: $(head -c 240 $H/tmp/q.b | tr '\n' '~' | sed -E 's/"timestamp":"[^"]*"/"timestamp":"<t>"/')"; dec $j0; }

capture_gone() { local O=$H/tmp/gone; rm -rf $O; mkdir -p $O/cls
  echo "the four old-style classes and the control (harness/gone/*.java), javac against after/'s BOOT-INF/lib (Spring Security $(ls "$XA/lib" | $G -oE 'spring-security-config-[0-9.]+' | sed 's/spring-security-config-//')):"
  local c; for c in Gone1 Gone2 Gone3 Gone4 Control; do javac -proc:none -d $O/cls -cp "$XA/lib/*" harness/gone/$c.java > $O/$c.err 2>&1; local rc=$?
    echo "$c: javac exit $rc · $($G -cE ' error: ' $O/$c.err) error(s)"; $G -A4 ' error: ' $O/$c.err | $G -E 'error:|symbol|location' | sed -E 's#^harness/gone/##; s/^ +/   /; s/^/   /'; done
  echo "the classes in the jars (unzip -l), each beside a control that is there:"
  local j; for j in $(cd "$XA/lib" && ls spring-security-config-*.jar spring-security-web-*.jar); do unzip -l "$XA/lib/$j" > $H/tmp/jl.txt; echo "$j: WebSecurityConfigurerAdapter $($G -c 'WebSecurityConfigurerAdapter' $H/tmp/jl.txt) · AntPathRequestMatcher $($G -c 'AntPathRequestMatcher.class' $H/tmp/jl.txt) · ExpressionUrlAuthorizationConfigurer $($G -c 'ExpressionUrlAuthorizationConfigurer' $H/tmp/jl.txt) · control PathPatternRequestMatcher $($G -c 'PathPatternRequestMatcher.class' $H/tmp/jl.txt) · control AuthorizeHttpRequestsConfigurer $($G -c 'AuthorizeHttpRequestsConfigurer.class' $H/tmp/jl.txt)"; done; }

capture_start() { gwait "start"; CPX=$HB tb start 21430 "$XA" $EXP $SEC --spring.main.sources=c10probe.ProbeBase --debug; setjv start
  # ProbeBase's ApplicationRunner prints the servlet filters after Boot's Started line: wait for its multipart line (the runner's last), at most 10 s
  local w=0; while ! $G -q 'PROBE multipart' "$JV" && [ $w -lt 200 ]; do w=$((w+1)); sleep 0.05; done
  echo "the generated-password line: $($G -c 'Using generated security password' "$JV") occurrence(s) · secrets/tiffinbox/users: $(ls $UDIR | paste -sd' ' -), modes $(stat -f %Lp $UDIR/asha $UDIR/ravi | paste -sd' ' -)"
  echo "chains: $($G -cE 'DefaultSecurityFilterChain +: Will secure any request with filters' "$JV") 'Will secure' line · filters in it: $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | sed 's/.*filters: //' | tr ',' '\n' | $G -c .) · CorsFilter in it: $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | $G -c 'CorsFilter') · CsrfFilter in it: $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | $G -c 'CsrfFilter')"
  $G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | sed 's/^/   /'
  echo "the condition report's security entries (each with its reason lines):"
  awk '/^ +(ManagementWebSecurityAutoConfiguration|ServletWebSecurityAutoConfiguration\.SecurityFilterChainConfiguration|UserDetailsServiceAutoConfiguration)( matched)?:$/{p=1; print; next} p&&/^ {6,}/{print; next} {p=0}' "$JV" | sed -E 's/(found beans? (of type|named) )/\n            \1/' | cut -c1-200
  echo "the servlet filters (the harness's ProbeBase):"; $G -oE 'PROBE filter order=[^ ]+ name=[^ ]+' "$JV" | sort -t= -k2 -n | sed 's/^/   /'
  termstop start 21430
  gwait "no users"; NOUSERS=1 EXPECTFAIL=1 tb nousers 21430 "$XA"; setjv nousers
  echo "a start with no users' files in the config tree: Started lines $($G -c 'Started TiffinBox' "$JV") · the reason: $($G -oE "Could not resolve placeholder '[^']+'" "$JV" | sort -u | paste -sd' ' -)"; }

capture_routes() { gwait "routes"; CPX=$HB tb routes 21430 "$XA" $EXP $SEC --spring.main.sources=c10probe.ProbeBase; setjv routes
  WHO=Asha cred | $CURL -q -s --max-time 5 -K - -H 'Accept: text/html' http://127.0.0.1:21430/dashboard | $G -oE '/css/tiffinbox-[0-9a-f]+\.css' | head -1 > $H/css-path
  [ -s $H/css-path ] || die "the stylesheet path was not read (Asha's dashboard)"
  census 21430 "$H/out/anon-raw.txt"
  as_rc Asha routes 21430; ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; census 21430 "$H/out/asha-raw.txt" )
  as_rc Ravi routes 21430; ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; census 21430 "$H/out/ravi-raw.txt" )
  for f in anon asha ravi; do echo "$f: $($G -c '^== ' $H/out/$f-raw.txt) requests; $($G '^== ' $H/out/$f-raw.txt | sed -E 's/.* -> ([0-9]{3}).*/\1/' | sort | uniq -c | awk '{printf "%s%s %s", (NR>1?" ":""), $1, $2}')"; done > $H/out/tally.txt
  termstop routes 21430; }

capture_dispatch() { local O=$H/out/dispatch-raw.txt
  { echo "THE SHIPPED CHAIN (after/, TiffinBoxSecurity: the error dispatch permitted), a fresh JVM:"
    gwait "dispatch" > /dev/null; CPX=$HB tb disp 21430 "$XA" $SEC --spring.main.sources=c10probe.ProbeBase > /dev/null; setjv disp; disp_reqs 21430
    echo "ownership on the shipped chain (no ownership rule in it):"
    q "Ravi GET /customers/Ravi" Ravi http://127.0.0.1:21430/customers/Ravi; q "Ravi GET /customers/ravi" Ravi http://127.0.0.1:21430/customers/ravi
    termstop disp 21430
    echo; echo "THE LOSER (u04b) — the S1 probe's U04Chain WITHOUT the ERROR rule (--c10.error-permit=false), harness class path, on before/'s jar:"
    gwait "loser" > /dev/null; variant loser --c10.error-permit=false > /dev/null; disp_reqs 21433; termstop loser 21433; } > "$O" 2>&1; }
disp_reqs() { local BB=http://127.0.0.1:$1
  q "anonymous POST /customers (JSON, no CSRF token)" anon -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Tara","mealsPerDay":1,"pricePerMeal":90,"mealType":"VEG"}' $BB/customers
  q "anonymous GET /api/v1/customers (the entry point)" anon $BB/api/v1/customers
  q "anonymous GET /error (direct)" anon $BB/error
  q "Asha GET /error (direct)" Asha $BB/error
  q "Asha POST /customers, credentials and NO CSRF token" Asha -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Tara","mealsPerDay":1,"pricePerMeal":90,"mealType":"VEG"}' $BB/customers
  q "Ravi GET /revenue (no authority)" Ravi $BB/revenue
  q "Asha GET /revenue (OWNER)" Asha $BB/revenue
  q "wrong password GET /revenue" wrong $BB/revenue; }

capture_ownership() { local O=$H/out/ownership-raw.txt
  { echo "THE PROBE RULE (labelled, never the anchor's): the S1 probe's U04Chain with the shipped flags (--c10.error-permit=true) and its rule"
    echo "GET /customers/{name} -> #name == authentication.name, on before/'s jar:"
    gwait "ownership" > /dev/null; variant owner --c10.error-permit=true > /dev/null; local BB=http://127.0.0.1:21433
    q "Ravi GET /customers/Ravi" Ravi $BB/customers/Ravi; q "Ravi GET /customers/ravi" Ravi $BB/customers/ravi; q "Ravi GET /customers/Meera" Ravi $BB/customers/Meera
    q "Asha GET /customers/Ravi" Asha $BB/customers/Ravi
    termstop owner 21433; } > "$O" 2>&1; }

capture_cors() { local O=$H/out/cors-raw.txt
  pre() { q "anonymous OPTIONS /customers (preflight from http://evil.test:21439, PUT)" anon -X OPTIONS -H 'Origin: http://evil.test:21439' -H 'Access-Control-Request-Method: PUT' http://127.0.0.1:$1/customers; }
  { echo "THE SHIPPED CHAIN (no cors line): a fresh JVM"; gwait "cors" > /dev/null; tb corss 21430 "$XA" $SEC > /dev/null; setjv corss
    echo "Will secure: $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | sed 's/.*filters: //' | tr ',' '\n' | $G -c .) filters · CorsFilter $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | $G -c CorsFilter)"
    pre 21430; termstop corss 21430
    echo; echo "CORS DECLARED WITHOUT A SOURCE (labelled harness variant: the S1 probe's U04Chain --c10.error-permit=true --c10.cors=true, on before/'s jar):"
    gwait "cors variant" > /dev/null; variant corsv --c10.error-permit=true --c10.cors=true > /dev/null
    echo "Will secure: $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | sed 's/.*filters: //' | tr ',' '\n' | $G -c .) filters · CorsFilter $($G -oE 'Will secure any request with filters: .*' "$JV" | head -1 | $G -c CorsFilter)"
    pre 21433; echo "   Access-Control-* headers in the answer: $(tr -d '\r' < $H/tmp/q.h | $G -ci '^Access-Control-')"; termstop corsv 21433; } > "$O" 2>&1; }

capture_shutdown() { local O=$H/out/shutdown-raw.txt
  stoph() { (umask 077; printf 'X-Shutdown-Token: %s\n' "$(cat $H/run/$1/secrets/tiffinbox/shutdown-token)" > $H/run/$1/secrets/stophdr); }
  { echo "⚑3 (B) ON THE SHIPPED CHAIN (after/), a fresh JVM:"; gwait "shutdown" > /dev/null; CPX=$HB tb shut 21430 "$XA" $SEC --spring.main.sources=c10probe.ProbeBase > /dev/null; setjv shut; stoph shut
    as_rc Ravi shut 21430; ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; j0=$(wc -l < "$JV"); w=$($CURL -sS -D $H/tmp/q.h -o $H/tmp/q.b -w '%{http_code}' -H @$H/run/shut/secrets/stophdr -X POST http://127.0.0.1:21430/shutdown); sleep 0.2
      echo "== Ravi POST /shutdown, Basic + the shutdown token + the CSRF token (the .curlrc) -> $w"; echo "   body: $(head -c 200 $H/tmp/q.b | sed -E 's/"timestamp":"[^"]*"/"timestamp":"<t>"/')"; dec $j0 )
    q "Asha POST /shutdown, Basic + the shutdown token, NO CSRF token" Asha -H @$H/run/shut/secrets/stophdr -X POST http://127.0.0.1:21430/shutdown
    echo "the JVM still running after the pair: $(kill -0 $(cat $H/run/shut/pid) 2>/dev/null && echo yes || echo no)"; termstop shut 21430
    echo; echo "⚑3 (A) — THE LOSER (labelled harness variant: the S1 probe's U04Chain --c10.error-permit=true --c10.shutdown-csrf-ignored=true, on before/'s jar):"
    gwait "shutdown A" > /dev/null; variant shuta --c10.error-permit=true --c10.shutdown-csrf-ignored=true > /dev/null; stoph shuta
    q "Asha POST /shutdown, Basic + the shutdown token, NO CSRF token" Asha -H @$H/run/shuta/secrets/stophdr -X POST http://127.0.0.1:21433/shutdown
    local i=0; while kill -0 $(cat $H/run/shuta/pid) 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done
    echo "the JVM stopped by it: $(kill -0 $(cat $H/run/shuta/pid) 2>/dev/null && echo no || echo yes)"; kill -0 $(cat $H/run/shuta/pid) 2>/dev/null && termstop shuta 21433 > /dev/null; wait $(cat $H/run/shuta/pid) 2>/dev/null; forget $(cat $H/run/shuta/pid); } > "$O" 2>&1; }

capture_seven() { gwait "seven"; tb sevens 21430 "$XA" $SEC; setjv sevens; mark; as_rc Asha sevens 21430
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven 21430 $H/run/sevens/secrets/tiffinbox/shutdown-token $H/out/seven-asha.txt ); sleep 1
  { echo "the seven as Asha (c5-unit11/curlset.sh unedited, through CURL_HOME's .curlrc): md5 $(md5 -q $H/out/seven-asha.txt) · requests $(wc -l < $H/out/seven-asha.txt | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u04-asha) · security lines naming Asha $(tail -n +$((J0+1)) "$JV" | $G -cE 'Username=Asha|principal=Asha|Principal=Asha')"
    echo "the seven's POST /shutdown stopped the JVM: $(i=0; while kill -0 $(cat $H/run/sevens/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/sevens/pid) 2>/dev/null && echo no || echo yes)"; cat $H/out/seven-asha.txt; } > $H/out/seven-raw.txt
  kill -0 $(cat $H/run/sevens/pid) 2>/dev/null && termstop sevens 21430 > /dev/null; wait $(cat $H/run/sevens/pid) 2>/dev/null; forget $(cat $H/run/sevens/pid); }

capture_surfaces() {
  # before/ (unit 02's tree) signed in as Boot's user, each surface in a fresh JVM on 21436
  gwait "before old surface"; CPX=$HB tb bolds 21436 "$XB" $EXP --spring.main.sources=c10probe.ProbeBase; as_rc user bolds 21436
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf 21436 $H/out/oldsurface-before.txt ); termstop bolds 21436
  gwait "before pages"; CPX=$HB tb bpages 21436 "$XB" $EXP --spring.main.sources=c10probe.ProbeBase; as_rc user bpages 21436
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages 21436 $H/out/pages-before.txt ); termstop bpages 21436
  gwait "before API"; tb bapi 21436 "$XB" $EXP; as_rc user bapi 21436
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21436 $H/out/api-before.txt ); termstop bapi 21436
  # after/ signed in as Asha
  gwait "old surface"; CPX=$HB tb olds 21430 "$XA" $EXP --spring.main.sources=c10probe.ProbeBase; as_rc Asha olds 21430
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf 21430 $H/out/oldsurface-after.txt ); termstop olds 21430
  gwait "pages"; CPX=$HB tb pages 21430 "$XA" $EXP --spring.main.sources=c10probe.ProbeBase; as_rc Asha pages 21430
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages 21430 $H/out/pages-after.txt ); termstop pages 21430
  gwait "API A"; tb apia 21430 "$XA" $EXP; as_rc Asha apia 21430
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21430 $H/out/api-after-21430.txt ); termstop apia 21430
  gwait "API B"; tb apib 21432 "$XA" $EXP; as_rc Asha apib 21432
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21432 $H/out/api-after-21432.txt ); termstop apib 21432; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh s; for sh in bash "zsh -f"; do for s in exercise/ExerciseChain.java exercise/solution/ExerciseChain.java exercise/refused/ExerciseChain.java; do
      gwait "exercise $s" > /dev/null; echo "-- $sh exercise/check.sh <before> 21438 <run> $s"; $sh exercise/check.sh "$XB" 21438 $H/run/ex $s 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask04 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk04.py check "$n" "$H/out/$n.m" || die "chk04 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/before" ] || die "run ./receipts.sh first (it builds .harness/x/before)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_gone > $H/out/gone-raw.txt 2>&1; pub gone $H/out/gone-raw.txt
capture_start > $H/out/start-log.txt 2>&1; mask04 < $H/run/start/jvm.log > $H/out/start-jvm.m; { $G -vE '^  (guard|start up|start stopped|nousers )' $H/out/start-log.txt; } > $H/out/start-raw.txt; pub start $H/out/start-raw.txt
capture_routes > $H/out/routes-log.txt 2>&1; pub anon $H/out/anon-raw.txt; pub asha $H/out/asha-raw.txt; pub ravi $H/out/ravi-raw.txt; pub tally $H/out/tally.txt
capture_dispatch; pub dispatch $H/out/dispatch-raw.txt
capture_ownership; pub ownership $H/out/ownership-raw.txt
capture_cors; pub cors $H/out/cors-raw.txt
capture_shutdown; pub shutdown $H/out/shutdown-raw.txt
capture_seven > $H/out/seven-log.txt 2>&1; pub seven $H/out/seven-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 02's tree) signed in as Boot's user · after/ signed in as Asha — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "Course 9's API surface: before 21436 $(md5 -q $H/out/api-before.txt) · after start A 21430 $(md5 -q $H/out/api-after-21430.txt) · start B 21432 $(md5 -q $H/out/api-after-21432.txt) · A and B $(cmp -s $H/out/api-after-21430.txt $H/out/api-after-21432.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21430.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21430.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate04.py plant "$H/run"; echo "chk04's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk04.py selftest $H/out; echo "the census masks' controls (harness/canon04.py selftest):"; python3 -I -B harness/canon04.py selftest; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# the secrets gate over every capture about to be published, with the run's own values still on disk (S10.6)
python3 -I -B harness/gate04.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) $H/out/start-jvm.m || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree04.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree04.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
