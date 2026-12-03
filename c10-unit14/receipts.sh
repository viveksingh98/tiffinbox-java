#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 14 "Spring LDAP and Directory Authentication" — the receipts. An anchor change (BLUE
# C10-S2's five files, `_research/s2-blue-2026-12-01/trees/u14-vs-u11b.diff`, measured on unit 11's tree; its one TiffinBoxSecurity
# hunk placed BY HAND on unit 13's after - EV14's `_research/ev14-2026-12-02/trees/u14-vs-u13after.diff`): spring-security-ldap (Boot
# manages its version) WITHOUT Boot's LDAP starter + unboundid-ldapsdk test-scope in the web module's POM; TiffinBoxDirectory (new,
# @Profile("ldap"): a context source on tiffinbox.ldap.url, a BIND sign-in on uid={0},ou=people, groups from ou=groups as authorities);
# TiffinBoxSecurity: `directory.ifAvailable(http::authenticationManager)` - under the profile the directory is THE sign-in;
# DirectoryLoginTest (new, 4), NoDirectoryByDefaultTest (new, 1).
# The routes /probe/whoami and /probe/directory (harness/src/c10u14/U14Ctx.java) are the HARNESS's, never TiffinBox's, never in its jar.
# The directory is UnboundID's in-memory directory (harness/ldap/C10u14Ldap.java) in eclipse-temurin:25-jre BY DIGEST - an image already
# on this Mac, --pull never - a TEST directory in a container; a company runs a real one.
#   ./receipts.sh            every capture, each checked by harness/chk14.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, the refused one) under bash AND zsh -f
# Ports (§P, unit 14 = 21530-21539): 21530 after/ (and the plants' jars) · 21532 after/ again (the API surface's second start, R.597) ·
# 21534 the seal's planted listener (a few seconds, 127.0.0.1) · 21535 the LDAP container, published on 127.0.0.1 only · 21536 before/ ·
# 21538 the exercise · 21539 never bound; the anchor's ITs 21890-21894 during `verify` only. Maven offline (-o) against .m2-demo, a
# `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s2 (git-ignored). Containers c10u14-* (removed with rm -fv);
# Testcontainers names its own during `verify`. Every TiffinBox runs under env -i.
# Credentials: per JVM the shutdown token, Asha's and Ravi's TABLE passwords and the remember-me key generated into its config tree
# (secrets/tiffinbox/..., 600), Asha enrolled for unit 12's code (600); per directory the DIRECTORY's passwords for Asha and Ravi
# (Asha's differs from her table password: a 200 with it proves the directory answered) and the LDIF, generated into the run's
# secrets/ldap/ (600, mounted read-only). A password, an LDIF line with a password or a hash, a code, a secret, a cookie, a session id, a
# CSRF value or the key is never printed; every capture masked (harness/gate14.py) and scanned by gate v4 + unit 14's shapes before it
# is published; secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
PIDS=""; SAMPLER=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  [ -n "$(dk ps -aq --filter name=c10u14- 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter name=c10u14-) >/dev/null 2>&1
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/ex* "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, containers, secrets, credentials, codes)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask14() { python3 -I -B harness/gate14.py mask "$H/run" | sed "s#$U#<unit>#g"; }
TOTPJ="$U/after/scripts/TotpCode.java"
. harness/lib14.sh || die "harness/lib14.sh"

echo "== c10-unit14 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
ext() { rm -rf "${H:?}/x/$2"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/$1/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/$2" > /dev/null || die "extract $1"; }
sf() { python3 -I -B harness/chk14.py surefire "$H/trees/$1"; }

W=tiffinbox-web/src/main/java/com/tiffinbox/web; SECF=$W/TiffinBoxSecurity.java; DIRF=$W/TiffinBoxDirectory.java
DLT=tiffinbox-web/src/test/java/com/tiffinbox/web/DirectoryLoginTest.java; NDT=tiffinbox-web/src/test/java/com/tiffinbox/web/NoDirectoryByDefaultTest.java
sha() { md5 -q "$1" 2>/dev/null || echo absent; }
TREES="before after pcompare pstarter pnowiring"
jarlist() { unzip -l "$H/trees/$1/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort; }

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit14/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit14/.harness/run/x/secrets/ldap/users.ldif" && echo yes || echo no) · the anchor's secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/users/asha" && echo yes || echo no)"
  echo "S10.38: a run's LDIF under secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-unit14/run/x/secrets/ldap/users.ldif" && echo yes || echo no) · the same name outside secrets/: $(git -C "$D" check-ignore -q "c10-tiffinbox/ldap/users.ldif" && echo ignored || echo not ignored)"
  echo "== the trees (harness/tree14.py)"; python3 -I -B harness/tree14.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree14.py hash before) · ../c10-unit13/after: $(python3 -I -B harness/tree14.py hash ../c10-unit13/after)"
  echo "after/: $(python3 -I -B harness/tree14.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree14.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree14.py diffstat before after
  python3 -I -B harness/tree14.py csrfgrep after
  echo "== no password, hash or LDIF value committed; no migration added; the dependencies"
  python3 -I -B harness/tree14.py hashgrep after
  python3 -I -B harness/tree14.py hashgrep . harness/tree14.py harness/gate14.py harness/chk14.py
  echo "   LDIF files in after/ and in this unit: $(find after . -name '*.ldif' -not -path '*/.harness/*' -not -path '*/.m2-demo/*' | wc -l | tr -d ' ')"
  echo "   migrations in after/: $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -c '^V[0-9]') (last $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -oE '^V[0-9]+' | sort -t V -k2 -n | tail -1)) · = before/: $([ "$(ls before/tiffinbox-core/src/main/resources/db/migration | md5 -q)" = "$(ls after/tiffinbox-core/src/main/resources/db/migration | md5 -q)" ] && echo yes || echo no) · the parent and core POMs = before/: $([ "$(cat before/pom.xml before/tiffinbox-core/pom.xml before/tiffinbox-client/pom.xml | md5 -q)" = "$(cat after/pom.xml after/tiffinbox-core/pom.xml after/tiffinbox-client/pom.xml | md5 -q)" ] && echo yes || echo no)"
  echo "   the web POM's added dependencies: $(diff before/tiffinbox-web/pom.xml after/tiffinbox-web/pom.xml | $G -oE '<artifactId>[^<]+</artifactId>' | sed -E 's#</?artifactId>##g' | paste -sd, -) · a <version> line added: $(diff before/tiffinbox-web/pom.xml after/tiffinbox-web/pom.xml | $G -c '^> *<version>') · <scope>test</scope> added: $(diff before/tiffinbox-web/pom.xml after/tiffinbox-web/pom.xml | $G -c '^> *<scope>test</scope>') · Boot's LDAP starter in after/'s POMs: $(cat after/pom.xml after/tiffinbox-*/pom.xml | $G -c 'spring-boot-starter-ldap')"
  echo "   TiffinBoxDirectory: @Profile(\"ldap\") $($G -c '@Profile("ldap")' after/$DIRF) · bind factory $($G -c 'new LdapBindAuthenticationManagerFactory' after/$DIRF) · comparison factory $($G -c 'LdapPasswordComparison' after/$DIRF) · user DN pattern $($G -oE 'setUserDnPatterns\("[^"]+"\)' after/$DIRF) · groups $($G -oE 'DefaultLdapAuthoritiesPopulator\(directory, "[^"]+"\)' after/$DIRF) $($G -oE 'setGroupSearchFilter\("[^"]+"\)' after/$DIRF)"
  echo "   TiffinBoxSecurity: the wiring line $($G -c 'directory.ifAvailable(http::authenticationManager);' after/$SECF) · an AuthenticationProvider @Bean in src/main: $($G -rh -A1 '@Bean' after/tiffinbox-web/src/main | $G -cE '^ *([a-z]+ )*[A-Za-z.]*AuthenticationProvider [a-zA-Z]+\(')"
  echo "   DirectoryLoginTest: tests $($G -c '@Test' after/$DLT) · Asha's directory password differs from her table's: $($G -c 'DIRECTORY_ASHA = new StringBuilder(TestUsers.ASHA).reverse()' after/$DLT) · NoDirectoryByDefaultTest: tests $($G -c '@Test' after/$NDT)"
  echo "   the exercise's files: broken = pcompare's TiffinBoxDirectory.java $([ "$(python3 -I -B harness/tree14.py dir broken after | md5 -q)" = "$(sha exercise/TiffinBoxDirectory.java)" ] && echo yes || echo no) · solution = after/'s $([ "$(sha after/$DIRF)" = "$(sha exercise/solution/TiffinBoxDirectory.java)" ] && echo yes || echo no) · refused noop-ldif = pcompare's $([ "$(python3 -I -B harness/tree14.py dir broken after | md5 -q)" = "$(sha exercise/refused/noop-ldif/TiffinBoxDirectory.java)" ] && echo yes || echo no) (its store: $(cat exercise/refused/noop-ldif/store))"
  UP="$M2/com/unboundid/unboundid-ldapsdk/7.0.6/unboundid-ldapsdk-7.0.6.pom"
  echo "unboundid-ldapsdk 7.0.6 (Boot-managed, test scope; the directory's library): its POM's organization: $(python3 -I -c "import re,sys;t=open(sys.argv[1]).read();m=re.search(r'<organization>\s*<name>([^<]+)</name>',t);print(m.group(1) if m else 'absent')" "$UP") · licences offered $($G -c '<license>' "$UP"): $(python3 -I -c "import re,sys;print(' | '.join(re.findall(r'<license>\s*<name>([^<]+)</name>',open(sys.argv[1]).read())))" "$UP") · licence files in its jar: $(unzip -l "$M2/com/unboundid/unboundid-ldapsdk/7.0.6/unboundid-ldapsdk-7.0.6.jar" | $G -oE 'LICENSE[^ ]*\.txt' | sort | paste -sd' ' -)"
  echo "the committed OpenAPI document: md5 before = after: $([ "$(sha before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(sha after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in $TREES; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"
    [ $t = before ] || { python3 -I -B harness/chk14.py tests-of $H/trees/$t DirectoryLoginTest; python3 -I -B harness/chk14.py tests-of $H/trees/$t NoDirectoryByDefaultTest; }
    [ $t = before ] || [ $t = after ] || python3 -I -B harness/chk14.py firstfail $H/trees/$t; done
  ext before before; ext after after; ext pcompare pcompare; ext pstarter pstarter
  echo "BOOT-INF/lib: before $(jarlist before | wc -l | tr -d ' ') · after $(jarlist after | wc -l | tr -d ' ') · lines different $(diff <(jarlist before) <(jarlist after) | $G -c '^[<>]') · unboundid in after/: $(jarlist after | $G -ci unboundid) · BouncyCastle jars in after/: $(jarlist after | $G -ciE '/bc(prov|pkix|pg|util)-')"
  diff <(jarlist before) <(jarlist after) | $G '^[<>]' | sed -E 's#^> BOOT-INF/lib/#   joined: #; s#^< BOOT-INF/lib/#   left: #'
  echo "   pstarter's BOOT-INF/lib (Boot's LDAP starter added): $(jarlist pstarter | wc -l | tr -d ' ') · beyond after/'s: $(diff <(jarlist after) <(jarlist pstarter) | $G '^>' | sed 's#^> BOOT-INF/lib/##' | paste -sd' ' -)"
  echo "the shipped jar's classes named U14Ctx, Hash14, C10u14Ldap, ReceiptOutbox or c10u14: $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -cE 'U14Ctx|Hash14|C10u14Ldap|ReceiptOutbox|c10u14')"
  for p in 21890 21891 21892 21893 21894; do [ "$(listeners $p)" = 0 ] || die "$p is bound before verify"; done
  echo "-- verify (after/, the five ITs' own bindings; Testcontainers on OrbStack, Ryuk off, images present only)"
  local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  rm -rf "${H:?}/trees/V"; cp -R "$H/trees/after" "$H/trees/V"
  gwait "verify" > /dev/null; MB_DOCKER=$DH mb V "$H/build-verify.log" clean verify; local vrc=$?
  echo "verify: exit $vrc · Downloading lines $($G -c 'Downloading from' "$H/build-verify.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-verify.log" | sed 's/\[INFO\] //')"
  $G -E '^\[(INFO|WARNING|ERROR)\] Tests run:' "$H/build-verify.log" | $G -v ' -- in ' | sed 's/^\[[A-Z]*\] /   /'
  $G -E 'Tests run:.* -- in com\.tiffinbox.*IT$' "$H/build-verify.log" | sed -E 's/, Time elapsed: [0-9.]+ s//; s/^\[[A-Z]*\] /   /' | sort
  echo "   the ITs' own binding lines:"; $G -hoE 'IT BINDINGS .*' "$H/build-verify.log" | sed -E 's/[0-9a-f]{12,64}/<id>/g' | sort -u | cut -c1-160 | sed 's/^/     /'
  echo "   after: listeners 21890-21894 $(for p in 21890 21891 21892 21893 21894; do listeners $p; done | paste -sd+ - | bc) · Testcontainers left $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"
  rm -rf "${H:?}/trees/V"
}

# ---- the JVM captures ------------------------------------------------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; XC="$U/$H/x/pcompare"; XS="$U/$H/x/pstarter"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "${HB:?}"; mkdir -p "$HB"
  javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u14/U14Ctx.java harness/src/c10u14/Hash14.java harness/src/com/tiffinbox/web/ReceiptOutbox.java 2>&1 | head -5
  [ -f "$HB/c10u14/U14Ctx.class" ] && [ -f "$HB/c10u14/Hash14.class" ] && [ -f "$HB/com/tiffinbox/web/ReceiptOutbox.class" ] || die "the harness classes did not compile"
  echo "  the harness compiled: U14Ctx (md5 $(md5 -q harness/src/c10u14/U14Ctx.java)), Hash14 (md5 $(md5 -q harness/src/c10u14/Hash14.java)), ReceiptOutbox (unit 11's receipt-only route, profile receipt, OWNER only), never in the jar"; ldapsrv; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; UDIR=$H/run/$1/secrets/tiffinbox/users; TRY=$H/run/$1/secrets/try; SD=$H/run/$1/secrets; LAB=$1; }
