#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 26 "Opaque Tokens and Introspection" — the receipts. ANCHOR CHANGE (on unit 25's):
# before/ = c10-unit25/after, after/ = c10-tiffinbox. What runs: both jars built offline from a cp -c clone of the seed (C26_M2), TiffinBox from
# those jars (A after / B before with no profile — S10.2; A2 / B2 the same with unit 25's profile "resource-server"; H after with the profile
# "opaque"; G after with "resource-server"; X after with the exercise's yaml), Keycloak 26.8.2 BY DIGEST (already on this Mac, --pull never,
# 127.0.0.1:21740 only, container c10s4b-u26-kc, rm -fv at the end) with three confidential clients and no person (harness/lib26.sh), curl as
# the API's and the introspection endpoint's caller.
#   C26_M2=<clone> ./receipts.sh           every capture, each checked by harness/chk26.py, compared with receipts.md5 (exit 0 only when all equal)
#   C26_M2=<clone> ./receipts.sh publish   the same, then receipts.md5 written
# Run values (the admin password, client secrets, TiffinBox's config trees, every token): 600 files in a fresh 700 folder under $TMPDIR, deleted
# at exit — captures carry names, statuses, counts, lengths. S4-a v2 (harness/scan26.py, plants first, this run's values as substrings) over
# every file of the unit, every capture and every line the edit adds, before anything is published. Unit 26 has NO token on screen.
# THE SHIPPED PROFILE vs THIS RUN: application-opaque.yaml names http://127.0.0.1:18885/... as the introspection endpoint; every run here sets
# spring.security.oauth2.resourceserver.opaquetoken.introspection-uri ON THE COMMAND LINE to the throw-away Keycloak (OPQ); unit 25's issuer-uri
# the same way (PROF). The build capture prints the file's keys; the opaque capture says what the command line set.
# Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask26.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C26_RUN:-0}
GITD=${C26_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
M2=${C26_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C26_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
KCUP=0; PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" unpause c10s4b-u26-kc > /dev/null 2>&1; docker -H "$DOCKER_HOST" rm -fv c10s4b-u26-kc > /dev/null 2>&1; KCUP=0; }
  rm -rf "$H/run" "$H/build" "$H/bb" "$H/ex" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (JVMs, container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib26.sh || die "harness/lib26.sh"
SEC=$(mktemp -d -t c10u26s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit26 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own ports apart), the load ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4b-u26-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&!($1>=21720&&$1<=21726)&&$1!=21740' | paste -sd, -)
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
OPQ="--spring.profiles.active=opaque --spring.security.oauth2.resourceserver.opaquetoken.introspection-uri=$ISS/protocol/openid-connect/token/introspect"
TV=$SEC/t; mkdir -p "$TV"; chmod 700 "$TV"

capture_build() { local v RSJ
  echo "BUILD — after/ (= c10-tiffinbox) and before/ (= unit 25's after) built offline from the seed clone, tests skipped (mvn verify WITH the ITs x3 is the lane's BLOCK, README)"
  for v in build:after bb:before; do cp -c -R "${v#*:}" "${H:?}/${v%%:*}" && rm -rf "${H:?}/${v%%:*}"/*/target; done
  for v in build bb; do (cd "$H/$v" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build-$v.log" 2>&1; echo $? > "$U/$H/run/build-$v.rc") & done; wait
  for v in build:after/ bb:before/; do echo "mvn -o package (${v#*:}): exit $(cat "$H/run/build-${v%%:*}.rc") · Downloading from: $($G -c 'Downloading from' "$H/run/build-${v%%:*}.log") · the jar: $([ -f "$H/${v%%:*}/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo present || echo ABSENT)"; done
  diff -ruN -x target before after > "$H/run/edit.diff"
  echo "before -> after (diff -ruN): files $($G -c '^+++ ' "$H/run/edit.diff") · added lines starting with a non-'+' character (^+[^+], blank lines excluded): $($G -cE '^\+[^+]' "$H/run/edit.diff") · added lines in all (^+ minus the +++ headers): $(( $($G -c '^+' "$H/run/edit.diff") - $($G -c '^+++ ' "$H/run/edit.diff") )) · removed lines (^-[^-]): $($G -cE '^-[^-]' "$H/run/edit.diff")"
  echo "the files: $($G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "numstat (read off the diff: added / removed lines per file):"; awk '/^\+\+\+ /{f=$2; sub(/^after\//,"",f); o[++n]=f; next} /^--- /{next} /^\+/{a[f]++} /^-/{r[f]++} END{for(i=1;i<=n;i++) print "  " a[o[i]]+0 " " r[o[i]]+0 " " o[i]}' "$H/run/edit.diff"
  echo "the one removed line (TiffinBoxSecurity's parameter list closes one parameter later): $($G -E '^-[^-]' "$H/run/edit.diff" | sed 's/^-  *//' | cut -c1-60)"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = c10-unit25/after byte for byte (diff -r, target excluded): $(diff -r -x target before ../c10-unit25/after > /dev/null 2>&1 && echo yes || echo no)"
  echo "unit 25's lines kept in after/ (the jwt if, the JwtDecoder provider, application-resource-server.yaml's issuer-uri, unit 25's three tests unchanged): $($G -c 'if (jwts.getIfAvailable() != null)' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) $($G -c 'ObjectProvider<org.springframework.security.oauth2.jwt.JwtDecoder> jwts' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) $($G -c 'issuer-uri: http://127.0.0.1:18885/realms/tiffinbox' after/tiffinbox-web/src/main/resources/application-resource-server.yaml) $(for f in ResourceServerJwtTest NoResourceServerByDefaultTest ResourceServerProfileYamlTest; do cmp -s before/tiffinbox-web/src/test/java/com/tiffinbox/web/$f.java after/tiffinbox-web/src/test/java/com/tiffinbox/web/$f.java && echo same || echo CHANGED; done | paste -sd' ' -)"
  echo "the SHIPPED application-opaque.yaml (its two keys, as the file writes them): $($G -E '^ +(introspection-uri|client-id|client-secret):' after/tiffinbox-web/src/main/resources/application-opaque.yaml | sed 's/^ *//' | paste -sd' ' -) · a client secret KEY line in the file (grep -c: the key's name and its colon at a line's start): $($G -cE '^ *client-secret:' after/tiffinbox-web/src/main/resources/application-opaque.yaml)"
  echo "ProbeS4B / /probe/ in after/ (the probe's endpoint never shipped): $($G -rlE 'ProbeS4B|/probe/' after --include='*.java' --include='*.yaml' --include='*.xml' | wc -l | tr -d ' ') files"
  echo "BOOT-INF/lib entries (unzip -l | grep -c BOOT-INF/lib/): before/ $(unzip -l "$JARB" | $G -c 'BOOT-INF/lib/') · after/ $(unzip -l "$JAR" | $G -c 'BOOT-INF/lib/')"
  echo "jars only in after/: $(comm -13 <(unzip -Z1 "$JARB" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) <(unzip -Z1 "$JAR" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) | wc -l | tr -d ' ') · only in before/: $(comm -23 <(unzip -Z1 "$JARB" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) <(unzip -Z1 "$JAR" | $G '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | sort) | wc -l | tr -d ' ')"
  RSJ=$(unzip -Z1 "$JAR" | $G -o 'BOOT-INF/lib/spring-security-oauth2-resource-server-[0-9.]*jar'); mkdir -p "$H/run/rsj"; (cd "$H/run/rsj" && unzip -q -o "$JAR" "$RSJ")
  echo "WHOSE WORDS (strings of the classes inside ${RSJ#BOOT-INF/lib/}, read off this run's boot jar):"
  for c in SpringOpaqueTokenIntrospector RestClientOpaqueTokenIntrospector; do
    echo "  org/springframework/security/oauth2/server/resource/introspection/$c.class: \"Provided token isn't active\" $(unzip -p "$H/run/rsj/$RSJ" "org/springframework/security/oauth2/server/resource/introspection/$c.class" 2>/dev/null | strings | $G -c "Provided token isn't active") time(s)"; done
  echo "  every class of that jar holding the string: $(cd "$H/run/rsj" && for e in $(unzip -Z1 "$RSJ" | $G '\.class$'); do unzip -p "$RSJ" "$e" | strings | $G -q "Provided token isn't active" && echo "${e##*/}"; done | paste -sd' ' -)"
  echo "  nimbus-jose-jwt / oauth2-oidc-sdk in after/'s boot jar: $(unzip -Z1 "$JAR" | $G -oE '(nimbus-jose-jwt|oauth2-oidc-sdk)-[0-9.]*jar' | paste -sd' ' -)"; }

capture_default() { local t=$TV/batch-d
  echo "DEFAULT — S10.2: A (after/'s jar, no profile) beside B (before/'s jar = unit 25's anchor, no profile), 21720 / 21721; then A2 / B2: the same jars with unit 25's profile \"resource-server\" (its issuer-uri set ON THE COMMAND LINE to this run's Keycloak, PROF), 21722 / 21723"
  echo "  a tiffinbox-batch token for all four (client_credentials): $(tok $t tiffinbox-batch)"
  tb A "$JAR" 21720 > "$H/run/up-A" & tb B "$JARB" 21721 > "$H/run/up-B" & wait; cat "$H/run/up-A" "$H/run/up-B"
  chain A; chain B
  echo "  chain A = chain B (the filter names, in order): $([ "$(chain A | sed 's/^  //')" = "$(chain B | sed 's/^  //')" ] && echo yes || echo no)"
  echo "  A GET /api/v1/customers with the bearer token: $(api 21720 /api/v1/customers $t)"
  echo "  B GET /api/v1/customers with the bearer token: $(api 21721 /api/v1/customers $t)"
  echo "  A log lines naming OpaqueToken|Introspect|BearerToken: $($G -ciE 'OpaqueToken|Introspect|BearerToken' "$H/run/A/jvm.log")"
  tbstop A; tbstop B
  tb A2 "$JAR" 21722 $PROF > "$H/run/up-A2" & tb B2 "$JARB" 21723 $PROF > "$H/run/up-B2" & wait; cat "$H/run/up-A2" "$H/run/up-B2"
  chain A2 | sed 's/^/ A2/'; chain B2 | sed 's/^/ B2/'
  echo "  chain A2 = chain B2 (unit 25's profile, the filter names in order): $([ "$(chain A2 | sed 's/^  //')" = "$(chain B2 | sed 's/^  //')" ] && echo yes || echo no)"
  echo "  A2 GET /api/v1/customers with the bearer token: $(api 21722 /api/v1/customers $t)"
  echo "  B2 GET /api/v1/customers with the bearer token: $(api 21723 /api/v1/customers $t)"
  tbstop A2; tbstop B2; }

capture_introspect() { local t=$TV
  echo "INTROSPECT — Keycloak's introspection endpoint ($ISS/protocol/openid-connect/token/introspect) asked by curl; every answer as status · active · member count"
  echo "  tokens (client_credentials): batch $(tok $t/b1 tiffinbox-batch) · web $(tok $t/w1 tiffinbox-web)"
  echo "  batch: $(claims $t/b1)"
  echo "  web:   $(claims $t/w1)"
  echo "  batch's token asked by tiffinbox-rs (its aud has no tiffinbox-rs):  $(introspect $t/b1 tiffinbox-rs)"
  echo "  web's token asked by tiffinbox-rs:                                 $(introspect $t/w1 tiffinbox-rs)"
  echo "  a junk string asked by tiffinbox-rs:                               $(introspect junk tiffinbox-rs)"
  echo "  batch's token asked with NO client credentials:                    $(introspect $t/b1 none) · error_description: $("$PYV" -I -c "import json,sys; print(json.load(open(sys.argv[1])).get('error_description'))" $H/run/intro.json 2>/dev/null)"
  echo "  batch's token asked by its OWN client tiffinbox-batch (the wrong solution): $(introspect $t/b1 tiffinbox-batch)"
  echo "  Keycloak's event list (type · client · details.reason · count) — Keycloak's words:"; reasons; }

capture_opaque() { local t=$TV b0 b1 g0 g1 n
  echo "OPAQUE — H: after/'s jar, the profile \"opaque\": the shipped yaml's client-id (tiffinbox-rs), its introspection-uri set ON THE COMMAND LINE to this run's Keycloak (OPQ; the file names 127.0.0.1:18885), tiffinbox-rs's secret in H's config tree (secrets/spring/security/oauth2/resourceserver/opaquetoken/client-secret); 21724"
  TB_RS_SECRET=$SEC/kc/sec-rs tb H "$JAR" 21724 $OPQ > "$H/run/up-H"; cat "$H/run/up-H"
  chain H
  echo "  H's chain vs A's (default): $("$PYV" -I -c '
import re,sys
def names(p):
    m=re.search(r"Will secure (.*?) with filters: (.*)", open(p).read()); return [x.strip() for x in m.group(2).split(",")]
a=names(sys.argv[1]); h=names(sys.argv[2]); print("%d -> %d · added %s · removed %s" % (len(a), len(h), [x for x in h if x not in a], [x for x in a if x not in h]))' "$H/run/A/jvm.log" "$H/run/H/jvm.log")"
  echo "  H JwtDecoder in the log: $($G -c 'JwtDecoder' "$H/run/H/jvm.log") lines"
  echo "  H no token GET /api/v1/customers:                    $(api 21724 /api/v1/customers -)"
  echo "  H a junk string as the bearer token:                 $(echo -n 'not-a-token-at-all' > $t/junk; api 21724 /api/v1/customers $t/junk)"
  echo "  H batch's token (aud tiffinbox-api, account — no tiffinbox-rs): $(api 21724 /api/v1/customers $t/b1)"
  echo "AUDIENCE — one thing changed: an audience mapper adding tiffinbox-rs on tiffinbox-batch (admin REST), then a FRESH batch token"
  kcadmin; echo "  POST mapper aud-tiffinbox-rs: $($CK -o /dev/null -w '%{http_code}' -H @"$SEC/kc/bearer.hdr" -H 'Content-Type: application/json' --data '{"name":"aud-tiffinbox-rs","protocol":"openid-connect","protocolMapper":"oidc-audience-mapper","config":{"included.client.audience":"tiffinbox-rs","access.token.claim":"true","id.token.claim":"false"}}' "$K/admin/realms/tiffinbox/clients/$(cat $SEC/kc/id-tiffinbox-batch)/protocol-mappers/models")"
  echo "  a fresh batch token: $(tok $t/b2 tiffinbox-batch) · $(claims $t/b2)"
  echo "  the fresh token asked by tiffinbox-rs:     $(introspect $t/b2 tiffinbox-rs)"
  echo "  the fresh token asked by tiffinbox-batch:  $(introspect $t/b2 tiffinbox-batch)"
  echo "  the OLD batch token (minted before the mapper) asked by tiffinbox-rs: $(introspect $t/b1 tiffinbox-rs)"
  echo "  H the fresh token GET /api/v1/customers:  $(api 21724 /api/v1/customers $t/b2)"
  echo "  H the OLD token GET /api/v1/customers:    $(api 21724 /api/v1/customers $t/b1)"
  echo "  H the fresh token GET /dashboard (hasAuthority OWNER): $(api 21724 /dashboard $t/b2)"
  echo "COUNT — Keycloak's event list, INTROSPECT_TOKEN (tiffinbox-rs's successful introspections), around 3 API calls on H, then 3 on G"
  TB_RS_SECRET= tb G "$JAR" 21725 $PROF > "$H/run/up-G"; cat "$H/run/up-G"
  echo "  G (unit 25's jwt profile) the fresh token, one warm-up call: $(api 21725 /api/v1/customers $t/b2)"
  b0=$(events INTROSPECT_TOKEN); for n in 1 2 3; do echo "  H call $n: $(api 21724 /api/v1/customers $t/b2)"; done; sleep 2; b1=$(events INTROSPECT_TOKEN)
  echo "  INTROSPECT_TOKEN after H's 3 calls minus before: $((b1-b0))"
  g0=$(events INTROSPECT_TOKEN); for n in 1 2 3; do echo "  G call $n: $(api 21725 /api/v1/customers $t/b2)"; done; sleep 2; g1=$(events INTROSPECT_TOKEN)
  echo "  INTROSPECT_TOKEN after G's 3 calls minus before: $((g1-g0))"
  echo "REVOKE — the fresh token revoked at Keycloak (POST .../revoke, token_type_hint access_token, tiffinbox-batch's credentials), then asked again"
  echo "  revoke: $($CK -o /dev/null -w '%{http_code}' --data-urlencode "token@$t/b2" -d token_type_hint=access_token -d client_id=tiffinbox-batch --data-urlencode "client_secret@$SEC/kc/sec-batch" $ISS/protocol/openid-connect/revoke)"
  echo "  the revoked token asked by tiffinbox-rs: $(introspect $t/b2 tiffinbox-rs)"
  echo "  H (opaque) the revoked token: $(api 21724 /api/v1/customers $t/b2)"
  echo "  G (jwt)    the revoked token: $(api 21725 /api/v1/customers $t/b2)"
  echo "  the control, a token minted after the revoke: $(tok $t/b3 tiffinbox-batch) · H $(api 21724 /api/v1/customers $t/b3 | cut -d' ' -f1-2) · G $(api 21725 /api/v1/customers $t/b3 | cut -d' ' -f1-2)"
  local e; e=$(expof $t/b2); echo "  every OPAQUE / COUNT / REVOKE request made before the fresh token's exp: $([ "$(date +%s)" -lt "$e" ] && echo yes || echo NO)"; }

capture_exercise() { local t=$TV
  echo "EXERCISE — exercise/check.sh (behavioural, against THIS run's Keycloak and TiffinBox: the learner's file is APPLIED — a mapper list replaces tiffinbox-batch's mappers by admin REST; a yaml is the opaque profile file of a fresh TiffinBox — then a fresh batch token asks GET /api/v1/customers; PASS only on 200), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"
  local sh v f
  for v in broken solution refused; do
    case $v in broken) f=exercise/batch-mappers.json;; solution) f=exercise/solution/batch-mappers.json;; refused) f=exercise/refused/application-opaque.yaml;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then EX_H="$H" EX_SEC="$SEC" EX_K="$K" EX_JAR="$JAR" EX_PY="$PYV" /bin/bash exercise/check.sh "$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc"
      else EX_H="$H" EX_SEC="$SEC" EX_K="$K" EX_JAR="$JAR" EX_PY="$PYV" /bin/zsh -f exercise/check.sh "$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc"; fi
      echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($f): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"
    done
  done; }

