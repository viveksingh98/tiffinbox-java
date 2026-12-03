#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 17 "Spring Session with Redis" — the receipts. ANCHOR CHANGE (⚑S3-3): before/ = unit 14's after
# (the anchor until now), after/ = c10-tiffinbox with the edit set — Spring Session's Redis starter in tiffinbox-web/pom.xml, its
# auto-configuration as the eleventh name of application.yaml's exclusion list (the default run keeps Tomcat's sessions, needs no Redis), and
# the profile "redis-session" (application-redis-session.yaml: the ten names again, Redis health on; Redis by URL).
#   ./receipts.sh            every capture, each checked by harness/chk17.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f (needs .harness/x/after from a full run)
# Ports (unit 17 = 21560-21569): 21560 JVM 1 · 21566 JVM 2 · 21562 Redis (container c10u17-redis, 127.0.0.1 only) · 21564 before/'s jar ·
# 21568 the exercise · 21569 never bound. 6379 is never bound on this Mac.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s3 (git-ignored); 0 downloads asserted.
# Redis = redis@sha256:7958cfbb… (redis:8-alpine), already on this Mac: --pull never; removed with rm -fv; volumes counted before and after.
# TiffinBox runs under env -i from its extracted jar plus harness/Read17.java (the harness's reader /read17/whoami, compiled beside the jar,
# never in c10-tiffinbox). curl plays the browser — no browser is driven here.
# Run values: Asha's and Ravi's passwords, the remember-me key and the shutdown token generated per start (600 files under .harness/run/), every
# session id and cookie value the harness reads written to .harness/run/ids/secrets/ids (600); captures carry md5 prefixes only, masked by
# harness/mask17.py (check_unit10.mask_s3, S10.78) and scanned by harness/scan17.py (gate v4 + S10.78 + this run's values, with plants)
# before they are published; .harness/run deleted at exit. Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with
# the per-run numbers masked (md5-equal across runs of record).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
C10=${C10_HOME:-"$D/../../spring-security-complete"}
SEED=${C10_SEED:-"$C10/_research/m2-seed-c10-s3"}; M2="$U/.m2-demo"
TOOLS=${C10_TOOLS:-"$HOME/Desktop/PromptVidya-Automation"}; PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}
BUILDERS=${C10_BUILDERS:-"$C10/_builders"}
RUNNO=${C17_RUN:-0}
GITD=${C17_REPO:-$D}   # the git repository whose HEAD holds c10-unit14/after (a sealed copy outside D names D here)
ANCHOR=${C17_ANCHOR:-"$D/c10-tiffinbox"}   # the working anchor after/ must equal byte for byte
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  docker -H "$DOCKER_HOST" rm -fv c10u17-redis > /dev/null 2>&1; rm -rf "$H/run" "$H/ex" "$H/chrome" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, the Redis container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib17.sh || die "harness/lib17.sh"
[ -x "$PYV" ] || die "the factory's python ($PYV) is absent"
[ -f "$TOOLS/check_unit10.py" ] || die "check_unit10.py is absent from $TOOLS"

