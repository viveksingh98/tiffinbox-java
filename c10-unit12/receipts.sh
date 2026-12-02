#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 12 "Multi-Factor Authentication" — the receipts. An anchor change (BLUE S2B's six files,
# `_research/s2b-blue-2026-12-02/trees/u12-vs-anchor-blue.diff`): TiffinBoxTotp (new: RFC 6238 / RFC 4226 by hand - the code check, the
# provider with the once-per-step and wrong-code memories in ONE compute per user, the processing filter POST /login/totp with a composite
# session strategy (ChangeSessionId + CsrfAuthenticationStrategy) and a failure handler that ends the session at the limit, the page
# GET /login/totp as a filter); TiffinBoxSecurity (/actuator/** and POST /shutdown want OWNER + the password factor + FACTOR_TOTP, a
# missing FACTOR_TOTP sent to the code page by defaultDeniedHandlerForMissingAuthority); TestUsers (+ a TOTP secret per test JVM);
# MfaTest (new, 9); scripts/TotpCode.java (new: the learner's enrolment and authenticator, a single-file program run by the JDK alone);
# README.md. A STEP-UP: the sign-in stays one factor; two owner surfaces ask for the second.
# The routes /probe/whoami (harness/src/c10u12/U12Ctx.java) and the RECEIPT-ONLY route /receipt/outbox/{name} (unit 11's, copied into
# harness/src/com/tiffinbox/web/ReceiptOutbox.java: profile "receipt", OWNER only - used only to read Asha's unit-11 one-time code for
# the `others` beat) are the HARNESS's, never TiffinBox's, never in its jar.
#   ./receipts.sh            every capture, each checked by harness/chk12.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, the two refused) under bash AND zsh -f
# Ports (§P, unit 12 = 21510-21519): 21510 after/ · 21512 after/ again (the API surface's second start, R.597) · 21516 before/ ·
# 21517 Chrome's DevTools · 21518 the exercise · 21519 never bound; the anchor's ITs 21890-21894 during `verify` only.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s2 (git-ignored). No container
# of this unit's own; Testcontainers names its own during `verify`. Every TiffinBox runs under env -i. Chrome: headless, a profile of
# its own under .harness/chrome (deleted at exit), Course 6 U23's flags + S10.43's (EXCLUDE localhost, --proxy-bypass-list).
# Credentials: per JVM the shutdown token, Asha's and Ravi's passwords and the remember-me key generated into its config tree
# (secrets/tiffinbox/..., 600) and Asha ENROLLED by the anchor's `java scripts/TotpCode.java --new` (600); every code from the anchor's
# `java scripts/TotpCode.java <secret file>` straight into a 600 file and handed to curl by --data-urlencode code@file (never on a
# command line, never in a process list). A code, a TOTP secret, an otpauth URI, a cookie, a session id, a CSRF value, a password or
# the key is never printed: shapes, statuses, names, counts and booleans only; every capture masked (harness/gate12.py = Boot's
# generated-password line + the run's own values + a bare base32 secret + check_unit10's mask4b) and scanned by gate v4 (unit 12: no
# demo value) before it is published; secrets, codes and Chrome's profile deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
PIDS=""; CHROME_PID=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS $CHROME_PID; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS $CHROME_PID; do kill -9 $p 2>/dev/null; done
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/ex* "$H"/tmp "$H/chrome" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, Chrome, containers, secrets, codes)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask12() { python3 -I -B harness/gate12.py mask "$H/run" | sed "s#$U#<unit>#g"; }
TOTPJ="$U/after/scripts/TotpCode.java"
. harness/lib12.sh || die "harness/lib12.sh"

