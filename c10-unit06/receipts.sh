#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 06 "SecurityContextHolder and the Principal" — the receipts. An anchor change: V7's two
# columns created_by / updated_by, CustomerEntity's @CreatedBy (updatable = false) / @LastModifiedBy, and TiffinBoxAuditor, the one
# AuditorAware bean, reading the principal from the SecurityContextHolder (empty when anonymous). The hand-offs (@Async, the decorated
# executor, the pool of two) are the HARNESS's (harness/src/c10u06/U06Ctx.java), labelled; MODE_INHERITABLETHREADLOCAL is only a JVM flag
# of a labelled run — the anchor never ships it.
#   ./receipts.sh            every capture, each checked by harness/chk06.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 06 = 21450-21459): 21450 after/ · 21451 PostgreSQL (c10u06-pg) · 21452 after/ again (the API surface's second start,
# R.597) · 21456 before/ · 21458 the exercise · 21459 never bound; the anchor's ITs 21890-21894 during `verify` only. Maven offline (-o)
# against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s1 (git-ignored). One container by name,
# c10u06-pg (PostgreSQL 18.6 by digest, --pull never, removed with its volume); Testcontainers names its own during `verify`. Every
# TiffinBox runs under env -i.
# Credentials: per JVM the shutdown token and Asha's and Ravi's passwords generated into its config tree (secrets/tiffinbox/..., 600);
# PostgreSQL's password generated into a 600 file and handed by --env-file and the config tree; the CSRF token read off /login's hidden
# field into a 600 file — each handed to curl on standard input or from a 600 file, never on a command line; every capture masked by
# shape (harness/gate06.py = gate v3's masks + the run's own values) and scanned by the gate before it is published; secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
DH=$DOCKER_HOST; dk() { docker -H "$DH" "$@"; }
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s1"}; M2="$U/.m2-demo"
PGIMG=postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873; PGC=c10u06-pg
PIDS=""; OWNPG=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  [ -n "$OWNPG" ] && dk rm -fv $OWNPG >/dev/null 2>&1
  [ -n "$(dk ps -aq --filter label=org.testcontainers=true 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter label=org.testcontainers=true) >/dev/null 2>&1
  rm -rf "$H"/run/*/secrets "$H"/run/*/generated "$H"/run/ex* "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, containers, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask06() { python3 -I -B harness/gate06.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib06.sh || die "harness/lib06.sh"

echo "== c10-unit06 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
sf() { python3 -I -B harness/chk06.py surefire "$H/trees/$1"; }
SRCF=after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxAuditor.java; ENT=after/tiffinbox-core/src/main/java/com/tiffinbox/CustomerEntity.java

capture_tests() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s1, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit06/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit06/.harness/run/x/secrets/tiffinbox/users/asha" && echo yes || echo no) · c10-tiffinbox/secrets/ git-ignored: $(git -C "$D" check-ignore -q "c10-tiffinbox/secrets/tiffinbox/users/asha" && echo yes || echo no)"
  echo "== the trees (harness/tree06.py)"; python3 -I -B harness/tree06.py make before after "$H/trees"
  echo "before/: $(python3 -I -B harness/tree06.py hash before) · ../c10-unit04/after: $(python3 -I -B harness/tree06.py hash ../c10-unit04/after)"
  echo "after/: $(python3 -I -B harness/tree06.py hash after) · ../c10-tiffinbox: $(python3 -I -B harness/tree06.py hash ../c10-tiffinbox)"
  python3 -I -B harness/tree06.py diffstat before after
  python3 -I -B harness/tree06.py csrfgrep after
  echo "the auditor's source: AuditorAware beans $($G -c 'AuditorAware<String> [a-zA-Z]*()' $SRCF) · reads SecurityContextHolder $($G -c 'SecurityContextHolder.getContext()' $SRCF) · empty when anonymous $($G -c 'instanceof AnonymousAuthenticationToken' $SRCF) · setStrategyName or MODE_ anywhere in after/ $($G -rlE 'setStrategyName|MODE_INHERITABLE|spring\.security\.strategy' after | wc -l | tr -d ' ') files"
  echo "the entity: @CreatedBy $($G -cx '    @CreatedBy' $ENT) · @LastModifiedBy $($G -cx '    @LastModifiedBy' $ENT) · createdBy updatable = false $($G -A1 -x '    @CreatedBy' $ENT | $G -c 'updatable = false') · V7: $(ls after/tiffinbox-core/src/main/resources/db/migration | $G -c '^V7__customer_audit_by\.sql$') file, ADD COLUMN lines $($G -c 'ADD COLUMN' after/tiffinbox-core/src/main/resources/db/migration/V7__customer_audit_by.sql) · last migration $(ls after/tiffinbox-core/src/main/resources/db/migration | sort -V | tail -1)"
  echo "the record Customer names createdBy/updatedBy: $($G -cE 'createdBy|updatedBy' after/tiffinbox-core/src/main/java/com/tiffinbox/Customer.java) · the committed OpenAPI document names them: $($G -cE 'createdBy|updatedBy|created_by|updated_by' after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json) · its md5 before = after: $([ "$(md5 -q before/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" = "$(md5 -q after/tiffinbox-web/src/test/resources/openapi/tiffinbox.json)" ] && echo yes || echo no)"
  for t in before after P; do gwait "the build of $t" > /dev/null; mb $t "$H/build-$t.log" -Dmaven.test.failure.ignore=true clean package; local rc=$?
    echo "-- $t (mvn -o clean package, test failures recorded, not fatal): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-$t.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-$t.log" | sed 's/\[INFO\] //')"; sf $t
    echo "   OpenApiSpecTest (the committed document's drift guard): $($G -hoE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' $H/trees/$t/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.OpenApiSpecTest.txt 2>/dev/null)"; done
  ext before before; ext after after
  echo "BOOT-INF/lib: before $(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · after $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/.*\.jar$') · lines different $(diff <(unzip -l "$H/trees/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) <(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -oE 'BOOT-INF/lib/[^ ]+\.jar$' | sort) | $G -c '^[<>]') · context-propagation jars $(unzip -l "$H/trees/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | $G -c 'BOOT-INF/lib/context-propagation')"
  for p in 21890 21891 21892 21893 21894; do [ "$(listeners $p)" = 0 ] || die "$p is bound before verify"; done
  echo "-- verify (after/, the five ITs' own bindings; Testcontainers on OrbStack, Ryuk off, images present only)"
  local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  rm -rf "$H/trees/V"; cp -R "$H/trees/after" "$H/trees/V"
  gwait "verify" > /dev/null; MB_DOCKER=$DH mb V "$H/build-verify.log" clean verify; local vrc=$?
  echo "verify: exit $vrc · Downloading lines $($G -c 'Downloading from' "$H/build-verify.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-verify.log" | sed 's/\[INFO\] //')"
  $G -E '^\[(INFO|WARNING|ERROR)\] Tests run:' "$H/build-verify.log" | $G -v ' -- in ' | sed 's/^\[[A-Z]*\] /   /'
  $G -E 'Tests run:.* -- in com\.tiffinbox.*IT$' "$H/build-verify.log" | sed -E 's/, Time elapsed: [0-9.]+ s//; s/^\[[A-Z]*\] /   /' | sort
  echo "   the ITs' own binding lines:"; $G -hoE 'IT BINDINGS .*' "$H/build-verify.log" | sed -E 's/[0-9a-f]{12,64}/<id>/g' | sort -u | cut -c1-160 | sed 's/^/     /'
  echo "   Flyway in the ITs (PostgreSQL 18.6 by Testcontainers): $($G -hoE 'IT flyway_schema_history: [0-9]+ rows' "$H/build-verify.log" | sort -u | paste -sd' ' -) · V7 in it: $($G -hoE 'IT flyway_schema_history: .*7 customer audit by true' "$H/build-verify.log" | wc -l | tr -d ' ') line(s) · JDBC IT: $($G -hoE 'JDBC IT flyway_schema_history: rows [0-9]+' "$H/build-verify.log" | sort -u | paste -sd' ' -)"
  echo "   a repository save with no principal: $($G -hoE 'createdBy [A-Za-z]+ \(no principal' "$H/build-verify.log" | sort -u | paste -sd' ' -)"
  echo "   after: listeners 21890-21894 $(for p in 21890 21891 21892 21893 21894; do listeners $p; done | paste -sd+ - | bc) · Testcontainers left $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')"
}

