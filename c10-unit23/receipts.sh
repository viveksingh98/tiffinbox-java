#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 23 "OIDC: Identity on Top of OAuth2" — the receipts. ANCHOR CHANGE (⚑S4-5): the provider logout
# (OidcClientInitiatedLogoutSuccessHandler, postLogoutRedirectUri {baseUrl}/login?logout, only where registrations exist) + OidcLogoutTest and
# DefaultLogoutTest. before/ = U22's after, after/ = c10-tiffinbox byte for byte. What runs: before/ and after/ built OFFLINE (Maven -o from a
# seed clone, C23_M2) plus two HARNESS variants (never committed as TiffinBox): o23 = after/ + harness/WhoAmI23.java (GET /harness/whoami) and,
# at start, a second registration keycloak-plain (scope profile email, NO openid) on the command line; w23 = after/ with the wrong solution
# (deleteCookies("JSESSIONID") + invalidateHttpSession(true) in place of the handler). Jars on 21620 against Keycloak 26.8.2 BY DIGEST (already
# on this Mac, --pull never, 127.0.0.1:21622 only, container c10s4-u23-kc, rm -fv at the end); curl in front: curl plays the browser (S10.89 —
# say "curl", never "the browser"; Chrome is UNMEASURED here).
#   ./receipts.sh            every capture, each checked by harness/chk23.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
# Ports: 21620 TiffinBox · 21622 Keycloak · 21629 never bound. The exercise's check runs the unit's test with no port (MockMvc). The anchor's
# ITs (21890-21895) are verify's, never this script's.
# Run values (Keycloak's admin and users' passwords, the client secret, TiffinBox's generated secrets, every code, state, nonce, token, sid,
# at_hash and session id): 600 files in a fresh 700 folder under $TMPDIR, never printed, deleted at exit — captures carry names, statuses,
# lengths, md5 prefixes. TRACE on org.springframework.security.oauth2.client.web and ...web.authentication for o23 only; the JVM log is NEVER
# filed: the failure lines are counted and printed as the exception class + the OAuth2 error code. S4-a v2 (harness/scan23.py, plants first,
# this run's values as substrings too) over every unit file and capture before anything is published.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C23_RUN:-0}
GITD=${C23_REPO:-$D}
M2=${C23_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C23_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
KCUP=0; PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" rm -fv c10s4-u23-kc > /dev/null 2>&1; KCUP=0; }
  rm -rf "$H/run" "$H/build" "$H/bb" "$H/bo" "$H/bw" "$H/ex" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (JVMs, container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib23.sh || die "harness/lib23.sh"
SEC=$(mktemp -d -t c10u23s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit23 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own ports apart) ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4-u23-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&$1!=21622&&$1!=21620' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run" "$H/out" "$H/build" "$H/bb" "$H/bo" "$H/bw" "$H/ex"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"
JAR=$U/$H/build/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
JARB=$U/$H/bb/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
JARO=$U/$H/bo/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
JARW=$U/$H/bw/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
SECF=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
TRACE="--logging.level.org.springframework.security.oauth2.client.web=TRACE --logging.level.org.springframework.security.web.authentication=TRACE"
ISS="--spring.security.oauth2.client.provider.keycloak.issuer-uri=$K/realms/tiffinbox"
PLAIN="--spring.security.oauth2.client.registration.keycloak-plain.client-id=tiffinbox-web --spring.security.oauth2.client.registration.keycloak-plain.provider=keycloak --spring.security.oauth2.client.registration.keycloak-plain.client-name=Keycloak-without-openid --spring.security.oauth2.client.registration.keycloak-plain.scope=profile,email"

vname() { case $1 in build) echo after/;; bb) echo before/;; bo) echo o23;; bw) echo w23;; esac; }
capture_build() { local rc v
  echo "BUILD — after/ (= c10-tiffinbox) and before/ (= U22's after) built offline from the seed clone, tests skipped (mvn verify WITH the ITs x3 is the lane's, README)"
  for v in build:after bb:before bo:after bw:after; do cp -c -R "${v#*:}" "${H:?}/${v%%:*}" && rm -rf "${H:?}/${v%%:*}"/*/target; done
  cp harness/WhoAmI23.java "$H/bo/tiffinbox-web/src/main/java/com/tiffinbox/web/WhoAmI23.java"
  echo "variant o23 (harness): after/ + harness/WhoAmI23.java (GET /harness/whoami) - $(ls "$H/bo/tiffinbox-web/src/main/java/com/tiffinbox/web/WhoAmI23.java" | wc -l | tr -d ' ') file added"
  "$PYV" -I - "$H/bw/$SECF" <<'PY'
import sys
f=sys.argv[1]; t=open(f).read(); old="            http.logout(l -> l.logoutSuccessHandler(oidcLogout));\n"; n=t.count(old)
open(f,"w").write(t.replace(old,'            http.logout(l -> l.deleteCookies("JSESSIONID").invalidateHttpSession(true));   // the WRONG solution\n'))
print('variant w23 (the wrong solution): deleteCookies("JSESSIONID") + invalidateHttpSession(true) in place of the handler - %d line replaced' % n)
PY
  for v in build bb bo bw; do (cd "$H/$v" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build-$v.log" 2>&1; echo $? > "$U/$H/run/build-$v.rc") & done; wait
  for v in build bb bo bw; do echo "mvn -o package ($(vname $v)): exit $(cat "$H/run/build-$v.rc") · Downloading from: $($G -c 'Downloading from' "$H/run/build-$v.log") · the jar: $([ -f "$H/$v/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo present || echo ABSENT)"; done
  diff -ruN -x target before after > "$H/run/edit.diff"
  echo "before -> after (diff -ruN): files $($G -c '^+++ ' "$H/run/edit.diff") · added lines starting with a non-'+' character (^+[^+], blank lines excluded): $($G -cE '^\+[^+]' "$H/run/edit.diff") · added lines in all (^+ minus the +++ headers): $(( $($G -c '^+' "$H/run/edit.diff") - $($G -c '^+++ ' "$H/run/edit.diff") )) · removed lines (^-[^-]): $($G -cE '^-[^-]' "$H/run/edit.diff")"
  echo "the files: $($G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "numstat (read off the diff: added / removed lines per file):"; awk '/^\+\+\+ /{f=$2; sub(/^after\//,"",f); o[++n]=f; next} /^--- /{next} /^\+/{a[f]++} /^-/{r[f]++} END{for(i=1;i<=n;i++) print "  " a[o[i]]+0 " " r[o[i]]+0 " " o[i]}' "$H/run/edit.diff"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = c10-unit22/after byte for byte (diff -r, target excluded): $(diff -r -x target before ../c10-unit22/after > /dev/null 2>&1 && echo yes || echo no)"
  echo "WhoAmI23 / ProbeS4 / PROBE t23b / DRAFT in after/: $($G -rlE 'WhoAmI23|ProbeS4|PROBE t23b|DRAFT' after --include='*.java' --include='*.yaml' --include='*.xml' | wc -l | tr -d ' ') files"; }
logout_csrf() {  # logout_csrf JAR — GET /logout (Spring's confirmation page) and print its _csrf value into $SEC/csrf (a run value)
  $CH -c $1 -b $1 -o "$H/run/lo.html" $T/logout
  "$PYV" -I -c 'import re,sys; t=open(sys.argv[1]).read(); m=re.search(r"name=\"_csrf\"[^>]*value=\"([^\"]+)\"",t) or re.search(r"value=\"([^\"]+)\"[^>]*name=\"_csrf\"",t); open(sys.argv[2],"w").write(m.group(1) if m else "")' "$H/run/lo.html" "$SEC/csrf"
  remember "$(cat "$SEC/csrf")"; }
capture_default() { local o J=$SEC/jd
  echo "DEFAULT — after/'s jar, no profile, no registration (S10.2 / S10.100): the client starter, TiffinBoxOAuth2Users and the unit's logout code are on the class path"
  tb d23 "$JAR" || die "d23"
  chain d23
  echo "ClientRegistrationRepository: no registration properties in the default run; log lines naming OAuth2 / ClientRegistration: $($G -ciE 'oauth2|ClientRegistration' "$H/run/d23/jvm.log")"
  $CH -o "$H/run/login0.html" $T/login; echo "/login page: provider links (/oauth2/authorization/)=$($G -c '/oauth2/authorization/' "$H/run/login0.html") forms=$($G -c '<form' "$H/run/login0.html")"
  logout_csrf $J
  o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' --data-urlencode "_csrf@$SEC/csrf" $T/logout); echo "POST /logout (Accept: text/html, with the page's _csrf): $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  logout_csrf $J
  o=$(/usr/bin/curl -q --http1.1 -sS --max-time 20 -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' --data-urlencode "_csrf@$SEC/csrf" $T/logout); echo "POST /logout (no Accept header, with the page's _csrf): $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  tbstop d23; echo "d23 stopped"; }
# signin JAR REG [OTHERJAR] — "Sign in with" REG in a cookie jar, Keycloak's form, the callback. With OTHERJAR: the authorize URL of THIS jar
# carrying ANOTHER jar's nonce (A-2: crafted, not replayed). Prints the authorize shape and the callback answer; the callback URL kept in $SEC.
signin() { local jar=$1 reg=$2 other=${3:-} o L L2 CB tag; tag=$(basename "$jar")
  o=$($CH -c $jar -b $jar -o /dev/null -D - $T/oauth2/authorization/$reg); L=$(echo "$o" | hdr location)
  (umask 077; printf '%s' "$L" > "$SEC/auth-$tag.loc")
  if [ -n "$other" ]; then
    o=$($CH -c $other -b $other -o /dev/null -D - $T/oauth2/authorization/$reg); L2=$(echo "$o" | hdr location); (umask 077; printf '%s' "$L2" > "$SEC/auth-$tag-other.loc")
    L=$("$PYV" -I -c 'import sys,re; a,b=sys.argv[1],sys.argv[2]; nb=re.search(r"nonce=([^&]+)",b).group(1); print(re.sub(r"nonce=[^&]+","nonce="+nb,a,count=1))' "$L" "$L2")
    echo "    crafted: this jar's authorize URL with ANOTHER jar's nonce (state, challenge, redirect unchanged); nonces equal before: $("$PYV" -I -c 'import sys,re; f=lambda u: re.search(r"nonce=([^&]+)",u).group(1); print(f(sys.argv[1])==f(sys.argv[2]))' "$(cat "$SEC/auth-$tag.loc")" "$L2")"
  fi
  echo "    authorize -> $(shape "$L")"
  $CH -c $jar -b $jar -o "$H/run/kc-$tag.html" "$L"; CB=$(kclogin $jar "$H/run/kc-$tag.html" asha); [ "$CB" = NOFORM ] && { echo "    no Keycloak form"; return 1; }
  (umask 077; printf '%s' "$CB" > "$SEC/cb-$tag.loc")
  o=$($CH -c $jar -b $jar -o /dev/null -D - -w 'STATUS %{http_code}' "$CB"); echo "    callback: $(echo "$o" | st) Location: $(echo "$o" | hdr location)"; }
cnt() { $G -c -- "$1" "$H/run/o23/jvm.log"; }
waitcnt() {  # waitcnt PATTERN BEFORE — the count after a request, read until it moves or 3 s pass (the log flushed), never typed
  local i=0 n; n=$(cnt "$1"); while [ "$n" = "$2" ] && [ $i -lt 30 ]; do sleep 0.1; i=$((i+1)); n=$(cnt "$1"); done; echo "$n"; }
page() {  # page JAR — /login?error as that jar sees it: the alert text a person reads
  $CH -c $1 -b $1 -o "$H/run/page.html" "$T/login?error"; echo "$(alert "$H/run/page.html") · 'Invalid credentials' x$($G -o 'Invalid credentials' "$H/run/page.html" | wc -l | tr -d ' ')"; }
WHO="/usr/bin/curl -q --http1.1 -sS --max-time 20 -H Accept:text/plain"
failures() { $G -oE '(OAuth2AuthenticationException|OAuth2AuthorizationException)[^\[]{0,40}\[[a-z_]+\][^,;"]{0,150}' "$H/run/o23/jvm.log" | sed -E "s#$K#<keycloak>#g; s/(nonce|state|code|sid|at_hash)=[A-Za-z0-9_.-]{8,}/\1=<masked>/g" | sort | uniq -c | sed 's/^ */  /'; }
start_o23() { CLIENTSECRET=1 PLAINREG=1 tb o23 "$JARO" --spring.profiles.active=oauth2 $ISS $PLAIN $TRACE || die "o23"; }
capture_idtoken() { local J=$SEC/jar; mkdir -p "$J"; chmod 700 "$J"
  echo "IDTOKEN — o23 (after/ + the harness's whoami; registrations keycloak (openid profile email) and keycloak-plain (profile email)), TRACE on the two loggers"
  start_o23; chain o23
  echo "TRACE live: lines at TRACE level in the log after the start: $($G -c ' TRACE ' "$H/run/o23/jvm.log" | awk '{print ($1>0)?"yes":"no"}')"
  echo "--- 1 genuine OIDC sign-in (registration keycloak)"
  signin $J/g keycloak
  echo "    whoami: $($WHO -b $J/g $T/harness/whoami)"
  echo "    the page a person sees first (/login, fresh jar): $($CH -o "$H/run/p0.html" $T/login; alert "$H/run/p0.html")"; }
capture_nonce() { local J=$SEC/jar n0 n1 a0 a1
  echo "NONCE — the same o23 JVM; counts read off its TRACE log before -> after (read until moved or 3 s), the lines never filed"
  echo "--- 2 the nonce check: crafted (another jar's nonce, A-2)"
  n0=$(cnt '\[invalid_nonce\]'); a0=$(cnt '\[authorization_request_not_found\]')
  signin $J/n keycloak $J/n2
  n1=$(waitcnt '\[invalid_nonce\]' "$n0")
  echo "    TRACE [invalid_nonce] lines: $n0 -> $n1 · [authorization_request_not_found]: $a0 -> $(cnt '\[authorization_request_not_found\]') · whoami after: $($WHO -o /dev/null -w '%{http_code}' -b $J/n $T/harness/whoami)"
  echo "    the page (/login?error, this jar): $(page $J/n)"
  echo "--- 3 a replayed callback (its own row: never voiced as the nonce check)"
  signin $J/r keycloak
  n0=$(cnt '\[invalid_nonce\]'); a0=$(cnt '\[authorization_request_not_found\]')
  local o; o=$($CH -c $J/r -b $J/r -o /dev/null -D - -w 'STATUS %{http_code}' "$(cat "$SEC/cb-r.loc")")
  a1=$(waitcnt '\[authorization_request_not_found\]' "$a0")
  echo "    the same callback again, same jar (signed in): $(echo "$o" | st) Location: $(echo "$o" | hdr location) · TRACE [authorization_request_not_found]: $a0 -> $a1 · [invalid_nonce]: $n0 -> $(cnt '\[invalid_nonce\]') (unchanged)"
  echo "    whoami after the replay: $($WHO -o /dev/null -w '%{http_code}' -b $J/r $T/harness/whoami)"
  echo "    the page (/login?error, this jar): $(page $J/r)"; }
capture_userinfo() { local J=$SEC/jar u0 u1
  echo "USERINFO — (a) TiffinBox without openid (registration keycloak-plain, same o23 JVM); (b) Keycloak's userinfo read DIRECTLY by curl (S10.103)"
  echo "--- 4 sign-in with keycloak-plain (scope profile email, no openid)"
  u0=$(cnt '\[invalid_user_info_response\]')
  signin $J/p keycloak-plain
  u1=$(waitcnt '\[invalid_user_info_response\]' "$u0")
  echo "    TRACE [invalid_user_info_response] lines: $u0 -> $u1 · whoami after: $($WHO -o /dev/null -w '%{http_code}' -b $J/p $T/harness/whoami)"
  echo "    the page (/login?error, this jar): $(page $J/p)"
  echo "--- the failure lines of this JVM (exception class + OAuth2 error code; values masked; counts):"; failures
  tbstop o23; echo "o23 stopped"
  echo "--- 5 Keycloak's own userinfo answer, curl only (TiffinBox stopped): client tiffinbox-web, code flow by curl, one code per exchange (S10.97)"
  kcflow pl "profile email"; kcflow oi "openid profile email"
  echo "--- 6 #433 (U21's before-state): token A (scope openid) at userinfo BEFORE and AFTER its code is replayed"
  kcreplay oi; }
urlenc() { "$PYV" -I -c 'import sys,urllib.parse as u; print(u.quote(sys.argv[1],safe=""))' "$1"; }
basic_hdr() { "$PYV" -I -c 'import sys,base64; s=open(sys.argv[1]).read().strip(); open(sys.argv[2],"w").write("Authorization: Basic "+base64.b64encode(("tiffinbox-web:"+s).encode()).decode())' "$SEC/kc/client-secret" "$SEC/kc/basic.hdr"; chmod 600 "$SEC/kc/basic.hdr"; }
UIPY='import json,sys
t=open(sys.argv[1]).read()
try:
    d=json.loads(t)
except Exception:
    print("not JSON (%d bytes)" % len(t)); sys.exit()
if "error" in d: print(dict((k, d[k]) for k in ("error", "error_description") if k in d))
else: print("claim names (%d) %s" % (len(d), sorted(d)))'
uishow() {  # uishow LABEL — GET userinfo with LABEL's access token: Keycloak's status, its WWW-Authenticate header, the body's names / error fields
  local o s w b; o=$($CK -o "$SEC/kc/ui-$1.body" -D - -w 'STATUS %{http_code}' -H @"$SEC/kc/ui-$1.hdr" $K/realms/tiffinbox/protocol/openid-connect/userinfo)
  s=$(echo "$o" | st); w=$(echo "$o" | hdr www-authenticate | sed -E 's/realm="[^"]*"/realm="<realm>"/'); b=$("$PYV" -I -c "$UIPY" "$SEC/kc/ui-$1.body")
  echo "      userinfo: $s · WWW-Authenticate: $w · body: $b"; }
kcflow() {  # kcflow LABEL SCOPE — authorize (fresh jar) -> Keycloak's form -> the code (not sent to TiffinBox) -> token (Basic) -> userinfo
  local J=$SEC/jar/f-$1 st L CB o t0 t1; basic_hdr
  st=$(openssl rand -hex 16); remember "$st"
  L="$K/realms/tiffinbox/protocol/openid-connect/auth?response_type=code&client_id=tiffinbox-web&scope=$(urlenc "$2")&state=$st&redirect_uri=$(urlenc "$T/login/oauth2/code/keycloak")"
  $CH -c $J -b $J -o "$H/run/f-$1.html" "$L"; CB=$(kclogin $J "$H/run/f-$1.html" asha); t0=$(date +%s)
  (umask 077; printf '%s' "$CB" > "$SEC/f-$1.loc"; "$PYV" -I -c 'import sys,urllib.parse as u; print(u.parse_qs(u.urlsplit(sys.argv[1]).query)["code"][0],end="")' "$CB" > "$SEC/kc/f-$1.code")
  echo "    [$2] authorize -> Keycloak's form -> $(shape "$CB")"
  o=$($CK -o "$SEC/kc/tok-$1.json" -w 'STATUS %{http_code}' -H @"$SEC/kc/basic.hdr" -d grant_type=authorization_code --data-urlencode "code@$SEC/kc/f-$1.code" --data-urlencode "redirect_uri=$T/login/oauth2/code/keycloak" $K/realms/tiffinbox/protocol/openid-connect/token); t1=$(date +%s)
  echo "      token (the code's first use, age=$((t1-t0)) s): $(echo "$o" | st) · $("$PYV" -I -c '
import json,sys,base64
d=json.load(open(sys.argv[1])); out=["fields %s" % sorted(d), "scope=%s" % " ".join(sorted(d.get("scope","").split()))]
it=d.get("id_token")
if it:
    p=it.split(".")[1]; c=json.loads(base64.urlsafe_b64decode(p+"="*(-len(p)%4)))
    out.append("id_token: %d parts, claim names (%d) %s, iss=%s aud=%s" % (len(it.split(".")), len(c), sorted(c), c.get("iss"), c.get("aud")))
else: out.append("id_token: absent")
open(sys.argv[2],"w").write("Authorization: Bearer "+d["access_token"])
print(" · ".join(out))' "$SEC/kc/tok-$1.json" "$SEC/kc/ui-$1.hdr")"
  chmod 600 "$SEC/kc/ui-$1.hdr"; uishow $1; }
kcreplay() {  # kcreplay LABEL — LABEL's code (already exchanged once, just above) sent to the token endpoint a second time; A at userinfo after
  local o; echo "    A = the access token of [openid profile email] above; at userinfo BEFORE the replay:"; uishow $1
  o=$($CK -o "$SEC/kc/rep-$1.json" -w 'STATUS %{http_code}' -H @"$SEC/kc/basic.hdr" -d grant_type=authorization_code --data-urlencode "code@$SEC/kc/f-$1.code" --data-urlencode "redirect_uri=$T/login/oauth2/code/keycloak" $K/realms/tiffinbox/protocol/openid-connect/token)
  echo "    the same code again (its second use; the first was the genuine exchange above): $(echo "$o" | st) · $("$PYV" -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print({k:d[k] for k in ("error","error_description") if k in d})' "$SEC/kc/rep-$1.json")"
  echo "    A at userinfo AFTER the replay:"; uishow $1; }
COOKPY='import sys
h=[l.strip() for l in sys.stdin.read().splitlines() if l.lower().startswith("set-cookie:")]
n=[l.split(":",1)[1].strip().split("=",1)[0] for l in h]
z=[l.split(":",1)[1].strip().split("=",1)[0] for l in h if "max-age=0" in l.lower()]
print("Set-Cookie on the answer: %s · cleared (Max-Age=0): %s" % (sorted(n), sorted(z)))'
lopair() {  # lopair LABEL JAR — sign in, POST /logout, follow a provider logout, GET /customers/new, "Sign in with" again in the SAME jar
  local lbl=$1 jar=$2 J=$SEC/jar/lo-$1 o LO L L2
  CLIENTSECRET=1 tb $lbl "$jar" --spring.profiles.active=oauth2 $ISS || die "$lbl"
  o=$($CH -c $J -b $J -o /dev/null -D - $T/oauth2/authorization/keycloak); L=$(echo "$o" | hdr location); (umask 077; printf '%s' "$L" > "$SEC/auth-lo-$lbl.loc")
  $CH -c $J -b $J -o "$H/run/kc-lo.html" "$L"; L2=$(kclogin $J "$H/run/kc-lo.html" asha); (umask 077; printf '%s' "$L2" > "$SEC/cb-lo-$lbl.loc")
  o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' "$L2"); echo "  [$lbl] sign-in (password form posted): callback $(echo "$o" | st) Location: $(echo "$o" | hdr location) · GET /customers/new (any signed-in user): $($CH -b $J -o /dev/null -w '%{http_code}' $T/customers/new)"
  logout_csrf $J
  o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' --data-urlencode "_csrf@$SEC/csrf" $T/logout); LO=$(echo "$o" | hdr location); (umask 077; printf '%s' "$LO" > "$SEC/lo-$lbl.loc")
  local ck; ck=$(echo "$o" | "$PYV" -I -c "$COOKPY")
  echo "  [$lbl] POST /logout: $(echo "$o" | st) -> $(shape "$LO") · $ck"
  if echo "$LO" | $G -q "$K/"; then o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' "$LO"); echo "  [$lbl] Keycloak's logout endpoint: $(echo "$o" | st) -> $(echo "$o" | hdr location)"; fi
  echo "  [$lbl] GET /customers/new after logout: $($CH -b $J -o /dev/null -w '%{http_code}' $T/customers/new)"
  o=$($CH -c $J -b $J -o /dev/null -D - $T/oauth2/authorization/keycloak); L=$(echo "$o" | hdr location)
  o=$($CH -c $J -b $J -o "$H/run/kc-lo2.html" -D - -w 'STATUS %{http_code}' "$L"); L2=$(echo "$o" | hdr location)
  if [ -n "$L2" ]; then (umask 077; printf '%s' "$L2" > "$SEC/cb-lo2-$lbl.loc")
    echo "  [$lbl] \"Sign in with\" again, SAME jar: Keycloak answers $(echo "$o" | st) -> $(shape "$L2") · password form: $($G -c kc-form-login "$H/run/kc-lo2.html") (NO password asked)"
    o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' "$L2"); echo "  [$lbl] ... TiffinBox's callback $(echo "$o" | st) -> $(echo "$o" | hdr location) · GET /customers/new: $($CH -b $J -o /dev/null -w '%{http_code}' $T/customers/new)"
  else echo "  [$lbl] \"Sign in with\" again, SAME jar: Keycloak answers $(echo "$o" | st) · password form: $($G -c kc-form-login "$H/run/kc-lo2.html")"; fi
  tbstop $lbl; }
kclogouts() { kcadmin; $CK -o "$SEC/kc/events.json" -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/events?max=100"
  "$PYV" -I -c 'import json,sys; e=json.load(open(sys.argv[1])); print("LOGOUT events: %d %s · events in all: %d" % (sum(1 for x in e if x.get("type")=="LOGOUT"), sorted({x.get("clientId") for x in e if x.get("type")=="LOGOUT"}), len(e)))' "$SEC/kc/events.json"; }
capture_logout() {
  echo "LOGOUT — the hook's pair (fresh JVM each, Keycloak by digest; the provider's event list cleared before, read after each round)"
  kcadmin; echo "  Keycloak's event list cleared (DELETE /admin/realms/tiffinbox/events): $($CK -o /dev/null -w '%{http_code}' -X DELETE -H @"$SEC/kc/bearer.hdr" $K/admin/realms/tiffinbox/events)"
  lopair lo-default "$JARB"; echo "  Keycloak's own list after the default round: $(kclogouts)"
  lopair lo-oidc "$JAR"; echo "  Keycloak's own list after this unit's round: $(kclogouts)"; }
capture_wrong() {
  echo "WRONG — the variant jar w23: deleteCookies(\"JSESSIONID\") + invalidateHttpSession(true) on the default logout (never committed)"
  kcadmin; echo "  Keycloak's event list cleared (DELETE /admin/realms/tiffinbox/events): $($CK -o /dev/null -w '%{http_code}' -X DELETE -H @"$SEC/kc/bearer.hdr" $K/admin/realms/tiffinbox/events)"
  lopair lo-wrong "$JARW"; echo "  Keycloak's own list after the wrong solution's round: $(kclogouts)"; }
capture_exercise() { local sh v lbl
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's TiffinBoxSecurity.java in a copy of after/, OidcLogoutTest run offline; PASS only when it runs and passes), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"
  for sh in bash zsh; do
    for v in broken solution refused; do
      case $v in broken) set -- "$U/exercise/TiffinBoxSecurity.java";; solution) set -- "$U/exercise/solution/TiffinBoxSecurity.java";; refused) set -- "$U/exercise/refused/TiffinBoxSecurity.java";; esac
      if [ $sh = bash ]; then (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/bash exercise/check.sh "$@" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") &
      else (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/zsh -f exercise/check.sh "$@" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") & fi
    done; wait
  done
  for sh in bash zsh; do for v in broken solution refused; do
    case $v in broken) lbl="exercise/TiffinBoxSecurity.java";; solution) lbl="exercise/solution/TiffinBoxSecurity.java";; refused) lbl="exercise/refused/TiffinBoxSecurity.java";; esac
    echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($lbl): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"; done; done; }
