#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 13 "Passkeys and WebAuthn" — the receipts. An anchor change (BLUE C10-S2's three files,
# `_research/s2-blue-2026-12-01/trees/u13-vs-u11b.diff`, measured on unit 11's tree and placed BY HAND on unit 12's after - EV13's
# `_research/ev13-2026-12-02/trees/u13-vs-u12after.diff`): spring-security-webauthn (Boot manages its version) in the web module's POM;
# TiffinBoxSecurity: `webAuthn(w -> w.rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin))`, the origin from
# `tiffinbox.webauthn.origin`, the credential store Spring Security's default - IN MEMORY; PasskeyOptionsTest (new, 2).
# The route /probe/whoami (harness/src/c10u13/U13Ctx.java) is the HARNESS's, never TiffinBox's, never in its jar.
# The passkey walk runs in a sealed headless Chrome against DevTools' VIRTUAL AUTHENTICATOR - a TEST DEVICE, never a phone or a key.
#   ./receipts.sh            every capture, each checked by harness/chk13.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, the refused one) under bash AND zsh -f
# Ports (§P, unit 13 = 21520-21529): 21520 after/ (and pIP's jar for the `ip` beat) · 21522 after/ again (the API surface's second
# start, R.597) · 21526 before/ · 21527 Chrome's DevTools · 21528 the exercise · 21529 never bound; the anchor's ITs 21890-21894 during
# `verify` only. Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s2 (git-ignored).
# No container of this unit's own; Testcontainers names its own during `verify`. Every TiffinBox runs under env -i. Chrome: headless, a
# profile of its own under .harness/chrome (deleted at exit), Course 6 U23's flags + S10.43's (EXCLUDE localhost, --proxy-bypass-list).
# Credentials: per JVM the shutdown token, Asha's and Ravi's passwords and the remember-me key generated into its config tree
# (secrets/tiffinbox/..., 600) and Asha enrolled for unit 12's code by the anchor's `java scripts/TotpCode.java --new` (600). A passkey's
# credential id, user handle, public key and challenge never leave Chrome and the JVM except as LENGTHS (`<credential>`); the walk
# writes the id and handle to 600 files under the run's secrets/ only so the secrets gate can refuse them as run values. A code, a
# secret, a cookie, a session id, a CSRF value, a password or the key is never printed; every capture masked (harness/gate13.py) and
# scanned by gate v4 + this unit's WebAuthn shapes (unit 13: no demo value) before it is published; secrets and Chrome's profile
# deleted at exit; Chrome's NetLog read to counts only, under .harness/chrome, deleted.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
PIDS=""; CHROME_PID=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS $CHROME_PID; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS $CHROME_PID; do kill -9 $p 2>/dev/null; done
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/ex* "$H"/tmp "$H/chrome" "$H/sig" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, Chrome, containers, secrets, credentials, codes)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask13() { python3 -I -B harness/gate13.py mask "$H/run" | sed "s#$U#<unit>#g"; }
TOTPJ="$U/after/scripts/TotpCode.java"
. harness/lib13.sh || die "harness/lib13.sh"

echo "== c10-unit13 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
sf() { python3 -I -B harness/chk13.py surefire "$H/trees/$1"; }

