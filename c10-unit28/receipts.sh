#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 28 "Refresh, Rotation and Revocation" — the receipts. HARNESS UNIT, NO ANCHOR CHANGE:
# before/ and after/ are links to ../c10-unit27/after (= c10-tiffinbox, tree read off git in the build capture). What runs: after/ built offline
# from a cp -c clone of the seed (C28_M2) — the web jar and the issuer jar; Keycloak 26.8.2 BY DIGEST (already on this Mac, --pull never,
# 127.0.0.1:21740 only, container c10s4b-u28-kc, rm -fv at the end) with a public PKCE client, an introspecting client and ONE throw-away user
# (harness/lib28.sh); TiffinBox from after/'s web jar: G (unit 25's profile "resource-server", its issuer-uri ON THE COMMAND LINE) and H (unit 26's
# profile "opaque", its introspection-uri ON THE COMMAND LINE, tiffinbox-rs's secret in its config tree); the issuer from after/'s issuer jar with
# a refresh-capable client passed ON THE COMMAND LINE (and, for the rotation rows, its token setting reuse-refresh-tokens=false ON THE COMMAND
# LINE — the shipped issuer yaml says nothing about refresh tokens); J (unit 25's profile, issuer-uri = the issuer) for unit 27's revoke rows.
# curl is every client.
#   C28_M2=<clone> ./receipts.sh           every capture, each checked by harness/chk28.py, compared with receipts.md5 (exit 0 only when all equal)
#   C28_M2=<clone> ./receipts.sh publish   the same, then receipts.md5 written
# Run values (the admin password, the user's password, client secrets, config trees, every token, code, verifier, state): 600 files in a fresh
# 700 folder under $TMPDIR, deleted at exit — captures carry names, statuses, counts, lengths. S4-a v2 (harness/scan28.py, plants first, this
# run's values as substrings) over every file of the unit and every capture before anything is published. Unit 28 has NO token on screen.
# Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask28.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C28_RUN:-0}
GITD=${C28_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
M2=${C28_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C28_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
KCUP=0; PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" rm -fv c10s4b-u28-kc > /dev/null 2>&1; KCUP=0; }
  rm -rf "${H:?}/run" "${H:?}/build" "${H:?}/ex" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "${SEC:?}"; }
trap 'echo "*** interrupted - cleaned up (JVMs, container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib28.sh || die "harness/lib28.sh"
SEC=$(mktemp -d -t c10u28s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV
(umask 077; for f in sec-issuer sec-issuer-web issuer-user-pw; do openssl rand -hex 16 | tr -d '\n' > "$SEC/$f"; done
 "$PYV" -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'tiffinbox-web:'+open(sys.argv[1],'rb').read().strip()).decode())" "$SEC/sec-issuer-web" > "$SEC/web.hdr"
 "$PYV" -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'tiffinbox-batch:'+open(sys.argv[1],'rb').read().strip()).decode())" "$SEC/sec-issuer" > "$SEC/batch.hdr")

echo "== c10-unit28 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own ports apart), the load ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4b-u28-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&!($1>=21700&&$1<=21749)' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  local l1 l5; l1=$(sysctl -n vm.loadavg | awk '{print $2}'); l5=$(sysctl -n vm.loadavg | awk '{print $3}')
  awk -v l="$l1" -v m="$l5" 'BEGIN{exit !(l>=8 || m>=8)}' && hit="$hit load[$l1 $l5]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (1-minute and 5-minute load < 8)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "${H:?}/run" "${H:?}/out" "${H:?}/build" "${H:?}/ex"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"
JAR=$U/$H/build/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
IJAR=$U/$H/build/tiffinbox-issuer/target/tiffinbox-issuer-1.0.0.jar
PROF="--spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=$ISS"
OPQ="--spring.profiles.active=opaque --spring.security.oauth2.resourceserver.opaquetoken.introspection-uri=$OIDC/token/introspect"
JPROF="--spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=$I"
REUSE=--spring.security.oauth2.authorizationserver.client.web.token.reuse-refresh-tokens=false
TV=$SEC/t; mkdir -p "$TV"; chmod 700 "$TV"

