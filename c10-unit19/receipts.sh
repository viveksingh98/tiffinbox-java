#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 19 "Logout Everywhere and Revocation" — the receipts. ANCHOR CHANGE (⚑S3-4, on unit 17's):
# before/ = unit 17's after (the anchor until now), after/ = c10-tiffinbox with the edit set — the route POST /account/sessions/end-all
# (TiffinBoxSessions.java: every session Spring Session's indexed repository holds under the signed-in name, deleted; 409 with TiffinBox's own
# problem type where no indexed store exists), SessionsEndAllTest (2), SessionsEverywhereIT (one JVM, Redis on the IT block's 21895), Course 9's
# committed OpenAPI document regenerated (+1 path) and repository-type: indexed in the profile "redis-session".
#   ./receipts.sh            every capture, each checked by harness/chk19.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f (needs .harness/x/after from a full run)
# Ports (unit 19 = 21580-21589): 21580 JVM 1 · 21586 JVM 2 · 21582 Redis (container c10u19-redis, 127.0.0.1 only) · 21584 before/'s jar ·
# 21588 the exercise · 21589 never bound. 6379 is never bound on this Mac.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s3 (git-ignored); 0 downloads asserted.
# Redis = redis@sha256:7958cfbb… (redis:8-alpine), already on this Mac: --pull never; removed with rm -fv; volumes and images counted before/after.
# TiffinBox runs under env -i from its extracted jar plus harness/Read19.java (the harness's reader /read19/whoami, compiled beside the jar,
# never in c10-tiffinbox). curl plays every person — no browser is driven here.
# Run values: Asha's and Ravi's passwords, the remember-me key and the shutdown token generated per start (600 files under .harness/run/), every
# session id, SESSION, JSESSIONID and remember-me value the harness reads written to .harness/run/ids/secrets/ids (600); captures carry md5
# prefixes only, masked by harness/mask19.py (check_unit10.mask_s3, S10.78) and scanned by harness/scan19.py (gate v4 + S10.78 + this run's
# values, with plants) before they are published; .harness/run deleted at exit. Per run: .r-NAME.run = the S10.65 header + the body;
# .r-NAME.out = the body with the per-run numbers masked (md5-equal across runs of record).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
C10=${C10_HOME:-"$D/../../spring-security-complete"}
SEED=${C10_SEED:-"$C10/_research/m2-seed-c10-s3"}; M2="$U/.m2-demo"
TOOLS=${C10_TOOLS:-"$HOME/Desktop/PromptVidya-Automation"}; PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}
BUILDERS=${C10_BUILDERS:-"$C10/_builders"}
RUNNO=${C19_RUN:-0}
GITD=${C19_REPO:-$D}   # the git repository whose HEAD holds c10-unit17/after (a sealed copy outside D names D here)
ANCHOR=${C19_ANCHOR:-"$D/c10-tiffinbox"}   # the working anchor after/ must equal byte for byte
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  docker -H "$DOCKER_HOST" rm -fv c10u19-redis > /dev/null 2>&1; rm -rf "$H/run" "$H/ex" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, the Redis container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib19.sh || die "harness/lib19.sh"
[ -x "$PYV" ] || die "the factory's python ($PYV) is absent"
[ -f "$TOOLS/check_unit10.py" ] || die "check_unit10.py is absent from $TOOLS"

echo "== c10-unit19 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands -----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(docker -H "$DOCKER_HOST" ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v "^${OWNC:-none}\$" || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local tc; tc=$(docker -H "$DOCKER_HOST" ps -q --filter label=org.testcontainers=true 2>/dev/null | wc -l | tr -d ' '); [ "$tc" != 0 ] && hit="$hit testcontainers[$tc]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | $G -vxE "${OWNP:-none}" | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run"; mkdir -p "$H/out" "$H/run"; : > "$H/run/pids-seen"; : > "$H/run/keys-seen"
gwait "the receipts" | tail -1

