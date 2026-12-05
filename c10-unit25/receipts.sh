#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 25 "Resource Server: Validating Tokens" — the receipts. ANCHOR CHANGE (the first of S4B):
# before/ = c10-unit23/after (unit 24 changed no anchor), after/ = c10-tiffinbox. What runs: both jars built offline from a cp -c clone of the
# seed (C25_M2), TiffinBox from those jars (A after / B before with no profile; C after with the profile "resource-server" and the run's issuer;
# D = C + audiences=tiffinbox-api; E = C started while the provider is paused; F = the profile with an issuer where nothing listens), Keycloak
# 26.8.2 BY DIGEST (already on this Mac, --pull never, 127.0.0.1:21740 only, container c10s4b-u25-kc, rm -fv at the end) with two
# service-account clients and no user (harness/lib25.sh), curl as the API's caller.
#   C25_M2=<clone> ./receipts.sh           every capture, each checked by harness/chk25.py, compared with receipts.md5 (exit 0 only when all equal)
#   C25_M2=<clone> ./receipts.sh publish   the same, then receipts.md5 written
# Run values (the admin password, client secrets, TiffinBox's config tree, every token): 600 files in a fresh 700 folder under $TMPDIR, deleted
# at exit — captures carry names, statuses, lengths, offsets. S4-a v2 (harness/scan25.py, plants first, this run's values as substrings) over
# every file of the unit and every capture before anything is published. Unit 25 has NO token on screen (⚑S4B-1 is unit 24's only).
# Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask25.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C25_RUN:-0}
GITD=${C25_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
M2=${C25_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C25_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
KCUP=0; PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" unpause c10s4b-u25-kc > /dev/null 2>&1; docker -H "$DOCKER_HOST" rm -fv c10s4b-u25-kc > /dev/null 2>&1; KCUP=0; }
  rm -rf "$H/run" "$H/build" "$H/bb" "$H/ex" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (JVMs, container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib25.sh || die "harness/lib25.sh"
SEC=$(mktemp -d -t c10u25s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit25 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own ports apart), the load ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4b-u25-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&!($1>=21720&&$1<=21725)&&$1!=21740' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  local l1; l1=$(sysctl -n vm.loadavg | awk '{print $2}'); awk -v l="$l1" 'BEGIN{exit !(l>=8)}' && hit="$hit load[$l1]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (1-minute load < 8)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run" "$H/out" "$H/build" "$H/bb" "$H/ex"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"
JAR=$U/$H/build/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
JARB=$U/$H/bb/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
PROF="--spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=$ISS"
TV=$SEC/t; mkdir -p "$TV"; chmod 700 "$TV"

capture_build() { local v
  echo "BUILD — after/ (= c10-tiffinbox) and before/ (= U23's after) built offline from the seed clone, tests skipped (mvn verify WITH the ITs x3 is the lane's BLOCK, README)"
  for v in build:after bb:before; do cp -c -R "${v#*:}" "${H:?}/${v%%:*}" && rm -rf "${H:?}/${v%%:*}"/*/target; done
  for v in build bb; do (cd "$H/$v" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build-$v.log" 2>&1; echo $? > "$U/$H/run/build-$v.rc") & done; wait
  for v in build:after/ bb:before/; do echo "mvn -o package (${v#*:}): exit $(cat "$H/run/build-${v%%:*}.rc") · Downloading from: $($G -c 'Downloading from' "$H/run/build-${v%%:*}.log") · the jar: $([ -f "$H/${v%%:*}/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo present || echo ABSENT)"; done
  diff -ruN -x target before after > "$H/run/edit.diff"
  echo "before -> after (diff -ruN): files $($G -c '^+++ ' "$H/run/edit.diff") · added lines starting with a non-'+' character (^+[^+], blank lines excluded): $($G -cE '^\+[^+]' "$H/run/edit.diff") · added lines in all (^+ minus the +++ headers): $(( $($G -c '^+' "$H/run/edit.diff") - $($G -c '^+++ ' "$H/run/edit.diff") )) · removed lines (^-[^-]): $($G -cE '^-[^-]' "$H/run/edit.diff")"
  echo "the files: $($G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "numstat (read off the diff: added / removed lines per file):"; awk '/^\+\+\+ /{f=$2; sub(/^after\//,"",f); o[++n]=f; next} /^--- /{next} /^\+/{a[f]++} /^-/{r[f]++} END{for(i=1;i<=n;i++) print "  " a[o[i]]+0 " " r[o[i]]+0 " " o[i]}' "$H/run/edit.diff"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = c10-unit23/after byte for byte (diff -r, target excluded): $(diff -r -x target before ../c10-unit23/after > /dev/null 2>&1 && echo yes || echo no)"
  echo "ProbeS4B / /probe/ / opaqueToken / OpaqueTokenIntrospector in after/ (U26's line pair and the probe's endpoint never shipped here): $($G -rlE 'ProbeS4B|/probe/|opaqueToken|OpaqueTokenIntrospector' after --include='*.java' --include='*.yaml' --include='*.xml' | wc -l | tr -d ' ') files"
  echo "BOOT-INF/lib entries (unzip -l | grep -c BOOT-INF/lib/, README §): before/ $(unzip -l "$JARB" | $G -c 'BOOT-INF/lib/') · after/ $(unzip -l "$JAR" | $G -c 'BOOT-INF/lib/')"
  echo "of which jar files (BOOT-INF/lib/*.jar; the directory entry itself not counted): before/ $(unzip -Z1 "$JARB" | $G -c '^BOOT-INF/lib/.*\.jar$') · after/ $(unzip -Z1 "$JAR" | $G -c '^BOOT-INF/lib/.*\.jar$')"
  echo "jars only in after/: $(comm -13 <(unzip -Z1 "$JARB" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) <(unzip -Z1 "$JAR" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) | paste -sd' ' -)"
  echo "jars only in before/: $(comm -23 <(unzip -Z1 "$JARB" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) <(unzip -Z1 "$JAR" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) | wc -l | tr -d ' ')"
  echo "nimbus-jose-jwt in after/'s boot jar: $(unzip -Z1 "$JAR" | $G -o 'nimbus-jose-jwt-[0-9.]*jar' | paste -sd' ' -) · in before/'s: $(unzip -Z1 "$JARB" | $G -o 'nimbus-jose-jwt-[0-9.]*jar' | paste -sd' ' -)"; }

capture_default() { local t=$TV/batch-d
  echo "DEFAULT — S10.2: A (after/'s jar, the starter on the class path, no profile) beside B (before/'s jar, the anchor), 21720 / 21721"
  echo "  SKEW's token, issued now and read only by SKEW (client_credentials, tiffinbox-batch): $(tok $TV/skew tiffinbox-batch)"
  echo "  a genuine tiffinbox-batch token for both (client_credentials): $(tok $t tiffinbox-batch)"
  tb A "$JAR" 21720 > "$H/run/up-A" & tb B "$JARB" 21721 > "$H/run/up-B" & wait; cat "$H/run/up-A" "$H/run/up-B"   # started together, printed in a fixed order
  chain A; chain B
  echo "  chain A = chain B (the filter names, in order): $([ "$(chain A | sed 's/^  //')" = "$(chain B | sed 's/^  //')" ] && echo yes || echo no)"
  echo "  A GET /api/v1/customers with the genuine bearer token: $(api 21720 /api/v1/customers $t)"
  echo "  B GET /api/v1/customers with the genuine bearer token: $(api 21721 /api/v1/customers $t)"
  echo "  A JwtDecoder beans: none built (log lines naming JwtDecoder|BearerToken|resourceserver: $($G -ciE 'JwtDecoder|BearerToken|resourceserver' "$H/run/A/jvm.log"))"
  echo "  A GET /.well-known/oauth-protected-resource (no token): $(api 21720 /.well-known/oauth-protected-resource -)"
  tbstop A; tbstop B; }

capture_spine() { local t=$TV
  echo "SPINE — C: after/'s jar, the profile \"resource-server\" with the run's issuer (127.0.0.1:21740), 21722; D: the same + audiences=tiffinbox-api, 21723"
  echo "  tokens (client_credentials): batch $(tok $t/batch tiffinbox-batch) · web $(tok $t/web tiffinbox-web) · batch asked for through localhost $(tok $t/batchl tiffinbox-batch $KL)"
  echo "  batch: $(claims $t/batch)"
  echo "  web:   $(claims $t/web)"
  echo "  batch through localhost: iss $(claims $t/batchl | sed -E 's/.*· iss ([^ ]*) .*/\1/')"
  $CK -o $t/jwks.json $ISS/protocol/openid-connect/certs
  "$PYV" -I -c "import json,sys; k=[x for x in json.load(open(sys.argv[1]))['keys'] if x.get('alg')=='RS256'][0]; open(sys.argv[2],'w').write('-----BEGIN CERTIFICATE-----\n'+k['x5c'][0]+'\n-----END CERTIFICATE-----\n')" $t/jwks.json $t/pub.cert
  openssl x509 -in $t/pub.cert -pubkey -noout > $t/pub.pem; "$PYV" -I -B harness/forge25.py $t/batch $t/pub.pem $t/v | sed 's/^/ /'
  tb C "$JAR" 21722 $PROF > "$H/run/up-C" & tb D "$JAR" 21723 $PROF --spring.security.oauth2.resourceserver.jwt.audiences=tiffinbox-api > "$H/run/up-D" & wait; cat "$H/run/up-C" "$H/run/up-D"
  chain C
  echo "  C no token GET /api/v1/customers:           $(api 21722 /api/v1/customers -)"
  echo "  C genuine GET /api/v1/customers:            $(api 21722 /api/v1/customers $t/v/1-genuine)"
  echo "  C 2-sig8 (8 signature characters changed):  $(api 21722 /api/v1/customers $t/v/2-sig8)"
  echo "  C 3-payload (azp changed, signature kept):  $(api 21722 /api/v1/customers $t/v/3-payload)"
  echo "  C 4-none (alg none, signature empty):       $(api 21722 /api/v1/customers $t/v/4-none)"
  echo "  C 5-hs256-pubkey (HS256 keyed with the public key): $(api 21722 /api/v1/customers $t/v/5-hs256-pubkey)"
  echo "  C other-iss (the same key, asked for through localhost): $(api 21722 /api/v1/customers $t/batchl)"
  echo "  C genuine again (the control):              $(api 21722 /api/v1/customers $t/v/1-genuine)"
  echo "  C GET /dashboard genuine (hasAuthority OWNER): $(api 21722 /dashboard $t/v/1-genuine)"
  echo "  C tiffinbox-web's token (aud [account]; no audiences set): $(api 21722 /api/v1/customers $t/web)"
  echo "  C GET /.well-known/oauth-protected-resource (no token): $(api 21722 /.well-known/oauth-protected-resource -) member names $("$PYV" -I -c 'import json,sys; print(sorted(json.load(open(sys.argv[1]))))' $H/run/api.b 2>/dev/null)"
  echo "AUDIENCE — D (audiences=tiffinbox-api): one thing changed against C"
  echo "  D tiffinbox-web's token (aud [account]):              $(api 21723 /api/v1/customers $t/web)"
  echo "  D tiffinbox-batch's token (aud has tiffinbox-api):    $(api 21723 /api/v1/customers $t/v/1-genuine)"
  # CSRF on a SHIPPED POST (#479): POST /api/v1/customers/{name}/pauses (CustomerPauses.java), the customer named off the API's own GET
  echo "CSRF — the shipped POST /api/v1/customers/{name}/pauses?days=1 (CustomerPauses), each with its own Idempotency-Key"
  api 21722 /api/v1/customers $t/v/1-genuine > /dev/null; local name; name=$("$PYV" -I -c 'import json,sys; d=json.load(open(sys.argv[1])); d=d.get("content",d) if isinstance(d,dict) else d; print(d[0]["name"])' $H/run/api.b 2>/dev/null)
  echo "  the customer (the first row of GET /api/v1/customers): ${name:-NONE}"
  local pw=$H/run/C/secrets/tiffinbox/users/asha J=$t/jar
  "$PYV" -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'Asha:'+open(sys.argv[1],'rb').read().strip()).decode())" $pw > $t/basic.hdr
  $CK -c $J -b $J -o $t/login.html http://127.0.0.1:21722/login
  "$PYV" -I -c "import re,sys; m=re.search(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read()); open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+(m.group(1) if m else '')+'\n')" $t/login.html $t/csrf.hdr
  echo "  bearer, no CSRF token:                    $(api 21722 "/api/v1/customers/$name/pauses?days=1" $t/v/1-genuine -X POST -H "Idempotency-Key: \"ev25-bearer-$RANDOM$RANDOM\"")"
  echo "  Basic Asha, no CSRF token:                $(api 21722 "/api/v1/customers/$name/pauses?days=1" - -X POST -H @$t/basic.hdr -H "Idempotency-Key: \"ev25-basic-$RANDOM$RANDOM\"")"
  echo "  Basic Asha + the session's CSRF token:    $(api 21722 "/api/v1/customers/$name/pauses?days=1" - -X POST -H @$t/basic.hdr -b $J -H @$t/csrf.hdr -H "Idempotency-Key: \"ev25-basicc-$RANDOM$RANDOM\"")"
  local e; e=$(expof $t/batch); echo "  every SPINE / AUDIENCE / CSRF request made before the batch token's exp: $([ "$(date +%s)" -lt "$e" ] && echo yes || echo NO)"
  tbstop D; }