W=tiffinbox-web/src/main/java/com/tiffinbox/web; SECF=$W/TiffinBoxSecurity.java; PKT=tiffinbox-web/src/test/java/com/tiffinbox/web/PasskeyOptionsTest.java
sha() { md5 -q "$1" 2>/dev/null || echo absent; }
TREES="before after pIP pW"
jarlist() { unzip -l "$H/trees/$1/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort; }

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit13/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit13/.harness/run/x/secrets/run-values/credential-id-0" && echo yes || echo no) · the anchor's secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/users/asha" && echo yes || echo no)"
  echo "== the trees (harness/tree13.py)"; python3 -I -B harness/tree13.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree13.py hash before) · ../c10-unit12/after: $(python3 -I -B harness/tree13.py hash ../c10-unit12/after)"
  echo "after/: $(python3 -I -B harness/tree13.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree13.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree13.py diffstat before after
  python3 -I -B harness/tree13.py csrfgrep after
  echo "== no password or hash committed; no migration added; the one dependency"
  python3 -I -B harness/tree13.py hashgrep after
  echo "   migrations in after/: $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -c '^V[0-9]') (last $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -oE '^V[0-9]+' | sort -t V -k2 -n | tail -1)) · = before/: $([ "$(ls before/tiffinbox-core/src/main/resources/db/migration | md5 -q)" = "$(ls after/tiffinbox-core/src/main/resources/db/migration | md5 -q)" ] && echo yes || echo no) · the parent and core POMs = before/: $([ "$(cat before/pom.xml before/tiffinbox-core/pom.xml before/tiffinbox-client/pom.xml | md5 -q)" = "$(cat after/pom.xml after/tiffinbox-core/pom.xml after/tiffinbox-client/pom.xml | md5 -q)" ] && echo yes || echo no)"
  echo "   the web POM's added dependency: $(diff before/tiffinbox-web/pom.xml after/tiffinbox-web/pom.xml | $G -oE '<artifactId>[^<]+</artifactId>' | sed -E 's#</?artifactId>##g' | paste -sd, -) · a <version> line added: $(diff before/tiffinbox-web/pom.xml after/tiffinbox-web/pom.xml | $G -c '^> *<version>')"
  echo "   the relying party in after/: $($G -oE 'rpName\("[^"]*"\)\.rpId\("[^"]*"\)\.allowedOrigins\([^)]*\)' after/$SECF) · the origin's default: $($G -oE 'tiffinbox\.webauthn\.origin:[^}]*' after/$SECF) · a credential repository bean or JDBC store in src/main: $($G -rlE 'UserCredentialRepository|PublicKeyCredentialUserEntityRepository|JdbcUserCredential' after/tiffinbox-web/src/main | wc -l | tr -d ' ')"
  echo "   PasskeyOptionsTest: tests $($G -c '@Test' after/$PKT) · reads the rp id off the options: $($G -c '"rp\\":{\\"id\\":\\"localhost\\",\\"name\\":\\"TiffinBox\\"}' after/$PKT) line(s)"
  echo "   the exercise's files: broken = pIP's TiffinBoxSecurity.java $([ "$(python3 -I -B harness/tree13.py sec broken after | md5 -q)" = "$(sha exercise/TiffinBoxSecurity.java)" ] && echo yes || echo no) · solution = after/'s $([ "$(sha after/$SECF)" = "$(sha exercise/solution/TiffinBoxSecurity.java)" ] && echo yes || echo no) · refused ip-allowed-origin = pW's $([ "$(sha $H/trees/pW/$SECF)" = "$(sha exercise/refused/ip-allowed-origin/TiffinBoxSecurity.java)" ] && echo yes || echo no) · pIP = BLUE's plant line: $($G -c 'rpId("127.0.0.1").allowedOrigins(passkeyOrigin));' $H/trees/pIP/$SECF)"
  echo "the committed OpenAPI document: md5 before = after: $([ "$(sha before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(sha after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in $TREES; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"
    [ $t = before ] || python3 -I -B harness/chk13.py tests-of $H/trees/$t PasskeyOptionsTest
    [ $t = before ] || [ $t = after ] || python3 -I -B harness/chk13.py firstfail $H/trees/$t; done
  ext before before; ext after after; ext pIP pIP
  echo "BOOT-INF/lib: before $(jarlist before | wc -l | tr -d ' ') · after $(jarlist after | wc -l | tr -d ' ') · lines different $(diff <(jarlist before) <(jarlist after) | $G -c '^[<>]') · BouncyCastle jars in after/: $(jarlist after | $G -ciE '/bc(prov|pkix|pg|util)-')"
  diff <(jarlist before) <(jarlist after) | $G '^[<>]' | sed -E 's#^> BOOT-INF/lib/#   joined: #; s#^< BOOT-INF/lib/#   left: #'
  echo "   Jackson jars before: $(jarlist before | $G -oE '/jackson-[^/]+\.jar' | tr -d / | paste -sd' ' -)"
  echo "   Jackson jars after:  $(jarlist after | $G -oE '/jackson-[^/]+\.jar' | tr -d / | paste -sd' ' -)"
  python3 -I -B harness/tree13.py bom "$M2"
  echo "   webauthn4j-core's own POM asks for jackson: $($G -A2 '<artifactId>jackson-' "$M2/com/webauthn4j/webauthn4j-core/0.31.10.RELEASE/webauthn4j-core-0.31.10.RELEASE.pom" 2>/dev/null | $G -oE '<(artifactId|version)>[^<]+' | sed -E 's/<(artifactId|version)>//' | paste -sd' ' - | cut -c1-200)"
  echo "== store: the in-memory default, and the DDL Spring Security ships for the JDBC repositories (the named loser, not measured as a store)"
  python3 -I -B harness/tree13.py ddl "$U/$H/x/after/lib/spring-security-web-7.1.3.jar"
  echo "the shipped jar's classes named U13Ctx or c10u13: $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -cE 'U13Ctx|c10u13')"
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
  rm -rf "$H/trees/V"
}

# ---- the JVM captures ------------------------------------------------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; XP="$U/$H/x/pIP"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"
  javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u13/U13Ctx.java 2>&1 | head -5
  [ -f "$HB/c10u13/U13Ctx.class" ] || die "the harness classes did not compile"
  echo "  the harness compiled: U13Ctx (md5 $(md5 -q harness/src/c10u13/U13Ctx.java)), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; UDIR=$H/run/$1/secrets/tiffinbox/users; TRY=$H/run/$1/secrets/try; SD=$H/run/$1/secrets; LAB=$1; }
SRC13=--spring.main.sources=c10u13.U13Ctx; ORIG="--tiffinbox.webauthn.origin=http://localhost:21520"
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u13-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
hdr() { tr -d '\r' < "$1" | $G -iE '^(HTTP/|Location|WWW-Authenticate)' | sed -E 's#^HTTP/[0-9.]+ ([0-9]+).*#status \1#; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g' | paste -sd'|' - | sed 's/|/ · /g'; }
jar0() { (umask 077; : > "$1"); }
tok() { $CURL -q -sS --max-time 10 -c "$1" -b "$1" -o $H/tmp/tok.b "$BB$2"; python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',open(sys.argv[1]).read()) or re.search(r'value=\"([^\"]+)\"[^>]*name=\"_csrf\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1) if m else '')" $H/tmp/tok.b $SD/tok; }
signin() { local jar=$1 who=$2 out=$3 low; low=$(echo $2 | tr A-Z a-z); tok $jar /login; (umask 077; tr -d '\n' < $UDIR/$low > $SD/pwform)
  $CURL -q -sS --max-time 10 -c $jar -b $jar -D $out -o /dev/null --data-urlencode username=$who --data-urlencode password@$SD/pwform --data-urlencode _csrf@$SD/tok "$BB/login"; }
get() { $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o $3.b ${4:+-H "Accept: $4"} "$BB$2"; }
postcode() { tok $1 /login/totp; $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o /dev/null --data-urlencode code@$2 --data-urlencode _csrf@$SD/tok "$BB/login/totp"; }
who() { $CURL -q -sS --max-time 10 -b "$1" -D $H/tmp/w.h -o $H/tmp/w.b "$BB/probe/whoami"; [ "$(st $H/tmp/w.h)" = 200 ] && cat $H/tmp/w.b; echo " (status $(st $H/tmp/w.h))"; }
st() { tr -d '\r' < "$1" | sed -nE '1s#^HTTP/[0-9.]+ ([0-9]+).*#\1#p'; }
# xpost JAR PATH OUT: a POST with the session's CSRF token in the header (Spring Security's WebAuthn script sends it that way)
xpost() { tok $1 /login; (umask 077; printf 'X-CSRF-TOKEN: %s\n' "$(cat $SD/tok)" > $SD/xh); $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o $3.b -X POST -H @$SD/xh -H 'Content-Type: application/json' "$BB$2"; }

# ---- the options and the chain (curl, one JVM): the registration options' SHAPE, the filters, the Actuator's mappings -------------
capture_options() { BB=http://127.0.0.1:21520
  gwait "options" > /dev/null; CPX=$HB tb op 21520 "$XA" $SRC13 $ORIG $SEC $EXP > /dev/null; setjv op; LASTSTEP=0; local T=$H/tmp
  echo "   started $($G -c 'Started TiffinBox' $JV) · the generated-password line $($G -c 'Using generated security password' $JV) · the origin given: http://localhost:<port>"
  echo "== the chain: Spring Security's filters for passkeys (its DEBUG line 'Will secure any request with filters')"
  local fl; fl=$($G -m1 -oE 'Will secure any request with filters: .*' $JV | sed 's/^Will secure any request with filters: //')
  echo "   filters in the chain: $(echo "$fl" | tr ',' '\n' | $G -c .) · named for WebAuthn / passkeys: $(echo "$fl" | tr ',' '\n' | $G -oE '[A-Za-z]*(WebAuthn|PublicKeyCredential)[A-Za-z]*' | paste -sd, -)"
  echo "== options: what a signed-in Asha's browser is sent (POST /webauthn/register/options, the CSRF header) - SHAPE only"
  jar0 $SD/a; signin $SD/a Asha $T/s.h; echo "   Asha's password sign-in -> $(hdr $T/s.h) · GET /probe/whoami: $(who $SD/a)"
  xpost $SD/a /webauthn/register/options $T/o.h; echo "   POST /webauthn/register/options -> $(hdr $T/o.h)"
  python3 -I -B harness/chk13.py options $T/o.h.b | sed 's/^/   /'
  jar0 $SD/n; xpost $SD/n /webauthn/register/options $T/an.h; echo "   anonymous POST /webauthn/register/options (its own CSRF token) -> $(hdr $T/an.h)"
  jar0 $SD/n2; xpost $SD/n2 /webauthn/authenticate/options $T/aa.h; echo "   anonymous POST /webauthn/authenticate/options (its own CSRF token) -> $(hdr $T/aa.h) · $(python3 -I -B harness/chk13.py options $T/aa.h.b | paste -sd' ' - | cut -c1-200)"
  $CURL -q -sS --max-time 10 -o $T/js.b -w '%{http_code} %{content_type} %{size_download}' "$BB/login/webauthn.js" > $T/js.w; echo "   anonymous GET /login/webauthn.js -> $(cat $T/js.w) · md5 = spring-security-web-7.1.3.jar's spring-security-webauthn.js: $([ "$(md5 -q $T/js.b)" = "$(unzip -p "$XA/lib/spring-security-web-7.1.3.jar" org/springframework/security/spring-security-webauthn.js | md5 -q)" ] && echo yes || echo no)"
  echo "== mappings: what the Actuator lists (it opens with the password AND unit 12's code)"
  freshstep; echo "   $(totp op $SD/c1)"; postcode $SD/a $SD/c1 $T/c.h; echo "   POST /login/totp -> $(hdr $T/c.h)"
  get $SD/a /actuator/mappings $T/m.h; echo "   GET /actuator/mappings -> $(st $T/m.h) · dispatcher-servlet rows naming webauthn: $($G -oiE '"predicate":"[^"]*webauthn[^"]*"' $T/m.h.b | wc -l | tr -d ' ') · rows naming /login: $($G -oE '"predicate":"[^"]*/login[^"]*"' $T/m.h.b | wc -l | tr -d ' ') · the filter chain's rows: $($G -oE '"servletFilters"' $T/m.h.b | wc -l | tr -d ' ') block, filters named for WebAuthn in it: $($G -oE '"className":"[^"]*(WebAuthn|PublicKeyCredential)[^"]*"' $T/m.h.b | wc -l | tr -d ' ')"
  termstop op 21520 > $T/ts; echo "   $(sed 's/^ *//' $T/ts)"; }

# ---- the browser: register, signin, actuator (RED #168), seal, store, ip -----------------------------------------------------------
chrome_up() { local CHB="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; rm -rf "$H/chrome"; mkdir -p "$H/chrome"; chmod 700 "$H/chrome"
  "$CHB" --headless=new --user-data-dir="$U/$H/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=21527 --log-net-log="$U/$H/chrome/netlog-$1.json" about:blank > "$H/chrome/chrome-$1.out" 2>&1 &
  CHROME_PID=$!; }
chrome_down() { local i=0; while kill -0 $CHROME_PID 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill $CHROME_PID 2>/dev/null; wait $CHROME_PID 2>/dev/null; CHROME_PID=""
  echo "   Chrome processes left from this profile: $(pgrep -f "user-data-dir=$U/$H/chrome/profile" | wc -l | tr -d ' ')"; }
capture_browser() { local CHB="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" T=$H/tmp
  if [ ! -x "$CHB" ] || ! node --version > /dev/null 2>&1; then echo "the browser: Chrome or node absent - carried"; return; fi
  echo "Chrome: $("$CHB" --version | sed -E 's/ [0-9.]+ *$/ <version>/') (headless; Course 6 U23's flags - dead proxy 127.0.0.1:9, resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1 - + S10.43's EXCLUDE localhost and --proxy-bypass-list=localhost;127.0.0.1; its own profile)"
  gwait "browser" > /dev/null; CPX=$HB tb bw 21520 "$XA" $SRC13 $ORIG > /dev/null; setjv bw; LASTSTEP=0; local SDA=$SD
  echo "== the walk: http://localhost:<port> (after/'s jar, the origin http://localhost:<port>)"
  chrome_up walk; rm -rf "$H/sig"; mkdir -p "$H/sig"
  node harness/cdp13.mjs walk 21527 http://localhost:21520 $UDIR/asha "$TOTPJ" $SD/tiffinbox/totp/asha $SDA/run-values "$U/$H/sig" > $T/walk.out 2>&1 &
  local NP=$!; local i=0; while [ ! -f "$H/sig/phase1" ] && kill -0 $NP 2>/dev/null && [ $i -lt 2400 ]; do i=$((i+1)); sleep 0.1; done
  termstop bw 21520 > $T/ts1; echo "   (TiffinBox restarted for the store beat: $(sed 's/^ *//' $T/ts1))"
  CPX=$HB tb bw2 21520 "$XA" $SRC13 $ORIG > /dev/null; setjv bw2; touch "$H/sig/restarted"; wait $NP; local nrc=$?
  sed -E 's/localhost:21520/localhost:<port>/g' $T/walk.out | cut -c1-400; echo "   the walk exit $nrc"
  chrome_down; termstop bw2 21520 > /dev/null
  python3 -I -B harness/chk13.py netlog $H/chrome/netlog-walk.json > $H/out/netlog-walk.txt
  sed -E 's#to another host [1-9][0-9]* \(hosts: [^)]*\)#to another host: present, not 0 (the count and the hosts in .harness/out/netlog-walk.txt, never hashed or voiced - R.611)#' $H/out/netlog-walk.txt | sed 's/^/   [seal] /'
  echo "== ip: BLUE's plant pIP (rpId 127.0.0.1), the origin http://127.0.0.1:<port>, the page at http://127.0.0.1:<port>"
  gwait "ip" > /dev/null; CPX=$HB tb ip 21520 "$XP" $SRC13 --tiffinbox.webauthn.origin=http://127.0.0.1:21520 > /dev/null; setjv ip
  chrome_up ip; node harness/cdp13.mjs register 21527 $UDIR/asha $SD/run-values http://127.0.0.1:21520 > $T/ip.out 2>&1; local irc=$?
  $G -E '^\[' $T/ip.out | cut -c1-400; echo "   the registration walk exit $irc (0 = a localhost credential registered)"
  chrome_down; termstop ip 21520 > /dev/null
  python3 -I -B harness/chk13.py netlog $H/chrome/netlog-ip.json > $H/out/netlog-ip.txt
  sed -E 's#to another host [1-9][0-9]* \(hosts: [^)]*\)#to another host: present, not 0 (the count and the hosts in .harness/out/netlog-ip.txt, never hashed or voiced - R.611)#' $H/out/netlog-ip.txt | sed 's/^/   [seal] /'
  rm -rf "$H/chrome" "$H/sig"; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab" > /dev/null; tb $lab $port "$x" > /dev/null; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u13-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }
surf1() { local kind=$1 lab=$2 port=$3 x=$4 out=$5; gwait "$kind $lab" > /dev/null; tb $lab $port "$x" $EXP > /dev/null; as_rc Asha $lab $port
  case $kind in old) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf $port $out );; pages) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages $port $out );;
    api) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf $port $out );;
    act) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; for pth in /actuator/health /actuator/health/readiness /actuator/prometheus /actuator/mappings /actuator; do
             $CURL -sS --max-time 10 -o /dev/null -w "== GET $pth (as Asha, Basic) -> %{http_code} %{redirect_url}\n" "http://127.0.0.1:$port$pth"; done | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g' > "$out" );;
    login) $CURL -q -sS --max-time 10 -o $H/tmp/lg.b -w "== GET /login (anonymous) -> %{http_code} %{size_download}\n" "http://127.0.0.1:$port/login" > "$out"
      python3 -I -B harness/gate13.py mask /nonexistent < $H/tmp/lg.b | sed -E 's/>/>\n/g' >> "$out";; esac; termstop $lab $port > /dev/null; }