# ---- the JVM captures ------------------------------------------------------------------------------------------------------------------
XA="$U/$H/x/after"; XB="$U/$H/x/before"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -proc:none -d "$HB" -cp "$XA/tiffinbox-web-1.0.0.jar:$XA/lib/*" harness/src/c10u06/U06Ctx.java 2>&1 | head -5
  [ -f "$HB/c10u06/U06Ctx.class" ] || die "the harness class did not compile"
  echo "  the harness compiled: U06Ctx (md5 $(md5 -q harness/src/c10u06/U06Ctx.java)), never in the jar"; }
setjv() { AL=$H/run/$1/access.log; JV=$H/run/$1/jvm.log; PWF=$H/run/$1/secrets/generated; JAR=$H/run/$1/secrets/jar; UDIR=$H/run/$1/secrets/tiffinbox/users; }
SRC6=--spring.main.sources=c10u06.U06Ctx
# as_rc WHO LAB PORT: the .curlrc of ⚑2 for WHO: a fresh 600 jar, /login's token into a 600 file, user/agent/jar/header
as_rc() { local who=$1 lab=$2 port=$3 low; low=$(echo $1 | tr A-Z a-z); setjv $lab; JAR=$H/run/$lab/secrets/jar-$low; rm -f "$JAR"
  csrf_obtain http://127.0.0.1:$port/login "$JAR" $H/run/$lab/secrets/csrf-$low > /dev/null
  local CH=$H/run/$lab/secrets/curlhome-$low XC=$H/run/$lab/xdg; rm -rf "$CH"; mkdir -p "$CH" "$XC"; chmod 700 "$CH"
  (umask 077; WHO=$who; printf '%s\nuser-agent = "c10u06-%s"\ncookie = "%s"\nheader = "X-CSRF-TOKEN: %s"\n' "$(cred)" "$low" "$U/$JAR" "$(cat $H/run/$lab/secrets/csrf-$low)" > "$CH/.curlrc")
  RC_HOME=$CH; RC_XDG=$XC; }