SRC14=--spring.main.sources=c10u14.U14Ctx
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC2=$H/run/$lab/xdg; rm -rf "${CH:?}"; mkdir -p "$CH" "$XC2"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u14-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC2; }
hdr() { tr -d '\r' < "$1" | $G -iE '^(HTTP/|Location|WWW-Authenticate)' | sed -E 's#^HTTP/[0-9.]+ ([0-9]+).*#status \1#; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g' | paste -sd'|' - | sed 's/|/ · /g'; }
jar0() { (umask 077; : > "$1"); }
tok() { $CURL -q -sS --max-time 10 -c "$1" -b "$1" -o $H/tmp/tok.b "$BB$2"; python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',open(sys.argv[1]).read()) or re.search(r'value=\"([^\"]+)\"[^>]*name=\"_csrf\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1) if m else '')" $H/tmp/tok.b $SD/tok; }
# signinf JAR WHO PWFILE OUT [extra form fields...]: a form sign-in with the password from a 600 file (never on a command line)
signinf() { local jar=$1 who=$2 pwf=$3 out=$4; shift 4; tok $jar /login; (umask 077; tr -d '\n' < $pwf > $SD/pwform)
  $CURL -q -sS --max-time 10 -c $jar -b $jar -D $out -o /dev/null --data-urlencode username=$who --data-urlencode password@$SD/pwform --data-urlencode _csrf@$SD/tok "$@" "$BB/login"; rm -f $SD/pwform; }