echo "== c10-unit12 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
sf() { python3 -I -B harness/chk12.py surefire "$H/trees/$1"; }
W=tiffinbox-web/src/main/java/com/tiffinbox/web; SECF=$W/TiffinBoxSecurity.java; TOTF=$W/TiffinBoxTotp.java; MFAT=tiffinbox-web/src/test/java/com/tiffinbox/web/MfaTest.java
sha() { md5 -q "$1" 2>/dev/null || echo absent; }
TREES="before after fA fB fC fD fG fV pS fR fT fW fX fH fGx"

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit12/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit12/.harness/run/x/secrets/tiffinbox/totp/asha" && echo yes || echo no) · the anchor's secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/totp/asha" && echo yes || echo no)"
  echo "== the trees (harness/tree12.py)"; python3 -I -B harness/tree12.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree12.py hash before) · ../c10-unit11/after: $(python3 -I -B harness/tree12.py hash ../c10-unit11/after)"
  echo "after/: $(python3 -I -B harness/tree12.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree12.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree12.py diffstat before after
  python3 -I -B harness/tree12.py csrfgrep after
  echo "== no password, hash, TOTP secret or otpauth URI committed; no migration added"
  python3 -I -B harness/tree12.py hashgrep after; python3 -I -B harness/tree12.py totpgrep after
  echo "   migrations in after/: $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -c '^V[0-9]') (last $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -oE '^V[0-9]+' | sort -t V -k2 -n | tail -1)) · = before/: $([ "$(ls before/tiffinbox-core/src/main/resources/db/migration | md5 -q)" = "$(ls after/tiffinbox-core/src/main/resources/db/migration | md5 -q)" ] && echo yes || echo no) · pom.xml files = before/: $([ "$(cat before/pom.xml before/*/pom.xml | md5 -q)" = "$(cat after/pom.xml after/*/pom.xml | md5 -q)" ] && echo yes || echo no)"
  echo "   scripts/TotpCode.java prints an otpauth URI: $($G -c 'otpauth' after/scripts/TotpCode.java) line(s) name it · prints the secret: $($G -cE 'print(ln|f)?\(.*secret\)' after/scripts/TotpCode.java) line(s)"
  echo "== the limit's arithmetic, from TiffinBoxTotp.java's constants (never typed)"; python3 -I -B harness/tree12.py derive after
  echo "   MfaTest: the concurrent test's rounds $($G -oE 'round < [0-9]+' after/$MFAT | $G -oE '[0-9]+') · threads $($G -oE 'newFixedThreadPool\([0-9]+\)' after/$MFAT | $G -oE '[0-9]+') · the limit test's literal: $($G -cF 'for (int i = 1; i < 5; i++)' after/$MFAT) line(s) · RFC 4226 values $($G -oE 'int\[\] hotp = \{[^}]*\}' after/$MFAT | tr ',' '\n' | wc -l | tr -d ' ') · RFC 6238 SHA1 times $($G -oE '\{[0-9]+L, [0-9]+\}' after/$MFAT | wc -l | tr -d ' ') · RFC 4648 base32 vector $($G -c 'MZXW6YTBOI' after/$MFAT)"
  echo "   the exercise's files: broken = fA's TiffinBoxSecurity.java $([ "$(python3 -I -B harness/tree12.py sec broken after | md5 -q)" = "$(sha exercise/TiffinBoxSecurity.java)" ] && echo yes || echo no) · solution = after/'s $([ "$(sha after/$SECF)" = "$(sha exercise/solution/TiffinBoxSecurity.java)" ] && echo yes || echo no) · refused no-entry-point = fB's $([ "$(sha $H/trees/fB/$SECF)" = "$(sha exercise/refused/no-entry-point/TiffinBoxSecurity.java)" ] && echo yes || echo no) · refused global = fGx's $([ "$(sha $H/trees/fGx/$SECF)" = "$(sha exercise/refused/global/TiffinBoxSecurity.java)" ] && echo yes || echo no)"
  echo "the committed OpenAPI document: md5 before = after: $([ "$(sha before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(sha after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in $TREES; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"
    [ $t = before ] || python3 -I -B harness/chk12.py tests-of $H/trees/$t MfaTest
    [ $t = before ] || [ $t = after ] || python3 -I -B harness/chk12.py firstfail $H/trees/$t; done
  ext before before; ext after after
  echo "BOOT-INF/lib: before $(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · after $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · lines different $(diff <(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) <(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) | $G -c '^[<>]') · BouncyCastle jars (bcprov / bcpkix / bcpg / bcutil) in after/: $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | $G -ciE '/bc(prov|pkix|pg|util)-') · the listing's md5 $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort | md5 -q)"
  echo "the shipped jar's classes named Receipt*, U12Ctx or c10u12: $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -cE 'Receipt|U12Ctx|c10u12') · TiffinBoxTotp classes: $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -cE 'TiffinBoxTotp.*\.class$')"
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
XA="$U/$H/x/after"; XB="$U/$H/x/before"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"
  javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u12/U12Ctx.java harness/src/com/tiffinbox/web/ReceiptOutbox.java 2>&1 | head -5
  [ -f "$HB/c10u12/U12Ctx.class" ] && [ -f "$HB/com/tiffinbox/web/ReceiptOutbox\$Route.class" ] || die "the harness classes did not compile"
  echo "  the harness compiled: U12Ctx (md5 $(md5 -q harness/src/c10u12/U12Ctx.java)) + ReceiptOutbox (md5 $(md5 -q harness/src/com/tiffinbox/web/ReceiptOutbox.java)), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; UDIR=$H/run/$1/secrets/tiffinbox/users; TRY=$H/run/$1/secrets/try; SD=$H/run/$1/secrets; LAB=$1; }
SRC12=--spring.main.sources=c10u12.U12Ctx; RCP=--spring.profiles.active=receipt
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u12-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
hdr() { tr -d '\r' < "$1" | $G -iE '^(HTTP/|Location|WWW-Authenticate)' | sed -E 's#^HTTP/[0-9.]+ ([0-9]+).*#status \1#; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g' | paste -sd'|' - | sed 's/|/ · /g'; }
setc() { tr -d '\r' < "$1" | $G -ic '^Set-Cookie: JSESSIONID='; }
jar0() { (umask 077; : > "$1"); }
# tok JAR PATH: GET PATH with the jar; its hidden _csrf into $SD/tok (600, never printed)
tok() { $CURL -q -sS --max-time 10 -c "$1" -b "$1" -o $H/tmp/tok.b "$BB$2"; python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',open(sys.argv[1]).read()) or re.search(r'value=\"([^\"]+)\"[^>]*name=\"_csrf\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1) if m else '')" $H/tmp/tok.b $SD/tok; }
# signin JAR WHO OUT [remember]: the form sign-in (Spring Security's page, its CSRF field) with WHO's password from the config tree
signin() { local jar=$1 who=$2 out=$3 low; low=$(echo $2 | tr A-Z a-z); tok $jar /login; (umask 077; tr -d '\n' < $UDIR/$low > $SD/pwform)
  $CURL -q -sS --max-time 10 -c $jar -b $jar -D $out -o /dev/null --data-urlencode username=$who --data-urlencode password@$SD/pwform --data-urlencode _csrf@$SD/tok ${4:+--data-urlencode remember-me=on} "$BB/login"; }
# get JAR PATH OUT [accept]
get() { $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o $3.b ${4:+-H "Accept: $4"} "$BB$2"; }
# postcode JAR CODEFILE OUT [nocsrf]: the code page's token, then POST /login/totp with the code from its 600 file
postcode() { tok $1 /login/totp; if [ -n "${4:-}" ]; then $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o /dev/null --data-urlencode code@$2 "$BB/login/totp"
  else $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o /dev/null --data-urlencode code@$2 --data-urlencode _csrf@$SD/tok "$BB/login/totp"; fi; }
# sidmd5 JAR: the JSESSIONID's md5 (compared in memory, never printed) or EMPTY
sidmd5() { local v; v=$(awk '$6=="JSESSIONID"{print $7}' "$1"); [ -n "$v" ] && printf %s "$v" | md5 -q || echo EMPTY; }
who() { $CURL -q -sS --max-time 10 -b "$1" -D $H/tmp/w.h -o $H/tmp/w.b "$BB/probe/whoami"; [ "$(st $H/tmp/w.h)" = 200 ] && cat $H/tmp/w.b; echo " (status $(st $H/tmp/w.h))"; }
st() { tr -d '\r' < "$1" | sed -nE '1s#^HTTP/[0-9.]+ ([0-9]+).*#\1#p'; }
fields() { python3 -I -B harness/chk12.py fields "$1"; }

# ---- the flow: enrol, factor, scope, page, authenticator, wrong, in, once, basic, others, limit -------------------------------------
capture_flow() { BB=http://127.0.0.1:21510
  gwait "flow" > /dev/null; CPX=$HB tb fl 21510 "$XA" $SRC12 $RCP > /dev/null; setjv fl; LASTSTEP=0; local T=$H/tmp
  echo "== enrol: the anchor's shipped program, at this JVM's start (lib12.sh tb), from the run folder"
  echo "   java scripts/TotpCode.java --new secrets/tiffinbox/totp/asha -> $(cat $H/run/fl/enrol.out)"
  local S=$SD/tiffinbox/totp/asha
  echo "   the file: mode $(stat -f %Lp $S) · bytes $(wc -c < $S | tr -d ' ') · trailing newline: $(tail -c1 $S | od -An -c | $G -q '\\n' && echo yes || echo no) · all of A-Z2-7: $($G -qxE '[A-Z2-7]{32}' $S && echo yes || echo no) · the folder's mode $(stat -f %Lp $SD/tiffinbox/totp)"
  local m0; m0=$(md5 -q $S); echo "   enrol again (must refuse): exit $(cd $H/run/fl && $JAVA_HOME/bin/java "$TOTPJ" --new secrets/tiffinbox/totp/asha > /dev/null 2>&1; echo $?) · the file unchanged: $([ "$m0" = "$(md5 -q $S)" ] && echo yes || echo no)"
  echo "   started $($G -c 'Started TiffinBox' $JV) · the generated-password line $($G -c 'Using generated security password' $JV)"
  echo "== factor: Asha signs in with her password through the form"
  jar0 $SD/a; signin $SD/a Asha $T/s.h; echo "   POST /login -> $(hdr $T/s.h)"; echo "   GET /probe/whoami: $(who $SD/a)"
  echo "== scope: the password alone"
  get $SD/a /revenue $T/r.h; echo "   GET /revenue -> $(hdr $T/r.h)"
  get $SD/a /actuator/health $T/hh.h; echo "   GET /actuator/health -> $(hdr $T/hh.h)"
  get $SD/a /actuator/mappings $T/m.h; echo "   GET /actuator/mappings -> $(hdr $T/m.h)"
  get $SD/a /actuator/prometheus $T/p.h; echo "   GET /actuator/prometheus -> $(hdr $T/p.h)"
  tok $SD/a /login/totp; (umask 077; printf 'X-Shutdown-Token: %s\n' "$(openssl rand -hex 16)" > $SD/wrongtok)
  $CURL -q -sS --max-time 10 -c $SD/a -b $SD/a -D $T/sd.h -o /dev/null -H @$SD/wrongtok --data-urlencode _csrf@$SD/tok "$BB/shutdown"
  echo "   POST /shutdown (a WRONG X-Shutdown-Token, the CSRF field) -> $(hdr $T/sd.h) · still up: $(kill -0 $(cat $H/run/fl/pid) 2>/dev/null && echo yes || echo no) (the token is never read: the factor check comes first)"
  jar0 $SD/rv; signin $SD/rv Ravi $T/rs.h; echo "   Ravi's password sign-in -> $(hdr $T/rs.h)"
  get $SD/rv /actuator/prometheus $T/rp.h; echo "   Ravi GET /actuator/prometheus -> $(hdr $T/rp.h)"
  echo "== page: GET /login/totp"
  get $SD/a /login/totp $T/pg.h; echo "   -> $(hdr $T/pg.h) · $(fields $T/pg.h.b | paste -sd'|' - | sed 's/|/ · /g')"
  echo "   anonymous GET /login/totp -> $($CURL -q -sS --max-time 10 -o /dev/null -w '%{http_code} %{redirect_url}' "$BB/login/totp" | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/')"
  echo "== authenticator: java scripts/TotpCode.java secrets/tiffinbox/totp/asha"
  echo "   $(totp fl $SD/c0) · the code is never on a command line: curl reads it with --data-urlencode code@<600 file> (mode $(stat -f %Lp $SD/c0))"
  echo "   the URI a phone app would read: otpauth://<totp-uri> - shape only; this tree never prints one"
  echo "   the code without the CSRF field:"; postcode $SD/a $SD/c0 $T/nc.h nocsrf; echo "   POST /login/totp (code, no _csrf) -> $(hdr $T/nc.h)"
  echo "== wrong: one wrong code"
  python3 -I -c "import sys,os; c=int(open(sys.argv[1]).read()); os.umask(0o077); open(sys.argv[2],'w').write('%06d' % ((c+500000) % 1000000))" $SD/c0 $SD/w0
  postcode $SD/a $SD/w0 $T/w.h; echo "   POST /login/totp (a wrong code, <6 digits>) -> $(hdr $T/w.h)"
  get $SD/a /login/totp?error $T/we.h; echo "   GET /login/totp?error -> $(st $T/we.h) · the page says: $($G -oE '<p>[^<]*</p>' $T/we.h.b)"
  echo "== in: a fresh code, the CSRF token issued before the step kept"
  freshstep; tok $SD/a /login/totp; cp $SD/tok $SD/tok-before; local s0; s0=$(sidmd5 $SD/a)
  echo "   $(totp fl $SD/c1)"
  $CURL -q -sS --max-time 10 -c $SD/a -b $SD/a -D $T/in.h -o /dev/null --data-urlencode code@$SD/c1 --data-urlencode _csrf@$SD/tok-before "$BB/login/totp"
  local s1; s1=$(sidmd5 $SD/a); echo "   POST /login/totp (the code) -> $(hdr $T/in.h) · Set-Cookie JSESSIONID $(setc $T/in.h)"
  echo "   session id before: $([ $s0 = EMPTY ] && echo EMPTY || echo present) · after: $([ $s1 = EMPTY ] && echo EMPTY || echo present) · changed: $([ $s0 != EMPTY ] && [ $s1 != EMPTY ] && [ $s1 != $s0 ] && echo yes || echo no)"
  echo "   GET /probe/whoami: $(who $SD/a)"
  get $SD/a /actuator/prometheus $T/p2.h; echo "   GET /actuator/prometheus -> $(hdr $T/p2.h) · '# TYPE' lines present: $($G -q '^# TYPE' $T/p2.h.b && echo yes || echo no)"
  $CURL -q -sS --max-time 10 -c $SD/a -b $SD/a -D $T/lo.h -o /dev/null --data-urlencode _csrf@$SD/tok-before "$BB/logout"
  echo "   POST /logout with the CSRF token issued BEFORE the step -> $(hdr $T/lo.h)"
  echo "== once: the same code again, a fresh session"
  jar0 $SD/b; signin $SD/b Asha $T/s2.h; postcode $SD/b $SD/c1 $T/rp2.h; echo "   POST /login/totp (the used code) -> $(hdr $T/rp2.h)"
  echo "   eight sessions, one fresh code, eight POSTs at once:"; freshstep
  local i; for i in 1 2 3 4 5 6 7 8; do jar0 $SD/k$i; signin $SD/k$i Asha $T/k$i.s; tok $SD/k$i /login/totp; cp $SD/tok $SD/tk$i; done
  echo "   $(totp fl $SD/c2)"
  local cp=""; for i in 1 2 3 4 5 6 7 8; do $CURL -q -sS --max-time 10 -c $SD/k$i -b $SD/k$i -D $T/k$i.h -o /dev/null --data-urlencode code@$SD/c2 --data-urlencode _csrf@$SD/tk$i "$BB/login/totp" & cp="$cp $!"; done; wait $cp
  local pass=0 err=0; for i in 1 2 3 4 5 6 7 8; do case "$(hdr $T/k$i.h)" in *"?continue"*|*"<port>/") pass=$((pass+1));; *"totp?error"*) err=$((err+1));; esac; done
  echo "   passed $pass · refused (/login/totp?error) $err · of 8 · rounds here 1 (a live clock: one step, one round) - MfaTest runs the same eight at once on a fixed clock: rounds $($G -oE 'round < [0-9]+' after/$MFAT | $G -oE '[0-9]+')"
  echo "== basic: HTTP Basic, the password alone (a program)"
  WHO=Asha cred | $CURL -q -sS --max-time 10 -K - -D $T/ba.h -o /dev/null "$BB/actuator/prometheus"; echo "   GET /actuator/prometheus -> $(hdr $T/ba.h) · Set-Cookie JSESSIONID $(setc $T/ba.h) (the request cache's session)"
  WHO=Asha cred | $CURL -q -sS --max-time 10 -K - -D $T/bb.h -o /dev/null "$BB/revenue"; echo "   GET /revenue -> $(hdr $T/bb.h)"
  echo "== others: unit 11's one-time code and unit 09's remember-me cookie - the password factor is missing first"
  jar0 $SD/g; tok $SD/g /login; $CURL -q -sS --max-time 10 -c $SD/g -b $SD/g -o /dev/null -w '' --data-urlencode username=Asha --data-urlencode _csrf@$SD/tok "$BB/ott/generate"
  local r; r=$( (umask 077; WHO=Asha cred | $CURL -q -sS --max-time 10 -K - -o $SD/ott -w '%{http_code}' "$BB/receipt/outbox/Asha") )
  echo "   POST /ott/generate username=Asha, then the receipt-only route (OWNER, Basic) -> $r · the code: $(python3 -I -B harness/chk12.py shape $SD/ott)"
  jar0 $SD/o; tok $SD/o /login/ott; $CURL -q -sS --max-time 10 -c $SD/o -b $SD/o -D $T/o.h -o /dev/null --data-urlencode token@$SD/ott --data-urlencode _csrf@$SD/tok "$BB/login/ott"
  echo "   POST /login/ott -> $(hdr $T/o.h) · GET /probe/whoami: $(who $SD/o)"
  get $SD/o /revenue $T/o1.h; echo "   [one-time code] GET /revenue -> $(hdr $T/o1.h)"
  get $SD/o /actuator/prometheus $T/o2.h; echo "   [one-time code] GET /actuator/prometheus (a program) -> $(hdr $T/o2.h)"
  get $SD/o /actuator/prometheus $T/o3.h text/html; echo "   [one-time code] GET /actuator/prometheus (Accept: text/html) -> $(hdr $T/o3.h)"
  jar0 $SD/m; signin $SD/m Asha $T/ms.h remember; $G 'remember-me' $SD/m > $SD/rmline; (umask 077; { head -4 $SD/m; cat $SD/rmline; } > $SD/r)
  echo "   Asha's form sign-in with remember-me ticked -> $(hdr $T/ms.h) · a new jar holding ONLY the remember-me cookie: $(awk 'NF==7{print $6}' $SD/r | paste -sd, -)"
  get $SD/r /revenue $T/r1.h; echo "   [remember-me] GET /revenue -> $(hdr $T/r1.h) · GET /probe/whoami: $(who $SD/r)"
  jar0 $SD/r2; (umask 077; { head -4 $SD/m; cat $SD/rmline; } > $SD/r2)
  get $SD/r2 /actuator/prometheus $T/r2.h; echo "   [remember-me] GET /actuator/prometheus (a program) -> $(hdr $T/r2.h)"
  jar0 $SD/r3; (umask 077; { head -4 $SD/m; cat $SD/rmline; } > $SD/r3)
  get $SD/r3 /actuator/prometheus $T/r3.h text/html; echo "   [remember-me] GET /actuator/prometheus (Accept: text/html) -> $(hdr $T/r3.h)"
  echo "== limit: five wrong codes in a row, then the right code in a NEW session"
  jar0 $SD/l; signin $SD/l Asha $T/ls.h; totp fl $SD/c3 > /dev/null
  python3 -I -c "import sys,os; c=int(open(sys.argv[1]).read()); os.umask(0o077); open(sys.argv[2],'w').write('%06d' % ((c+500000) % 1000000))" $SD/c3 $SD/w3
  for i in 1 2 3 4 5; do postcode $SD/l $SD/w3 $T/l$i.h; echo "   wrong $i -> $(hdr $T/l$i.h)"; done
  get $SD/l /actuator/prometheus $T/lo2.h text/html; echo "   the same session after the fifth (Accept: text/html) GET /actuator/prometheus -> $(hdr $T/lo2.h)"
  freshstep; jar0 $SD/n; signin $SD/n Asha $T/ns.h; echo "   a NEW session, Asha's password -> $(hdr $T/ns.h)"
  echo "   $(totp fl $SD/c4)"; postcode $SD/n $SD/c4 $T/nr.h; echo "   the right code -> $(hdr $T/nr.h)"
  jar0 $SD/q; signin $SD/q Asha $T/qs.h; echo "   her password once more -> $(hdr $T/qs.h)"
  get $SD/q /revenue $T/q1.h; echo "   GET /revenue -> $(hdr $T/q1.h)"; get $SD/q /actuator/prometheus $T/q2.h; echo "   GET /actuator/prometheus -> $(hdr $T/q2.h)"
  python3 -I -B harness/tree12.py derive after | sed 's/^/   /'
  termstop fl 21510 > $T/ts; echo "   $(sed 's/^ *//' $T/ts)"
  echo "== restart: the memories are per JVM - a new start, Asha enrolled again, her code accepted"
  gwait "flow restart" > /dev/null; tb fl2 21510 "$XA" > /dev/null; setjv fl2; LASTSTEP=0
  jar0 $SD/a; signin $SD/a Asha $T/s.h; echo "   $(totp fl2 $SD/c5)"; postcode $SD/a $SD/c5 $T/x.h; echo "   the code -> $(hdr $T/x.h)"
  termstop fl2 21510 > /dev/null; }

