#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 08 "UserDetailsService and a Real User Table" — the receipts. An anchor change (BLUE C10-S2's
# seven files): V8 app_user (Asha OWNER + the four seeded customers, NO hash committed), AppUserEntity + AppUserRepository (JPA), and in
# TiffinBoxSecurity the in-memory manager replaced by TiffinBoxUsers (UserDetailsService AND UserDetailsPasswordService), a delegating
# PasswordEncoder bean and the runner that stores {bcrypt} of a config-tree file into a row with no hash; UsersTableTest (6); the two ITs'
# Flyway history pins. The second client on H2, the two row edits and the statement inspector are the HARNESS's (harness/src/c10u08/U08Ctx.java).
#   ./receipts.sh            every capture, each checked by harness/chk08.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 08 = 21470-21479): 21470 after/ · 21471 PostgreSQL (c10u08-pg) · 21472 after/ again (the API surface's second start,
# R.597) · 21476 before/ · 21478 the exercise · 21479 never bound; the anchor's ITs 21890-21894 during `verify` only. Maven offline (-o)
# against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s2 (git-ignored). One container by name,
# c10u08-pg (PostgreSQL 18.6 by digest, --pull never, removed with its volume); Testcontainers names its own during `verify`. Every
# TiffinBox runs under env -i.
# Credentials: per JVM the shutdown token and Asha's and Ravi's passwords generated into its config tree (secrets/tiffinbox/..., 600) - the
# FIRST password of their rows, stored {bcrypt} at start; a password for each name with no file generated for the attempt (600);
# PostgreSQL's password generated into a 600 file and handed by --env-file and the config tree; the CSRF token read off /login's hidden
# field into a 600 file — each handed to curl on standard input or from a 600 file, never on a command line; a password column printed by
# its SHAPE only; every capture masked (harness/gate08.py = gate v4's masks + the run's own values) and scanned by gate v4 (unit 08: no demo
# value) before it is published; secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
PGIMG=postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873; PGC=c10u08-pg
PIDS=""; OWNPG=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  [ -n "$OWNPG" ] && dk rm -fv $OWNPG >/dev/null 2>&1
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/*/generated "$H"/run/ex* "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, containers, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask08() { python3 -I -B harness/gate08.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib08.sh || die "harness/lib08.sh"

echo "== c10-unit08 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
sf() { python3 -I -B harness/chk08.py surefire "$H/trees/$1"; }
SECF=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java; MIG=tiffinbox-core/src/main/resources/db/migration
sha() { md5 -q "$1" 2>/dev/null || echo absent; }

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit08/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit08/.harness/run/x/secrets/tiffinbox/users/asha" && echo yes || echo no) · c10-tiffinbox/secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/users/asha" && echo yes || echo no)"
  echo "== the trees (harness/tree08.py)"; python3 -I -B harness/tree08.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree08.py hash before) · ../c10-unit06/after: $(python3 -I -B harness/tree08.py hash ../c10-unit06/after)"
  echo "after/: $(python3 -I -B harness/tree08.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree08.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree08.py diffstat before after
  python3 -I -B harness/tree08.py csrfgrep after
  echo "== S10.5: no password and no hash committed (harness/tree08.py hashgrep = git grep's file list, tracked + untracked, a stored-password VALUE)"
  python3 -I -B harness/tree08.py hashgrep ../c10-tiffinbox
  echo "   the positive control on a real tree: $(python3 -I -B harness/tree08.py hashgrep ../c10-unit07 | tail -1) (unit 07 shows its labelled demo hash)"
  echo "   V8: rows inserted $($G -c '^INSERT INTO app_user' after/$MIG/V8__app_user.sql) statements · password_hash in an INSERT column list $($G -c '^INSERT INTO app_user ([^)]*password_hash' after/$MIG/V8__app_user.sql) · last migration $(ls after/$MIG | sort -V | tail -1)"
  echo "== the users before / after (the AMENDMENT's ruling)"
  echo "   InMemoryUserDetailsManager in src/main: before $($G -rl 'InMemoryUserDetailsManager' before/tiffinbox-web/src/main | wc -l | tr -d ' ') file(s) · after $($G -rl 'InMemoryUserDetailsManager' after/tiffinbox-web/src/main after/tiffinbox-core/src/main | wc -l | tr -d ' ') · the table's service implements UserDetailsService and UserDetailsPasswordService: $($G -c 'implements UserDetailsService, org.springframework.security.core.userdetails.UserDetailsPasswordService' after/$SECF) · a @Bean returning an AuthenticationProvider in src/main: $($G -rlE '^\s*(public\s+)?[A-Za-z.]*AuthenticationProvider [a-zA-Z]+\(' after/tiffinbox-web/src/main | wc -l | tr -d ' ')"
  echo "   the config tree: application.yaml's import line before = after: $([ "$($G -h 'configtree:' before/tiffinbox-web/src/main/resources/application.yaml)" = "$($G -h 'configtree:' after/tiffinbox-web/src/main/resources/application.yaml)" ] && echo yes || echo no) · the runner reads tiffinbox.users.<lower-case name>: $($G -c 'env.getProperty("tiffinbox.users." + u.getUsername().toLowerCase(java.util.Locale.ROOT))' after/$SECF) · TestUsers.java before = after: $([ "$(sha before/tiffinbox-web/src/test/java/com/tiffinbox/web/TestUsers.java)" = "$(sha after/tiffinbox-web/src/test/java/com/tiffinbox/web/TestUsers.java)" ] && echo yes || echo no) · SignedIn.java before = after: $([ "$(sha before/tiffinbox-web/src/test/java/com/tiffinbox/web/SignedIn.java)" = "$(sha after/tiffinbox-web/src/test/java/com/tiffinbox/web/SignedIn.java)" ] && echo yes || echo no)"
  echo "   the receipts that name ../c10-tiffinbox (units 01-07): $(for f in ../c10-unit0[1-7]/receipts.sh; do $G -l 'c10-tiffinbox' $f; done | wc -l | tr -d ' ') files · lines that BUILD or START from it (mvn / java -jar / cp of it): $(for f in ../c10-unit0[1-7]/receipts.sh; do $G -E 'c10-tiffinbox' $f | $G -E 'mb |mvn |java -jar|cp -R[^|]*c10-tiffinbox|trees/c10-tiffinbox' ; done | wc -l | tr -d ' ') · each builds and starts its own after/ (an identity line compares a hash with ../c10-tiffinbox)"
  echo "   the exercise's files: broken = P3's TiffinBoxSecurity.java $([ "$(python3 -I -B harness/tree08.py sec broken after | md5 -q)" = "$(sha exercise/TiffinBoxSecurity.java)" ] && echo yes || echo no) · solution = after/'s $([ "$(sha after/$SECF)" = "$(sha exercise/solution/TiffinBoxSecurity.java)" ] && echo yes || echo no) · refused/ = the broken file $([ "$(sha exercise/TiffinBoxSecurity.java)" = "$(sha exercise/refused/TiffinBoxSecurity.java)" ] && echo yes || echo no) + its V8 generator"
  echo "the committed OpenAPI document: md5 before = after: $([ "$(sha before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(sha after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in before after P1 P2 P3; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"
    echo "   UsersTableTest: $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.UsersTableTest.txt 2>/dev/null || echo absent)"
    python3 -I -B harness/chk08.py tests-of $H/trees/$t UsersTableTest; done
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
  echo "   Flyway in the ITs (PostgreSQL 18.6 by Testcontainers): $($G -hoE 'IT flyway_schema_history: [0-9]+ rows' "$H/build-verify.log" | sort -u | paste -sd' ' -) · V8 in it: $($G -hoE 'IT flyway_schema_history: .*8 app user true' "$H/build-verify.log" | wc -l | tr -d ' ') line(s) · JDBC IT: $($G -hoE 'JDBC IT flyway_schema_history: rows [0-9]+' "$H/build-verify.log" | sort -u | paste -sd' ' -)"
  echo "   after: listeners 21890-21894 $(for p in 21890 21891 21892 21893 21894; do listeners $p; done | paste -sd+ - | bc) · Testcontainers left $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"
}

# ---- the JVM captures ------------------------------------------------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u08/U08Ctx.java 2>&1 | head -5
  [ -f "$HB/c10u08/U08Ctx.class" ] || die "the harness class did not compile"
  echo "  the harness compiled: U08Ctx (md5 $(md5 -q harness/src/c10u08/U08Ctx.java)), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; PWF=$H/run/$1/secrets/generated; JAR=$H/run/$1/secrets/jar; UDIR=$H/run/$1/secrets/tiffinbox/users; TRY=$H/run/$1/secrets/try; }
SRC8=--spring.main.sources=c10u08.U08Ctx
INSP='--spring.jpa.properties.hibernate.session_factory.statement_inspector=c10u08.U08Ctx$Insp'
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u08-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
# rc WHO LAB PORT curl-args: one request through WHO's .curlrc (a subshell: CURL_HOME never in the receipt's shell); prints "status body"
rc() { local who=$1 lab=$2 port=$3; shift 3; as_rc $who $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; $CURL -sS --max-time 10 -o $H/tmp/rc.b -w '%{http_code}' "$@"; echo " $(head -c 300 $H/tmp/rc.b)" ); }
# lines WHO LAB PORT PATH: a JSON list route of the harness, one item per line
jl() { local who=$1 lab=$2 port=$3 p=$4; as_rc $who $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; $CURL -sS --max-time 10 "http://127.0.0.1:$port$p" ) | python3 -I -c 'import json,sys
d=json.load(sys.stdin)
[print(x) for x in d] if isinstance(d, list) else print("NOT A LIST", str(d)[:120])'; }
st() { local r; r=$(rc "$@"); echo "${r%% *}"; }
psqlq() { dk exec $PGC psql -U tiffinbox -d tiffinbox -tAc "$1"; }
PGSHAPE="case when u.password_hash is null then 'NULL' when u.password_hash ~ '^\{bcrypt\}\\\$2[aby]\\\$[0-9]{2}\\\$[./A-Za-z0-9]{53}\$' then substr(u.password_hash, 1, 15) || '<' || (length(u.password_hash) - 15) || '> (' || length(u.password_hash) || ')' else '<other shape, length ' || length(u.password_hash) || '>' end"
rows() { local db=$1 who=$2 lab=$3 port=$4
  if [ "$db" = H2 ]; then jl $who $lab $port /probe/users
  else psqlq "select u.username || ' ' || u.authority || ' enabled=' || u.enabled::text || ' customer=' || coalesce(c.name, '-') || ' ' || $PGSHAPE from app_user u left join customer c on c.id = u.customer_id order by u.username"; fi; }
hist() { if [ "$1" = H2 ]; then jl Asha $2 $3 /probe/history; else psqlq "select version || ' ' || description || ' ' || success::text from flyway_schema_history where version is not null order by installed_rank"; fi; }
markers() { if [ "$1" = H2 ]; then local r; r=$(rc Asha $2 $3 "http://127.0.0.1:$3/probe/history-markers"); echo "${r#* }"; else psqlq "select count(*) from flyway_schema_history where version is null"; fi; }
cols() { if [ "$1" = H2 ]; then jl Asha $2 $3 /probe/columns; else psqlq "select lower(column_name) || ' ' || lower(data_type) || coalesce('(' || character_maximum_length || ')', '') || ' ' || is_nullable from information_schema.columns where table_name = 'app_user' order by ordinal_position"; fi; }
cnt() { if [ "$1" = H2 ]; then local r; r=$(rc Asha $2 $3 "http://127.0.0.1:$3/probe/count?name=$4"); echo "${r#* }"; else psqlq "select count(*) from app_user where username = '$4'"; fi; }
audit() { if [ "$1" = H2 ]; then jl Asha $2 $3 /probe/audit | $G '^Uma '; else psqlq "select name || ' ' || meals_per_day || ' ' || coalesce(created_by, 'NULL') || '/' || coalesce(updated_by, 'NULL') from customer where name = 'Uma'"; fi; }
ev() { jl Asha $1 $2 /probe/events | python3 -I -c 'import sys
o = []
for x in (l.strip() for l in sys.stdin):
    if not x: continue
    if o and o[-1][0] == x: o[-1][1] += 1
    else: o.append([x, 1])
print(" · ".join(a + (" x" + str(n) if n > 1 else "") for a, n in o))'; }

# every beat Unit 08 lists, on one database (the harness's routes; the rows by the second client: H2 = U08Ctx's JdbcTemplate, PostgreSQL = psql)
beats() { local db=$1 lab=$2 port=$3; local BB=http://127.0.0.1:$port w
  setjv $lab
  echo "[$db] started: $($G -c 'Started TiffinBox' $JV) · $($G -oE 'Successfully applied [0-9]+ migrations to schema "[^"]+", now at version v[0-9]+' $JV) · the generated-password line $($G -c 'Using generated security password' $JV) · the statement inspector flag on the cmd: $($G -c 'statement_inspector=c10u08.U08Ctx' $H/run/$lab/cmd)"
  echo "[$db] flyway_schema_history, the versioned rows:"; hist $db $lab $port | sed "s/^/   [$db] history: /"
  echo "   [$db] history-marker rows (version NULL, Flyway's own bookkeeping): $(markers $db $lab $port)"
  echo "[$db] app_user's columns:"; cols $db $lab $port | sed "s/^/   [$db] column: /"
  echo "[$db] the rows after the start (the runner stored a hash where a config-tree file exists):"; rows $db Asha $lab $port | sed "s/^/   [$db] row: /"
  ev $lab $port > /dev/null
  echo "[$db] who can sign in (Basic, GET /revenue = OWNER only; GET /api/v1/customers/Ravi = anyone signed in):"
  for w in Asha Ravi Meera Sunil Priya; do echo "   [$db] $w GET /revenue -> $(st $w $lab $port $BB/revenue) · GET /api/v1/customers/Ravi -> $(st $w $lab $port $BB/api/v1/customers/Ravi)"; done
  echo "[$db] the events of those ten requests (the harness's listener): $(ev $lab $port)"
  echo "[$db] the name's case: asha (Asha's own password) GET /revenue -> $(st asha $lab $port $BB/revenue) · ASHA -> $(st ASHA $lab $port $BB/revenue) · the events: $(ev $lab $port)"
  echo "   [$db] rows named 'asha' $(cnt $db $lab $port asha) · named 'Asha' $(cnt $db $lab $port Asha)"
  local r; r=$(rc Asha $lab $port -X POST $BB/probe/stmts/reset); echo "[$db] statements per sign-in: reset -> ${r}"
  echo "   [$db] Asha GET /revenue -> $(st Asha $lab $port $BB/revenue) · Asha GET /revenue -> $(st Asha $lab $port $BB/revenue)"
  r=$(rc Asha $lab $port $BB/probe/stmts); echo "   [$db] Asha GET /probe/stmts (3 sign-ins since the reset: two GETs and this one) -> $r"
  r=$(rc Asha $lab $port -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Uma","mealsPerDay":1,"pricePerMeal":120,"mealType":"VEG"}' $BB/customers); echo "[$db] the auditor: Asha POST /customers Uma -> ${r%% *}"
  r=$(rc Ravi $lab $port -X PATCH -H 'Content-Type: application/merge-patch+json' --data-binary '{"mealsPerDay":2}' $BB/api/v1/customers/Uma); echo "   [$db] Ravi PATCH /api/v1/customers/Uma {mealsPerDay:2} -> ${r%% *} · the row (created_by/updated_by): $(audit $db $lab $port)"
  r=$(rc Asha $lab $port -X POST "$BB/probe/outdate?user=Asha"); echo "[$db] the re-store: Asha's row given a cost-4 hash of her own password (the harness) -> ${r}"
  echo "   [$db] the rows before her next sign-in (read as Ravi on H2 - not a sign-in of Asha's):"; rows $db Ravi $lab $port | $G '^Asha ' | sed "s/^/   [$db] row: /"
  echo "   [$db] Asha GET /revenue (ONE sign-in) -> $(st Asha $lab $port $BB/revenue)"
  echo "   [$db] the rows after it:"; rows $db Ravi $lab $port | $G '^Asha ' | sed "s/^/   [$db] row: /"
  ev $lab $port > /dev/null
  r=$(rc Asha $lab $port -X POST "$BB/probe/enabled?user=Ravi&value=false"); echo "[$db] enabled false: ${r}"
  echo "   [$db] Ravi GET /api/v1/customers/Ravi -> $(st Ravi $lab $port $BB/api/v1/customers/Ravi) · the events: $(ev $lab $port)"
  echo "[$db] the rows at the end:"; rows $db Asha $lab $port | sed "s/^/   [$db] row: /"; }

capture_h2() { gwait "H2"; CPX=$HB tb h2 21470 "$XA" $SRC8 "$INSP" > /dev/null; beats H2 h2 21470; termstop h2 21470 > /dev/null; }

capture_pg() { local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  gwait "the PostgreSQL container" > /dev/null; mkdir -p $H/run/pg/secrets; chmod 700 $H/run/pg/secrets
  (umask 077; openssl rand -hex 16 > $H/run/pg/secrets/password; printf 'POSTGRES_PASSWORD=%s\n' "$(cat $H/run/pg/secrets/password)" > $H/run/pg/secrets/env)
  dk run -d --pull never --name $PGC -p 127.0.0.1:21471:5432 --env-file $H/run/pg/secrets/env -e POSTGRES_DB=tiffinbox -e POSTGRES_USER=tiffinbox $PGIMG > /dev/null || die "c10u08-pg"
  OWNPG=$PGC; OWNPORT=21471
  local i=0; until dk exec $PGC pg_isready -U tiffinbox -h 127.0.0.1 > /dev/null 2>&1; do i=$((i+1)); [ $i -lt 120 ] || die "c10u08-pg not ready"; sleep 0.5; done; sleep 1
  echo "c10u08-pg: $(psqlq 'select version()' | cut -d' ' -f1-2) · image present, --pull never, by digest ($(dk image inspect $PGIMG --format '{{index .RepoTags 0}}')) · the password: generated, 600, by --env-file · $(dk port $PGC 5432 | sed 's/^/5432\/tcp -> /')"
  local PGURL="--tiffinbox.jdbc-url=jdbc:postgresql://127.0.0.1:21471/tiffinbox?user=tiffinbox"
  gwait "PostgreSQL start 1" > /dev/null; TBPW=$H/run/pg/secrets/password CPX=$HB tb pg1 21470 "$XA" $SRC8 "$INSP" "$PGURL" > /dev/null
  beats PostgreSQL pg1 21470; termstop pg1 21470 > /dev/null
  local a1; a1=$(psqlq "select md5(password_hash) from app_user where username = 'Asha'")
  echo "THE SECOND START on the same database (new files in a new config tree - the runner reads a file only for a row with no hash):"
  gwait "PostgreSQL start 2" > /dev/null; TBPW=$H/run/pg/secrets/password CPX=$HB tb pg2 21470 "$XA" $SRC8 "$PGURL" > /dev/null; setjv pg2
  echo "   [PostgreSQL] started: $($G -c 'Started TiffinBox' $JV) · Flyway: $($G -oE 'Schema "[^"]+" is up to date\. No migration necessary\.' $JV) · migrations applied by this start $($G -c 'Successfully applied' $JV)"
  echo "   [PostgreSQL] Asha with the second start's file GET /revenue -> $(st Asha pg2 21470 http://127.0.0.1:21470/revenue) · Asha's stored hash unchanged by the start and the attempt (compared by md5 in the shell, never printed): $([ "$(psqlq "select md5(password_hash) from app_user where username = 'Asha'")" = "$a1" ] && echo yes || echo no)"
  termstop pg2 21470 > /dev/null
  local ddl; ddl=$(cd "$XA/lib" && ls spring-security-core-*.jar)
  echo "JdbcUserDetailsManager's users.ddl ($ddl, $(unzip -p "$XA/lib/$ddl" org/springframework/security/core/userdetails/jdbc/users.ddl | $G -c .) lines) on PostgreSQL 18.6: $(unzip -p "$XA/lib/$ddl" org/springframework/security/core/userdetails/jdbc/users.ddl | dk exec -i $PGC psql -U tiffinbox -d tiffinbox -v ON_ERROR_STOP=1 2>&1 | $G -m1 '^ERROR\|^psql' | sed -E 's/^psql:<stdin>:[0-9]+: //')"
  dk rm -fv $PGC > /dev/null; OWNPG=""; OWNPORT=""
  echo "c10u08-pg removed with its volume · containers c10u08-* left $(dk ps -aq --filter name=c10u08- | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab" > /dev/null; tb $lab $port "$x" > /dev/null; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u08-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }
surf1() { local kind=$1 lab=$2 port=$3 x=$4 out=$5; gwait "$kind $lab" > /dev/null; tb $lab $port "$x" $EXP > /dev/null; as_rc Asha $lab $port
  case $kind in old) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf $port $out );; pages) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages $port $out );;
    api) ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf $port $out );; esac; termstop $lab $port > /dev/null; }
capture_surfaces() {
  capture_seven bsev 21476 "$XB" $H/out/seven-before.txt; capture_seven asev 21470 "$XA" $H/out/seven-after.txt
  surf1 old bolds 21476 "$XB" $H/out/oldsurface-before.txt; surf1 pages bpages 21476 "$XB" $H/out/pages-before.txt; surf1 api bapi 21476 "$XB" $H/out/api-before.txt
  surf1 old olds 21470 "$XA" $H/out/oldsurface-after.txt; surf1 pages pages 21470 "$XA" $H/out/pages-after.txt
  surf1 api apia 21470 "$XA" $H/out/api-after-21470.txt; surf1 api apib 21472 "$XA" $H/out/api-after-21472.txt; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "exercise $v" > /dev/null; echo "-- $sh exercise/check.sh <after> 21478 <run> $v"; $sh exercise/check.sh "$XA" 21478 $H/run/ex $v 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask08 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk08.py check "$n" "$H/out/$n.m" || die "chk08 refused $n"; NAMES="$NAMES $n"; }
filt() { $G -vE '^  (guard|[a-z0-9]+ (up|stopped|exited))' "$1"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_h2 > $H/out/h2-log.txt 2>&1; filt $H/out/h2-log.txt > $H/out/h2-raw.txt; pub h2 $H/out/h2-raw.txt
capture_pg > $H/out/pg-log.txt 2>&1; filt $H/out/pg-log.txt > $H/out/pg-raw.txt
{ cat $H/out/pg-raw.txt
  echo "the beats, H2 and PostgreSQL (every [db] line but the start lines, the columns and the history lines): $(cmp -s <($G -E '^ *\[H2\] ' $H/out/h2-raw.txt | $G -vE '\] (started|column|history|history-marker rows[^:]*):' | sed 's/\[H2\] //') <($G -E '^ *\[PostgreSQL\] ' $H/out/pg-raw.txt | $G -vE '\] (started|column|history|history-marker rows[^:]*):' | $G -v 'second start' | sed 's/\[PostgreSQL\] //' | head -n $($G -E '^ *\[H2\] ' $H/out/h2-raw.txt | $G -vcE '\] (started|column|history|history-marker rows[^:]*):')) && echo EQUAL || echo DIFFERENT)"
  echo "the columns, H2 and PostgreSQL: $(cmp -s <($G -oE '\[H2\] column: .*' $H/out/h2-raw.txt | sed 's/\[H2\] //') <($G -oE '\[PostgreSQL\] column: .*' $H/out/pg-raw.txt | sed 's/\[PostgreSQL\] //') && echo EQUAL || echo DIFFERENT) · the history: $(cmp -s <($G -oE '\[H2\] history: .*' $H/out/h2-raw.txt | sed 's/\[H2\] //') <($G -oE '\[PostgreSQL\] history: .*' $H/out/pg-raw.txt | sed 's/\[PostgreSQL\] //') && echo EQUAL || echo DIFFERENT)"
} > $H/out/pg-raw2.txt; pub pg $H/out/pg-raw2.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 06's tree) and after/ (unit 08's), both signed in as Asha — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21476 $(md5 -q $H/out/api-before.txt) · after start A 21470 $(md5 -q $H/out/api-after-21470.txt) · start B 21472 $(md5 -q $H/out/api-after-21472.txt) · A and B $(cmp -s $H/out/api-after-21470.txt $H/out/api-after-21472.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21470.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21470.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants (gate v4, unit 08):"; python3 -I -B harness/gate08.py plant "$H/run"; echo "chk08's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk08.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/gate08.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree08.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree08.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
