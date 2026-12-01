#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 11 "A Custom AuthenticationProvider" — the receipts. An anchor change (BLUE C10-S2's
# three files): TiffinBoxCodes (new: TiffinBox's in-memory outbox, keyed by the name its own user store returns; the generation handler
# that fills it; TiffinBoxCodeProvider - supports(OneTimeTokenAuthenticationToken), authenticate: consume the code once, load the user,
# AccountStatusUserDetailsChecker); TiffinBoxSecurity's chain gains .oneTimeTokenLogin(...) with that provider through the DSL and
# permits /login/ott and /ott/generate; OneTimeCodeTest (3). Spring Security owns the token store, generation, submit page and filter.
# The routes /probe/whoami, /probe/events (harness/src/c10u11/U11Ctx.java) and the RECEIPT-ONLY route /receipt/outbox/{name}
# (harness/src/com/tiffinbox/web/ReceiptOutbox.java: profile "receipt", OWNER only) are the HARNESS's, never TiffinBox's, never in its jar.
#   ./receipts.sh            every capture, each checked by harness/chk11.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 11 = 21500-21509): 21500 after/ (and P4, the pin's provider, one at a time) · 21502 after/ again (the API surface's
# second start, R.597) · 21506 before/ · 21508 the exercise · 21509 never bound; the anchor's ITs 21890-21894 during `verify` only.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s2 (git-ignored). No container
# of this unit's own; Testcontainers names its own during `verify`. Every TiffinBox runs under env -i; the flow runs on an H2 FILE
# database in the run folder (a run flag, --tiffinbox.jdbc-url, never an anchor edit) so the disabled user Gita can be added between two
# starts through H2's own shell (enabled FALSE, no password; her first hash stored at start from her config-tree file, as unit 08 does).
# Credentials: per JVM the shutdown token, Asha's, Ravi's and Gita's passwords and the remember-me key generated into its config tree
# (secrets/tiffinbox/..., 600); every cookie jar, CSRF token and ONE-TIME CODE a 600 file under the run's secrets/ - a code travels from
# the receipt-only route to the submit by that file (curl -o, then --data-urlencode token@file), never on a command line. A code, a
# cookie, a session id, a CSRF value, a password or the key is never printed: shapes, statuses, names, counts and booleans only; every
# capture masked (harness/gate11.py = gate v4's masks + any UUID -> <code> + the run's own values) and scanned by gate v4 (unit 11: no
# demo value) before it is published; secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
DOC=${C10_DOCS:-"$D/../../spring-security-complete/_research/docs-2026-11-29"}/ss71-servlet-authentication-onetimetoken.html
PIDS=""; OWNPG=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/dbfile "$H"/run/ex* "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, containers, secrets, codes)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask11() { python3 -I -B harness/gate11.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib11.sh || die "harness/lib11.sh"