capture_down() { local t=$TV
  echo "DOWN — the provider unavailable AFTER H and G started: paused (docker pause), then stopped (docker stop); a fresh token from before"
  echo "  a fresh batch token (the solution's mappers in place): $(tok $t/d tiffinbox-batch)"
  echo "  H (opaque) provider up:  $(api 21724 /api/v1/customers $t/d)"
  echo "  G (jwt)    provider up:  $(api 21725 /api/v1/customers $t/d)"
  dk pause $KCN > /dev/null; echo "  Keycloak paused: $(dk inspect -f '{{.State.Status}}' $KCN)"
  local s0 s1; s0=$(date +%s)
  echo "  H provider paused (curl --max-time 20): $(api 21724 /api/v1/customers $t/d --max-time 20) · curl gave up after >= 20 s: $([ $(( $(date +%s)-s0 )) -ge 20 ] && echo yes || echo no)"
  echo "  G provider paused (warm key cache):    $(api 21725 /api/v1/customers $t/d)"
  dk unpause $KCN > /dev/null; echo "  Keycloak unpaused: $(dk inspect -f '{{.State.Status}}' $KCN)"
  echo "  H provider back: $(api 21724 /api/v1/customers $t/d)"
  dk stop -t 5 $KCN > /dev/null; echo "  Keycloak stopped: $(dk inspect -f '{{.State.Status}}' $KCN) · listeners on $KP: $(listeners $KP)"
  s0=$(date +%s)
  echo "  H provider stopped (curl --max-time 20): $(api 21724 /api/v1/customers $t/d --max-time 20) · answered in < 20 s: $([ $(( $(date +%s)-s0 )) -lt 20 ] && echo yes || echo no)"
  echo "  H log (counts of phrases only; the log is never filed): Connection refused $($G -c 'Connection refused' $H/run/H/jvm.log) · AuthenticationServiceException $($G -c 'AuthenticationServiceException' $H/run/H/jvm.log)"
  echo "  G provider stopped (warm key cache):    $(api 21725 /api/v1/customers $t/d)"
  tbstop H; tbstop G; }