capture_build() { local SJ BJ RSJ
  echo "BUILD — no anchor change: before/ and after/ are links; after/ built offline from the seed clone, tests skipped (unit 27's lane ran mvn verify WITH the ITs x3 on this same tree)"
  echo "the links: before/ -> $(readlink before) · after/ -> $(readlink after)"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit27/after 2>/dev/null)
  echo "S10.2 by git (no JVM needed: nothing of TiffinBox changes): HEAD:c10-tiffinbox = HEAD:c10-unit27/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo "yes (tree ${t1:0:8})" || echo no)"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after/ ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "c10-tiffinbox: files changed against HEAD (git status --porcelain): $(git -C "$GITD" status --porcelain -- c10-tiffinbox 2>/dev/null | wc -l | tr -d ' ')"
  cp -c -R after/ "${H:?}/build" && rm -rf "${H:?}/build"/*/target
  (cd "$H/build" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build.log" 2>&1; echo $? > "$U/$H/run/build.rc")
  echo "mvn -o package (after/): exit $(cat "$H/run/build.rc") · Downloading from: $($G -c 'Downloading from' "$H/run/build.log") · the web jar: $([ -f "$JAR" ] && echo present || echo ABSENT) · the issuer jar: $([ -f "$IJAR" ] && echo present || echo ABSENT)"
  local Y=after/tiffinbox-issuer/src/main/resources/application.yaml
  echo "the SHIPPED issuer yaml: clients registered $($G -cE '^ +client-id:' $Y) ($($G -E '^ +client-id:' $Y | sed 's/^ *client-id: *//' | paste -sd' ' -)) · grant types: $($G -E '^ +authorization-grant-types:' $Y | sed 's/^ *authorization-grant-types: *//') · lines naming refresh: $($G -ci 'refresh' $Y) · lines naming reuse: $($G -ci 'reuse' $Y)"
  SJ=$(unzip -Z1 "$IJAR" | $G -o 'BOOT-INF/lib/spring-security-oauth2-authorization-server-[0-9.]*jar'); BJ=$(unzip -Z1 "$IJAR" | $G -o 'BOOT-INF/lib/spring-boot-security-oauth2-authorization-server-[0-9.]*jar')
  mkdir -p "$H/run/sj"; (cd "$H/run/sj" && unzip -q -o "$IJAR" "$SJ" "$BJ" && unzip -q -o "$SJ" 'org/*' && unzip -q -o "$BJ" 'org/*')
  local P=org/springframework/security/oauth2/server/authorization
  echo "WHOSE WORDS / WHOSE SETTING (read off the issuer's boot jar: ${SJ#BOOT-INF/lib/}, ${BJ#BOOT-INF/lib/}):"
  echo "  javap -c ${P##*/}/authentication/OAuth2RefreshTokenAuthenticationProvider: isReuseRefreshTokens calls $($JAVA_HOME/bin/javap -c -p "$H/run/sj/$P/authentication/OAuth2RefreshTokenAuthenticationProvider.class" | $G -c 'isReuseRefreshTokens') · the error code it throws (ldc String invalid_grant): $($JAVA_HOME/bin/javap -c -p "$H/run/sj/$P/authentication/OAuth2RefreshTokenAuthenticationProvider.class" | $G -c 'String invalid_grant')"
  echo "  javap ${P##*/}/settings/TokenSettings: $($JAVA_HOME/bin/javap -p "$H/run/sj/$P/settings/TokenSettings.class" | $G -oE 'boolean isReuseRefreshTokens\(\)' | head -1) · its builder default (javap -c builder: reuseRefreshTokens(true)): $($JAVA_HOME/bin/javap -c -p "$H/run/sj/$P/settings/TokenSettings.class" | $G -B2 'reuseRefreshTokens:(Z)' | $G -c 'iconst_1')"
  echo "  the Boot property's home (javap, ${BJ#BOOT-INF/lib/}): $(cd "$H/run/sj" && for c in $(find org/springframework/boot -name 'OAuth2AuthorizationServerProperties$Token.class'); do $JAVA_HOME/bin/javap -p "$c" | $G -oE 'private boolean reuseRefreshTokens' | sed "s#\$# in ${c##*/}#"; done)"
  RSJ=$(unzip -Z1 "$JAR" | $G -o 'BOOT-INF/lib/spring-security-oauth2-resource-server-[0-9.]*jar'); mkdir -p "$H/run/rsj"; (cd "$H/run/rsj" && unzip -q -o "$JAR" "$RSJ")
  echo "  \"Provided token isn't active\" in the web jar's ${RSJ#BOOT-INF/lib/}: $(cd "$H/run/rsj" && for e in $(unzip -Z1 "$RSJ" | $G '\.class$'); do unzip -p "$RSJ" "$e" | strings | $G -q "Provided token isn't active" && echo "${e##*/}"; done | paste -sd' ' -)"; }