# ---- the seed clone, the trees, the builds ----------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST=unix:///nonexistent/docker.sock \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "-DargLine=-Duser.language=en -Duser.country=US" "$@" ) > "$log" 2>&1; rc=$?; return $rc; }
tests() { $G -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$1" | sed 's/^\[[A-Z]*\] //' | paste -sd'|' -; }
RES=tiffinbox-web/src/main/resources; JW=tiffinbox-web/src/main/java/com/tiffinbox/web; TW=tiffinbox-web/src/test/java/com/tiffinbox/web
XB="$U/$H/x/before"; XA="$U/$H/x/after"; RD="$U/$H/x/reader"
capture_build() {
  echo "BUILD — before/ (unit 17's after, the anchor until now) and after/ (unit 19's: the edit set), offline"
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s3, $(find "$M2" -type f | wc -l | tr -d ' ') files · git-ignored: .m2-demo $(git -C "$GITD" check-ignore -q "c10-unit19/.m2-demo/x" && echo yes || echo no) · .harness $(git -C "$GITD" check-ignore -q "c10-unit19/.harness/run/a/secrets/x" && echo yes || echo no) · .r-* $(git -C "$GITD" check-ignore -q "c10-unit19/.r-build.out" && echo yes || echo no)"
  echo "before/ = HEAD:c10-unit17/after ($(git -C "$GITD" rev-parse HEAD:c10-unit17/after)) byte for byte: $(git -C "$GITD" archive HEAD c10-unit17/after > "$H/b.tar" && rm -rf "$H/bx" && mkdir -p "$H/bx" && tar -xf "$H/b.tar" -C "$H/bx" && diff -r -x target before "$H/bx/c10-unit17/after" > /dev/null && echo yes || echo no)"; rm -rf "$H/bx" "$H/b.tar"
  echo "after/ = the working c10-tiffinbox byte for byte: $(diff -r -x target after "$ANCHOR" > /dev/null && echo yes || echo no)"
  local dd; dd=$(diff -ruN -x target before after)
  echo "before -> after (diff -ruN): $(printf '%s\n' "$dd" | $G -c '^diff ') files · +$(printf '%s\n' "$dd" | $G -c '^+[^+]') / -$(printf '%s\n' "$dd" | $G -c '^-[^-]') lines: $(printf '%s\n' "$dd" | $G '^diff ' | awk '{print $NF}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "the route in after/: @PostMapping(\"/account/sessions/end-all\") $($G -c '@PostMapping("/account/sessions/end-all")' after/$JW/TiffinBoxSessions.java) · its problem type: $($G -oE 'tag:tiffinbox\.example,2026:session-store-not-indexed' after/$JW/TiffinBoxSessions.java | head -1) · its title: $($G -oE 'setTitle\("[^"]+"\)' after/$JW/TiffinBoxSessions.java | sed 's/setTitle(//; s/)$//') · before/: $(ls before/$JW/TiffinBoxSessions.java 2>/dev/null | wc -l | tr -d ' ') file"
  echo "repository-type in application-redis-session.yaml: before/ $($G -oE 'repository-type: [a-z]+' before/$RES/application-redis-session.yaml || echo none) · after/ $($G -oE 'repository-type: [a-z]+' after/$RES/application-redis-session.yaml) · its exclusion names: $($G -cE '^ +- org\.' after/$RES/application-redis-session.yaml) (before/ $($G -cE '^ +- org\.' before/$RES/application-redis-session.yaml)) · application.yaml unchanged: $(cmp -s before/$RES/application.yaml after/$RES/application.yaml && echo yes || echo no)"
  echo "the new tests: SessionsEndAllTest @Test $($G -cE '^ +@Test$' after/$TW/SessionsEndAllTest.java) · SessionsEverywhereIT @Test $($G -cE '^ +@Test$' after/$TW/SessionsEverywhereIT.java), @ActiveProfiles(\"redis-session\") $($G -c '@ActiveProfiles("redis-session")' after/$TW/SessionsEverywhereIT.java), its Redis bound on $($G -oE 'bindIpAndPort\("127\.0\.0\.1", [0-9]+' after/$TW/SessionsEverywhereIT.java | $G -oE '[0-9]+$') · the IT block's ports in after/: $(cat $(find after -name '*IT.java') | $G -oE 'bindIpAndPort\("127\.0\.0\.1", [0-9]+' | $G -oE '[0-9]+$' | sort -n | uniq | paste -sd' ' -)"
  echo "the OpenAPI document: paths before/ $(python3 -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["paths"]))' before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json) → after/ $(python3 -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["paths"]))' after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json) · the path that joined: $(python3 -I -c 'import json,sys; a=json.load(open(sys.argv[1]))["paths"]; b=json.load(open(sys.argv[2]))["paths"]; print(" ".join(sorted(set(b)-set(a))), "· its documented answers:", " ".join(sorted(b["/account/sessions/end-all"]["post"]["responses"])), "· paths gone:", len(set(a)-set(b)))' before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)"
  echo "a probe switch or draft mark in after/ (ProbeS3, probe.<switch>, DRAFT): $(cat $(find after -name '*.java' -o -name '*.yaml' | $G -v /target/) | $G -cE 'ProbeS3|probe\.(fixation|max-sessions|prevents-login|url-rewriting|allow-semicolon|publisher|policy|registry)|DRAFT') · the reader in after/ (Read19): $(find after -name 'Read19*' | wc -l | tr -d ' ')"
  rm -rf "$H/trees"; mkdir -p "$H/trees"; cp -R after/ "$H/trees/after"; cp -R before/ "$H/trees/before"; rm -rf "$H"/trees/*/target "$H"/trees/*/*/target
  local rc; gwait "after/'s build" > /dev/null; mb after "$H/build-after.log" clean package; rc=$?
  echo "after/ build (mvn -o clean package, its tests run): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-after.log") · tests per module: $(tests "$H/build-after.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-after.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "after build"
  echo "SessionsEndAllTest in after/'s build: $(python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(g("tests"), "tests,", g("failures"), "failures,", g("errors"), "errors")' "$H/trees/after/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.SessionsEndAllTest.xml") · OpenApiSpecTest: $(python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(g("tests"), "test,", g("failures"), "failures")' "$H/trees/after/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.OpenApiSpecTest.xml") · SessionsEverywhereIT run by package: $(ls "$H/trees/after/tiffinbox-web/target/surefire-reports/" | $G -c SessionsEverywhereIT) (it runs under mvn verify)"
  gwait "before/'s build" > /dev/null; mb before "$H/build-before.log" clean package -DskipTests; rc=$?
  echo "before/ build (mvn -o clean package -DskipTests): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-before.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-before.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "before build"
  rm -rf "$H/x"; mkdir -p "$H/x/reader"
  java -Djarmode=tools -jar "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$XA" > /dev/null || die "extract"
  java -Djarmode=tools -jar "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$XB" > /dev/null || die "extract"
  javac -nowarn -proc:none -d "$RD" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/Read19.java > "$H/javac.log" 2>&1 || die "Read19 does not compile"
  echo "the reader (harness/Read19.java) compiled beside the jar: $(find "$RD" -name '*.class' | wc -l | tr -d ' ') class"
  echo "BOOT-INF/lib: before/ $(ls "$XB/lib" | wc -l | tr -d ' ') jars → after/ $(ls "$XA/lib" | wc -l | tr -d ' ') · joined: $(comm -13 <(ls "$XB/lib") <(ls "$XA/lib") | wc -l | tr -d ' ') · left: $(comm -23 <(ls "$XB/lib") <(ls "$XA/lib") | wc -l | tr -d ' ')"; }

P1=21580; P2=21586; PB=21584; PR=21582
RS="--spring.profiles.active=redis-session --spring.data.redis.url=redis://127.0.0.1:$PR"
redis_count() { $G -cE 'RedisConnectionFailureException' "$1"; }
# ask PORT [curl args] — /read19/whoami WITHOUT Accept: text/html (an API client): status + the reader's line + the response's cookie names
ask() { local port=$1; shift; $CURL -q --http1.1 -sS --max-time 15 "$@" -o $H/run/form/pa -D $H/run/form/ha "http://127.0.0.1:$port/read19/whoami"
  local s; s=$(st $H/run/form/ha); local sc; sc=$($G -i '^set-cookie:' $H/run/form/ha | tr -d '\r' | sed -E 's/^[Ss]et-[Cc]ookie: ([^=]+)=.*/\1/' | sort | paste -sd, -)
  echo "$s$( [ "$s" = 200 ] && tr -d '\n' < $H/run/form/pa | sed -E 's/^/ /; s/ session-class=[^ ]+//; s/ maxInactiveInterval=[0-9]+//') · Set-Cookie: ${sc:-none}"; }
# hdr NAME=VALUE... — a Cookie header in a 600 file (curl -H @file), so no cookie value is ever on a command line
hdr() { (umask 077; printf 'Cookie: %s\n' "$*" > $H/run/form/secrets/hdr); echo "@$H/run/form/secrets/hdr"; }
# tok JAR PORT — the CSRF token of the jar's session, read off the logout page's form (never printed)
tok() { $CH -b $1 -c $1 -o $H/run/form/secrets/lo http://127.0.0.1:$2/logout; csrf_from $H/run/form/secrets/lo; rm -f $H/run/form/secrets/lo; }
# endall JAR PORT [token] — POST /account/sessions/end-all: status · Content-Type · body (the route's own words; no value in them)
endall() { local jar=$1 port=$2 t=${3:-}; rm -f $H/run/form/eb
  if [ -n "$t" ]; then (umask 077; printf '_csrf=%s' "$t" > $H/run/form/secrets/ef)
    $CURL -q --http1.1 -sS --max-time 15 -b $jar -c $jar -o $H/run/form/eb -D $H/run/form/he --data-binary @$H/run/form/secrets/ef http://127.0.0.1:$port/account/sessions/end-all; rm -f $H/run/form/secrets/ef
  else $CURL -q --http1.1 -sS --max-time 15 -b $jar -c $jar -o $H/run/form/eb -D $H/run/form/he -X POST http://127.0.0.1:$port/account/sessions/end-all; fi
  echo "$(st $H/run/form/he) · $($G -i '^content-type:' $H/run/form/he | tr -d '\r' | sed 's/^[Cc]ontent-[Tt]ype: //') · body $(bodyline $H/run/form/eb)"; }
# bodyline FILE — a response body in one line: JSON as {member: value, ...} (members sorted; a "timestamp" value -> <time>, it differs per
# request), anything else as Python's repr
bodyline() { python3 -I - "$1" <<'EOF'
import json, sys
b = open(sys.argv[1], encoding="utf-8", errors="replace").read()
try:
    d = json.loads(b)
    print("JSON {" + ", ".join("%s: %s" % (k, '"<time>"' if k == "timestamp" else json.dumps(d[k])) for k in sorted(d)) + "}")
except ValueError:
    print(repr(b))
EOF
}
# a problem body's members, from the last endall
problem_members() { python3 -I -c 'import json,sys
try: print(" ".join(sorted(json.load(open(sys.argv[1])))))
except ValueError: print("not JSON")' $H/run/form/eb; }

# ---- default: after/'s jar, the default run: Tomcat's sessions, no Redis (S10.85); the route answers its own 409 ----------------------
capture_default() { gwait "default" > /dev/null
  echo "DEFAULT — after/'s jar, the default run (no profile), no Redis anywhere"
  tb df $P1 "$XA"; mkdir -p $H/run/form/secrets; local J=$H/run/df/secrets/jar
  echo "sign-in as Ravi: $(login df Ravi $J $P1) · cookies in the jar: $(cookies $J) · the sign-in's Set-Cookie: $(setcookie $H/run/form/h)"
  echo "whoami (the server's end): $(who $J $P1)"
  echo "the client's JSESSIONID md5 = the server's md5 of its session id: $([ "$(m5 "$(ckv $J JSESSIONID)")" = "$(cut -c1-12 $H/run/form/sm)" ] && echo yes || echo no)"
  echo "POST /account/sessions/end-all WITHOUT the CSRF token: $(endall $J $P1)"
  echo "POST /account/sessions/end-all with the token: $(endall $J $P1 "$(tok $J $P1)")"
  echo "   the problem's members: $(problem_members)"
  echo "whoami after the 409 (the same jar): $(who $J $P1 | sed -E 's/ session-md5=[0-9a-f]+//')"
  echo "log lines naming RedisConnectionFailureException: $(redis_count $H/run/df/jvm.log) · SessionRepositoryFilter: $($G -c SessionRepositoryFilter $H/run/df/jvm.log)"
  termstop df $P1; }

redis_up() { gwait "the Redis container" > /dev/null
  echo "volumes before: $(docker -H "$DOCKER_HOST" volume ls -q | wc -l | tr -d ' ') · images: $(docker -H "$DOCKER_HOST" images -q | wc -l | tr -d ' ')"
  docker -H "$DOCKER_HOST" run -d --name c10u19-redis --pull never -p 127.0.0.1:$PR:6379 $REDIS_IMG > /dev/null || die "redis start"
  local i; for i in $(seq 1 50); do [ "$($RC PING 2>/dev/null)" = PONG ] && break; sleep 0.2; done
  OWNC=c10u19-redis; OWNP=$PR
  echo "c10u19-redis ($(echo $REDIS_IMG | cut -c1-20)…, --pull never) on 127.0.0.1:$PR: $($RC PING) · Redis $($RC INFO server | tr -d '\r' | $G -oE '^redis_version:.*' | cut -d: -f2) · bound on 6379 on this Mac: $(listeners 6379)"; }
redis_down() { OWNP=""; docker -H "$DOCKER_HOST" rm -fv c10u19-redis > /dev/null; OWNC=""
  echo "c10u19-redis removed (rm -fv) · containers c10u19-*: $(docker -H "$DOCKER_HOST" ps -a --format '{{.Names}}' | $G -c '^c10u19-') · volumes after: $(docker -H "$DOCKER_HOST" volume ls -q | wc -l | tr -d ' ') · images: $(docker -H "$DOCKER_HOST" images -q | wc -l | tr -d ' ')"; }

# ---- notindexed: the redis-session profile with the repository type put back to Boot's default: the route answers 409 -----------------
capture_notindexed() { gwait "notindexed" > /dev/null; $RC FLUSHALL > /dev/null
  echo "NOTINDEXED — after/'s jar, $RS --spring.session.data.redis.repository-type=default (the profile without indexed), one JVM"
  tb ni $P1 "$XA" $RS --spring.session.data.redis.repository-type=default; mkdir -p $H/run/form/secrets; local J=$H/run/ni/secrets/jar
  echo "sign-in as Ravi: $(login ni Ravi $J $P1) · cookies in the jar: $(cookies $J)"; remember "$(ckv $J SESSION)"
  echo "whoami: $(who $J $P1 | sed -E 's/ session-md5=[0-9a-f]+//')"
  echo "POST /account/sessions/end-all with the token: $(endall $J $P1 "$(tok $J $P1)")"
  echo "key families in Redis (ids masked):"; $RC --scan --pattern '*' | maskid | sort | uniq -c | sed 's/^ */   /'
  echo "notify-keyspace-events: '$($RC CONFIG GET notify-keyspace-events | tail -1)'"
  termstop ni $P1; $RC FLUSHALL > /dev/null; }

# ---- endall: the shipped profile, two JVMs on one Redis (S10.81), Ravi twice + Asha, the act while warm (S10.17), every old cookie at both
# JVMs, the hashes by md5 before/after (S10.83), the survivors (remember-me, Basic) -----------------------------------------------------
capture_endall() {
  echo "ENDALL — after/'s jar twice, $RS (the shipped profile with repository-type indexed; Redis by URL), one Redis, curl plays every person"
  $RC FLUSHALL > /dev/null; local nke0; nke0=$($RC CONFIG GET notify-keyspace-events | tail -1)
  gwait "JVM 1" > /dev/null; tb J1 $P1 "$XA" $RS; OWNP="$PR|$P1"; gwait "JVM 2" > /dev/null
  USERSFROM=$H/run/J1/secrets/tiffinbox/users KEYFROM=$H/run/J1/secrets/tiffinbox/remember-me-key tb J2 $P2 "$XA" $RS; OWNP=$PR
  echo "JVM 1 on $P1 and JVM 2 on $P2: the same users' passwords ($(cmp -s $H/run/J1/secrets/tiffinbox/users/ravi $H/run/J2/secrets/tiffinbox/users/ravi && echo yes || echo no)) and the same remember-me key ($(cmp -s $H/run/J1/secrets/tiffinbox/remember-me-key $H/run/J2/secrets/tiffinbox/remember-me-key && echo yes || echo no)) · keys in Redis before any sign-in: $($RC DBSIZE)"
  echo "notify-keyspace-events: before the JVMs '$nke0' · after both started '$($RC CONFIG GET notify-keyspace-events | tail -1)'"
  mkdir -p $H/run/form/secrets; local R1=$H/run/J1/secrets/ravi1 R2=$H/run/J2/secrets/ravi2 A=$H/run/J1/secrets/asha
  echo "Ravi signs in on JVM 1 (ravi1): $(login J1 Ravi $R1 $P1) · cookies: $(cookies $R1)"
  echo "Ravi signs in on JVM 2 with remember-me=on (ravi2): $(RM=1 login J2 Ravi $R2 $P2) · cookies: $(cookies $R2)"
  echo "Asha signs in on JVM 1 (asha): $(login J1 Asha $A $P1) · cookies: $(cookies $A)"
  local v1 v2 va rmv d1 d2 da; v1=$(ckv $R1 SESSION); v2=$(ckv $R2 SESSION); va=$(ckv $A SESSION); rmv=$(ckv $R2 remember-me)
  remember "$v1"; remember "$v2"; remember "$va"; remember "$rmv"
  d1=$(printf '%s' "$v1" | base64 -d 2>/dev/null); d2=$(printf '%s' "$v2" | base64 -d 2>/dev/null); da=$(printf '%s' "$va" | base64 -d 2>/dev/null); remember "$d1"; remember "$d2"; remember "$da"
  M1=$(m5 "$d1"); M2=$(m5 "$d2"); MA=$(m5 "$da")
  echo "three different sessions: $([ -n "$d1" ] && [ "$M1" != "$M2" ] && [ "$M1" != "$MA" ] && [ "$M2" != "$MA" ] && echo yes || echo no) · the remember-me cookie in ravi2's jar: $([ -n "$rmv" ] && echo present || echo absent) (ravi1's: $([ -n "$(ckv $R1 remember-me)" ] && echo present || echo absent))"
  echo "keys by family after the three sign-ins (ids masked; an expirations key's minute -> <minute>):"; $RC --scan --pattern '*' | maskid | sed -E 's/^(spring:session:expirations:)[0-9]+$/\1<minute>/' | sort | uniq -c | sed 's/^ */   /'
  local IX; IX=$($RC --scan --pattern 'spring:session:*index*:Ravi' | head -1); local IA; IA=$($RC --scan --pattern 'spring:session:*index*:Asha' | head -1)
  echo "Ravi's principal-name index: key $IX · TYPE $($RC TYPE "$IX") · SCARD $($RC SCARD "$IX") · its members (Java-serialized strings, the id read out of each) = ravi1 and ravi2: $(m=$($RC SMEMBERS "$IX" | LC_ALL=C $G -aoE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | while read x; do remember "$x"; m5 "$x"; done | sort | paste -sd' ' -); [ "$m" = "$(printf '%s\n%s\n' $M1 $M2 | sort | paste -sd' ' -)" ] && echo yes || echo no) · Asha's: SCARD $($RC SCARD "$IA")"
  echo "   redis-cli SMEMBERS (ids masked):"; $RC --no-raw SMEMBERS "$IX" | maskid | sed 's/^/     /'
  echo "-- the hashes after the three sign-ins (ids by md5 prefix, mapped to the jars):"; hashes
  echo "-- cross-JVM (the shipped shape): ravi1's jar at JVM 2: $(ask $P2 -b $R1) · asha's jar at JVM 2: $(ask $P2 -b $A) · control, no cookie at JVM 2: $(ask $P2)"
  echo "-- warm, right before the act (S10.17): ravi1@JVM 1 $(ask $P1 -b $R1) · ravi2@JVM 2 $(ask $P2 -b $R2) · asha@JVM 1 $(ask $P1 -b $A)"
  local t; t=$(tok $R1 $P1)
  echo "-- Ravi on JVM 1: POST /account/sessions/end-all WITHOUT the CSRF token: $(endall $R1 $P1) · ravi1 right after: $(ask $P1 -b $R1)"
  echo "-- Ravi on JVM 1: POST /account/sessions/end-all with the token: $(endall $R1 $P1 "$t")"
  echo "-- Ravi's principal-name index right after the act: SCARD $($RC SCARD "$IX") · Asha's: SCARD $($RC SCARD "$IA")"
  echo "-- the hashes right after the act:"; hashes fields
  echo "-- every old cookie (the SESSION value alone, Cookie header) at BOTH JVMs:"
  echo "   ravi1's old SESSION -> JVM 1: $(ask $P1 -H "$(hdr SESSION=$v1)") · -> JVM 2: $(ask $P2 -H "$(hdr SESSION=$v1)")"
  echo "   ravi2's old SESSION -> JVM 1: $(ask $P1 -H "$(hdr SESSION=$v2)") · -> JVM 2: $(ask $P2 -H "$(hdr SESSION=$v2)")"
  echo "   asha's SESSION (control) -> JVM 1: $(ask $P1 -H "$(hdr SESSION=$va)") · -> JVM 2: $(ask $P2 -H "$(hdr SESSION=$va)")"
  echo "   pairs refused (401): $(for v in "$v1" "$v2"; do for p in $P1 $P2; do ask $p -H "$(hdr SESSION=$v)" | cut -c1-3; done; done | $G -c '^401') of 4 · asha's pairs answering 200: $(for p in $P1 $P2; do ask $p -H "$(hdr SESSION=$va)" | cut -c1-3; done | $G -c '^200') of 2"
  echo "-- the survivors:"
  echo "   ravi2's remember-me cookie alone -> JVM 2 (the JVM it was minted on): $(ask $P2 -H "$(hdr remember-me=$rmv)") · -> JVM 1: $(ask $P1 -H "$(hdr remember-me=$rmv)")"
  echo "   ravi2's old SESSION + his remember-me cookie -> JVM 2: $(ask $P2 -H "$(hdr "SESSION=$v2; remember-me=$rmv")") · -> JVM 1: $(ask $P1 -H "$(hdr "SESSION=$v2; remember-me=$rmv")")"
  (umask 077; printf 'machine 127.0.0.1 login Ravi password %s\n' "$(tr -d '\n' < $H/run/J1/secrets/tiffinbox/users/ravi)" > $H/run/form/secrets/netrc)
  echo "   a Basic client (Ravi's password, no cookie) -> JVM 1: $(ask $P1 --netrc-file $H/run/form/secrets/netrc) · -> JVM 2: $(ask $P2 --netrc-file $H/run/form/secrets/netrc)"
  rm -f $H/run/form/secrets/netrc $H/run/form/secrets/hdr
  echo "-- Ravi's principal-name index at the end: SCARD $($RC SCARD "$IX") (the remember-me sign-in made a new session)"
  echo "-- the hashes at the end:"; hashes
  termstop J1 $P1; termstop J2 $P2; }
# hashes [fields] — every session hash in Redis: which jar it belongs to (md5 prefix of the id compared with the three jars' decoded ids),
# TTL (rounded up to 10 s), field count, whether the security context is still inside, whether its expires key exists; md5 prefix last
hashes() { local k id m l; for k in $($RC --scan --pattern 'spring:session:sessions:*' | $G -v ':expires:'); do id=${k##*:}; remember "$id"; m=$(m5 "$id")
    case $m in "$M1") l=ravi1;; "$M2") l=ravi2;; "$MA") l=asha;; *) l="not one of the three jars";; esac
    echo "   $l · TTL $(ttl10 $k) s · $($RC HLEN $k) fields · SPRING_SECURITY_CONTEXT $($RC HEXISTS $k sessionAttr:SPRING_SECURITY_CONTEXT) · expires key $($RC EXISTS spring:session:sessions:expires:$id)$( [ "${1:-}" = fields ] && echo " · HKEYS $($RC HKEYS $k | sort | paste -sd' ' -)") · md5:$m"; done | sort
  echo "   hashes: $($RC --scan --pattern 'spring:session:sessions:*' | $G -vc ':expires:')"; }

# ---- surface: S10.2 — before/ vs after/, the default run, anonymous and signed in as Asha; the route is the one move expected ------------
bodysum() { python3 -I -B harness/body19.py "$1" "$2"; }
surf() { local label=$1 port=$2 x=$3 out=$4; gwait "surface $label" > /dev/null; tb $label $port "$x"; mkdir -p $H/run/form/secrets
  local J=$H/run/$label/secrets/jar p b
  { for p in /login / /dashboard /revenue /v3/api-docs /actuator /actuator/health /actuator/info /read19/whoami /no-such-page; do
      b=$($CURL -q --http1.1 -sS --max-time 15 -H 'Accept: */*' -o $H/run/form/sb -D $H/run/form/hs "http://127.0.0.1:$port$p"; echo "$(st $H/run/form/hs) $(locn $H/run/form/hs)")
      echo "anonymous GET $p: $b · body $(bodysum $p $H/run/form/sb)"; done
    echo "sign-in as Asha: $(login $label Asha $J $port) · cookies: $(cookies $J)"
    for p in / /dashboard /revenue /v3/api-docs /actuator /actuator/health /actuator/info /no-such-page; do
      b=$($CURL -q --http1.1 -sS --max-time 15 -H 'Accept: */*' -b $J -c $J -o $H/run/form/sb -D $H/run/form/hs "http://127.0.0.1:$port$p"; echo "$(st $H/run/form/hs) $(locn $H/run/form/hs)")
      echo "signed in GET $p: $b · body $(bodysum $p $H/run/form/sb)"; done
    $CURL -q -sS -b $J -o $H/run/form/api http://127.0.0.1:$port/v3/api-docs
    echo "the OpenAPI document signed in: $(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(len(d.get("paths",{})), "paths ·", sum(len(v) for v in d.get("paths",{}).values()), "operations")' $H/run/form/api 2>/dev/null || echo unreadable)"
    echo "signed in POST /account/sessions/end-all with the token: $(endall $J $port "$(tok $J $port)" | sed -E 's/ · body .*//')"
  } > "$out"; termstop $label $port > /dev/null; }
capture_surface() {
  echo "SURFACE — S10.2: before/ (21584) and after/ (21580), the default run (no profile), each in a fresh JVM: anonymous, then signed in as Asha with the password only (GETs with Accept: */*; the sign-in by the page's form)"
  surf sb $PB "$XB" $H/out/surface-before.txt; surf sa $P1 "$XA" $H/out/surface-after.txt
  # the reader is on both runs' class path, so /read19/whoami is the harness's on both sides
  echo "before/: $(md5 -q $H/out/surface-before.txt | cut -c1-12) ($(wc -l < $H/out/surface-before.txt | tr -d ' ') lines) · after/: $(md5 -q $H/out/surface-after.txt | cut -c1-12) · lines different: $(diff $H/out/surface-before.txt $H/out/surface-after.txt | $G -c '^[<>]')"
  diff $H/out/surface-before.txt $H/out/surface-after.txt | $G '^[<>]' | sed 's/^/   moved: /'
  echo "the surface, as after/ answers it:"; sed 's/^/   /' $H/out/surface-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "EXERCISE — the line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "broken vs solution: $(diff exercise/exercise19.yaml exercise/solution/exercise19.yaml | $G -c '^[<>]') lines different · refused vs broken: yaml $(diff exercise/exercise19.yaml exercise/refused/exercise19.yaml | $G -c '^[<>]') lines different, act '$(cat exercise/refused/act)' (broken and solution: '$(cat exercise/act)')"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "the exercise" > /dev/null; $RC FLUSHALL > /dev/null
      echo "-- $sh exercise/check.sh <after's jar> 21588 <run> $v 21582"; $sh exercise/check.sh "$XA" 21588 "$H/ex" $v $PR 2>&1; echo "   exit $?"; rm -rf "$H/ex"; done; done; } > "$O"; }

# ---- mask, check, publish (C19_TRIAL=1 = a trial run: chk19 red is reported, not fatal - never a run of record) ---------------------------------------------------------------------------------------------------------
NAMES=""; LASTP=0; LASTK=0
# pub NAME RAW [MARK] — MARK = a file holding "PIDS-LINES KEYS-LINES" written right after the capture: its header then names only the JVMs
# (and the first remember-me key) its own capture started, when a later capture ran before it was published
pub() { local n=$1 src=$2 mark=${3:-}
  "$PYV" -I -B harness/mask19.py out "$TOOLS" < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  local pids keys mp mk; mp=$(wc -l < "$H/run/pids-seen" | tr -d ' '); mk=$(wc -l < "$H/run/keys-seen" | tr -d ' ')
  [ -n "$mark" ] && read mp mk < "$mark"
  pids=$(sed -n "$((LASTP+1)),${mp}p" "$H/run/pids-seen" | paste -sd, -); LASTP=$mp
  keys=$(sed -n "$((LASTK+1)),${mk}p" "$H/run/keys-seen" | head -1); LASTK=$mk
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · ${BASH_VERSION:-?} · JVM PIDs ${pids:-none} · sha256 prefix of this capture's first remember-me key: ${keys:-none}"
    "$PYV" -I -B harness/mask19.py run "$TOOLS" < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  python3 -I -B harness/chk19.py check "$n" "$H/out/$n.m" || { [ "${C19_TRIAL:-}" = 1 ] && echo "(trial only: chk19 red on $n, carried on - never a run of record)" || die "chk19 refused $n"; }; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XA" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; redis_up > /dev/null; capture_exercise; redis_down > /dev/null; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "${C19_REUSE:-}" = 1 ] && [ -d "$XA" ] && [ -f $H/out/build-raw.txt ]; then echo "(trial only: C19_REUSE=1, the last build reused - never a run of record)"; else
  capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; fi
cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt
capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
{ redis_up; capture_notindexed > $H/out/notindexed-raw.txt 2>&1; echo "$(wc -l < $H/run/pids-seen | tr -d ' ') $(wc -l < $H/run/keys-seen | tr -d ' ')" > $H/run/mark-ni
  capture_endall; echo "$(wc -l < $H/run/pids-seen | tr -d ' ') $(wc -l < $H/run/keys-seen | tr -d ' ')" > $H/run/mark-ea; capture_exercise; redis_down; } > $H/out/endall-raw.txt 2>&1 || { cat $H/out/endall-raw.txt; die "endall"; }
pub notindexed $H/out/notindexed-raw.txt $H/run/mark-ni; pub endall $H/out/endall-raw.txt $H/run/mark-ea
capture_surface > $H/out/surface-raw.txt 2>&1 || { cat $H/out/surface-raw.txt; die "surface"; }; pub surface $H/out/surface-raw.txt
pub exercise $H/out/exercise-raw.txt
{ echo "NUMBERS — every number the script may say, derived from this run's captures by harness/chk19.py numbers (never typed)"
  python3 -I -B harness/chk19.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk19's checks, each run on a planted copy of its capture (each must turn red):"; python3 -I -B harness/chk19.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk19.py plantself $H/out/plants.m || die "the plants check's own plant passed"
# the secrets scan over the unit's files and every capture about to be published, with this run's values still on disk (S10.6 / S10.78)
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -path ./.m2-demo -prune -o -name target -prune -o -path ./harness/scan19.py -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
( cd "$U" && find after/tiffinbox-web/src/main/resources after/tiffinbox-web/pom.xml after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSessions.java after/tiffinbox-web/src/test/java/com/tiffinbox/web/SessionsEndAllTest.java after/tiffinbox-web/src/test/java/com/tiffinbox/web/SessionsEverywhereIT.java after/tiffinbox-web/src/test/resources/openapi -type f ) | sed "s#^#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$H/out/$n.m" >> $SCANLIST; echo "$H/out/$n.run" >> $SCANLIST; done
"$PYV" -I -B harness/scan19.py "$BUILDERS/secrets10v4.py" "$TOOLS" "$H/run" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
cat $H/scan.txt; [ $src = 0 ] || die "the secrets scan refused (or a plant did not hit)"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(git -C "$GITD" rev-parse HEAD:c10-unit17/after)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