echo "== c10-unit11 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
  if [ -z "$hit" ]; then echo "  guard before $1: clean (runner check self-tested; runners 0, foreign c9u*/c10* containers 0, foreign listeners 20400-21999 0)"; return 0; fi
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
sf() { python3 -I -B harness/chk11.py surefire "$H/trees/$1"; }
W=tiffinbox-web/src/main/java/com/tiffinbox/web; SECF=$W/TiffinBoxSecurity.java; CODF=$W/TiffinBoxCodes.java
sha() { md5 -q "$1" 2>/dev/null || echo absent; }
WARN='UserDetailsService beans will not be used'

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit11/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit11/.harness/run/x/secrets/code" && echo yes || echo no)"
  echo "== the trees (harness/tree11.py)"; python3 -I -B harness/tree11.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree11.py hash before) · ../c10-unit09/after: $(python3 -I -B harness/tree11.py hash ../c10-unit09/after)"
  echo "after/: $(python3 -I -B harness/tree11.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree11.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree11.py diffstat before after
  python3 -I -B harness/tree11.py csrfgrep after
  echo "== S10.39: the provider through the DSL, never a @Bean"; python3 -I -B harness/tree11.py beangrep after; python3 -I -B harness/tree11.py beangrep "$H/trees/P2" | tail -1
  echo "   TiffinBoxSecurity.java: .authenticationProvider(new TiffinBoxCodes.TiffinBoxCodeProvider(codes, users)) inside oneTimeTokenLogin(...) $($G -c 'oneTimeTokenLogin(o -> .*authenticationProvider(new TiffinBoxCodes.TiffinBoxCodeProvider(codes, users)))' after/$SECF) line · TiffinBoxCodes.java: status.check(user) $($G -c 'status.check(user);' after/$CODF) line · new AccountStatusUserDetailsChecker() $($G -c 'new AccountStatusUserDetailsChecker()' after/$CODF)"
  echo "== no password, no hash, no code committed (ev08's hashgrep re-run; no migration added: Flyway's last V)"
  python3 -I -B harness/tree11.py hashgrep after; python3 -I -B harness/tree11.py hashgrep ../c10-unit07 | tail -1 | sed 's/^/   control: /'
  echo "   migrations in after/: $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -c '^V[0-9]') (last $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -oE '^V[0-9]+' | sort -t V -k2 -n | tail -1)) · = before/: $([ "$(ls before/tiffinbox-core/src/main/resources/db/migration | md5 -q)" = "$(ls after/tiffinbox-core/src/main/resources/db/migration | md5 -q)" ] && echo yes || echo no) · rows named Gita in any migration: $(cat after/tiffinbox-core/src/main/resources/db/migration/*.sql | $G -c 'Gita')"
  echo "   UUID-shaped strings in after/'s sources: $(find after -type f \( -name '*.java' -o -name '*.md' -o -name '*.yaml' -o -name '*.sql' \) -exec cat {} + | $G -cE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | tr -d ' ') line(s) (each the all-zero id: $(find after -type f \( -name '*.java' -o -name '*.md' -o -name '*.yaml' -o -name '*.sql' \) -exec cat {} + | $G -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | sort -u | paste -sd, - | sed 's/^$/none/'))"
  echo "   the exercise's files: broken = P1's TiffinBoxCodes.java $([ "$(python3 -I -B harness/tree11.py codes broken after | md5 -q)" = "$(sha exercise/TiffinBoxCodes.java)" ] && echo yes || echo no) + after/'s TiffinBoxSecurity.java $([ "$(sha after/$SECF)" = "$(sha exercise/TiffinBoxSecurity.java)" ] && echo yes || echo no) · solution = after/'s two files $([ "$(sha after/$CODF)" = "$(sha exercise/solution/TiffinBoxCodes.java)" ] && [ "$(sha after/$SECF)" = "$(sha exercise/solution/TiffinBoxSecurity.java)" ] && echo yes || echo no) · refused = P2's two files $([ "$(sha $H/trees/P2/$CODF)" = "$(sha exercise/refused/TiffinBoxCodes.java)" ] && [ "$(sha $H/trees/P2/$SECF)" = "$(sha exercise/refused/TiffinBoxSecurity.java)" ] && echo yes || echo no)"
  echo "the committed OpenAPI document: md5 before = after: $([ "$(sha before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(sha after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in before after P1 P2 P3 P4; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"
    echo "   the WARN line '... $WARN ...' in the build log: $($G -c "$WARN" "$H/build-$t.log") time(s)"
    python3 -I -B harness/chk11.py tests-of $H/trees/$t OneTimeCodeTest
    if [ $t = P3 ]; then
      echo "   P3 left files named from the request: blue-traversal-plant* $(find "$H/trees/P3" -name 'blue-traversal-plant*' -type f | wc -l | tr -d ' ') (modes $(find "$H/trees/P3" -name 'blue-traversal-plant*' -type f -exec stat -f %Lp {} \; | sort -u | paste -sd, -); where: $(find "$H/trees/P3" -name 'blue-traversal-plant*' -type f | sed "s#$H/trees/P3/##" | sort | paste -sd' ' -)) · under target/test-outbox $(find "$H/trees/P3/tiffinbox-web/target/test-outbox" -type f 2>/dev/null | wc -l | tr -d ' ') - their contents never read, all deleted now"
      find "$H/trees/P3" -name 'blue-traversal-plant*' -type f -delete; rm -rf "$H/trees/P3/tiffinbox-web/target/test-outbox"; fi; done
  ext before before; ext after after; ext P4 P4
  echo "BOOT-INF/lib: before $(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · after $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · lines different $(diff <(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) <(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) | $G -c '^[<>]')"
  echo "the shipped jar's classes named Receipt*, U11Ctx or c10u11: $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -cE 'Receipt|U11Ctx|c10u11')"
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

# ---- the JVM captures ------------------------------------------------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; X4="$U/$H/x/P4"; HB="$U/$H/harness-classes"; HP="$U/$H/harness-plant"
compile_harness() { rm -rf "$HB" "$HP" "$H/tmp/plantsrc"; mkdir -p "$HB" "$HP" "$H/tmp/plantsrc/com/tiffinbox/web"
  javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u11/U11Ctx.java harness/src/com/tiffinbox/web/ReceiptOutbox.java 2>&1 | head -5
  [ -f "$HB/c10u11/U11Ctx.class" ] && [ -f "$HB/com/tiffinbox/web/ReceiptOutbox\$Route.class" ] || die "the harness classes did not compile"
  $G -v '// RULE$' harness/src/com/tiffinbox/web/ReceiptOutbox.java > "$H/tmp/plantsrc/com/tiffinbox/web/ReceiptOutbox.java"
  [ "$(diff harness/src/com/tiffinbox/web/ReceiptOutbox.java "$H/tmp/plantsrc/com/tiffinbox/web/ReceiptOutbox.java" | $G -c '^[<>]')" = 1 ] || die "the route plant is not one line"
  javac -nowarn -proc:none -d "$HP" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u11/U11Ctx.java "$H/tmp/plantsrc/com/tiffinbox/web/ReceiptOutbox.java" 2>&1 | head -5
  [ -f "$HP/com/tiffinbox/web/ReceiptOutbox\$Route.class" ] || die "the route plant did not compile"
  echo "  the harness compiled: U11Ctx (md5 $(md5 -q harness/src/c10u11/U11Ctx.java)) + ReceiptOutbox (md5 $(md5 -q harness/src/com/tiffinbox/web/ReceiptOutbox.java)) + the route plant (its RULE line removed), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; UDIR=$H/run/$1/secrets/tiffinbox/users; TRY=$H/run/$1/secrets/try; SD=$H/run/$1/secrets; }
SRC11=--spring.main.sources=c10u11.U11Ctx; RCP=--spring.profiles.active=receipt
DBURL="--tiffinbox.jdbc-url=jdbc:h2:file:./../dbfile/tb;DB_CLOSE_DELAY=-1"
h2sql() { (cd $H/run/dbfile && java -cp "$(ls "$XA"/lib/h2-[0-9]*.jar)" org.h2.tools.Shell -url 'jdbc:h2:file:./tb' -user '' -password '' -sql "$1" 2>&1 | tr -d '\r'); }
# as_rc WHO LAB PORT: WHO's curl config for the baselines (c10-unit09's form) - Basic from the config tree, a 600 jar, the CSRF header
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u11-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
hdr() { tr -d '\r' < "$1" | $G -iE '^(HTTP/|Location|Set-Cookie)' | sed -E 's#^HTTP/[0-9.]+ ([0-9]+).*#status \1#; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/(Expires=)[^;]+/\1<date>/' | paste -sd'|' - | sed 's/|/ · /g'; }
loc() { tr -d '\r' < "$1" | $G -i '^Location:' | sed -E 's/^Location: //I; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g'; }
st() { tr -d '\r' < "$1" | sed -nE '1s#^HTTP/[0-9.]+ ([0-9]+).*#\1#p'; }
jar0() { (umask 077; : > "$1"); }
cget() { local jar=$1 out=$2; shift 2; $CURL -q -sS --max-time 10 -c "$jar" -b "$jar" -D "$out.h" -o "$out.b" "$@"; }
csrf_of() { python3 -I -c "import re,sys,os;m=re.findall(r'<input\b[^>]*\bname=\"_csrf\"[^>]*>',open(sys.argv[1]).read());v=re.search(r'value=\"([^\"]+)\"',m[0]).group(1) if m else '';os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+v+'\n');print('_csrf hidden fields',len(m),'· length',len(v))" "$1" "$2"; }
fields() { python3 -I -B harness/chk11.py fields "$1"; }
# gen JAR NAME OUT: the anonymous form POST /ott/generate (Spring Security's endpoint) with the CSRF token of /login - headers to OUT.h
gen() { local jar=$1 who=$2 out=$3; cget "$jar" "$out.page" "$BB/login"; csrf_of "$out.page.b" "$SD/csrfhdr" > /dev/null
  $CURL -q -sS --max-time 10 -c "$jar" -b "$jar" -D "$out.h" -o "$out.b" -H @"$SD/csrfhdr" --data-urlencode "username=$who" "$BB/ott/generate"; }
# take NAME FILE [WHO]: the receipt-only route, read as WHO (default Asha, Basic from the config tree on standard input); the body
# (the code) goes straight into FILE (600) - never printed; prints the status
take() { local who=${3:-Asha}; (umask 077; WHO=$who cred | $CURL -q -sS --max-time 10 -K - -o "$2" -w '%{http_code}' "$BB/receipt/outbox/$1"); }
shape() { python3 -I -B harness/chk11.py shape "$1"; }
osize() { WHO=Asha cred | $CURL -q -sS --max-time 10 -K - "$BB/receipt/outbox-size" | tr -d '\n'; }
# submit JAR CODEFILE OUT: a fresh session's GET /login/ott (Spring Security's submit page), then POST /login/ott with the code from the 600 file
submit() { local jar=$1 code=$2 out=$3; cget "$jar" "$out.page" "$BB/login/ott"; csrf_of "$out.page.b" "$SD/csrfhdr" > /dev/null
  $CURL -q -sS --max-time 10 -c "$jar" -b "$jar" -D "$out.h" -o "$out.b" -H @"$SD/csrfhdr" --data-urlencode "token@$code" "$BB/login/ott"; }
# the events since the last read, the receipt's OWN Basic reads as Asha (the route, the outbox size, this read) left out - each is an
# AuthenticationSuccessEvent(UsernamePasswordAuthenticationToken, Asha); every other event is printed
wa() { local r; r=$(WHO=Asha cred | $CURL -q -sS --max-time 10 -K - "$BB/probe/events"); echo "$r"; }
who_jar() { $CURL -q -sS --max-time 10 -b "$1" -D $H/tmp/w.h -o $H/tmp/w.b "$BB/probe/whoami"; [ "$(st $H/tmp/w.h)" = 200 ] && cat $H/tmp/w.b; echo " (status $(st $H/tmp/w.h))"; }
evs() { wa | python3 -I -c 'import json,sys
d=[e for e in json.load(sys.stdin) if e != "AuthenticationSuccessEvent(UsernamePasswordAuthenticationToken, Asha)"]
print(" · ".join(d) or "none")'; }
mappings() { WHO=Asha cred | $CURL -q -sS --max-time 10 -K - -o $H/tmp/map.b -w '%{http_code}' "$BB/actuator/mappings" > $H/tmp/map.s
  python3 -I -c "import re,sys;t=open(sys.argv[1]).read();print('GET /actuator/mappings as Asha ->',open(sys.argv[2]).read(),'· rows naming /receipt:',len(set(re.findall(r'\[/receipt[^\]]*\]',t))),'· control, rows naming /revenue:',len(set(re.findall(r'\[/revenue\]',t))))" $H/tmp/map.b $H/tmp/map.s; }
# files under a folder, the receipt's own scratch left out (.harness/tmp: curl's header files; */secrets/*: its 600 jars and codes)
nfiles() { find "$1" -type f -not -path '*/secrets/*' -not -path '*/.harness/tmp/*' 2>/dev/null | wc -l | tr -d ' '; }

# ---- route: the receipt-only route - absent from the default run, 403 for Ravi, a code only as its shape (ev11's first step) --------
capture_route() { BB=http://127.0.0.1:21500
  echo "== absent (a1): after/'s jar alone (no harness on the class path), the default run"; gwait "route a1" > /dev/null; tb ra1 21500 "$XA" $EXP > /dev/null; setjv ra1
  echo "   anonymous GET /receipt/outbox/Ravi -> $($CURL -q -sS --max-time 10 -o /dev/null -w '%{http_code}' $BB/receipt/outbox/Ravi) · as Asha (Basic) -> $(WHO=Asha cred | $CURL -q -sS --max-time 10 -K - -o /dev/null -w '%{http_code}' $BB/receipt/outbox/Ravi)"
  echo "   $(mappings)"; termstop ra1 21500 > /dev/null
  echo "== absent (a2): the harness classes ON the class path, the profile 'receipt' NOT active"; gwait "route a2" > /dev/null; CPX=$HB tb ra2 21500 "$XA" $SRC11 $EXP > /dev/null; setjv ra2
  echo "   as Asha GET /receipt/outbox/Ravi -> $(WHO=Asha cred | $CURL -q -sS --max-time 10 -K - -o /dev/null -w '%{http_code}' $BB/receipt/outbox/Ravi) · $(mappings)"; termstop ra2 21500 > /dev/null
  echo "== owner only (b): the harness classes on the class path AND --spring.profiles.active=receipt"; gwait "route b" > /dev/null; CPX=$HB tb rb 21500 "$XA" $SRC11 $RCP $EXP > /dev/null; setjv rb
  echo "   $(mappings)"
  jar0 $SD/j; gen $SD/j Ravi $H/tmp/g; echo "   POST /ott/generate username=Ravi (anonymous, its CSRF field) -> $(hdr $H/tmp/g.h) · the outbox holds $(osize) code(s)"
  echo "   Ravi (Basic, a CUSTOMER) GET /receipt/outbox/Ravi -> $(take Ravi $SD/code-by-ravi Ravi) · bytes he got $(wc -c < $SD/code-by-ravi | tr -d ' ') · the outbox still holds $(osize)"
  echo "   anonymous GET /receipt/outbox/Ravi -> $($CURL -q -sS --max-time 10 -o /dev/null -w '%{http_code}' $BB/receipt/outbox/Ravi)"
  echo "   Asha (Basic, the OWNER) GET /receipt/outbox/Ravi -> $(take Ravi $SD/code-ravi) · into a 600 file (mode $(stat -f %Lp $SD/code-ravi)) · the code: $(shape $SD/code-ravi) · the outbox now holds $(osize)"
  echo "   the code travels on: POST /login/ott --data-urlencode token@<that 600 file> (never on a command line):"
  jar0 $SD/s; submit $SD/s $SD/code-ravi $H/tmp/s; echo "   $(hdr $H/tmp/s.h) · then GET /probe/whoami: $(who_jar $SD/s)"
  termstop rb 21500 > /dev/null
  echo "== PLANT: the same route with its RULE line removed (harness-plant/), the profile 'receipt'"; gwait "route plant" > /dev/null; CPX=$HP tb rp 21500 "$XA" $SRC11 $RCP > /dev/null; setjv rp
  jar0 $SD/j; gen $SD/j Ravi $H/tmp/g
  echo "   Ravi (Basic, a CUSTOMER) GET /receipt/outbox/Ravi -> $(take Ravi $SD/code-by-ravi Ravi) · what he got: $(shape $SD/code-by-ravi) - THE PLANT IS RED: without the rule a customer reads a code"
  termstop rp 21500 > /dev/null; }

# ---- the flow: contract, outbox, signin, once, status (TiffinBox's provider) and spring (the pin's provider, tree P4) -----------------
capture_flow() { BB=http://127.0.0.1:21500; rm -rf $H/run/dbfile; mkdir -p $H/run/dbfile
  echo "== store: Gita, the disabled user, added through the app's own store (H2 file database, a run flag)"
  gwait "flow start 1" > /dev/null; tb fl1 21500 "$XA" "$DBURL" > /dev/null; termstop fl1 21500 > $H/tmp/ts; echo "   start 1 (Flyway makes app_user, the runner stores Asha's and Ravi's first hashes):$(sed 's/^ *fl1//' $H/tmp/ts)"
  local HOLD=$H/run/hold/secrets/users; mkdir -p $HOLD; chmod 700 $H/run/hold/secrets $HOLD; (umask 077; cp $H/run/fl1/secrets/tiffinbox/users/asha $H/run/fl1/secrets/tiffinbox/users/ravi $HOLD/)
  echo "   H2's own shell (org.h2.tools.Shell from the anchor's lib/): $(h2sql "INSERT INTO app_user (username, enabled, authority) VALUES ('Gita', FALSE, 'CUSTOMER')" | sed -E 's/, [0-9]+ ms\)/, <ms> ms)/' | paste -sd' ' -)"
  echo "   rows now (name, enabled, authority, a hash stored?): $(h2sql "SELECT username, enabled, authority, CASE WHEN password_hash IS NULL THEN 'no-hash' ELSE 'hash' END FROM app_user ORDER BY username" | $G -E '^(Asha|Ravi|Meera|Sunil|Priya|Gita) ' | tr -s ' ' | sed 's/ | /:/g; s/ *$//' | paste -sd',' -)"
  gwait "flow start 2" > /dev/null; USERSFROM=$HOLD CPX=$HB tb fl2 21500 "$XA" "$DBURL" $SRC11 $RCP > /dev/null; setjv fl2; (umask 077; cp $UDIR/gita $HOLD/)
  echo "   start 2: after/ with the harness classes and the profile 'receipt' (start 1's password files handed over, 600; Gita's new - her first hash): started $($G -c 'Started TiffinBox' $JV) · the generated-password line $($G -c 'Using generated security password' $JV)"
  evs > /dev/null
  echo "   Gita (Basic, her own generated password) GET /probe/whoami -> $(WHO=Gita cred | $CURL -q -sS --max-time 10 -K - -o /dev/null -w '%{http_code}' $BB/probe/whoami) · the events: $(evs)"
  echo "== contract: javap -p of TiffinBox's provider (the jar's TiffinBoxCodes\$TiffinBoxCodeProvider)"
  local CP="$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*"
  javap -p -cp "$CP" 'com.tiffinbox.web.TiffinBoxCodes$TiffinBoxCodeProvider' | $G -E 'class|authenticate|supports' | sed -E 's/^ +//; s/^/   /'
  echo "   supports(...) asks OneTimeTokenAuthenticationToken.class.isAssignableFrom: $(javap -p -c -cp "$CP" 'com.tiffinbox.web.TiffinBoxCodes$TiffinBoxCodeProvider' | sed -n '/public boolean supports/,/^$/p' | $G -cE 'class org/springframework/security/authentication/ott/OneTimeTokenAuthenticationToken|isAssignableFrom') reference(s) · authenticate(...) calls consume $(javap -p -c -cp "$CP" 'com.tiffinbox.web.TiffinBoxCodes$TiffinBoxCodeProvider' | sed -n '/public org.springframework.security.core.Authentication authenticate/,/^$/p' | $G -c 'OneTimeTokenService.consume') · loadUserByUsername $(javap -p -c -cp "$CP" 'com.tiffinbox.web.TiffinBoxCodes$TiffinBoxCodeProvider' | sed -n '/public org.springframework.security.core.Authentication authenticate/,/^$/p' | $G -c 'loadUserByUsername') · AccountStatusUserDetailsChecker.check $(javap -p -c -cp "$CP" 'com.tiffinbox.web.TiffinBoxCodes$TiffinBoxCodeProvider' | sed -n '/public org.springframework.security.core.Authentication authenticate/,/^$/p' | $G -c 'AccountStatusUserDetailsChecker.check')"
  echo "== outbox: in memory, keyed by the name the user store returns; names the store does not know"
  local R0 J0f; R0=$(nfiles $H/run); J0f=$(nfiles "$U"); local sz0; sz0=$(osize)
  jar0 $SD/j; gen $SD/j Ravi $H/tmp/k; local known; known=$(loc $H/tmp/k.h)
  echo "   POST /ott/generate username=Ravi -> $(st $H/tmp/k.h) $known · the outbox $sz0 -> $(osize) · Asha takes it back out: $(take Ravi $SD/code-k) ($(shape $SD/code-k)) · the outbox $(osize)"
  local nm; for nm in '../blue-traversal-plant' '../../blue-traversal-plant' 'test-outbox/../../blue-traversal-plant' 'NoSuchUser'; do
    jar0 $SD/j; gen $SD/j "$nm" $H/tmp/u; echo "   POST /ott/generate username=$nm -> $(st $H/tmp/u.h) $(loc $H/tmp/u.h) · the same Location as Ravi's: $([ "$(loc $H/tmp/u.h)" = "$known" ] && echo yes || echo no) · the outbox holds $(osize)"; done
  local R1 J1f; R1=$(nfiles $H/run); J1f=$(nfiles "$U")
  echo "   files (the receipt's own secrets/ and .harness/tmp left out) written during the beat: under the run folder (.harness/run) $((R1-R0)) · under c10-unit11/ $((J1f-J0f)) · files named blue-traversal-plant* anywhere under c10-unit11/: $(find "$U" -name 'blue-traversal-plant*' | wc -l | tr -d ' ')"
  : > $H/run/fl2/control-file; echo "   control: one file written under the run folder IS counted: $(( $(nfiles $H/run) - R1 ))"; rm -f $H/run/fl2/control-file
  echo "== signin: Ravi's code, read by the OWNER through the receipt-only route, submitted in a fresh session"
  jar0 $SD/j; gen $SD/j Ravi $H/tmp/g; echo "   POST /ott/generate username=Ravi -> $(hdr $H/tmp/g.h)"
  echo "   Asha takes Ravi's code: $(take Ravi $SD/code-ravi) · the code: $(shape $SD/code-ravi)"
  jar0 $SD/s; submit $SD/s $SD/code-ravi $H/tmp/s; echo "   GET /login/ott: $(st $H/tmp/s.page.h) · $(fields $H/tmp/s.page.b | head -1)"
  echo "   POST /login/ott (the code from its 600 file) -> $(hdr $H/tmp/s.h)"; echo "   GET /probe/whoami with that session: $(who_jar $SD/s)"; echo "   the events: $(evs)"
  echo "== once: the same code again, a fresh session"
  jar0 $SD/s2; submit $SD/s2 $SD/code-ravi $H/tmp/o; echo "   POST /login/ott (the same 600 file) -> $(hdr $H/tmp/o.h)"; echo "   GET /probe/whoami with that session: $(who_jar $SD/s2)"; echo "   the events: $(evs)"
  echo "== status: Gita's code, TiffinBox's provider"
  jar0 $SD/j; gen $SD/j Gita $H/tmp/gg; echo "   POST /ott/generate username=Gita -> $(st $H/tmp/gg.h) $(loc $H/tmp/gg.h) · the outbox holds $(osize) (Gita is in the store: her code is delivered)"
  echo "   Asha takes Gita's code: $(take Gita $SD/code-gita) · the code: $(shape $SD/code-gita)"
  jar0 $SD/s3; submit $SD/s3 $SD/code-gita $H/tmp/gs; echo "   POST /login/ott (Gita's code) -> $(hdr $H/tmp/gs.h)"; echo "   GET /probe/whoami with that session: $(who_jar $SD/s3)"; echo "   the events: $(evs)"
  termstop fl2 21500 > /dev/null
  echo "   rows after the starts (a hash stored?): $(h2sql "SELECT username, enabled, CASE WHEN password_hash IS NULL THEN 'no-hash' ELSE 'hash' END FROM app_user WHERE username IN ('Asha','Ravi','Gita') ORDER BY username" | $G -E '^(Asha|Ravi|Gita) ' | tr -s ' ' | sed 's/ | /:/g; s/ *$//' | paste -sd',' -)"
  echo "== spring: THE PIN'S OWN PROVIDER - tree P4 (after/ with .authenticationProvider(...) removed from oneTimeTokenLogin: Spring Security 7.1.3's default), the same database, the same Gita"
  gwait "flow P4" > /dev/null; USERSFROM=$HOLD CPX=$HB tb fl4 21500 "$X4" "$DBURL" $SRC11 $RCP > /dev/null; setjv fl4; evs > /dev/null
  echo "   Gita (Basic, her password) GET /probe/whoami -> $(WHO=Gita cred | $CURL -q -sS --max-time 10 -K - -o /dev/null -w '%{http_code}' $BB/probe/whoami) · the events: $(evs)"
  jar0 $SD/j; gen $SD/j Gita $H/tmp/pg; echo "   POST /ott/generate username=Gita -> $(st $H/tmp/pg.h) $(loc $H/tmp/pg.h)"
  echo "   Asha takes Gita's code: $(take Gita $SD/code-gita4) · the code: $(shape $SD/code-gita4)"
  jar0 $SD/s4; submit $SD/s4 $SD/code-gita4 $H/tmp/ps; echo "   POST /login/ott (Gita's code) -> $(hdr $H/tmp/ps.h)"; echo "   GET /probe/whoami with that session: $(who_jar $SD/s4)"; echo "   the events: $(evs)"
  termstop fl4 21500 > /dev/null
  local sc; sc=$(cd "$XA/lib" && ls spring-security-core-*.jar)
  echo "   javap -p of OneTimeTokenAuthenticationProvider ($sc): fields $(javap -p -cp "$XA/lib/$sc" org.springframework.security.authentication.ott.OneTimeTokenAuthenticationProvider | $G -E '^  private' | sed -E 's/^  private (final )?//; s/;$//' | paste -sd',' - | sed 's/,/, /g') · methods named setUserDetailsChecker $(javap -p -cp "$XA/lib/$sc" org.springframework.security.authentication.ott.OneTimeTokenAuthenticationProvider | $G -c 'setUserDetailsChecker') · references to UserDetailsChecker $(javap -p -c -cp "$XA/lib/$sc" org.springframework.security.authentication.ott.OneTimeTokenAuthenticationProvider | $G -c 'UserDetailsChecker')"
  if [ -f "$DOC" ]; then echo "   the filed doc read (_research/docs-2026-11-29/ss71-servlet-authentication-onetimetoken.html, md5 $(md5 -q "$DOC")), its text: $(python3 -I -B harness/chk11.py docread "$DOC")"; else echo "   the filed doc read: absent"; fi
  rm -rf $H/run/dbfile; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab" > /dev/null; tb $lab $port "$x" > /dev/null; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u11-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }
surf1() { local kind=$1 lab=$2 port=$3 x=$4 out=$5; gwait "$kind $lab" > /dev/null; tb $lab $port "$x" $EXP > /dev/null; as_rc Asha $lab $port
  case $kind in old) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf $port $out );; pages) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages $port $out );;
    api) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf $port $out );;
    login) $CURL -q -sS --max-time 10 -o $H/tmp/lg.b -w "== GET /login (anonymous) -> %{http_code} %{size_download}\n" "http://127.0.0.1:$port/login" > "$out"
      python3 -I -B harness/gate11.py mask /nonexistent < $H/tmp/lg.b | sed -E 's/>/>\n/g' >> "$out";; esac; termstop $lab $port > /dev/null; }