get() { $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o $3.b ${4:+-H "Accept: $4"} "$BB$2"; }
postcode() { tok $1 /login/totp; $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o /dev/null --data-urlencode code@$2 --data-urlencode _csrf@$SD/tok "$BB/login/totp"; }
who() { $CURL -q -sS --max-time 10 -b "$1" -D $H/tmp/w.h -o $H/tmp/w.b "$BB/probe/whoami"; [ "$(st $H/tmp/w.h)" = 200 ] && cat $H/tmp/w.b; echo " (status $(st $H/tmp/w.h))"; }
st() { tr -d '\r' < "$1" | sed -nE '1s#^HTTP/[0-9.]+ ([0-9]+).*#\1#p'; }
xpost() { tok $1 /login; (umask 077; printf 'X-CSRF-TOKEN: %s\n' "$(cat $SD/tok)" > $SD/xh); $CURL -q -sS --max-time 10 -c $1 -b $1 -D $3 -o $3.b -X POST -H @$SD/xh -H 'Content-Type: application/json' "$BB$2"; }
# basic LABEL WHO PWFILE PATH: one request with HTTP Basic, the credentials through curl's standard input (never a command line)
basic() { local t=$H/tmp/bs s x=""; printf 'user = "%s:%s"\n' "$2" "$(head -1 "$3")" | $CURL -q -sS --max-time 10 -K - -D $t.h -o $t.b -w '%{http_code} %{content_type}' "$BB$4" > $t.w
  s=$(cut -d' ' -f1 $t.w); if [ "$s" = 200 ]; then case "$4" in /probe/*) x=" · $(cat $t.b)";; esac; fi; echo "   $1 -> $(cat $t.w)$x"; }
# five LABEL: the five requests of a mode (Asha whoami, Asha /revenue, Ravi /revenue, Ravi whoami, Asha with a wrong password)
five() { (umask 077; openssl rand -hex 16 > $H/tmp/wrongpw)
  basic "[$1] Asha (the directory's password) GET /probe/whoami" Asha $DIRPW/asha /probe/whoami
  basic "[$1] Asha (the directory's password) GET /revenue" Asha $DIRPW/asha /revenue
  basic "[$1] Ravi (the directory's password) GET /revenue" Ravi $DIRPW/ravi /revenue
  basic "[$1] Ravi (the directory's password) GET /probe/whoami" Ravi $DIRPW/ravi /probe/whoami
  basic "[$1] Asha, a wrong password, GET /probe/whoami" Asha $H/tmp/wrongpw /probe/whoami; rm -f $H/tmp/wrongpw; }
LDP=--spring.profiles.active=ldap

# ---- the directory: server, bind, groups, actuator (RED #168), offered, compare, crossed, the seal -----------------------------------
capture_directory() { BB=http://127.0.0.1:21530; local T=$H/tmp v0 i0 o0
  gwait "directory" > /dev/null; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  echo "== server: the clear store (userPassword as is)"; ldap_up dclear clear 21535
  echo "== bind: after/'s jar, --spring.profiles.active=ldap, --tiffinbox.ldap.url=ldap://127.0.0.1:<port>/dc=tiffinbox,dc=local (the clear store)"
  # this JVM alone also runs unit 11's receipt-only route (profile "receipt", OWNER only) so the `offered` beat can hand a one-time code on
  CPX=$HB tb bind 21530 "$XA" $SRC14 --spring.profiles.active=ldap,receipt --tiffinbox.ldap.url=$LDAPURL $SEC $EXP --logging.level.org.springframework.security.web.authentication.ott=TRACE --logging.level.org.springframework.security.web.authentication.AuthenticationFilter=TRACE --logging.level.org.springframework.security.authentication=TRACE > /dev/null; setjv bind; LASTSTEP=0
  echo "   started $($G -c 'Started TiffinBox' $JV) · the profile line: $($G -m1 -oE 'The following [0-9]+ profiles? (is|are) active: .*' $JV) · the generated-password line $($G -c 'Using generated security password' $JV)"
  o0=$(opsn dclear); five bind
  basic "[bind] Asha with her TABLE password (the config tree's), GET /revenue" Asha $UDIR/asha /revenue
  echo "   the directory's operations for these six requests (by kind; a bind's DN and result, a search's filter):"; ops dclear $o0
  echo "== groups: what the directory's groups become (Asha in cn=owner, Ravi in cn=customer; prefix none, upper-cased) - read off the whoami lines above"
  echo "== actuator (RED #168): a FORM sign-in as Asha with the directory's password, then the owner's Actuator"
  jar0 $SD/a; signinf $SD/a Asha $DIRPW/asha $T/s.h; echo "   POST /login (form, the directory's password) -> $(hdr $T/s.h)"
  echo "   GET /probe/whoami: $(who $SD/a)"
  get $SD/a /actuator/prometheus $T/p1.h; echo "   GET /actuator/prometheus -> $(hdr $T/p1.h)"
  echo "   the exact Location: $(tr -d '\r' < $T/p1.h | sed -nE 's/^[Ll]ocation: //p' | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g')"
  get $SD/a /login/totp $T/cp.h; echo "   GET /login/totp -> $(hdr $T/cp.h) · the code field on the page: $($G -c 'name="code"' $T/cp.h.b)"
  freshstep; echo "   unit 12's code: $(totp bind $SD/c1)"; postcode $SD/a $SD/c1 $T/c.h; echo "   POST /login/totp -> $(hdr $T/c.h)"; rm -f $SD/c1
  get $SD/a /actuator/prometheus $T/p2.h; echo "   GET /actuator/prometheus -> $(hdr $T/p2.h) · '# TYPE' present: $($G -q '^# TYPE' $T/p2.h.b && echo true || echo false)"
  echo "   GET /probe/whoami: $(who $SD/a)"
  echo "== offered: what the sign-in page and its other ways in do under the ldap profile"
  $CURL -q -sS --max-time 10 -o $T/lg.b -w '%{http_code} %{size_download}' "$BB/login" > $T/lg.w
  # EV14-FIX (RED #189): Spring renders the box <input type='checkbox' name='remember-me'/> - single quotes; chk14.py counts it by type AND name, any quotes, its plants first
  echo "   anonymous GET /login -> $(cat $T/lg.w) · a remember-me checkbox: $(python3 -I -B harness/chk14.py checkbox $T/lg.b) · the one-time-code form (/ott/generate): $($G -c 'action="/ott/generate"' $T/lg.b) · the passkey button: $($G -c 'id="passkey-signin"' $T/lg.b)"
  echo "   the page's body, CSRF fields masked: md5 $(python3 -I -B harness/gate14.py mask /nonexistent < $T/lg.b | sed -E 's/>/>\n/g' | md5 -q) (the default run's: the surfaces capture)"
  jar0 $SD/r; signinf $SD/r Asha $DIRPW/asha $T/rm.h --data-urlencode remember-me=on
  echo "   POST /login (form, the directory's password, the remember-me field ticked) -> $(hdr $T/rm.h) · cookies set: $(tr -d '\r' < $T/rm.h | sed -nE 's/^[Ss]et-[Cc]ookie: ([^=]+)=[^;]*(.*)$/\1 [\2 ]/p' | sed -E 's/Expires=[^;]*/Expires=<date>/; s/Max-Age=[0-9]+/Max-Age=<n>/' | paste -sd' ' -)"
  python3 -I -c "import sys,os;os.umask(0o077);open(sys.argv[2],'w').write(''.join(l for l in open(sys.argv[1]) if '\tremember-me\t' in l))" $SD/r $SD/r2
  local j0; j0=$(wc -l < $JV | tr -d ' ')
  echo "   a NEW client with only that remember-me cookie: GET /probe/whoami: $(who $SD/r2)"; sleep 0.3
  echo "   TiffinBox's log for that request: Remember-me cookie accepted: $(tail -n +$((j0+1)) $JV | $G -c 'Remember-me cookie accepted') · No AuthenticationProvider found for RememberMeAuthenticationToken: $(tail -n +$((j0+1)) $JV | $G -c 'ProviderNotFoundException: No AuthenticationProvider found for org.springframework.security.authentication.RememberMeAuthenticationToken') · cookie cancelled: $(tail -n +$((j0+1)) $JV | $G -c 'Cancelling cookie')"
  jar0 $SD/o; tok $SD/o /login; $CURL -q -sS --max-time 10 -c $SD/o -b $SD/o -D $T/ott.h -o /dev/null --data-urlencode username=Asha --data-urlencode _csrf@$SD/tok "$BB/ott/generate"
  echo "   POST /ott/generate (username Asha) -> $(hdr $T/ott.h) (the code goes to TiffinBox's in-memory outbox, keyed by the TABLE's name)"
  $CURL -q -sS --max-time 10 -b $SD/a -o $SD/code -w '%{http_code}' "$BB/receipt/outbox/Asha" > $T/rc.w; chmod 600 $SD/code
  echo "   the receipt-only route, as the directory-signed-in Asha (OWNER): GET /receipt/outbox/Asha -> $(cat $T/rc.w) · the code: $(tr -d '\n' < $SD/code | wc -c | tr -d ' ') characters, UUID shape: $($G -qxE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' $SD/code && echo yes || echo no) (<code>, a 600 file, never printed)"
  j0=$(wc -l < $JV | tr -d ' '); jar0 $SD/o3; tok $SD/o3 /login/ott; $CURL -q -sS --max-time 10 -c $SD/o3 -b $SD/o3 -D $T/ottl.h -o /dev/null --data-urlencode token@$SD/code --data-urlencode _csrf@$SD/tok "$BB/login/ott"; rm -f $SD/code
  sleep 0.3; echo "   a NEW client: POST /login/ott with that code -> $(hdr $T/ottl.h) · GET /probe/whoami: $(who $SD/o3)"
  echo "   TiffinBox's log for that submit (its filter at TRACE): $(tail -n +$((j0+1)) $JV | $G -m1 -B2 -E 'Exception: ' | $G -oE '[A-Za-z]+Filter +: Failed to process authentication request|org\.springframework\.security\.[a-zA-Z.]+Exception: .*' | sed -E 's/ +: /: /; s/[0-9a-f]{8}-[0-9a-f-]{27}/<code>/g' | paste -sd' ' - | cut -c1-320)"
  xpost $SD/a /webauthn/register/options $T/wo.h; echo "   the directory-signed-in Asha's POST /webauthn/register/options -> $(hdr $T/wo.h)"
  termstop bind 21530 > $T/ts; echo "   $(sed 's/^ *//' $T/ts)"
  echo "== compare: pcompare's jar (BLUE's plant: LdapPasswordComparisonAuthenticationManagerFactory + the delegating encoder), the clear store"
  CPX=$HB tb cmpc 21530 "$XC" $SRC14 $LDP --tiffinbox.ldap.url=$LDAPURL > /dev/null; setjv cmpc
  o0=$(opsn dclear); five compare-clear
  echo "   the exception TiffinBox logged (its first line, $($G -c 'IllegalArgumentException' $JV) lines name it): $($G -m1 -oE 'java\.lang\.IllegalArgumentException: .*' $JV | cut -c1-200)"
  echo "   the directory's operations for these five requests:"; ops dclear $o0
  termstop cmpc 21530 > /dev/null
  ldap_down dclear
  echo "== server: the {bcrypt} store (userPassword = {bcrypt}<hash> made by Spring Security's delegating encoder, harness/src/c10u14/Hash14.java)"; ldap_up dbcrypt bcrypt 21535
  echo "== compare on the {bcrypt} store: pcompare's jar"
  CPX=$HB tb cmpb 21530 "$XC" $SRC14 $LDP --tiffinbox.ldap.url=$LDAPURL > /dev/null; setjv cmpb
  o0=$(opsn dbcrypt); five compare-bcrypt; echo "   the directory's operations:"; ops dbcrypt $o0; termstop cmpb 21530 > /dev/null
  echo "== crossed: after/'s jar (BIND) on the {bcrypt} store - this test server compares the bytes it holds"
  CPX=$HB tb crossed 21530 "$XA" $SRC14 $LDP --tiffinbox.ldap.url=$LDAPURL > /dev/null; setjv crossed
  o0=$(opsn dbcrypt); five crossed; echo "   the directory's operations:"; ops dbcrypt $o0; termstop crossed 21530 > /dev/null
  PLANT=yes ldap_down dbcrypt
  echo "   volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ') · memory: one docker stats sample per container after its walk, in .harness/out/mem-*.txt (a per-run figure: the README gives the measured range, never a capture line)"; }