echo "== c10-unit17 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
RES=tiffinbox-web/src/main/resources
XB="$U/$H/x/before"; XA="$U/$H/x/after"; XP="$U/$H/x/plant"; RD="$U/$H/x/reader"
capture_build() {
  echo "BUILD — before/ (unit 14's after, the anchor until now) and after/ (unit 17's: the edit set), offline"
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s3, $(find "$M2" -type f | wc -l | tr -d ' ') files · git-ignored: .m2-demo $(git -C "$GITD" check-ignore -q "c10-unit17/.m2-demo/x" && echo yes || echo no) · .harness $(git -C "$GITD" check-ignore -q "c10-unit17/.harness/run/a/secrets/x" && echo yes || echo no) · .r-* $(git -C "$GITD" check-ignore -q "c10-unit17/.r-build.out" && echo yes || echo no)"
  echo "before/ = HEAD:c10-unit14/after ($(git -C "$GITD" rev-parse HEAD:c10-unit14/after)) byte for byte: $(git -C "$GITD" archive HEAD c10-unit14/after > "$H/b.tar" && rm -rf "$H/bx" && mkdir -p "$H/bx" && tar -xf "$H/b.tar" -C "$H/bx" && diff -r -x target before "$H/bx/c10-unit14/after" > /dev/null && echo yes || echo no)"; rm -rf "$H/bx" "$H/b.tar"
  echo "after/ = the working c10-tiffinbox byte for byte: $(diff -r -x target after "$ANCHOR" > /dev/null && echo yes || echo no)"
  local dd; dd=$(diff -ruN -x target before after)
  echo "before -> after (diff -ruN): $(printf '%s\n' "$dd" | $G -c '^diff ') files · +$(printf '%s\n' "$dd" | $G -c '^+[^+]') / -$(printf '%s\n' "$dd" | $G -c '^-[^-]') lines: $(printf '%s\n' "$dd" | $G '^diff ' | awk '{print $NF}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "the starter in after/'s tiffinbox-web/pom.xml: $($G -c '<artifactId>spring-boot-starter-session-data-redis</artifactId>' after/tiffinbox-web/pom.xml) (before/: $($G -c 'spring-boot-starter-session-data-redis' before/tiffinbox-web/pom.xml))"
  echo "application.yaml's exclusion list: before/ $(awk '/^  autoconfigure:/{f=1} f&&/^ +- org\./{n++} /^  [a-z]/&&!/autoconfigure/{f=0} END{print n}' before/$RES/application.yaml) names · after/ $(awk '/^  autoconfigure:/{f=1} f&&/^ +- org\./{n++} /^  [a-z]/&&!/autoconfigure/{f=0} END{print n}' after/$RES/application.yaml) names, the new one: $($G -oE 'org\.springframework\.boot\.session\.[A-Za-z.]+' after/$RES/application.yaml)"
  echo "application-redis-session.yaml: $($G -cE '^ +- org\.' after/$RES/application-redis-session.yaml) names, SessionDataRedisAutoConfiguration among them $($G -cE '^ +- .*SessionDataRedisAutoConfiguration' after/$RES/application-redis-session.yaml); the ten = the default run's first ten: $(diff <($G -E '^ +- org\.' after/$RES/application-redis-session.yaml) <($G -E '^ +- org\.' after/$RES/application.yaml | head -10) > /dev/null && echo yes || echo no) · management.health.redis.enabled: $(sed -n '/^management:/,$p' after/$RES/application-redis-session.yaml | $G -oE 'enabled: [a-z]+')"
  echo "application-dev.yaml unchanged (the dev profile is not edited): $(cmp -s before/$RES/application-dev.yaml after/$RES/application-dev.yaml && echo yes || echo no)"
  echo "a probe switch in after/ (ProbeS3 or probe.<switch>): $(cat $(find after -name '*.java' -o -name '*.yaml' | $G -v /target/) | $G -cE 'ProbeS3|probe\.(fixation|max-sessions|prevents-login|url-rewriting|allow-semicolon|publisher|policy|registry)') · the reader in after/ (Read17): $(find after -name 'Read17*' | wc -l | tr -d ' ')"
  rm -rf "$H/trees"; mkdir -p "$H/trees"; cp -R after/ "$H/trees/after"; cp -R before/ "$H/trees/before"; cp -R after/ "$H/trees/plant"; rm -rf "$H"/trees/*/target "$H"/trees/*/*/target
  cp before/$RES/application.yaml "$H/trees/plant/$RES/application.yaml"
  local rc; gwait "after/'s build" > /dev/null; mb after "$H/build-after.log" clean package; rc=$?
  echo "after/ build (mvn -o clean package, its tests run): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-after.log") · tests per module: $(tests "$H/build-after.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-after.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "after build"
  gwait "before/'s build" > /dev/null; mb before "$H/build-before.log" clean package -DskipTests; rc=$?
  echo "before/ build (mvn -o clean package -DskipTests): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-before.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-before.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "before build"
  rm -rf "$H/x"; mkdir -p "$H/x/reader"
  java -Djarmode=tools -jar "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$XA" > /dev/null || die "extract"
  java -Djarmode=tools -jar "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$XB" > /dev/null || die "extract"
  javac -nowarn -proc:none -d "$RD" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/Read17.java > "$H/javac.log" 2>&1 || die "Read17 does not compile"
  echo "the reader (harness/Read17.java) compiled beside the jar: $(find "$RD" -name '*.class' | wc -l | tr -d ' ') class"
  echo "BOOT-INF/lib: before/ $(ls "$XB/lib" | wc -l | tr -d ' ') jars → after/ $(ls "$XA/lib" | wc -l | tr -d ' ') · joined: $(comm -13 <(ls "$XB/lib") <(ls "$XA/lib") | paste -sd' ' -) · left: $(comm -23 <(ls "$XB/lib") <(ls "$XA/lib") | wc -l | tr -d ' ')"; }