capture_skew() { local t=$TV/skew e now off
  echo "SKEW — #478: ONE batch token (issued right after Keycloak's start, before DEFAULT), read on the RUNNING C at two points after its exp; offsets = the request's clock (date +%s just before curl) minus the token's own exp"
  e=$(expof $t); echo "  the token's exp - iat: $(claims $t | sed -E 's/.*exp-iat ([0-9]+) s/\1/') s (tiffinbox-batch's access.token.lifespan = $LIFESPAN: a HARNESS setting, README)"
  while [ "$(date +%s)" -lt $((e+51)) ]; do sleep 0.2; done; now=$(date +%s); off=$((now-e))
  echo "  at exp+$off s (>= 50: $([ $off -ge 50 ] && echo yes || echo no); < 60: $([ $off -lt 60 ] && echo yes || echo no)): $(api 21722 /api/v1/customers $t)"
  while [ "$(date +%s)" -lt $((e+71)) ]; do sleep 0.2; done; now=$(date +%s); off=$((now-e))
  echo "  at exp+$off s (>= 70: $([ $off -ge 70 ] && echo yes || echo no); < 80: $([ $off -lt 80 ] && echo yes || echo no)): $(api 21722 /api/v1/customers $t | sed -E 's/Jwt expired at [0-9TZ:-]+/Jwt expired at <the token'"'"'s exp, ISO-8601 UTC>/')"
  echo "  the refusal's instant = the token's exp: $($G -o 'Jwt expired at [0-9TZ:-]*' $H/run/api.h | sed 's/Jwt expired at //' | "$PYV" -I -c 'import sys,datetime; s=sys.stdin.read().strip(); print("yes" if s and int(datetime.datetime.fromisoformat(s.replace("Z","+00:00")).timestamp())==int(sys.argv[1]) else "no")' $e)"; }

