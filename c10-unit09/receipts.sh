#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 09 "Form Login, Logout and Remember-Me" — the receipts. An anchor change (BLUE C10-S2's
# three files): TiffinBoxSecurity's chain gains .rememberMe(r -> r.key(<the config tree's secrets/tiffinbox/remember-me-key>)
# .userDetailsService(users)); TestUsers gives the tests a per-JVM key; RememberMeTest (1: form sign-in with remember-me, the cookie alone
# signs Asha in, the cookie with ONE hex character of its decoded signature changed does not). The two routes /probe/whoami and
# /probe/events are the HARNESS's (harness/src/c10u09/U09Ctx.java), never TiffinBox's.
#   ./receipts.sh            every capture, each checked by harness/chk09.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 09 = 21480-21489): 21480 after/ · 21481 PostgreSQL (c10u09-pg, the restart beat) · 21482 after/ again (the API
# surface's second start, R.597) · 21486 before/ · 21487 Chrome's DevTools · 21488 the exercise · 21489 never bound; the anchor's ITs
# 21890-21894 during `verify` only. Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/
# m2-seed-c10-s2 (git-ignored). One container by name, c10u09-pg (PostgreSQL 18.6 by digest, --pull never, removed with its volume);
# Testcontainers names its own during `verify`. Every TiffinBox runs under env -i. Chrome: headless, a profile of its own under
# .harness/chrome (deleted at exit), Course 6 U23's flags + S10.43's (EXCLUDE localhost, --proxy-bypass-list=localhost;127.0.0.1).
# Credentials: per JVM the shutdown token, Asha's and Ravi's passwords and the remember-me key generated into its config tree
# (secrets/tiffinbox/..., 600); a wrong password generated for the attempt (600); the CSRF token read off a page's hidden field into a
# 600 file; every cookie jar a 600 file under the run's secrets/ - each handed to curl on standard input or from a 600 file, never on a
# command line. A cookie, a session id, a CSRF value, a password or the key is never printed: names, attributes, lengths, field counts
# and booleans only; every capture masked (harness/gate09.py = gate v4's masks + the remember-me cookie + the run's own values) and
# scanned by gate v4 (unit 09: no demo value) before it is published; secrets and Chrome's profile deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
PGIMG=postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873; PGC=c10u09-pg
PIDS=""; OWNPG=""; CHROME_PID=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS $CHROME_PID; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS $CHROME_PID; do kill -9 $p 2>/dev/null; done
  [ -n "$OWNPG" ] && dk rm -fv $OWNPG >/dev/null 2>&1
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/*/generated "$H"/run/ex* "$H"/tmp "$H/chrome" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, Chrome, containers, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask09() { python3 -I -B harness/gate09.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib09.sh || die "harness/lib09.sh"

echo "== c10-unit09 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands ----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -vx "${OWNPG:-none}" || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk -v own="${OWNPORT:-0}" '$1>=20400&&$1<=21999&&$1!=own' | paste -sd, -)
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
sf() { python3 -I -B harness/chk09.py surefire "$H/trees/$1"; }
SECF=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java; TU=tiffinbox-web/src/test/java/com/tiffinbox/web/TestUsers.java
sha() { md5 -q "$1" 2>/dev/null || echo absent; }

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit09/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit09/.harness/run/x/secrets/tiffinbox/remember-me-key" && echo yes || echo no) · c10-tiffinbox/secrets/tiffinbox/remember-me-key git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/remember-me-key" && echo yes || echo no)"
  echo "== the trees (harness/tree09.py)"; python3 -I -B harness/tree09.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree09.py hash before) · ../c10-unit08/after: $(python3 -I -B harness/tree09.py hash ../c10-unit08/after)"
  echo "after/: $(python3 -I -B harness/tree09.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree09.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree09.py diffstat before after
  python3 -I -B harness/tree09.py csrfgrep after
  echo "== S10.5: the remember-me key - where it lives, never committed"
  python3 -I -B harness/tree09.py keygrep after
  echo "   TiffinBoxSecurity.java lines naming tiffinbox.remember-me-key $($G -c 'tiffinbox.remember-me-key' after/$SECF) · the key injected as \${tiffinbox.remember-me-key}: $($G -c 'Value("\${tiffinbox.remember-me-key}")' after/$SECF) · application.yaml's config-tree import: $($G -c 'optional:configtree:./secrets/' after/tiffinbox-web/src/main/resources/application.yaml) line · files named remember-me-key tracked or untracked-not-ignored in ../c10-tiffinbox: $(git -C "$D" ls-files -co --exclude-standard -- c10-tiffinbox | $G -c 'remember-me-key$')"
  echo "   the tests' key: TestUsers.REMEMBER_ME_KEY = generated() (per JVM, SecureRandom): $($G -c 'static final String REMEMBER_ME_KEY = generated();' after/$TU) · put in as tiffinbox.remember-me-key: $($G -c '"tiffinbox.remember-me-key", REMEMBER_ME_KEY' after/$TU)"
  echo "   the exercise's files: broken = P1's TiffinBoxSecurity.java $([ "$(python3 -I -B harness/tree09.py sec broken after | md5 -q)" = "$(sha exercise/TiffinBoxSecurity.java)" ] && echo yes || echo no) · solution = after/'s $([ "$(sha after/$SECF)" = "$(sha exercise/solution/TiffinBoxSecurity.java)" ] && echo yes || echo no) · refused = after/'s with a literal key $([ "$(python3 -I -B harness/tree09.py sec refused after | md5 -q)" = "$(sha exercise/refused/TiffinBoxSecurity.java)" ] && echo yes || echo no)"
  echo "the committed OpenAPI document: md5 before = after: $([ "$(sha before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(sha after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in before after P1 P2 P3; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"
    echo "   RememberMeTest: $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.RememberMeTest.txt 2>/dev/null || echo absent)"
    python3 -I -B harness/chk09.py tests-of $H/trees/$t RememberMeTest; done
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

# ---- the JVM captures ------------------------------------------------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u09/U09Ctx.java 2>&1 | head -5
  [ -f "$HB/c10u09/U09Ctx.class" ] || die "the harness class did not compile"
  echo "  the harness compiled: U09Ctx (md5 $(md5 -q harness/src/c10u09/U09Ctx.java)), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; UDIR=$H/run/$1/secrets/tiffinbox/users; TRY=$H/run/$1/secrets/try; SD=$H/run/$1/secrets; }
SRC9=--spring.main.sources=c10u09.U09Ctx
# as_rc WHO LAB PORT: WHO's curl config for the baselines (c10-unit08's form) - Basic from the config tree, a 600 jar, the CSRF header
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u09-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
# the curl side of a browser flow: every jar and token a 600 file under the JVM's secrets/; the response headers printed masked
hdr() { tr -d '\r' < "$1" | $G -iE '^(HTTP/|Location|Set-Cookie)' | sed -E 's#^HTTP/[0-9.]+ ([0-9]+).*#status \1#; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/(Expires=)[^;]+/\1<date>/' | paste -sd'|' - | sed 's/|/ · /g'; }
jar0() { (umask 077; : > "$1"); }
cget() { local jar=$1 out=$2; shift 2; $CURL -q -sS --max-time 10 -c "$jar" -b "$jar" -D "$out.h" -o "$out.b" "$@"; }
csrf_of() { python3 -I -c "import re,sys,os;m=re.findall(r'<input\b[^>]*\bname=\"_csrf\"[^>]*>',open(sys.argv[1]).read());v=re.search(r'value=\"([^\"]+)\"',m[0]).group(1) if m else '';os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+v+'\n');print('_csrf hidden fields',len(m),'· length',len(v))" "$1" "$2"; }
fields() { python3 -I -B harness/chk09.py fields "$1"; }
# the jar's cookie VALUE for NAME compared between two jars, in the shell, never printed
same() { [ "$(awk -v n=$3 '$6==n{print $7}' "$1")" = "$(awk -v n=$3 '$6==n{print $7}' "$2")" ] && echo yes || echo no; }
names_in() { awk 'NF>=7 && $1 != "#" {print $6}' "$1" | sort | paste -sd, -; }
rmshape() { python3 -I -B harness/chk09.py rmshape "$1"; }
only_rm() { (umask 077; $G -E '	remember-me	' "$1" > "$2"); }
forge() { python3 -I -B harness/chk09.py forge "$1" "$2"; }
# login JAR OUT WHO PWFILE [on]: the form POST - the password from a 600 copy of its file without the newline, the CSRF token as a header from a 600 file
login() { local jar=$1 out=$2 who=$3 pwf=$4 rem=${5:-}; cget "$jar" "$out.page" "$BB/login" -w ''; csrf_of "$out.page.b" "$SD/csrfhdr" > /dev/null; (umask 077; tr -d '\n' < "$pwf" > "$SD/pwform")
  $CURL -q -sS --max-time 10 -c "$jar" -b "$jar" -D "$out.h" -o "$out.b" -H @"$SD/csrfhdr" --data-urlencode "username=$who" --data-urlencode "password@$SD/pwform" ${rem:+--data-urlencode remember-me=on} "$BB/login"; }
wa() { local r; r=$(cred | $CURL -q -sS --max-time 10 -K - "$BB/probe/events"); echo "$r"; }
who_jar() { $CURL -q -sS --max-time 10 -b "$1" ${2:+-c "$2"} -D $H/tmp/w.h "$BB/probe/whoami"; echo " (status $(hdr $H/tmp/w.h | sed 's/^status \([0-9]*\).*/\1/'))"; }
evs() { WHO=Asha; wa | python3 -I -c 'import json,sys
d=json.load(sys.stdin); d=d[:-1] if d and d[-1].startswith("AuthenticationSuccessEvent(UsernamePasswordAuthenticationToken, Asha)") else d
print(" · ".join(d) or "none")'; }

capture_flow() { local lab=h2 port=21480; BB=http://127.0.0.1:$port
  gwait "the flow" > /dev/null; CPX=$HB tb $lab $port "$XA" $SRC9 > /dev/null; setjv $lab; local J=$SD/jar
  echo "[flow] after/ on 127.0.0.1:<port> (H2), harness routes on the class path: started $($G -c 'Started TiffinBox' $JV) · the generated-password line $($G -c 'Using generated security password' $JV)"
  evs > /dev/null
  echo "== page: GET /login (a new jar)"; jar0 $SD/j0; cget $SD/j0 $H/tmp/p "$BB/login"; echo "   $(hdr $H/tmp/p.h) · $(csrf_of $H/tmp/p.b $SD/csrf0)"
  fields $H/tmp/p.b | sed 's/^/   /'
  echo "== wrong: POST /login as Asha with a password generated for the attempt (600), its CSRF field"; (umask 077; openssl rand -hex 16 > $SD/wrong)
  jar0 $SD/j1; login $SD/j1 $H/tmp/w Asha $SD/wrong; echo "   $(hdr $H/tmp/w.h)"; echo "   the events: $(evs)"
  echo "== right: POST /login as Asha, remember-me NOT ticked"; jar0 $SD/j2; cget $SD/j2 $H/tmp/r0 "$BB/login"; cp $SD/j2 $SD/j2-before
  login $SD/j2 $H/tmp/r Asha $UDIR/asha; echo "   $(hdr $H/tmp/r.h)"; echo "   the jar holds: $(names_in $SD/j2) · the session id changed at sign-in: $([ "$(same $SD/j2-before $SD/j2 JSESSIONID)" = no ] && echo yes || echo no)"
  echo "   the events: $(evs)"; echo "   GET /probe/whoami with that session: $(who_jar $SD/j2)"
  echo "== remember: POST /login as Asha, the remember-me box ticked"; jar0 $SD/j3; cget $SD/j3 $H/tmp/m0 "$BB/login"; cp $SD/j3 $SD/j3-before
  login $SD/j3 $H/tmp/m Asha $UDIR/asha on; echo "   $(hdr $H/tmp/m.h)"; echo "   the jar holds: $(names_in $SD/j3) · the session id changed at sign-in: $([ "$(same $SD/j3-before $SD/j3 JSESSIONID)" = no ] && echo yes || echo no)"
  echo "   the events: $(evs)"; echo "   the remember-me cookie, by shape: $(rmshape $SD/j3)"
  echo "   GET /probe/whoami with the session: $(who_jar $SD/j3)"
  echo "== alone: a new jar holding ONLY the remember-me cookie (no session)"; only_rm $SD/j3 $SD/rm; cp $SD/rm $SD/rm-only
  echo "   the jar holds: $(names_in $SD/rm)"; echo "   GET /probe/whoami: $(who_jar $SD/rm $SD/rm)"
  echo "   its response: $(hdr $H/tmp/w.h) · the jar now holds: $(names_in $SD/rm)"; echo "   the events: $(evs)"
  echo "   GET /revenue with only the remember-me cookie: $($CURL -q -sS --max-time 10 -b $SD/rm-only -o /dev/null -w '%{http_code}' "$BB/revenue")"
  evs > /dev/null
  echo "== forged: ONE hex character of the decoded signature changed, re-encoded (name, expiry, algorithm untouched)"; forge $SD/rm-only $SD/bad
  jar0 $SD/bj; cp $SD/bad $SD/bj; cget $SD/bj $H/tmp/f "$BB/revenue" -H 'Accept: text/html'; echo "   GET /revenue (Accept: text/html): $(hdr $H/tmp/f.h) · the jar now holds: $(names_in $SD/bj)"
  echo "   GET /revenue (curl's own Accept): $($CURL -q -sS --max-time 10 -b $SD/bad -o /dev/null -w '%{http_code}' "$BB/revenue")"; echo "   the events: $(evs)"
  echo "== logout (curl): GET /logout with the signed-in jar of 'remember'"; cget $SD/j3 $H/tmp/l0 "$BB/logout"; echo "   $(hdr $H/tmp/l0.h) · $(csrf_of $H/tmp/l0.b $SD/csrfL)"
  fields $H/tmp/l0.b | sed 's/^/   /'
  echo "   after GET /logout, GET /probe/whoami: $(who_jar $SD/j3)"
  echo "   POST /logout WITHOUT the CSRF token: $($CURL -q -sS --max-time 10 -b $SD/j3 -X POST -o /dev/null -w '%{http_code}' "$BB/logout") · then GET /probe/whoami: $(who_jar $SD/j3)"
  cp $SD/j3 $SD/j3-before-logout
  $CURL -q -sS --max-time 10 -c $SD/j3 -b $SD/j3 -D $H/tmp/l.h -o /dev/null -H @$SD/csrfL -X POST "$BB/logout"; echo "   POST /logout with its CSRF token (curl's own Accept): $(hdr $H/tmp/l.h) · the jar now holds: $(names_in $SD/j3)"
  echo "   the events: $(evs)"
  $G -v '	remember-me	' $SD/j3-before-logout > $SD/oldsess; chmod 600 $SD/oldsess
  echo "   the old session cookie alone, GET /revenue (Accept: text/html): $($CURL -q -sS --max-time 10 -b $SD/oldsess -H 'Accept: text/html' -o /dev/null -w '%{http_code} -> %{redirect_url}' "$BB/revenue" | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/')"
  echo "   a COPY of the remember-me cookie taken before logout, alone, GET /revenue: $($CURL -q -sS --max-time 10 -b $SD/rm-only -o /dev/null -w '%{http_code}' "$BB/revenue") (hash-based: logout clears the browser's cookie; the server keeps no list of them)"
  jar0 $SD/j4; login $SD/j4 $H/tmp/n Asha $UDIR/asha; cget $SD/j4 $H/tmp/l1 "$BB/logout"; csrf_of $H/tmp/l1.b $SD/csrfL2 > /dev/null
  $CURL -q -sS --max-time 10 -c $SD/j4 -b $SD/j4 -D $H/tmp/l2.h -o /dev/null -H @$SD/csrfL2 -H 'Accept: text/html' -X POST "$BB/logout"; echo "   the same POST /logout from curl with Accept: text/html (a new sign-in): $(hdr $H/tmp/l2.h)"
  local sc; sc=$(cd "$XA/lib" && ls spring-security-config-*.jar)
  echo "   who answers 204: javap -p -c of HttpBasicConfigurer ($sc): registerDefaultLogoutSuccessHandler $(javap -p -c -cp "$XA/lib/$sc" org.springframework.security.config.annotation.web.configurers.HttpBasicConfigurer | $G -c 'private void registerDefaultLogoutSuccessHandler') method · it constructs HttpStatusReturningLogoutSuccessHandler: $(javap -p -c -cp "$XA/lib/$sc" org.springframework.security.config.annotation.web.configurers.HttpBasicConfigurer | sed -n '/private void registerDefaultLogoutSuccessHandler/,/^$/p' | $G -c 'HttpStatusReturningLogoutSuccessHandler."<init>"') call(s) · called from registerDefaults: $(javap -p -c -cp "$XA/lib/$sc" org.springframework.security.config.annotation.web.configurers.HttpBasicConfigurer | sed -n '/private void registerDefaults/,/^$/p' | $G -c 'Method registerDefaultLogoutSuccessHandler')"
  termstop $lab $port > /dev/null
  echo "== before/ (unit 08's tree, no remember-me) on 127.0.0.1:<port>"; gwait "before" > /dev/null; BB=http://127.0.0.1:21486; tb bflow 21486 "$XB" > /dev/null; setjv bflow
  jar0 $SD/j0; cget $SD/j0 $H/tmp/bp "$BB/login"; fields $H/tmp/bp.b | sed 's/^/   [before] /'
  jar0 $SD/j1; login $SD/j1 $H/tmp/bm Asha $UDIR/asha on; echo "   [before] POST /login as Asha, the box ticked: $(hdr $H/tmp/bm.h) · the jar holds: $(names_in $SD/j1)"
  termstop bflow 21486 > /dev/null; }

capture_restart() { local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  gwait "the PostgreSQL container" > /dev/null; mkdir -p $H/run/pg/secrets; chmod 700 $H/run/pg/secrets; local PS=$H/run/pg/secrets
  (umask 077; openssl rand -hex 16 > $PS/password; printf 'POSTGRES_PASSWORD=%s\n' "$(cat $PS/password)" > $PS/env)
  dk run -d --pull never --name $PGC -p 127.0.0.1:21481:5432 --env-file $PS/env -e POSTGRES_DB=tiffinbox -e POSTGRES_USER=tiffinbox $PGIMG > /dev/null || die "c10u09-pg"
  OWNPG=$PGC; OWNPORT=21481
  local i=0; until dk exec $PGC pg_isready -U tiffinbox -h 127.0.0.1 > /dev/null 2>&1; do i=$((i+1)); [ $i -lt 120 ] || die "c10u09-pg not ready"; sleep 0.5; done; sleep 1
  echo "c10u09-pg: $(dk exec $PGC psql -U tiffinbox -d tiffinbox -tAc 'select version()' | cut -d' ' -f1-2) · image present, --pull never, by digest ($(dk image inspect $PGIMG --format '{{index .RepoTags 0}}')) · the password: generated, 600, by --env-file · $(dk port $PGC 5432 | sed 's/^/5432\/tcp -> /')"
  local PGURL="--tiffinbox.jdbc-url=jdbc:postgresql://127.0.0.1:21481/tiffinbox?user=tiffinbox" BB=http://127.0.0.1:21480; local hsh
  hsh() { dk exec $PGC psql -U tiffinbox -d tiffinbox -tAc "select md5(password_hash) from app_user where username = 'Asha'"; }
  echo "START 1 (key K1, generated into its config tree):"; gwait "PostgreSQL start 1" > /dev/null; TBPW=$PS/password CPX=$HB tb pg1 21480 "$XA" $SRC9 "$PGURL" > /dev/null; setjv pg1
  (umask 077; cp $SD/tiffinbox/remember-me-key $PS/key1)
  jar0 $SD/j; login $SD/j $H/tmp/g1 Asha $UDIR/asha on; echo "   POST /login as Asha, the box ticked: $(hdr $H/tmp/g1.h)"; only_rm $SD/j $PS/rm
  echo "   the cookie alone, GET /probe/whoami: $(who_jar $PS/rm)"; local h1; h1=$(hsh); termstop pg1 21480 > /dev/null
  echo "START 2 on the same database, the SAME key K1 (handed over as a 600 file), new password files (not read: the row has a hash):"; gwait "PostgreSQL start 2" > /dev/null
  KEYFILE=$PS/key1 TBPW=$PS/password CPX=$HB tb pg2 21480 "$XA" $SRC9 "$PGURL" > /dev/null; setjv pg2
  echo "   the key file is K1: $(cmp -s $SD/tiffinbox/remember-me-key $PS/key1 && echo yes || echo no) · Asha's stored hash unchanged since start 1 (md5 compared in the shell, never printed): $([ "$(hsh)" = "$h1" ] && echo yes || echo no)"
  echo "   start 1's cookie alone, GET /probe/whoami: $(who_jar $PS/rm)"; termstop pg2 21480 > /dev/null
  echo "START 3 on the same database, a NEW key K2:"; gwait "PostgreSQL start 3" > /dev/null; TBPW=$PS/password CPX=$HB tb pg3 21480 "$XA" $SRC9 "$PGURL" > /dev/null; setjv pg3
  echo "   the key file is K1: $(cmp -s $SD/tiffinbox/remember-me-key $PS/key1 && echo yes || echo no) · Asha's stored hash unchanged since start 1: $([ "$(hsh)" = "$h1" ] && echo yes || echo no)"
  echo "   start 1's cookie alone, GET /revenue (curl's own Accept): $($CURL -q -sS --max-time 10 -b $PS/rm -o /dev/null -w '%{http_code}' "$BB/revenue")"
  jar0 $SD/c; cp $PS/rm $SD/c; cget $SD/c $H/tmp/g3 "$BB/revenue" -H 'Accept: text/html'; echo "   start 1's cookie alone, GET /revenue (Accept: text/html): $(hdr $H/tmp/g3.h)"
  termstop pg3 21480 > /dev/null
  dk rm -fv $PGC > /dev/null; OWNPG=""; OWNPORT=""
  echo "c10u09-pg removed with its volume · containers c10u09-* left $(dk ps -aq --filter name=c10u09- | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"; }

capture_browser() { local CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  if [ ! -x "$CH" ] || ! node --version > /dev/null 2>&1; then echo "the browser: Chrome or node absent - carried"; return; fi
  gwait "browser" > /dev/null; CPX=$HB tb browser 21480 "$XA" $SRC9 > /dev/null; setjv browser; rm -rf "$H/chrome"; mkdir -p "$H/chrome"; chmod 700 "$H/chrome"
  "$CH" --headless=new --user-data-dir="$U/$H/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=21487 --log-net-log="$U/$H/chrome/netlog.json" about:blank > "$H/chrome/chrome.out" 2>&1 &
  CHROME_PID=$!
  echo "Chrome: $("$CH" --version | sed 's/ *$//') (headless; Course 6 U23's flags - dead proxy 127.0.0.1:9, resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1 - + S10.43's EXCLUDE localhost and --proxy-bypass-list=localhost;127.0.0.1; its own profile)"
  node harness/cdp09.mjs 21487 http://127.0.0.1:21480 $UDIR/asha 2>&1 | sed -E 's/127\.0\.0\.1:21480/127.0.0.1:<port>/g; s/Chrome\/[0-9.]+/Chrome\/<version>/' | cut -c1-260
  local i=0; while kill -0 $CHROME_PID 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill $CHROME_PID 2>/dev/null; wait $CHROME_PID 2>/dev/null; CHROME_PID=""
  echo "   Chrome processes left from this profile: $(pgrep -f "user-data-dir=$U/$H/chrome/profile" | wc -l | tr -d ' ')"
  python3 -I -B harness/chk09.py netlog $H/chrome/netlog.json > $H/out/netlog-full.txt
  sed -E 's#to another host [1-9][0-9]* \(hosts: [^)]*\)#to another host: present, not 0 (the count and the hosts in .harness/out/netlog-full.txt, never hashed or voiced - R.611)#' $H/out/netlog-full.txt
  termstop browser 21480 > /dev/null; rm -rf "$H/chrome"; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab" > /dev/null; tb $lab $port "$x" > /dev/null; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u09-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }
surf1() { local kind=$1 lab=$2 port=$3 x=$4 out=$5; gwait "$kind $lab" > /dev/null; tb $lab $port "$x" $EXP > /dev/null; as_rc Asha $lab $port
  case $kind in old) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf $port $out );; pages) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages $port $out );;
    api) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf $port $out );;
    login) $CURL -q -sS --max-time 10 -o $H/tmp/lg.b -w "== GET /login (anonymous) -> %{http_code} %{size_download}\n" "http://127.0.0.1:$port/login" > "$out"
      python3 -I -B harness/gate09.py mask /nonexistent < $H/tmp/lg.b | sed -E 's/>/>\n/g' >> "$out";; esac; termstop $lab $port > /dev/null; }