# ---- plant: the starter WITHOUT the exclusion (before/'s application.yaml on after/), the suite counts it (S10.41) ------------------
capture_plant() {
  echo "PLANT — after/ with before/'s application.yaml (the starter on the class path, NO exclusion), on a scratch copy under .harness/"
  echo "the plant tree's exclusion list: $(awk '/^  autoconfigure:/{f=1} f&&/^ +- org\./{n++} /^  [a-z]/&&!/autoconfigure/{f=0} END{print n}' $H/trees/plant/$RES/application.yaml) names, SessionDataRedisAutoConfiguration $($G -cE '^ +- .*SessionDataRedisAutoConfiguration' $H/trees/plant/$RES/application.yaml)"
  local rc; gwait "the plant's suite" > /dev/null; mb plant "$H/plant.log" clean package -Dmaven.test.failure.ignore=true; rc=$?
  echo "the plant (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading $($G -c 'Downloading from' "$H/plant.log") · tests per module: $(tests "$H/plant.log")"
  python3 -I -B - "$H/trees/plant/tiffinbox-web/target/surefire-reports" <<'EOF'
import glob, os, re, sys
red = []
total = 0
for f in sorted(glob.glob(os.path.join(sys.argv[1], "TEST-*.xml"))):
    t = open(f, encoding="utf-8").read()
    for m in re.finditer(r'<testcase name="([^"]+)" classname="([^"]+)"[^>]*?(/>|>(.*?)</testcase>)', t, re.S):
        total += 1
        if m.group(4) and re.search(r"<(failure|error)\b", m.group(4)):
            red.append((m.group(2).split(".")[-1], m.group(1)))
cls = {}
for c, _ in red:
    cls[c] = cls.get(c, 0) + 1
print("red tests (from the surefire reports): %d of %d · by class: %s" % (len(red), total, " ".join("%s×%d" % (k, v) for k, v in sorted(cls.items()))))
EOF
  echo "the cause named in the plant's reports: RedisConnectionFailureException in $($G -l 'RedisConnectionFailureException' $H/trees/plant/tiffinbox-web/target/surefire-reports/TEST-*.xml 2>/dev/null | wc -l | tr -d ' ') of $(ls $H/trees/plant/tiffinbox-web/target/surefire-reports/TEST-*.xml | wc -l | tr -d ' ') test classes' reports"
  echo "control — after/'s own suite in this run (the build capture's log): tests per module: $(tests "$H/build-after.log")"
  rm -rf "$XP"; java -Djarmode=tools -jar "$H/trees/plant/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$XP" > /dev/null || die "extract plant"; }