# ---- the browser: sealed Chrome walks the code page (the browser's own POSTs); the missing password factor in the browser ----------
capture_browser() { local CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; BB=http://127.0.0.1:21510
  if [ ! -x "$CH" ] || ! node --version > /dev/null 2>&1; then echo "the browser: Chrome or node absent - carried"; return; fi
  gwait "browser" > /dev/null; tb browser 21510 "$XA" > /dev/null; setjv browser; rm -rf "$H/chrome"; mkdir -p "$H/chrome"; chmod 700 "$H/chrome"
  "$CH" --headless=new --user-data-dir="$U/$H/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=21517 --log-net-log="$U/$H/chrome/netlog.json" about:blank > "$H/chrome/chrome.out" 2>&1 &
  CHROME_PID=$!
  echo "Chrome: $("$CH" --version | sed 's/ *$//') (headless; Course 6 U23's flags - dead proxy 127.0.0.1:9, resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1 - + S10.43's EXCLUDE localhost and --proxy-bypass-list=localhost;127.0.0.1; its own profile)"
  freshstep; totp browser $SD/cb > /dev/null
  node harness/cdp12.mjs 21517 http://127.0.0.1:21510 $UDIR/asha $SD/cb 2>&1 | sed -E 's/127\.0\.0\.1:21510/127.0.0.1:<port>/g; s/Chrome\/[0-9.]+/Chrome\/<version>/' | cut -c1-300
  local i=0; while kill -0 $CHROME_PID 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill $CHROME_PID 2>/dev/null; wait $CHROME_PID 2>/dev/null; CHROME_PID=""
  echo "   Chrome processes left from this profile: $(pgrep -f "user-data-dir=$U/$H/chrome/profile" | wc -l | tr -d ' ')"
  python3 -I -B harness/chk12.py netlog $H/chrome/netlog.json > $H/out/netlog-full.txt
  sed -E 's#to another host [1-9][0-9]* \(hosts: [^)]*\)#to another host: present, not 0 (the count and the hosts in .harness/out/netlog-full.txt, never hashed or voiced - R.611)#' $H/out/netlog-full.txt
  termstop browser 21510 > /dev/null; rm -rf "$H/chrome"; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab" > /dev/null; tb $lab $port "$x" > /dev/null; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u12-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }
surf1() { local kind=$1 lab=$2 port=$3 x=$4 out=$5; gwait "$kind $lab" > /dev/null; tb $lab $port "$x" $EXP > /dev/null; as_rc Asha $lab $port
  case $kind in old) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf $port $out );; pages) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages $port $out );;
    api) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf $port $out );;
    act) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; for pth in /actuator/health /actuator/health/readiness /actuator/prometheus /actuator/mappings /actuator; do
             $CURL -sS --max-time 10 -o /dev/null -w "== GET $pth (as Asha, Basic) -> %{http_code} %{redirect_url}\n" "http://127.0.0.1:$port$pth"; done | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g' > "$out" );;
    login) $CURL -q -sS --max-time 10 -o $H/tmp/lg.b -w "== GET /login (anonymous) -> %{http_code} %{size_download}\n" "http://127.0.0.1:$port/login" > "$out"
      python3 -I -B harness/gate12.py mask /nonexistent < $H/tmp/lg.b | sed -E 's/>/>\n/g' >> "$out";; esac; termstop $lab $port > /dev/null; }