capture_surfaces() {
  capture_seven bsev 21526 "$XB" $H/out/seven-before.txt; capture_seven asev 21520 "$XA" $H/out/seven-after.txt
  surf1 old bolds 21526 "$XB" $H/out/oldsurface-before.txt; surf1 pages bpages 21526 "$XB" $H/out/pages-before.txt; surf1 api bapi 21526 "$XB" $H/out/api-before.txt
  surf1 login blogin 21526 "$XB" $H/out/login-before.txt; surf1 act bact 21526 "$XB" $H/out/act-before.txt
  surf1 old olds 21520 "$XA" $H/out/oldsurface-after.txt; surf1 pages pages 21520 "$XA" $H/out/pages-after.txt
  surf1 api apia 21520 "$XA" $H/out/api-after-21520.txt; surf1 api apib 21522 "$XA" $H/out/api-after-21522.txt; surf1 login alogin 21520 "$XA" $H/out/login-after.txt
  surf1 act aact 21520 "$XA" $H/out/act-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused/ip-allowed-origin; do
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh <after> 21528 <run> $v"; $sh exercise/check.sh "$XA" 21528 $H/run/ex $v 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/g'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask13 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk13.py check "$n" "$H/out/$n.m" || die "chk13 refused $n"; NAMES="$NAMES $n"; }
filt() { $G -vE '^  (guard|[a-z0-9]+ (up|stopped|exited))' "$1"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_options > $H/out/options-log.txt 2>&1; filt $H/out/options-log.txt > $H/out/options-raw.txt; pub options $H/out/options-raw.txt
capture_browser > $H/out/browser-log.txt 2>&1; filt $H/out/browser-log.txt > $H/out/browser-raw.txt; pub browser $H/out/browser-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 12's tree) and after/ (unit 13's), both signed in as Asha with the PASSWORD ONLY — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  diff $H/out/seven-before.txt $H/out/seven-after.txt | $G '^[<>]' | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/^(.{0,170}).*/\1/' | sed 's/^/   /'
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21526 $(md5 -q $H/out/api-before.txt) · after start A 21520 $(md5 -q $H/out/api-after-21520.txt) · start B 21522 $(md5 -q $H/out/api-after-21522.txt) · A and B $(cmp -s $H/out/api-after-21520.txt $H/out/api-after-21522.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21520.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21520.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the Actuator rows (as Asha, Basic, the password only): before | after"; paste -d'|' $H/out/act-before.txt $H/out/act-after.txt | sed 's/|/  |  /; s/^/   /'
  echo "the Actuator rows: lines different $(diff $H/out/act-before.txt $H/out/act-after.txt | $G -c '^[<>]')"
  LB=$H/out/login-before.txt LA=$H/out/login-after.txt
  echo "the sign-in page (anonymous GET /login, the CSRF fields masked): before $(head -1 $LB | sed 's/^== GET \/login (anonymous) -> //') · after $(head -1 $LA | sed 's/^== GET \/login (anonymous) -> //') · lines added $(diff <(tail -n +2 $LB) <(tail -n +2 $LA) | $G -c '^>') · removed $(diff <(tail -n +2 $LB) <(tail -n +2 $LA) | $G -c '^<') · changed in place $(diff <(tail -n +2 $LB) <(tail -n +2 $LA) | $G -cE '^[0-9]+c[0-9]+$')"
  diff <(tail -n +2 $LB) <(tail -n +2 $LA) | $G '^[<>]' | $G -v '^[<>] *$' | sed -E 's/^(.{0,170}).*/\1/; s/^/   /'
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants (gate v4 + unit 13's WebAuthn shapes):"; python3 -I -B harness/gate13.py plant "$H/run"; echo "chk13's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk13.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/gate13.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree13.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree13.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets, credentials, codes and Chrome's profile deleted at exit"