capture_refresh() { local t=$TV
  echo "REFRESH — Owed (1): a user sign-in at Keycloak (pkce-cli, code flow + PKCE, curl as the throw-away user), its refresh token used, reused, rotated, revoked"
  echo "1 the realm default (nothing set): $(realmread)"
  echo "  sign-in L1: $(login L1) · the user's sessions (admin REST, a count): $(sessions)"
  shape $t/L1.json | sed 's/^/ L1/'
  echo "  L1's refresh token asked at the introspection endpoint by tiffinbox-rs: $(intro $t/L1.rt)"
  echo "2 refresh (grant_type=refresh_token, pkce-cli):"
  echo "  RT1 first use:  $(refresh $t/L1.rt R1) · a new refresh token came back, a different string from RT1: $(differs $t/R1.rt $t/L1.rt)"
  shape $t/R1.json | sed 's/^/ R1/'
  echo "3 the realm default and the OLD refresh token:"
  echo "  RT1 second use: $(refresh $t/L1.rt R1b)"
  echo "  RT2 (from the first use): $(refresh $t/R1.rt R2)"
  echo "4 rotation enforced — realm PUT {revokeRefreshToken: true, refreshTokenMaxReuse: 0}: STATUS $(realmput '{"revokeRefreshToken":true,"refreshTokenMaxReuse":0}') · read back: $(realmread)"
  echo "  sign-in L3: $(login L3) · the user's sessions: $(sessions)"
  echo "  RT1 first use:  $(refresh $t/L3.rt S1) · a different string came back: $(differs $t/S1.rt $t/L3.rt)"
  echo "  S1's access token at userinfo before the reuse: $(userinfo $t/S1.at)"
  echo "  RT1 second use (the reuse): $(refresh $t/L3.rt S1b)"
  echo "  RT2 (the NEWER refresh token) after the reuse: $(refresh $t/S1.rt S2)"
  echo "  S1's access token at userinfo after the reuse: $(userinfo $t/S1.at)"
  echo "  S1's access token asked by tiffinbox-rs after the reuse: $(intro $t/S1.at)"
  echo "  the user's sessions after the reuse: $(sessions)"
  echo "  the control (rotation on, no reuse) — sign-in L4: $(login L4) · RT1: $(refresh $t/L4.rt T1) · RT2: $(refresh $t/T1.rt T2)"
  echo "  the realm PUT BACK {revokeRefreshToken: false, refreshTokenMaxReuse: 0}: STATUS $(realmput '{"revokeRefreshToken":false,"refreshTokenMaxReuse":0}') · read back: $(realmread)"
  echo "5 a REFRESH token revoked (POST .../revoke, token_type_hint refresh_token), then used:"
  echo "  sign-in L5: $(login L5) · revoke L5's refresh token: $(revoke $t/L5.rt refresh_token)"
  echo "  L5's refresh token after the revoke: $(refresh $t/L5.rt U1)"
  echo "  L5's access token after its refresh token's revoke: tiffinbox-rs $(intro $t/L5.at) · userinfo $(userinfo $t/L5.at)"
  echo "6 revoking an ACCESS token — three APIs: Keycloak's userinfo, H (TiffinBox, unit 26's opaque profile: introspection-uri ON THE COMMAND LINE = this realm, client-id tiffinbox-rs from the shipped yaml, its secret in H's config tree) and G (TiffinBox, unit 25's profile: issuer-uri ON THE COMMAND LINE = this realm); after/'s web jar"
  gwait "G and H" | tail -1
  TB_RS_SECRET=$SEC/kc/sec-rs tb H "$JAR" 21724 $OPQ || return 1
  tb G "$JAR" 21722 $PROF || return 1
  chain H | sed 's/^/ H/'; chain G | sed 's/^/ G/'
  echo "  sign-in L6: $(login L6)"
  echo "  before: userinfo $(userinfo $t/L6.at) · H $(api 21724 /api/v1/customers $t/L6.at) · G $(api 21722 /api/v1/customers $t/L6.at)"
  echo "  revoke L6's ACCESS token (token_type_hint access_token): $(revoke $t/L6.at access_token)"
  echo "  after: Keycloak's userinfo: $(userinfo $t/L6.at)"
  echo "  after: H (asks Keycloak):  $(api 21724 /api/v1/customers $t/L6.at)"
  echo "  after: G (signature only): $(api 21722 /api/v1/customers $t/L6.at)"
  echo "  after: tiffinbox-rs asks Keycloak: $(intro $t/L6.at)"
  echo "  the control, a FRESH sign-in L7 (not revoked): $(login L7) · userinfo $(userinfo $t/L7.at) · H $(api 21724 /api/v1/customers $t/L7.at) · G $(api 21722 /api/v1/customers $t/L7.at)"
  echo "  every request on L6's access token made before its exp: $([ "$(date +%s)" -lt "$("$PYV" -I -c 'import sys,json,base64; t=open(sys.argv[1]).read().split("."); print(json.loads(base64.urlsafe_b64decode(t[1]+"="*(-len(t[1])%4)))["exp"])' $t/L6.at)" ] && echo yes || echo NO)"
  echo "7 Keycloak's own words off its event list (REFRESH_TOKEN_ERROR / USER_INFO_REQUEST_ERROR · error · details.reason · count):"; kcwords; }