# rc WHO LAB PORT curl-args: one request through WHO's .curlrc (a subshell: CURL_HOME never in the receipt's shell); prints "status body"
rc() { local who=$1 lab=$2 port=$3; shift 3; as_rc $who $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; $CURL -sS --max-time 10 -o $H/tmp/rc.b -w '%{http_code}' "$@"; echo " $(head -c 300 $H/tmp/rc.b)" ); }
ctxrun() { local lab=$1 port=$2; local k
  for k in 1 2 3; do echo "   Asha GET /probe/ctx #$k -> $(rc Asha $lab $port http://127.0.0.1:$port/probe/ctx)"; done; }
poolrun() { local lab=$1 port=$2; local k
  echo "   Asha GET /probe/pool (the first caller) -> $(rc Asha $lab $port http://127.0.0.1:$port/probe/pool)"
  for k in 1 2 3; do echo "   Ravi GET /probe/pool #$k -> $(rc Ravi $lab $port http://127.0.0.1:$port/probe/pool)"; done; }

capture_validate() { gwait "validate"; tb val 21450 "$XA"; setjv val
  echo "after/ started: Started lines $($G -c 'Started TiffinBox' "$JV") · Flyway: $($G -oE 'Migrating schema "[^"]+" to version "[^"]+"' "$JV" | tail -1) · $($G -oE 'Successfully applied [0-9]+ migrations to schema "[^"]+", now at version v[0-9]+' "$JV")"
  echo "   ddl-auto in after/'s application.yaml: $($G -E '^ +ddl-auto:' after/tiffinbox-web/src/main/resources/application.yaml | tr -s ' ') · the generated-password line: $($G -c 'Using generated security password' "$JV")"
  termstop val 21450
  echo "the control: the same jar with --spring.flyway.target=6 (V7 not applied), ddl-auto validate:"
  gwait "validate control"; EXPECTFAIL=1 tb valc 21450 "$XA" --spring.flyway.target=6; setjv valc
  echo "   Started lines $($G -c 'Started TiffinBox' "$JV") · Flyway: $($G -oE 'Successfully applied [0-9]+ migrations to schema "[^"]+", now at version v[0-9]+' "$JV") · $($G -oE 'Schema validation: missing column \[[a-z_]+\] in table \[[a-z_]+\]' "$JV" | sort -u | paste -sd' ' -)"; }

capture_strategy() { gwait "strategy"; CPX=$HB tb ctx 21450 "$XA" $SRC6; setjv ctx
  echo "THE SHIPPED STRATEGY (after/, no flag), the harness's routes (U06Ctx: @Async on Boot's applicationTaskExecutor, the decorated executor, a fresh virtual thread):"
  ctxrun ctx 21450
  echo "the same JVM, the pool of two created inside Asha's request, then Ravi (the default strategy):"; poolrun ctx 21450
  termstop ctx 21450; }

capture_inheritable() {
  echo "LABELLED RUN — -Dspring.security.strategy=MODE_INHERITABLETHREADLOCAL as a JVM flag (the anchor never ships it), after/'s jar + U06Ctx:"
  gwait "inheritable"; JX=-Dspring.security.strategy=MODE_INHERITABLETHREADLOCAL CPX=$HB tb inh 21450 "$XA" $SRC6 > /dev/null; setjv inh
  echo "   cmd: $(sed 's/^java <JL> //' $H/run/inh/cmd | cut -c1-110)"
  ctxrun inh 21450
  echo "the stale principal — a two-request run: the pool of two created inside Asha's request, then used by Ravi:"; poolrun inh 21450
  termstop inh 21450 > /dev/null
  echo; echo "THE CONTROL — the same flag, the pool created at start-up (--c10.pool-at-start=true), then Asha and Ravi:"
  gwait "inheritable control"; JX=-Dspring.security.strategy=MODE_INHERITABLETHREADLOCAL CPX=$HB tb inhc 21450 "$XA" $SRC6 --c10.pool-at-start=true > /dev/null; setjv inhc
  poolrun inhc 21450; termstop inhc 21450 > /dev/null; }

capture_scoped() { local j; j=$(cd "$XA/lib" && ls spring-security-core-*.jar)
  unzip -l "$XA/lib/$j" > $H/tmp/core.txt
  echo "$j (after/'s BOOT-INF/lib): classes matching Scoped $($G -c 'Scoped' $H/tmp/core.txt) · control ThreadLocalSecurityContextHolderStrategy.class $($G -c 'ThreadLocalSecurityContextHolderStrategy\.class' $H/tmp/core.txt) · InheritableThreadLocalSecurityContextHolderStrategy.class $($G -c 'InheritableThreadLocalSecurityContextHolderStrategy\.class' $H/tmp/core.txt) · GlobalSecurityContextHolderStrategy.class $($G -c 'GlobalSecurityContextHolderStrategy\.class' $H/tmp/core.txt)"
  }

# the auditor on one database: Asha adds Uma and over-posts Vani; Ravi patches Uma, then names createdBy; the rows by the second client
auditor() { local db=$1 lab=$2 port=$3 rows=$4; local BB=http://127.0.0.1:$port
  echo "[$db] started: $($G -c 'Started TiffinBox' $H/run/$lab/jvm.log) · $($G -oE 'Successfully applied [0-9]+ migrations to schema "[^"]+", now at version v[0-9]+' $H/run/$lab/jvm.log)"
  local r; : > $H/tmp/bodies
  r=$(rc Asha $lab $port -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Uma","mealsPerDay":1,"pricePerMeal":120,"mealType":"VEG"}' $BB/customers); echo "${r#* }" >> $H/tmp/bodies; echo "[$db] Asha POST /customers Uma -> ${r%% *}"
  r=$(rc Asha $lab $port -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Vani","mealsPerDay":1,"pricePerMeal":120,"mealType":"VEG","createdBy":"Ravi","updatedBy":"Ravi","lastModifiedBy":"Ravi","created_by":"Ravi"}' $BB/customers); echo "${r#* }" >> $H/tmp/bodies; echo "[$db] Asha POST /customers Vani, the over-post (createdBy/updatedBy/lastModifiedBy/created_by = Ravi in the JSON) -> ${r%% *}"
  r=$(rc Ravi $lab $port -X PATCH -H 'Content-Type: application/merge-patch+json' --data-binary '{"mealsPerDay":2}' $BB/api/v1/customers/Uma); echo "${r#* }" >> $H/tmp/bodies; echo "[$db] Ravi PATCH /api/v1/customers/Uma {mealsPerDay:2} -> ${r%% *} ${r#* }"
  r=$(rc Ravi $lab $port -X PATCH -H 'Content-Type: application/merge-patch+json' --data-binary '{"createdBy":"Ravi","mealsPerDay":3}' $BB/api/v1/customers/Uma); echo "[$db] Ravi PATCH /api/v1/customers/Uma {createdBy:Ravi, mealsPerDay:3} -> ${r%% *} $(echo "${r#* }" | sed -E 's/"timestamp":"[^"]*"/"timestamp":"<t>"/; s/"instance":"[^"]*"/"instance":"<i>"/' | cut -c1-200)"
  r=$(rc Asha $lab $port $BB/api/v1/customers/Uma); echo "${r#* }" >> $H/tmp/bodies; echo "[$db] Asha GET /api/v1/customers/Uma -> ${r%% *} ${r#* }"
  r=$(rc Asha $lab $port $BB/api/v1/customers); echo "${r#* }" >> $H/tmp/bodies; echo "[$db] Asha GET /api/v1/customers -> ${r%% *}"
  echo "[$db] createdBy / updatedBy / created_by / updated_by in the 5 API bodies above (the 422 aside): $($G -cE 'createdBy|updatedBy|created_by|updated_by' $H/tmp/bodies)"
  echo "[$db] the rows (the second client: $rows), name meals by-columns, the stamps' NULL-ness:"; $rows | sed "s/^/   [$db] /"; }
rows_h2() { as_rc Asha ah2 21450; ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; $CURL -sS --max-time 10 http://127.0.0.1:21450/probe/audit-rows ) | python3 -I -c 'import json,sys; [print(r) for r in json.load(sys.stdin)]'; }
psqlq() { dk exec $PGC psql -U tiffinbox -d tiffinbox -tAc "$1"; }
rows_pg() { psqlq "select name || ' ' || meals_per_day || ' ' || coalesce(created_by, 'NULL') || '/' || coalesce(updated_by, 'NULL') || ' created_at ' || case when created_at is null then 'NULL' else 'set' end || ' updated_at ' || case when updated_at is null then 'NULL' else 'set' end from customer order by id"; }
capture_auditor() {
  gwait "auditor H2"; CPX=$HB tb ah2 21450 "$XA" $SRC6 > /dev/null; auditor H2 ah2 21450 "rows_h2 = U06Ctx's JdbcTemplate route" > $H/out/aud-h2.txt; termstop ah2 21450 > /dev/null
  local v0 i0; v0=$(dk volume ls -q | wc -l | tr -d ' '); i0=$(dk images -q | sort -u | wc -l | tr -d ' ')
  gwait "the PostgreSQL container"; mkdir -p $H/run/pg/secrets; chmod 700 $H/run/pg/secrets
  (umask 077; openssl rand -hex 16 > $H/run/pg/secrets/password; printf 'POSTGRES_PASSWORD=%s\n' "$(cat $H/run/pg/secrets/password)" > $H/run/pg/secrets/env)
  dk run -d --pull never --name $PGC -p 127.0.0.1:21451:5432 --env-file $H/run/pg/secrets/env -e POSTGRES_DB=tiffinbox -e POSTGRES_USER=tiffinbox $PGIMG > /dev/null || die "c10u06-pg"
  OWNPG=$PGC; OWNPORT=21451
  local i=0; until dk exec $PGC pg_isready -U tiffinbox -h 127.0.0.1 > /dev/null 2>&1; do i=$((i+1)); [ $i -lt 120 ] || die "c10u06-pg not ready"; sleep 0.5; done; sleep 1
  echo "c10u06-pg: $(psqlq 'select version()' | cut -d' ' -f1-2) · image present, --pull never, by digest ($(dk image inspect $PGIMG --format '{{index .RepoTags 0}}')) · the password: generated, 600, by --env-file · $(dk port $PGC 5432 | sed 's/^/5432\/tcp -> /')" > $H/out/aud-pg.txt
  gwait "auditor PostgreSQL"; TBPW=$H/run/pg/secrets/password tb apg 21450 "$XA" "--tiffinbox.jdbc-url=jdbc:postgresql://127.0.0.1:21451/tiffinbox?user=tiffinbox" > /dev/null
  auditor PostgreSQL apg 21450 "rows_pg = psql in c10u06-pg" >> $H/out/aud-pg.txt; termstop apg 21450 > /dev/null
  # the values the dumps leave out differ per run (the stamps, the ids): their SHAPE is checked here, the value never printed (the control)
  echo "[PostgreSQL] the values left out, by shape: Uma's created_at a timestamp $(psqlq "select created_at::text from customer where name = 'Uma'" | $G -cE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?[+-][0-9]{2}') · Vani's id an integer $(psqlq "select id::text from customer where name = 'Vani'" | $G -cE '^[0-9]+$') · rows with a NULL created_at and a non-NULL created_by $(psqlq "select count(*) from customer where created_at is null and created_by is not null")" >> $H/out/aud-pg.txt
  echo "[PostgreSQL] the columns (information_schema): $(psqlq "select column_name || ' ' || data_type || '(' || character_maximum_length || ')' from information_schema.columns where table_name = 'customer' and column_name like '%_by' order by column_name" | paste -sd',' -)" >> $H/out/aud-pg.txt
  dk rm -fv $PGC > /dev/null; OWNPG=""; OWNPORT=""
  echo "c10u06-pg removed with its volume · containers c10u06-* left $(dk ps -aq --filter name=c10u06- | wc -l | tr -d ' ') · volumes $v0 -> $(dk volume ls -q | wc -l | tr -d ' ') · images $i0 -> $(dk images -q | sort -u | wc -l | tr -d ' ')" >> $H/out/aud-pg.txt
  { cat $H/out/aud-h2.txt $H/out/aud-pg.txt
    echo "the rows, H2 and PostgreSQL: $(cmp -s <($G -oE '^   \[H2\] .*' $H/out/aud-h2.txt | sed 's/\[H2\] //') <($G -oE '^   \[PostgreSQL\] .*' $H/out/aud-pg.txt | sed 's/\[PostgreSQL\] //') && echo EQUAL || echo DIFFERENT)"
    } > $H/out/auditor-raw.txt; }

capture_seven() { local lab=$1 port=$2 x=$3 out=$4; gwait "seven $lab"; tb $lab $port "$x"; setjv $lab; mark; as_rc Asha $lab $port
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; seven $port $H/run/$lab/secrets/tiffinbox/shutdown-token $out ); sleep 1
  echo "the seven as Asha on $lab: md5 $(md5 -q $out) · requests $(wc -l < $out | tr -d ' ') · access lines carrying the .curlrc's agent $(tail -n +$((A0+1)) "$AL" | $G -c c10u06-asha) · stopped by its POST /shutdown: $(i=0; while kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.05; done; kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && echo no || echo yes)"
  kill -0 $(cat $H/run/$lab/pid) 2>/dev/null && termstop $lab $port > /dev/null; wait $(cat $H/run/$lab/pid) 2>/dev/null; forget $(cat $H/run/$lab/pid); }

capture_surfaces() {
  # before/ (unit 04's tree) and after/, both signed in as Asha, each surface in a fresh JVM
  capture_seven bsev 21456 "$XB" $H/out/seven-before.txt; capture_seven asev 21450 "$XA" $H/out/seven-after.txt
  gwait "before old surface"; tb bolds 21456 "$XB" $EXP; as_rc Asha bolds 21456
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf 21456 $H/out/oldsurface-before.txt ); termstop bolds 21456
  gwait "before pages"; tb bpages 21456 "$XB" $EXP; as_rc Asha bpages 21456
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages 21456 $H/out/pages-before.txt ); termstop bpages 21456
  gwait "before API"; tb bapi 21456 "$XB" $EXP; as_rc Asha bapi 21456
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21456 $H/out/api-before.txt ); termstop bapi 21456
  gwait "old surface"; tb olds 21450 "$XA" $EXP; as_rc Asha olds 21450
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; oldsurf 21450 $H/out/oldsurface-after.txt ); termstop olds 21450
  gwait "pages"; tb pages 21450 "$XA" $EXP; as_rc Asha pages 21450
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; pages 21450 $H/out/pages-after.txt ); termstop pages 21450
  gwait "API A"; tb apia 21450 "$XA" $EXP; as_rc Asha apia 21450
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21450 $H/out/api-after-21450.txt ); termstop apia 21450
  gwait "API B"; tb apib 21452 "$XA" $EXP; as_rc Asha apib 21452
  ( export CURL_HOME=$RC_HOME XDG_CONFIG_HOME=$RC_XDG; CQ=""; apisurf 21452 $H/out/api-after-21452.txt ); termstop apib 21452; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    local sh s; for sh in bash "zsh -f"; do for s in exercise/ExerciseAsync.java exercise/solution/ExerciseAsync.java exercise/refused/ExerciseAsync.java; do
      gwait "exercise $s" > /dev/null; echo "-- $sh exercise/check.sh <after> 21458 <run> $s"; $sh exercise/check.sh "$XA" 21458 $H/run/ex $s 2>&1 | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/'; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask06 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk06.py check "$n" "$H/out/$n.m" || die "chk06 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$H/x/after" ] || die "run ./receipts.sh first (it builds .harness/x/after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "$MODE" = dev ] && [ -s $H/out/tests-raw.txt ] && [ -d $H/x/after ]; then echo "  dev mode: the tests capture reused (never a run of record)"; else capture_tests > $H/out/tests-raw.txt 2>$H/out/tests-err.txt; fi
$G -E '^(--|BOOT-INF|verify|before/|after/|   tiffinbox-(web|client):)' $H/out/tests-raw.txt; pub tests $H/out/tests-raw.txt
compile_harness
capture_validate > $H/out/validate-log.txt 2>&1; $G -vE '^  (guard|val |valc |val$)|^  [a-z]+ (up|stopped|exited)' $H/out/validate-log.txt > $H/out/validate-raw.txt; mask06 < $H/run/val/jvm.log > $H/out/validate-jvm.m; pub validate $H/out/validate-raw.txt
capture_strategy > $H/out/strategy-log.txt 2>&1; $G -vE '^  (guard|[a-z]+ (up|stopped|exited))' $H/out/strategy-log.txt > $H/out/strategy-raw.txt; pub strategy $H/out/strategy-raw.txt
capture_inheritable > $H/out/inheritable-log.txt 2>&1; $G -vE '^  (guard|[a-z]+ (up|stopped|exited))' $H/out/inheritable-log.txt > $H/out/inheritable-raw.txt; pub inheritable $H/out/inheritable-raw.txt
capture_scoped > $H/out/scoped-raw.txt 2>&1; pub scoped $H/out/scoped-raw.txt
capture_auditor > $H/out/auditor-log.txt 2>&1; pub auditor $H/out/auditor-raw.txt
capture_surfaces > $H/out/surfaces-log.txt 2>&1
{ echo "before/ (unit 04's tree) and after/ (unit 06's), both signed in as Asha — each surface in a fresh JVM (R.595), through CURL_HOME's .curlrc:"
  $G -h '^the seven as Asha' $H/out/surfaces-log.txt
  echo "the seven: before $(md5 -q $H/out/seven-before.txt) · after $(md5 -q $H/out/seven-after.txt) · lines different $(diff $H/out/seven-before.txt $H/out/seven-after.txt | $G -c '^[<>]')"
  echo "the old surface: before $(md5 -q $H/out/oldsurface-before.txt) ($($G -c '^== ' $H/out/oldsurface-before.txt) requests) · after $(md5 -q $H/out/oldsurface-after.txt) ($($G -c '^== ' $H/out/oldsurface-after.txt) requests) · lines different $(diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G -c '^[<>]')"
  diff $H/out/oldsurface-before.txt $H/out/oldsurface-after.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "the pages:"; paste -d' ' $H/out/pages-before.txt $H/out/pages-after.txt | sed 's/^/   before | after: /'
  echo "the pages: lines different $(diff $H/out/pages-before.txt $H/out/pages-after.txt | $G -c '^[<>]')"
  echo "Course 9's API surface: before 21456 $(md5 -q $H/out/api-before.txt) · after start A 21450 $(md5 -q $H/out/api-after-21450.txt) · start B 21452 $(md5 -q $H/out/api-after-21452.txt) · A and B $(cmp -s $H/out/api-after-21450.txt $H/out/api-after-21452.txt && echo EQUAL || echo DIFFERENT) · before and A $(cmp -s $H/out/api-before.txt $H/out/api-after-21450.txt && echo EQUAL || echo DIFFERENT)"
  diff $H/out/api-before.txt $H/out/api-after-21450.txt | $G '^[<>]' | sed -E 's/^(.{0,150}).*/\1/' | sort | uniq -c | sed 's/^ */   /'
  echo "createdBy / updatedBy in the API surface's bodies (after, start A): $($G -cE 'createdBy|updatedBy|created_by|updated_by' $H/out/api-after-21450.txt) lines (bodies over 400 B are hashed; the OpenAPI document's names are counted in the tests capture)"
} > $H/out/surfaces-raw.txt; pub surfaces $H/out/surfaces-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate06.py plant "$H/run"; echo "chk06's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk06.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# the secrets gate over every capture about to be published, with the run's own values still on disk (S10.6)
python3 -I -B harness/gate06.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) $H/out/validate-jvm.m || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "before-tree $(python3 -I -B harness/tree06.py hash before)" > $H/out/trees.txt; echo "after-tree $(python3 -I -B harness/tree06.py hash after)" >> $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