capture_keys() { local t=$TV
  echo "KEYS — the provider paused AFTER C validated tokens (warm), E started while it is paused (cold), then unpaused"
  echo "  a fresh batch token: $(tok $t/k tiffinbox-batch)"
  dk pause $KCN > /dev/null; echo "  Keycloak paused (docker pause): $(dk inspect -f '{{.State.Status}}' $KCN)"
  echo "  C fresh token, provider paused (warm key cache): $(api 21722 /api/v1/customers $t/k)"
  tb E "$JAR" 21724 $PROF || echo "  E did not start"
  echo "  E fresh token, provider paused (cold — no key set yet): $(api 21724 /api/v1/customers $t/k --max-time 60)"
  dk unpause $KCN > /dev/null; echo "  Keycloak unpaused: $(dk inspect -f '{{.State.Status}}' $KCN)"
  echo "  E fresh token, provider back: $(api 21724 /api/v1/customers $t/k)"
  tbstop E
  echo "DOWN — F: the profile with an issuer where nothing listens (127.0.0.1:$NEVER, never bound), 21725"
  if tb F "$JAR" 21725 --spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=http://127.0.0.1:$NEVER/realms/tiffinbox; then
    echo "  F starts: yes · a fresh batch token: $(api 21725 /api/v1/customers $t/k)"
    echo "  F no token: $(api 21725 /api/v1/customers -)"
    echo "  F log (counts of two phrases only; the log is never filed): Connection refused $($G -c 'Connection refused' $H/run/F/jvm.log) · 'Unable to resolve the Configuration with the provided Issuer' $($G -c 'Unable to resolve the Configuration with the provided Issuer' $H/run/F/jvm.log)"
  else echo "  F starts: no"; fi
  tbstop F; }