capture_wrong() { local t=$TV
  echo "WRONG — Owed (2), the wrong solution: revoking the ACCESS token (L6's, revoked in REFRESH 6) does not end the sign-in"
  echo "  L6's refresh token after its access token's revoke: $(refresh $t/L6.rt W1)"
  echo "  a full new token set: access_token $([ -s $t/W1.at ] && echo present || echo absent) · refresh_token $([ -s $t/W1.rt ] && echo present || echo absent) · id_token $([ -s $t/W1.it ] && echo present || echo absent) · the new refresh token differs from L6's: $(differs $t/W1.rt $t/L6.rt)"
  echo "  the new access token: userinfo $(userinfo $t/W1.at) · H $(api 21724 /api/v1/customers $t/W1.at) · G $(api 21722 /api/v1/customers $t/W1.at)"
  echo "  L6's REVOKED access token at G (signature only), asked again: $(api 21722 /api/v1/customers $t/L6.at)"
  stop G; stop H; }

capture_spring() { local t=$TV
  echo "SPRING — Owed (3): the issuer (after/'s tiffinbox-issuer boot jar, its own JVM, 127.0.0.1:21720). THE RUN'S SETTINGS, not the shipped yaml: a second client registered ON THE COMMAND LINE (registration key \"web\", client-id tiffinbox-web: authorization_code + refresh_token, PKCE required, consent off, client_secret_basic, redirect 127.0.0.1:21749 never bound) and Boot's user asha (spring.security.user.name ON THE COMMAND LINE, the password in the config tree); tiffinbox-batch as the shipped yaml registers it"
  gwait "the issuer" | tail -1
  echo "-- 1 the issuer's default (reuse-refresh-tokens not set)"; issuer SD || return 1
  echo "  sign-in A: $(ssignin A)"
  echo "  A's response: $("$PYV" -I -c "import json,sys; d=json.load(open(sys.argv[1])); print('members %d %s · expires_in %s' % (len(d), sorted(d), d.get('expires_in')))" $t/A.json)"
  echo "  A's refresh token, by a test: $(opaque $t/A.rt)"
  echo "  RT1 first use:  $(srefresh $t/A.rt B) · the refresh token that came back is a different string: $(differs $t/B.rt $t/A.rt)"
  echo "  RT1 second use: $(srefresh $t/A.rt C) · a different string: $(differs $t/C.rt $t/A.rt)"
  echo "  the refresh token from the first use: $(srefresh $t/B.rt D)"
  echo "-- 2 unit 27's revoke rows, re-taken on THIS run (tiffinbox-batch, client_credentials; J = TiffinBox with unit 25's profile, issuer-uri ON THE COMMAND LINE = the issuer, 21708)"
  tb J "$JAR" 21708 $JPROF || return 1
  echo "  token: STATUS $(itok $t/b1) · J: $(api 21708 /api/v1/customers $t/b1)"
  echo "  introspect (Basic): STATUS $($CK -o $H/run/i1.json -w '%{http_code}' -H @"$SEC/batch.hdr" --data-urlencode "token@$t/b1" $I/oauth2/introspect) $(err $H/run/i1.json)"
  echo "  revoke (Basic, token_type_hint access_token): STATUS $($CK -o $H/run/rv.json -w '%{http_code}' -H @"$SEC/batch.hdr" --data-urlencode "token@$t/b1" -d token_type_hint=access_token $I/oauth2/revoke) · body <$(wc -c < $H/run/rv.json | tr -d ' ') bytes>"
  echo "  introspect after the revoke: STATUS $($CK -o $H/run/i2.json -w '%{http_code}' -H @"$SEC/batch.hdr" --data-urlencode "token@$t/b1" $I/oauth2/introspect) $(err $H/run/i2.json)"
  echo "  J after the revoke (signature only): $(api 21708 /api/v1/customers $t/b1)"
  stop J; stop SD
  echo "-- 3 the issuer with rotation: ON THE COMMAND LINE ${REUSE#--}"; issuer SF "$REUSE" || return 1
  echo "  sign-in E: $(ssignin E)"
  echo "  E's refresh token, by a test: $(opaque $t/E.rt)"
  echo "  RT1 first use:  $(srefresh $t/E.rt F) · a different string came back: $(differs $t/F.rt $t/E.rt)"
  echo "  RT1 second use (the reuse): $(srefresh $t/E.rt X)"
  echo "  the NEW refresh token (from the first use) after the reuse: $(srefresh $t/F.rt Y) · a different string came back: $(differs $t/Y.rt $t/F.rt)"
  stop SF; }