# ---- default: the default run builds no context source; Boot's LDAP starter (plant) does --------------------------------------------
capture_default() { BB=http://127.0.0.1:21530; local T=$H/tmp
  gwait "default" > /dev/null
  echo "== default: after/'s jar, NO profile, Asha with her table password"
  CPX=$HB tb dflt 21530 "$XA" $SRC14 > /dev/null; setjv dflt
  echo "   the profile line: $($G -m1 -oE 'No active profile set.*|The following [0-9]+ profile is active: .*' $JV | cut -c1-120) · log lines naming ldap: $($G -ci 'ldap' $JV)"
  basic "[default] Asha (the table's password) GET /probe/directory" Asha $UDIR/asha /probe/directory
  basic "[default] Asha (the table's password) GET /revenue" Asha $UDIR/asha /revenue
  termstop dflt 21530 > /dev/null
  echo "== default with Boot's LDAP starter (BLUE's plant pstarter): its jar, NO profile, no directory running"
  CPX=$HB tb dstart 21530 "$XS" $SRC14 > /dev/null; setjv dstart
  echo "   started $($G -c 'Started TiffinBox' $JV) · log lines naming ldap: $($G -ci 'ldap' $JV)"
  basic "[pstarter] Asha (the table's password) GET /probe/directory" Asha $UDIR/asha /probe/directory
  basic "[pstarter] Asha (the table's password) GET /revenue" Asha $UDIR/asha /revenue
  termstop dstart 21530 > /dev/null; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab" > /dev/null; tb $lab $port "$x" > /dev/null; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u14-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }
surf1() { local kind=$1 lab=$2 port=$3 x=$4 out=$5; gwait "$kind $lab" > /dev/null; tb $lab $port "$x" $EXP > /dev/null; as_rc Asha $lab $port
  case $kind in old) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf $port $out );; pages) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages $port $out );;
    api) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf $port $out );;
    act) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; for pth in /actuator/health /actuator/health/readiness /actuator/prometheus /actuator/mappings /actuator; do
             $CURL -sS --max-time 10 -o /dev/null -w "== GET $pth (as Asha, Basic) -> %{http_code} %{redirect_url}\n" "http://127.0.0.1:$port$pth"; done | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g' > "$out" );;
    login) $CURL -q -sS --max-time 10 -o $H/tmp/lg.b -w "== GET /login (anonymous) -> %{http_code} %{size_download}\n" "http://127.0.0.1:$port/login" > "$out"
      python3 -I -B harness/gate14.py mask /nonexistent < $H/tmp/lg.b | sed -E 's/>/>\n/g' >> "$out";; esac; termstop $lab $port > /dev/null; }