capture_sweep() { echo "SWEEP — the JVMs stopped, the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21600-21699: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21600&&$1<=21699' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit23/after 2>/dev/null)
  echo "HEAD:c10-tiffinbox = HEAD:c10-unit23/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo "no (not committed yet)")"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask23.py out < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP · TiffinBox on $TP"
    "$PYV" -I -B harness/mask23.py run < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk23.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; [ -n "${C23_TRIAL:-}" ] || die "chk23 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
gwait "the default run" > /dev/null; capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
gwait "Keycloak" > /dev/null; KCUP=1; kcstart > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_idtoken > $H/out/idtoken-raw.txt 2>&1 || { cat $H/out/idtoken-raw.txt; die "idtoken"; }; pub idtoken $H/out/idtoken-raw.txt
capture_nonce > $H/out/nonce-raw.txt 2>&1 || { cat $H/out/nonce-raw.txt; die "nonce"; }; pub nonce $H/out/nonce-raw.txt
capture_userinfo > $H/out/userinfo-raw.txt 2>&1 || { cat $H/out/userinfo-raw.txt; die "userinfo"; }; pub userinfo $H/out/userinfo-raw.txt
capture_logout > $H/out/logout-raw.txt 2>&1 || { cat $H/out/logout-raw.txt; die "logout"; }; pub logout $H/out/logout-raw.txt
capture_wrong > $H/out/wrong-raw.txt 2>&1 || { cat $H/out/wrong-raw.txt; die "wrong"; }; pub wrong $H/out/wrong-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
{ echo "PLANTS — chk23's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk23.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
$G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed "s#^#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan23.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 scan refused (or a plant did not hit)"
cleanup
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed "s#$U#<unit>#g" $H/scan.txt > .r-scan.txt
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
cp $H/out/md5s.txt $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the JVMs stopped, the container removed"