P1=21560; P2=21566; PB=21564; PR=21562
RS="--spring.profiles.active=redis-session --spring.data.redis.url=redis://127.0.0.1:$PR"
redis_count() { $G -cE 'RedisConnectionFailureException' "$1"; }
health() { local b; b=$($CURL -q -s -m 5 -w ' %{http_code}' http://127.0.0.1:$1/actuator/health); echo "$(echo "$b" | awk '{print $NF}') $(echo "$b" | $G -oE '^\{"(groups|status)[^}]*' | $G -oE '"status":"[A-Z]+"' | head -1)"; }

# ---- nostore: the plant's jar, no Redis anywhere: does the start stop, what does the sign-in answer, what does health say ------------
capture_nostore() { gwait "nostore" > /dev/null
  echo "NOSTORE — the plant's jar (the starter, no exclusion), the default run (no profile), no Redis anywhere"
  echo "listeners on 6379 on this Mac: $(listeners 6379) · on 21562: $(listeners $PR)"
  tb nostore $P1 "$XP"; mkdir -p $H/run/form/secrets; local J=$H/run/nostore/secrets/jar
  echo "the start: Started line present $($G -cE 'Started TiffinBox(App|Server) in' $H/run/nostore/jvm.log) · readiness 200"
  echo "sign-in as Asha: $(login nostore Asha $J $P1) · cookies in the jar: $(cookies $J)"
  echo "health: $(health $P1)"
  sleep 0.3
  echo "log lines naming RedisConnectionFailureException: $(redis_count $H/run/nostore/jvm.log) · 'Unable to connect to Redis': $($G -c 'Unable to connect to Redis' $H/run/nostore/jvm.log)"
  echo "the first such line: $($G -m1 -oE 'RedisConnectionFailureException: [^;]{0,60}' $H/run/nostore/jvm.log | sed -E 's/127\.0\.0\.1:[0-9]+/<host:port>/; s/localhost\/<unresolved>:[0-9]+/<host:port>/')"
  echo "connects to 6379 counted: UNMEASURED (no check here can count them; never voiced)"
  termstop nostore $P1; }

# ---- exclude: after/'s jar, the default run: Tomcat's sessions, no Redis (S10.85) ----------------------------------------------------
capture_exclude() { gwait "exclude" > /dev/null
  echo "EXCLUDE — after/'s jar (the starter + the eleventh exclusion name), the default run (no profile), no Redis anywhere"
  tb exclude $P1 "$XA"; mkdir -p $H/run/form/secrets; local J=$H/run/exclude/secrets/jar
  echo "sign-in as Asha: $(login exclude Asha $J $P1) · cookies in the jar: $(cookies $J) · the sign-in's Set-Cookie: $(setcookie $H/run/form/h)"
  echo "whoami (the server's end): $(who $J $P1)"
  echo "the client's JSESSIONID md5 = the server's md5 of its session id: $([ "$(m5 "$(ckv $J JSESSIONID)")" = "$(cut -c1-12 $H/run/form/sm)" ] && echo yes || echo no)"
  echo "health: $(health $P1)"
  echo "log lines naming RedisConnectionFailureException: $(redis_count $H/run/exclude/jvm.log) · SessionRepositoryFilter: $($G -c SessionRepositoryFilter $H/run/exclude/jvm.log)"
  termstop exclude $P1; }

# ---- twojvms + bytes: the profile redis-session, two JVMs on one Redis (S10.81), the store read by redis-cli (S10.84) --------------
redis_up() { gwait "the Redis container" > /dev/null
  echo "volumes before: $(docker -H "$DOCKER_HOST" volume ls -q | wc -l | tr -d ' ') · images: $(docker -H "$DOCKER_HOST" images -q | wc -l | tr -d ' ')"
  docker -H "$DOCKER_HOST" run -d --name c10u17-redis --pull never -p 127.0.0.1:$PR:6379 $REDIS_IMG > /dev/null || die "redis start"
  local i; for i in $(seq 1 50); do [ "$($RC PING 2>/dev/null)" = PONG ] && break; sleep 0.2; done
  echo "c10u17-redis ($(echo $REDIS_IMG | cut -c1-20)…, --pull never) on 127.0.0.1:$PR: $($RC PING) · Redis $($RC INFO server | tr -d '\r' | $G -oE '^redis_version:.*' | cut -d: -f2) · bound on 6379 on this Mac: $(listeners 6379)"; }
redis_down() { OWNP=""; docker -H "$DOCKER_HOST" rm -fv c10u17-redis > /dev/null; echo "c10u17-redis removed (rm -fv) · containers c10u17-*: $(docker -H "$DOCKER_HOST" ps -a --format '{{.Names}}' | $G -c '^c10u17-') · volumes after: $(docker -H "$DOCKER_HOST" volume ls -q | wc -l | tr -d ' ') · images: $(docker -H "$DOCKER_HOST" images -q | wc -l | tr -d ' ')"; }
capture_twojvms() { local B=$H/out/bytes-raw.txt
  echo "TWOJVMS — after/'s jar twice, $RS (the shipped profile; Redis by URL), one Redis, curl plays the browser with one cookie jar"
  redis_up; OWNC=c10u17-redis; OWNP=$PR; $RC FLUSHALL > /dev/null
  local nke0; nke0=$($RC CONFIG GET notify-keyspace-events | tail -1)
  gwait "JVM 1" > /dev/null; tb J1 $P1 "$XA" $RS; OWNP="$PR|$P1"; gwait "JVM 2" > /dev/null
  USERSFROM=$H/run/J1/secrets/tiffinbox/users tb J2 $P2 "$XA" $RS; OWNP=$PR
  echo "JVM 1 on $P1 and JVM 2 on $P2, the same users' passwords · keys in Redis before any request: $($RC DBSIZE)"
  mkdir -p $H/run/form/secrets; local J=$H/run/J1/secrets/jar
  echo "Asha signs in on JVM 1: $(login J1 Asha $J $P1) · cookies in the jar: $(cookies $J) · the sign-in's Set-Cookie: $(setcookie $H/run/form/h)"
  echo "JVM 1 whoami (the jar): $(who $J $P1)"; local s1; s1=$(cat $H/run/form/sm)
  echo "JVM 2 whoami (the same jar): $(who $J $P2)"; local s2; s2=$(cat $H/run/form/sm)
  echo "the same session md5 at both JVMs: $([ -n "$s1" ] && [ "$s1" = "$s2" ] && echo yes || echo no)"
  local v dec; v=$(ckv $J SESSION); remember "$v"; dec=$(printf '%s' "$v" | base64 -d 2>/dev/null); remember "$dec"
  echo "the SESSION cookie: value $(printf '%s' "$v" | wc -c | tr -d ' ') characters; base64 → a $(printf '%s' "$dec" | wc -c | tr -d ' ')-character string shaped $(printf '%s' "$dec" | sed -E 's/[0-9a-f]/h/g') · its md5 = JVM 1's session md5: $([ "$(m5 "$dec")" = "$(echo $s1 | cut -c1-12)" ] && echo yes || echo no)"
  local key=spring:session:sessions:$dec
  echo "the Redis key named by the cookie's decoded id exists: $([ "$($RC EXISTS $key)" = 1 ] && echo yes || echo no) · session hashes in Redis: $($RC --scan --pattern 'spring:session:sessions:*' | $G -vc ':expires:')"
  { echo "BYTES — redis-cli inside c10u17-redis right after the two whoami requests (ids masked: <session>); the session Asha signed in with on JVM 1"
    echo "notify-keyspace-events: before the JVMs '$nke0' · after both started '$($RC CONFIG GET notify-keyspace-events | tail -1)'"
    echo "keys by family:"; $RC --scan --pattern '*' | maskid | sort | uniq -c | sed 's/^ */   /'
    echo "the session's hash: TYPE $($RC TYPE $key) · TTL (PTTL rounded up) $(ttlup $key) s · HKEYS (sorted): $($RC HKEYS $key | sort | paste -sd' ' -)"
    hget $key maxInactiveInterval $H/run/mii.bin
    echo "maxInactiveInterval as stored: $(wc -c < $H/run/mii.bin | tr -d ' ') bytes, first bytes $(head -c 4 $H/run/mii.bin | xxd -p) (Java serialization), a java.lang.Integer: $($G -ac 'java.lang.Integer' $H/run/mii.bin), its value $(python3 -I -c 'import sys; b=open(sys.argv[1],"rb").read(); print(int.from_bytes(b[-4:],"big"))' $H/run/mii.bin)"
    hget $key sessionAttr:SPRING_SECURITY_CONTEXT $H/run/ctx.bin
    echo "sessionAttr:SPRING_SECURITY_CONTEXT: HSTRLEN $($RC HSTRLEN $key sessionAttr:SPRING_SECURITY_CONTEXT) bytes · first bytes $(head -c 4 $H/run/ctx.bin | xxd -p) (aced0005 = Java serialization)"
    echo "  class names inside (each class descriptor's length-prefixed name): $(python3 -I -c 'import re,sys; d=open(sys.argv[1],"rb").read(); n=set()
for m in re.finditer(rb"\x72(..)", d, re.S):
    k=int.from_bytes(m.group(1),"big"); s=d[m.end():m.end()+k]
    if re.fullmatch(rb"[A-Za-z_$][A-Za-z0-9_.$]*", s or b"-"): n.add(s.decode())
print(" ".join(sorted(n)))' $H/run/ctx.bin)"
    echo "  password shapes inside: '{bcrypt}' $(LC_ALL=C $G -ac '{bcrypt}' $H/run/ctx.bin) · '\$2a\$' $(LC_ALL=C $G -ac '\$2a\$' $H/run/ctx.bin) · '\$2b\$' $(LC_ALL=C $G -ac '\$2b\$' $H/run/ctx.bin) · the run's password for asha $(LC_ALL=C $G -acF "$(tr -d '\n' < $H/run/J1/secrets/tiffinbox/users/asha)" $H/run/ctx.bin) · the name Asha $(LC_ALL=C $G -aoc 'Asha' $H/run/ctx.bin) · FACTOR_PASSWORD $(LC_ALL=C $G -aoc 'FACTOR_PASSWORD' $H/run/ctx.bin) · OWNER $(LC_ALL=C $G -aoc 'OWNER' $H/run/ctx.bin)"
    echo "  the control (the same counts on a planted copy holding '{bcrypt}\$2a\$10\$' and the password): '{bcrypt}' $( (cat $H/run/ctx.bin; printf '{bcrypt}$2a$10$'; tr -d '\n' < $H/run/J1/secrets/tiffinbox/users/asha) | LC_ALL=C $G -ac '{bcrypt}') · the password $( (cat $H/run/ctx.bin; printf 'x'; tr -d '\n' < $H/run/J1/secrets/tiffinbox/users/asha) | LC_ALL=C $G -acF "$(tr -d '\n' < $H/run/J1/secrets/tiffinbox/users/asha)")"
    rm -f $H/run/ctx.bin $H/run/mii.bin; } > $B 2>&1
  echo "control: JVM 2, the same request with NO cookie: $($CH -o /dev/null -D $H/run/form/hc http://127.0.0.1:$P2/read17/whoami; echo "$(st $H/run/form/hc) → $(locn $H/run/form/hc)")"
  echo "logout on JVM 2 (the same jar): $(logout $J $P2) · the signed-in session's key in Redis: $([ "$($RC EXISTS $key)" = 1 ] && echo present || echo gone)"
  echo "JVM 1 with the old SESSION value (Cookie header): $($CURL -q --http1.1 -sS --max-time 15 -H Accept:text/html -H "Cookie: SESSION=$v" -o /dev/null -D $H/run/form/ho http://127.0.0.1:$P1/read17/whoami; echo "$(st $H/run/form/ho) → $(locn $H/run/form/ho)")"
  capture_browser > $H/out/browser-raw.txt 2>&1
  termstop J1 $P1; termstop J2 $P2; }
# ---- browser: the roadmap's "live" walk in sealed headless Chrome (S10.15): sign in on JVM 1's page, open JVM 2 in the same browser ------
capture_browser() { local CHR="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  echo "BROWSER — sealed headless Chrome on the same two JVMs ($RS): Asha signs in on JVM 1's page, then the same browser opens JVM 2"
  if [ ! -x "$CHR" ] || ! node --version > /dev/null 2>&1; then echo "the browser: Chrome or node absent - carried"; return; fi
  rm -rf "$H/chrome"; mkdir -p "$H/chrome"; chmod 700 "$H/chrome"; [ "$(listeners 21567)" = 0 ] || die "21567 bound before Chrome"
  "$CHR" --headless=new --user-data-dir="$U/$H/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=21567 about:blank > "$H/chrome/chrome.out" 2>&1 &
  local CP=$!; PIDS="$PIDS $CP"
  echo "Chrome: $("$CHR" --version | sed 's/ *$//') (headless; c10-unit09's flags - dead proxy 127.0.0.1:9, resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1, EXCLUDE localhost, --proxy-bypass-list=localhost;127.0.0.1; its own profile; DevTools on 127.0.0.1:21567)"
  node harness/cdp17.mjs 21567 http://127.0.0.1:$P1 http://127.0.0.1:$P2 $H/run/J1/secrets/tiffinbox/users/asha 2>&1 | sed -E 's/Chrome\/[0-9.]+/Chrome\/<version>/; s#http://127\.0\.0\.1:[0-9]+#<host>#g' | cut -c1-400
  local i=0; while kill -0 $CP 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill $CP 2>/dev/null; wait $CP 2>/dev/null; forget $CP
  echo "Chrome processes left from this profile: $(pgrep -f "user-data-dir=$U/$H/chrome/profile" | wc -l | tr -d ' ') · 21567 listening: $(listeners 21567)"
  rm -rf "$H/chrome"; }

# ---- cookie: Boot's session-cookie keys against both writers — Tomcat's JSESSIONID and Spring Session's SESSION (C10-4) ------------
capture_cookie() {
  echo "COOKIE — the sign-in POST's Set-Cookie (values masked), after/'s jar, the default run vs $RS, each without and with two cookie keys"
  local K="--server.servlet.session.cookie.same-site=strict --server.servlet.session.cookie.secure=true" mode keys args
  for mode in default redis-session; do args=""; [ $mode = redis-session ] && args=$RS
    for keys in none K; do gwait "cookie $mode $keys" > /dev/null; OWNC=c10u17-redis
      if [ $keys = K ]; then tb ck $P1 "$XA" $args $K; else tb ck $P1 "$XA" $args; fi; mkdir -p $H/run/form/secrets
      local J=$H/run/ck/secrets/jar; local l; l=$(login ck Asha $J $P1)
      echo "$mode · $( [ $keys = K ] && echo "$K" || echo "no cookie keys"): sign-in $l · $(setcookie $H/run/form/h)"
      [ $mode = redis-session ] && [ $keys = none ] && { local v; v=$(ckv $J SESSION); remember "$v"; echo "   the SESSION value: $(printf '%s' "$v" | wc -c | tr -d ' ') characters"; }
      [ $mode = default ] && [ $keys = none ] && { local v; v=$(ckv $J JSESSIONID); remember "$v"; echo "   the JSESSIONID value: $(printf '%s' "$v" | wc -c | tr -d ' ') characters, shaped $(printf '%s' "$v" | sed -E 's/[0-9A-F]/H/g')"; }
      termstop ck $P1 > /dev/null; done; done; }

# ---- timeout: server.servlet.session.timeout=90s read by each server (a configured value and its readings, never a measured wait) ------
capture_timeout() {
  echo "TIMEOUT — after/'s jar with --server.servlet.session.timeout=90s; each server's own reading (no wait is measured)"
  local mode args
  for mode in default redis-session; do args=""; [ $mode = redis-session ] && { args=$RS; $RC FLUSHALL > /dev/null; }; gwait "timeout $mode" > /dev/null; OWNC=c10u17-redis
    tb to $P1 "$XA" $args --server.servlet.session.timeout=90s; mkdir -p $H/run/form/secrets; local J=$H/run/to/secrets/jar
    echo "$mode · --server.servlet.session.timeout=90s: sign-in $(login to Asha $J $P1) · whoami: $(who $J $P1 | sed -E 's/ principal=Asha session-md5=[0-9a-f]+ / /')"
    if [ $mode = redis-session ]; then local sv key; sv=$(ckv $J SESSION); remember "$sv"; key=spring:session:sessions:$(printf '%s' "$sv" | base64 -d 2>/dev/null)
      hget $key maxInactiveInterval $H/run/mii.bin
      echo "   Redis: the session's TTL (PTTL rounded up) $(ttlup $key) s · its stored maxInactiveInterval $(python3 -I -c 'import sys; b=open(sys.argv[1],"rb").read(); print(int.from_bytes(b[-4:],"big"))' $H/run/mii.bin) · session hashes $($RC --scan --pattern 'spring:session:sessions:*' | $G -vc ':expires:')"; rm -f $H/run/mii.bin
      $RC FLUSHALL > /dev/null; fi
    termstop to $P1 > /dev/null; done; }

# ---- surface: S10.2 — before/ vs after/, the default run, anonymous and signed in as Asha (the default run must not move) -------------
# a body's summary: health = its status and component names (free disk space differs per start); anything else = md5 with CSRF values and
# the loopback port masked (both differ per start)
bodysum() { python3 -I -B harness/body17.py "$1" "$2"; }
surf() { local label=$1 port=$2 x=$3 out=$4; gwait "surface $label" > /dev/null; tb $label $port "$x"; mkdir -p $H/run/form/secrets
  local J=$H/run/$label/secrets/jar p b
  { for p in /login / /dashboard /revenue /v3/api-docs /actuator /actuator/health /actuator/info /read17/whoami /no-such-page; do
      b=$($CURL -q --http1.1 -sS --max-time 15 -H 'Accept: */*' -o $H/run/form/sb -D $H/run/form/hs "http://127.0.0.1:$port$p"; echo "$(st $H/run/form/hs) $(locn $H/run/form/hs)")
      echo "anonymous GET $p: $b · body $(bodysum $p $H/run/form/sb)"; done
    echo "sign-in as Asha: $(login $label Asha $J $port) · cookies: $(cookies $J)"
    for p in / /dashboard /revenue /v3/api-docs /actuator /actuator/health /actuator/info /no-such-page; do
      b=$($CURL -q --http1.1 -sS --max-time 15 -H 'Accept: */*' -b $J -c $J -o $H/run/form/sb -D $H/run/form/hs "http://127.0.0.1:$port$p"; echo "$(st $H/run/form/hs) $(locn $H/run/form/hs)")
      echo "signed in GET $p: $b · body $(bodysum $p $H/run/form/sb)"; done
    $CURL -q -sS -b $J -o $H/run/form/api http://127.0.0.1:$port/v3/api-docs
    echo "the OpenAPI document signed in: $(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(len(d.get("paths",{})), "paths ·", sum(len(v) for v in d.get("paths",{}).values()), "operations")' $H/run/form/api 2>/dev/null || echo unreadable)"
  } > "$out"; termstop $label $port > /dev/null; }
capture_surface() {
  echo "SURFACE — S10.2: before/ (21564) and after/ (21560), the default run (no profile), each in a fresh JVM: anonymous, then signed in as Asha with the password only (GETs with Accept: */*; the sign-in by the page's form)"
  surf sb $PB "$XB" $H/out/surface-before.txt; surf sa $P1 "$XA" $H/out/surface-after.txt
  # the reader is on both runs' class path, so /read17/whoami is the harness's on both sides
  echo "before/: $(md5 -q $H/out/surface-before.txt | cut -c1-12) ($(wc -l < $H/out/surface-before.txt | tr -d ' ') lines) · after/: $(md5 -q $H/out/surface-after.txt | cut -c1-12) · lines different: $(diff $H/out/surface-before.txt $H/out/surface-after.txt | $G -c '^[<>]')"
  diff $H/out/surface-before.txt $H/out/surface-after.txt | $G '^[<>]' | sed 's/^/   moved: /'
  echo "the surface, as after/ answers it:"; sed 's/^/   /' $H/out/surface-after.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "EXERCISE — the line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "broken vs solution: $(diff exercise/exercise17.yaml exercise/solution/exercise17.yaml | $G -c '^[<>]') lines different · refused vs broken: $(diff exercise/exercise17.yaml exercise/refused/exercise17.yaml | $G -c '^[<>]') lines different"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "the exercise" > /dev/null
      echo "-- $sh exercise/check.sh <after's jar> 21568 <run> $v"; $sh exercise/check.sh "$XA" 21568 "$H/ex" $v 2>&1; echo "   exit $?"; rm -rf "$H/ex"; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""; LASTP=0; LASTK=0
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask17.py out "$TOOLS" < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  local pids keys; pids=$(tail -n +$((LASTP+1)) "$H/run/pids-seen" | paste -sd, -); LASTP=$(wc -l < "$H/run/pids-seen" | tr -d ' ')
  keys=$(tail -n +$((LASTK+1)) "$H/run/keys-seen" | head -1); LASTK=$(wc -l < "$H/run/keys-seen" | tr -d ' ')
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · ${BASH_VERSION:-?} · JVM PIDs ${pids:-none} · sha256 prefix of this capture's first remember-me key: ${keys:-none}"
    "$PYV" -I -B harness/mask17.py run "$TOOLS" < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  python3 -I -B harness/chk17.py check "$n" "$H/out/$n.m" || die "chk17 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XA" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "${C17_REUSE:-}" = 1 ] && [ -d "$XA" ] && [ -d "$XP" ] && [ -f $H/out/build-raw.txt ]; then echo "(trial only: C17_REUSE=1, the last build reused - never a run of record)"; else
  capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }
  capture_plant > $H/out/plant-raw.txt 2>&1 || { cat $H/out/plant-raw.txt; die "plant"; }; fi
cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt; pub plant $H/out/plant-raw.txt
capture_nostore > $H/out/nostore-raw.txt 2>&1 || { cat $H/out/nostore-raw.txt; die "nostore"; }; pub nostore $H/out/nostore-raw.txt
capture_exclude > $H/out/exclude-raw.txt 2>&1 || { cat $H/out/exclude-raw.txt; die "exclude"; }; pub exclude $H/out/exclude-raw.txt
{ capture_twojvms; capture_cookie > $H/out/cookie-raw.txt 2>&1; capture_timeout > $H/out/timeout-raw.txt 2>&1; redis_down; } > $H/out/twojvms-raw.txt 2>&1 || { cat $H/out/twojvms-raw.txt; die "twojvms"; }
OWNC=""
pub twojvms $H/out/twojvms-raw.txt; pub bytes $H/out/bytes-raw.txt; pub browser $H/out/browser-raw.txt; pub cookie $H/out/cookie-raw.txt; pub timeout $H/out/timeout-raw.txt
capture_surface > $H/out/surface-raw.txt 2>&1 || { cat $H/out/surface-raw.txt; die "surface"; }; pub surface $H/out/surface-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "NUMBERS — every number the script may say, derived from this run's captures by harness/chk17.py numbers (never typed)"
  python3 -I -B harness/chk17.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk17's checks, each run on a planted copy of its capture (each must turn red):"; python3 -I -B harness/chk17.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk17.py plantself $H/out/plants.m || die "the plants check's own plant passed"
# the secrets scan over the unit's files and every capture about to be published, with this run's values still on disk (S10.6 / S10.78)
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -path ./.m2-demo -prune -o -name target -prune -o -path ./harness/scan17.py -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
( cd "$U" && find after/tiffinbox-web/src/main/resources after/tiffinbox-web/pom.xml -type f ) | sed "s#^#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$H/out/$n.m" >> $SCANLIST; echo "$H/out/$n.run" >> $SCANLIST; done
"$PYV" -I -B harness/scan17.py "$BUILDERS/secrets10v4.py" "$TOOLS" "$H/run" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
cat $H/scan.txt; [ $src = 0 ] || die "the secrets scan refused (or a plant did not hit)"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(git -C "$GITD" rev-parse HEAD:c10-unit14/after)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