capture_surfaces() {
  capture_seven bsev 21536 "$XB" $H/out/seven-before.txt; capture_seven asev 21530 "$XA" $H/out/seven-after.txt
  surf1 old bolds 21536 "$XB" $H/out/oldsurface-before.txt; surf1 pages bpages 21536 "$XB" $H/out/pages-before.txt; surf1 api bapi 21536 "$XB" $H/out/api-before.txt
  surf1 login blogin 21536 "$XB" $H/out/login-before.txt; surf1 act bact 21536 "$XB" $H/out/act-before.txt
  surf1 old olds 21530 "$XA" $H/out/oldsurface-after.txt; surf1 pages pages 21530 "$XA" $H/out/pages-after.txt
  surf1 api apia 21530 "$XA" $H/out/api-after-21530.txt; surf1 api apib 21532 "$XA" $H/out/api-after-21532.txt; surf1 login alogin 21530 "$XA" $H/out/login-after.txt
  surf1 act aact 21530 "$XA" $H/out/act-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused/noop-ldif; do
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh <after> 21538 <run> $v"; $sh exercise/check.sh "$XA" 21538 $H/run/ex $v 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/g'; echo "   exit ${PIPESTATUS[0]}"; rm -rf "${H:?}/run/ex"; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask14 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk14.py check "$n" "$H/out/$n.m" || die "chk14 refused $n"; NAMES="$NAMES $n"; }
filt() { $G -vE '^  (guard|[a-z0-9]+ (up|stopped|exited))' "$1"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] && [ -d "$H/ldapsrv" ] || die "run ./receipts.sh first (it builds .harness/x/after and .harness/ldapsrv)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dirdev ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first"; compile_harness; capture_directory > $H/out/directory-log.txt 2>&1; filt $H/out/directory-log.txt > $H/out/directory-raw.txt; pub directory $H/out/directory-raw.txt; exit 0; fi   # a builder's aid, never a run of record
if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_directory > $H/out/directory-log.txt 2>&1; filt $H/out/directory-log.txt > $H/out/directory-raw.txt; pub directory $H/out/directory-raw.txt
capture_default > $H/out/default-log.txt 2>&1; filt $H/out/default-log.txt > $H/out/default-raw.txt; pub default $H/out/default-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 13's tree) and after/ (unit 14's), the DEFAULT run (no profile), both signed in as Asha with the PASSWORD ONLY — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  diff $H/out/seven-before.txt $H/out/seven-after.txt | $G '^[<>]' | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/^(.{0,170}).*/\1/' | sed 's/^/   /'
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21536 $(md5 -q $H/out/api-before.txt) · after start A 21530 $(md5 -q $H/out/api-after-21530.txt) · start B 21532 $(md5 -q $H/out/api-after-21532.txt) · A and B $(cmp -s $H/out/api-after-21530.txt $H/out/api-after-21532.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21530.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21530.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the Actuator rows (as Asha, Basic, the password only): before | after"; paste -d'|' $H/out/act-before.txt $H/out/act-after.txt | sed 's/|/  |  /; s/^/   /'
  echo "the Actuator rows: lines different $(diff $H/out/act-before.txt $H/out/act-after.txt | $G -c '^[<>]')"
  LB=$H/out/login-before.txt LA=$H/out/login-after.txt
  echo "the sign-in page's body after (the default run), CSRF fields masked: md5 $(tail -n +2 $H/out/login-after.txt | md5 -q)"
  echo "the sign-in page (anonymous GET /login, the CSRF fields masked): before $(head -1 $LB | sed 's/^== GET \/login (anonymous) -> //') · after $(head -1 $LA | sed 's/^== GET \/login (anonymous) -> //') · lines different $(diff $LB $LA | $G -c '^[<>]')"
  diff $LB $LA | $G '^[<>]' | sed -E 's/^(.{0,170}).*/\1/; s/^/   /'
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants (gate v4 + unit 14's shapes):"; python3 -I -B harness/gate14.py plant "$H/run"; echo "chk14's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk14.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/gate14.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree14.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree14.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets, credentials, codes and LDIFs deleted at exit"