capture_surfaces() {
  capture_seven bsev 21516 "$XB" $H/out/seven-before.txt; capture_seven asev 21510 "$XA" $H/out/seven-after.txt
  surf1 old bolds 21516 "$XB" $H/out/oldsurface-before.txt; surf1 pages bpages 21516 "$XB" $H/out/pages-before.txt; surf1 api bapi 21516 "$XB" $H/out/api-before.txt
  surf1 login blogin 21516 "$XB" $H/out/login-before.txt; surf1 act bact 21516 "$XB" $H/out/act-before.txt
  surf1 old olds 21510 "$XA" $H/out/oldsurface-after.txt; surf1 pages pages 21510 "$XA" $H/out/pages-after.txt
  surf1 api apia 21510 "$XA" $H/out/api-after-21510.txt; surf1 api apib 21512 "$XA" $H/out/api-after-21512.txt; surf1 login alogin 21510 "$XA" $H/out/login-after.txt
  surf1 act aact 21510 "$XA" $H/out/act-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused/no-entry-point refused/global; do
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh <after> 21518 <run> $v"; $sh exercise/check.sh "$XA" 21518 $H/run/ex $v 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/g'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask12 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk12.py check "$n" "$H/out/$n.m" || die "chk12 refused $n"; NAMES="$NAMES $n"; }
filt() { $G -vE '^  (guard|[a-z0-9]+ (up|stopped|exited))' "$1"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_flow > $H/out/flow-log.txt 2>&1; filt $H/out/flow-log.txt > $H/out/flow-raw.txt; pub flow $H/out/flow-raw.txt
capture_browser > $H/out/browser-log.txt 2>&1; filt $H/out/browser-log.txt > $H/out/browser-raw.txt; pub browser $H/out/browser-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 11's tree) and after/ (unit 12's), both signed in as Asha with the PASSWORD ONLY — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  diff $H/out/seven-before.txt $H/out/seven-after.txt | $G '^[<>]' | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/^(.{0,170}).*/\1/' | sed 's/^/   /'
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21516 $(md5 -q $H/out/api-before.txt) · after start A 21510 $(md5 -q $H/out/api-after-21510.txt) · start B 21512 $(md5 -q $H/out/api-after-21512.txt) · A and B $(cmp -s $H/out/api-after-21510.txt $H/out/api-after-21512.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21510.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21510.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the Actuator rows (as Asha, Basic, the password only): before | after"; paste -d'|' $H/out/act-before.txt $H/out/act-after.txt | sed 's/|/  |  /; s/^/   /'
  echo "the Actuator rows: lines different $(diff $H/out/act-before.txt $H/out/act-after.txt | $G -c '^[<>]')"
  echo "the sign-in page (anonymous GET /login, the CSRF fields masked): before $(head -1 $H/out/login-before.txt | sed 's/^== GET \/login (anonymous) -> //') · after $(head -1 $H/out/login-after.txt | sed 's/^== GET \/login (anonymous) -> //') · lines different $(diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G -c '^[<>]')"
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants (gate v4, unit 12):"; python3 -I -B harness/gate12.py plant "$H/run"; echo "chk12's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk12.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/gate12.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree12.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree12.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets, codes and Chrome's profile deleted at exit"