capture_surfaces() {
  capture_seven bsev 21506 "$XB" $H/out/seven-before.txt; capture_seven asev 21500 "$XA" $H/out/seven-after.txt
  surf1 old bolds 21506 "$XB" $H/out/oldsurface-before.txt; surf1 pages bpages 21506 "$XB" $H/out/pages-before.txt; surf1 api bapi 21506 "$XB" $H/out/api-before.txt
  surf1 login blogin 21506 "$XB" $H/out/login-before.txt
  surf1 old olds 21500 "$XA" $H/out/oldsurface-after.txt; surf1 pages pages 21500 "$XA" $H/out/pages-after.txt
  surf1 api apia 21500 "$XA" $H/out/api-after-21500.txt; surf1 api apib 21502 "$XA" $H/out/api-after-21502.txt; surf1 login alogin 21500 "$XA" $H/out/login-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh <after> 21508 <run> $v"; $sh exercise/check.sh "$XA" 21508 $H/run/ex $v 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask11 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk11.py check "$n" "$H/out/$n.m" || die "chk11 refused $n"; NAMES="$NAMES $n"; }
filt() { $G -vE '^  (guard|[a-z0-9]+ (up|stopped|exited))' "$1"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_route > $H/out/route-log.txt 2>&1; filt $H/out/route-log.txt > $H/out/route-raw.txt; pub route $H/out/route-raw.txt
capture_flow > $H/out/flow-log.txt 2>&1; filt $H/out/flow-log.txt > $H/out/flow-raw.txt; pub flow $H/out/flow-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 09's tree) and after/ (unit 11's), both signed in as Asha — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21506 $(md5 -q $H/out/api-before.txt) · after start A 21500 $(md5 -q $H/out/api-after-21500.txt) · start B 21502 $(md5 -q $H/out/api-after-21502.txt) · A and B $(cmp -s $H/out/api-after-21500.txt $H/out/api-after-21502.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21500.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21500.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the sign-in page (anonymous GET /login, the CSRF fields masked): before $(head -1 $H/out/login-before.txt | sed 's/^== GET \/login (anonymous) -> //') · after $(head -1 $H/out/login-after.txt | sed 's/^== GET \/login (anonymous) -> //') · lines different $(diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G -c '^[<>]') (added $(diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G -c '^>'), removed $(diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G -c '^<'))"
  diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G '^[<>]' | sed 's/^/   /'
  echo "the sign-in page's forms: before"; fields $H/out/login-before.txt | sed 's/^/   [before] /'; echo "the sign-in page's forms: after"; fields $H/out/login-after.txt | sed 's/^/   [after] /'
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants (gate v4, unit 11):"; python3 -I -B harness/gate11.py plant "$H/run"; echo "chk11's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk11.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/gate11.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree11.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree11.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets, codes and database deleted at exit"