capture_sweep() { echo "SWEEP — the JVMs stopped, the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21700-21799: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21700&&$1<=21799' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit26/after 2>/dev/null)
  echo "HEAD:c10-tiffinbox = HEAD:c10-unit26/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo "no (not committed yet)")"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask26.py out < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP · TiffinBox on 21720-21726"
    "$PYV" -I -B harness/mask26.py run < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk26.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; [ -n "${C26_TRIAL:-}" ] || die "chk26 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
gwait "Keycloak" > /dev/null; KCUP=1; kcstart > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
capture_introspect > $H/out/introspect-raw.txt 2>&1 || { cat $H/out/introspect-raw.txt; die "introspect"; }; pub introspect $H/out/introspect-raw.txt
capture_opaque > $H/out/opaque-raw.txt 2>&1 || { cat $H/out/opaque-raw.txt; die "opaque"; }; pub opaque $H/out/opaque-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
echo "  (the solution's mappers set again for DOWN: $("$PYV" -I exercise/apply.py "$K" "$SEC" exercise/solution/batch-mappers.json))" > $H/out/down-raw.txt
capture_down >> $H/out/down-raw.txt 2>&1 || { cat $H/out/down-raw.txt; die "down"; }; pub down $H/out/down-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
{ echo "PLANTS — chk26's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk26.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
# receipts.md5 left out: it exists only after the first publish (md5 hex only), and the scan's file count must not depend on it (measured ev26)
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -name receipts.md5 -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
# the edit set: every line this unit ADDS (^+[^+] off before/ -> after/) — the anchor README's older lines predate this unit
$G -E '^\+[^+]' "$H/run/edit.diff" > "$H/run/edit-added.txt"; echo "$U/$H/run/edit-added.txt" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan26.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 scan refused (or a plant did not hit)"
cleanup
rm -f .r-*.out .r-*.run; for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed -e "s#$U#<unit>#g" $H/scan.txt > .r-scan.out
echo "== the captures (md5 of each published body; scan included — RED #527):"; for n in $NAMES scan; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
cp $H/out/md5s.txt $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the JVMs stopped, the container removed"