capture_exercise() {
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's file is APPLIED to a FRESH realm \"tiffinbox-ex\" made for the check on this run's Keycloak — a realm-settings JSON is PUT; a revoke request is SENT after the first refresh — then the stolen-token story: sign in, RT1 used, RT1 used AGAIN, the newer RT2; PASS only when the reuse is refused AND RT2 is refused (the sign-in ended); the realm deleted after), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"; local sh v f
  for v in broken solution refused; do
    case $v in broken) f=exercise/realm-refresh.json;; solution) f=exercise/solution/realm-refresh.json;; refused) f=exercise/refused/revoke-access-token.txt;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then EX_H="$H" EX_SEC="$SEC" EX_K="$K" EX_PY="$PYV" /bin/bash exercise/check.sh "$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc"
      else EX_H="$H" EX_SEC="$SEC" EX_K="$K" EX_PY="$PYV" /bin/zsh -f exercise/check.sh "$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc"; fi
      echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($f): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"
    done
  done; }

capture_sweep() { echo "SWEEP — the JVMs stopped, the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21700-21799: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21700&&$1<=21799' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit27/after 2>/dev/null)
  echo "measured at this capture: HEAD:c10-tiffinbox = HEAD:c10-unit27/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo no) · after/ links to ../c10-unit27/after: $([ "$(readlink after)" = ../c10-unit27/after ] && echo yes || echo no)"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask28.py out < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP · the issuer on 127.0.0.1:$IP · TiffinBox on 21708 / 21722 / 21724"
    "$PYV" -I -B harness/mask28.py run < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk28.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; [ -n "${C28_TRIAL:-}" ] || die "chk28 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
gwait "Keycloak" > /dev/null; KCUP=1; kcstart > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_refresh > $H/out/refresh-raw.txt 2>&1 || { cat $H/out/refresh-raw.txt; die "refresh"; }; pub refresh $H/out/refresh-raw.txt
capture_wrong > $H/out/wrong-raw.txt 2>&1 || { cat $H/out/wrong-raw.txt; die "wrong"; }; pub wrong $H/out/wrong-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
capture_spring > $H/out/spring-raw.txt 2>&1 || { cat $H/out/spring-raw.txt; die "spring"; }; pub spring $H/out/spring-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
{ echo "PLANTS — chk28's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk28.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; [ -n "${C28_TRIAL:-}" ] || die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
# receipts.md5 left out: it exists only after the first publish (md5 hex only), and the scan's file count must not depend on it (ev26's measured choice)
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -name receipts.md5 -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan28.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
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