capture_surfaces() {
  capture_seven bsev 21486 "$XB" $H/out/seven-before.txt; capture_seven asev 21480 "$XA" $H/out/seven-after.txt
  surf1 old bolds 21486 "$XB" $H/out/oldsurface-before.txt; surf1 pages bpages 21486 "$XB" $H/out/pages-before.txt; surf1 api bapi 21486 "$XB" $H/out/api-before.txt
  surf1 login blogin 21486 "$XB" $H/out/login-before.txt
  surf1 old olds 21480 "$XA" $H/out/oldsurface-after.txt; surf1 pages pages 21480 "$XA" $H/out/pages-after.txt
  surf1 api apia 21480 "$XA" $H/out/api-after-21480.txt; surf1 api apib 21482 "$XA" $H/out/api-after-21482.txt; surf1 login alogin 21480 "$XA" $H/out/login-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh <after> 21488 <run> $v"; $sh exercise/check.sh "$XA" 21488 $H/run/ex $v 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask09 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk09.py check "$n" "$H/out/$n.m" || die "chk09 refused $n"; NAMES="$NAMES $n"; }
filt() { $G -vE '^  (guard|[a-z0-9]+ (up|stopped|exited))' "$1"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_flow > $H/out/flow-log.txt 2>&1; filt $H/out/flow-log.txt > $H/out/flow-raw.txt; pub flow $H/out/flow-raw.txt
capture_restart > $H/out/restart-log.txt 2>&1; filt $H/out/restart-log.txt > $H/out/restart-raw.txt; pub restart $H/out/restart-raw.txt
capture_browser > $H/out/browser-log.txt 2>&1; filt $H/out/browser-log.txt > $H/out/browser-raw.txt; pub browser $H/out/browser-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 08's tree) and after/ (unit 09's), both signed in as Asha — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21486 $(md5 -q $H/out/api-before.txt) · after start A 21480 $(md5 -q $H/out/api-after-21480.txt) · start B 21482 $(md5 -q $H/out/api-after-21482.txt) · A and B $(cmp -s $H/out/api-after-21480.txt $H/out/api-after-21482.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21480.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21480.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the sign-in page (anonymous GET /login, the CSRF field masked): before $(head -1 $H/out/login-before.txt | sed 's/^== GET \/login (anonymous) -> //') · after $(head -1 $H/out/login-after.txt | sed 's/^== GET \/login (anonymous) -> //') · lines different $(diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G -c '^[<>]')"
  diff <(tail -n +2 $H/out/login-before.txt) <(tail -n +2 $H/out/login-after.txt) | $G '^[<>]' | sed 's/^/   /'
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants (gate v4, unit 09):"; python3 -I -B harness/gate09.py plant "$H/run"; echo "chk09's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk09.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/gate09.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree09.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree09.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets and Chrome's profile deleted at exit"