capture_exercise() { local sh v lbl
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's file in a cp -c copy of after/, exercise/AudienceExerciseTest.java run offline against its own in-test key set; PASS only when it runs and passes), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"
  for sh in bash zsh; do
    for v in broken solution refused; do
      case $v in broken) set -- "$U/exercise/application-resource-server.yaml";; solution) set -- "$U/exercise/solution/application-resource-server.yaml";; refused) set -- "$U/exercise/refused/TiffinBoxSecurity.java";; esac
      if [ $sh = bash ]; then (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/bash exercise/check.sh "$@" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") &
      else (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/zsh -f exercise/check.sh "$@" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") & fi
    done; wait
  done
  for sh in bash zsh; do for v in broken solution refused; do
    case $v in broken) lbl="exercise/application-resource-server.yaml";; solution) lbl="exercise/solution/application-resource-server.yaml";; refused) lbl="exercise/refused/TiffinBoxSecurity.java";; esac
    echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($lbl): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"; done; done; }

capture_sweep() { echo "SWEEP — the JVMs stopped, the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21700-21799: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21700&&$1<=21799' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit25/after 2>/dev/null)
  echo "HEAD:c10-tiffinbox = HEAD:c10-unit25/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo "no (not committed yet)")"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask25.py out < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP · TiffinBox on 21720-21725"
    "$PYV" -I -B harness/mask25.py run < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk25.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; [ -n "${C25_TRIAL:-}" ] || die "chk25 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
gwait "Keycloak" > /dev/null; KCUP=1; kcstart > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
capture_spine > $H/out/spine-raw.txt 2>&1 || { cat $H/out/spine-raw.txt; die "spine"; }; pub spine $H/out/spine-raw.txt
capture_keys > $H/out/keys-raw.txt 2>&1 || { cat $H/out/keys-raw.txt; die "keys"; }; pub keys $H/out/keys-raw.txt
capture_skew > $H/out/skew-raw.txt 2>&1 || { cat $H/out/skew-raw.txt; die "skew"; }; pub skew $H/out/skew-raw.txt; tbstop C
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
{ echo "PLANTS — chk25's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk25.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
# the edit set: every line this unit ADDS (^+[^+] off before/ -> after/; the six code / test / yaml files are new or carry only added lines,
# the README its dated note) — the anchor README's older lines predate this unit (a 'password=…' placeholder of Course 9's, README.md:1746)
$G -E '^\+[^+]' "$H/run/edit.diff" > "$H/run/edit-added.txt"; echo "$U/$H/run/edit-added.txt" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan25.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 scan refused (or a plant did not hit)"
cleanup
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed -e "s#$U#<unit>#g" $H/scan.txt > .r-scan.txt
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
cp $H/out/md5s.txt $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the JVMs stopped, the container removed"
