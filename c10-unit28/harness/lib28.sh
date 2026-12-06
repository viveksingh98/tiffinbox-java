# c10-unit28/harness/lib28.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never TiffinBox's.
# Keycloak BY THE DIGEST already on this Mac (`--pull never`), 127.0.0.1:21740 only, container c10s4b-u28-kc, removed with its volumes (`rm -fv`)
# at the end of every run. The realm "tiffinbox" by one admin-REST POST with run-generated values (600 files under $SEC/kc) holds:
#   pkce-cli       a PUBLIC client, standard flow + PKCE S256 only (direct access grants OFF), redirect http://127.0.0.1:21749/callback (never
#                  bound — curl reads the code off the Location header), an audience mapper "aud-tiffinbox-rs" (unit 26's precondition: Keycloak
#                  introspects a token as active only for a client in its aud)
#   tiffinbox-rs   confidential, NO flow at all: only the credentials TiffinBox's opaque path (H) and curl introspect with
#   asha           ONE throw-away realm user (the password generated per run, 600) — a user's tokens are never printed: names, statuses, counts,
#                  lengths. Refresh tokens are never filed in any form beyond a length.
# The realm's token lifetimes are NOT set by this script (Keycloak's realm defaults) — they are READ back by admin REST and off the tokens.
# The issuer (Spring Authorization Server) is after/'s tiffinbox-issuer boot jar in ITS OWN JVM on 127.0.0.1:21720; the refresh-capable client
# and Boot's user are passed ON THE COMMAND LINE (never the shipped yaml), their secrets in its config tree (600).
G=/usr/bin/grep
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3
KCN=c10s4b-u28-kc; KP=21740; K=http://127.0.0.1:$KP; ISS=$K/realms/tiffinbox; OIDC=$ISS/protocol/openid-connect
CB=http://127.0.0.1:21749/callback   # never bound (the guard checks it)
IP=21720; I=http://127.0.0.1:$IP
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
dk() { docker -H "$DOCKER_HOST" "$@"; }
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
counts() { echo "images $(dk images -q | wc -l | tr -d ' ') volumes $(dk volume ls -q | wc -l | tr -d ' ')"; }
remember() { [ -n "$1" ] && (umask 077; printf '%s\n' "$1" >> "$SEC/ids.code"); true; }
mk() { openssl rand -base64 48 | tr '+/' '-_' | tr -d '=\n' | cut -c1-$1; }

# realmjson NAME OUT — the realm representation (clients, mapper, the user, events ON); lifetimes left at Keycloak's defaults
realmjson() { "$PYV" -I - "$SEC/kc" "$1" "$2" <<'EOF'
import json,sys
S,name,out=sys.argv[1:4]
rd=lambda f: open(S+'/'+f).read().strip()
aud={"name":"aud-tiffinbox-rs","protocol":"openid-connect","protocolMapper":"oidc-audience-mapper","config":{"included.client.audience":"tiffinbox-rs","access.token.claim":"true","id.token.claim":"false"}}
realm={"realm":name,"enabled":True,"eventsEnabled":True,
  "enabledEventTypes":["REFRESH_TOKEN","REFRESH_TOKEN_ERROR","CODE_TO_TOKEN","LOGIN","REVOKE_GRANT","INTROSPECT_TOKEN","INTROSPECT_TOKEN_ERROR","USER_INFO_REQUEST_ERROR"],
  "clients":[
   {"clientId":"pkce-cli","protocol":"openid-connect","enabled":True,"publicClient":True,"standardFlowEnabled":True,"implicitFlowEnabled":False,
    "directAccessGrantsEnabled":False,"serviceAccountsEnabled":False,"redirectUris":["http://127.0.0.1:21749/callback"],
    "attributes":{"pkce.code.challenge.method":"S256"},"protocolMappers":[aud]},
   {"clientId":"tiffinbox-rs","protocol":"openid-connect","enabled":True,"publicClient":False,"secret":rd('sec-rs'),"clientAuthenticatorType":"client-secret",
    "standardFlowEnabled":False,"implicitFlowEnabled":False,"directAccessGrantsEnabled":False,"serviceAccountsEnabled":False}],
  "users":[{"username":"asha","enabled":True,"email":"asha@example.test","emailVerified":True,"firstName":"Asha","lastName":"Test",
    "credentials":[{"type":"password","value":rd('asha-pw'),"temporary":False}]}]}
json.dump(realm,open(out,'w'))
EOF
chmod 600 "$2"; }

kcadmin() { local S=$SEC/kc
  $CK -o "$S/token.json" -d client_id=admin-cli -d username=c10admin -d grant_type=password --data-urlencode "password@$S/admin-pw" $K/realms/master/protocol/openid-connect/token
  "$PYV" -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" "$S/token.json" > "$S/bearer.hdr"; chmod 600 "$S/bearer.hdr" "$S/token.json"; }
# realmread [REALM] — the realm's refresh / lifetime settings, read back by admin REST (a fresh admin token each time: they last 60 s)
realmread() { kcadmin; $CK -o "$SEC/kc/realm-read.json" -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/${1:-tiffinbox}"
  "$PYV" -I -c "import json,sys; r=json.load(open(sys.argv[1])); print({k:r.get(k) for k in ('revokeRefreshToken','refreshTokenMaxReuse','accessTokenLifespan','ssoSessionIdleTimeout','ssoSessionMaxLifespan','clientSessionIdleTimeout','clientSessionMaxLifespan')})" "$SEC/kc/realm-read.json"; }
# realmput JSONTEXT [REALM] — PUT a partial realm representation; prints the status
realmput() { kcadmin; $CK -o /dev/null -w '%{http_code}' -X PUT -H @"$SEC/kc/bearer.hdr" -H 'Content-Type: application/json' --data "$1" "$K/admin/realms/${2:-tiffinbox}"; }
# sessions — the throw-away user's sessions and pkce-cli's sessions (admin REST; COUNTS only)
sessions() { kcadmin; local uid; uid=$($CK -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/users?username=asha&exact=true" | "$PYV" -I -c "import json,sys; print(json.load(sys.stdin)[0]['id'])")
  local cid; cid=$($CK -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/clients?clientId=pkce-cli" | "$PYV" -I -c "import json,sys; print(json.load(sys.stdin)[0]['id'])")
  remember "$uid"; echo "user $($CK -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/users/$uid/sessions" | "$PYV" -I -c "import json,sys; print(len(json.load(sys.stdin)))") · pkce-cli $($CK -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/clients/$cid/user-sessions" | "$PYV" -I -c "import json,sys; print(len(json.load(sys.stdin)))")"; }

kcstart() {
  local S=$SEC/kc i code t0 t1; mkdir -p "$S"; chmod 700 "$SEC" "$S"
  [ "$(listeners $KP)" = 0 ] || die "$KP is bound before Keycloak"
  [ "$(listeners 21749)" = 0 ] || die "21749 (the never-bound callback) is bound"
  dk ps -a --format '{{.Names}}' | $G -qx "$KCN" && die "a container $KCN already exists (another run of this unit?)"
  (umask 077; for f in admin-pw asha-pw sec-rs; do openssl rand -hex 16 | tr -d '\n' > "$S/$f"; done
   printf 'KC_BOOTSTRAP_ADMIN_USERNAME=c10admin\nKC_BOOTSTRAP_ADMIN_PASSWORD=%s\n' "$(cat "$S/admin-pw")" > "$S/admin.env")
  echo "KEYCLOAK — keycloak/keycloak by digest ${IMG#*@}, --pull never, 127.0.0.1:$KP only, container $KCN"
  echo "image present before the start (docker image inspect by digest): $(dk image inspect "$IMG" > /dev/null 2>&1 && echo yes || echo no)"
  echo "before: $(counts) (counted again after the removal; must be equal)"; counts > "$H/run/counts-before"
  t0=$(date +%s)
  dk run -d --pull never --name $KCN -p 127.0.0.1:$KP:8080 --env-file "$S/admin.env" "$IMG" start-dev --http-port=8080 > /dev/null || die "docker run"
  for i in $(seq 1 180); do code=$($CK -o /dev/null -w '%{http_code}' $K/realms/master 2>/dev/null); [ "$code" = 200 ] && break; sleep 1; done
  t1=$(date +%s); echo "ready: GET /realms/master -> $code after $((t1-t0)) s (read, never slept for)"
  echo "published: $(dk port $KCN | tr '\n' ' ')"
  echo "version: $(dk exec $KCN /opt/keycloak/bin/kc.sh --version 2>/dev/null | $G -i '^keycloak' | head -1)"
  kcadmin; realmjson tiffinbox "$S/realm.json"
  echo "create realm (one POST /admin/realms; two clients, one mapper, one throw-away user, events ON; no lifetime set): $($CK -o /dev/null -w '%{http_code}' -H @"$S/bearer.hdr" -H 'Content-Type: application/json' --data @"$S/realm.json" $K/admin/realms)"
  for c in pkce-cli tiffinbox-rs; do
    $CK -o "$S/c-$c.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/clients?clientId=$c"
    "$PYV" -I -c "
import json,sys
c=json.load(open(sys.argv[1]))[0]
print('client %s read back: publicClient %s · standardFlowEnabled %s · directAccessGrantsEnabled %s · serviceAccountsEnabled %s · pkce %s · mappers %s' % (c['clientId'], c.get('publicClient'), c.get('standardFlowEnabled'), c.get('directAccessGrantsEnabled'), c.get('serviceAccountsEnabled'), (c.get('attributes') or {}).get('pkce.code.challenge.method'), sorted(m['name'] for m in c.get('protocolMappers',[]))))" "$S/c-$c.json"
  done
  kcadmin; echo "users in the realm (GET /users, a count): $($CK -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/users" | "$PYV" -I -c "import json,sys; print(len(json.load(sys.stdin)))")"
  echo "LIFETIMES — the realm's settings as Keycloak holds them (admin REST GET /admin/realms/tiffinbox; this script set none of them):"
  echo "  realm settings read back: $(realmread)"; }

kcstop() {
  dk rm -fv $KCN > /dev/null 2>&1
  local i=0; while [ "$(listeners $KP)" != 0 ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
  echo "removed: $KCN (rm -fv) · containers named c10s4b-*: $(dk ps -a --format '{{.Names}}' | $G -c '^c10s4b-') · listeners on $KP: $(listeners $KP)"
  local now; now=$(counts); echo "after: $now · equal to before: $([ "$now" = "$(cat "$H/run/counts-before" 2>/dev/null)" ] && echo yes || echo no)"; }

# err FILE — an OAuth answer by its member NAMES, the error code + description, or active (never a value)
err() { "$PYV" -I -c "
import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: print('(no JSON body)'); sys.exit()
print(('error %s · error_description %r' % (d.get('error'), d.get('error_description'))) if 'error' in d else ('members %d %s' % (len(d), sorted(d))) + ((' · active %s' % d['active']) if 'active' in d else ''))" "$1"; }
# keep JSON OUT — the response's access / refresh tokens into OUT.at / OUT.rt (600), remembered for the scan
keep() { "$PYV" -I -c "
import json,sys
d=json.load(open(sys.argv[1]))
for k,e in (('access_token','.at'),('refresh_token','.rt'),('id_token','.it')):
    if isinstance(d.get(k),str): open(sys.argv[2]+e,'w').write(d[k])" "$1" "$2" 2>/dev/null
  local f; for f in "$2.at" "$2.rt" "$2.it"; do [ -f "$f" ] && { chmod 600 "$f"; remember "$(cat "$f")"; }; done; true; }
# login TAG — pkce-cli's code flow + PKCE S256 by curl as the throw-away user (Keycloak's login form); TAG.json/.at/.rt (600); prints the status
login() { local tag=$1 J=$TV/$1.jar v ch st q act out; : > "$J"; chmod 600 "$J"
  v=$(mk 64); ch=$(printf '%s' "$v" | openssl dgst -sha256 -binary | openssl base64 | tr '+/' '-_' | tr -d '=\n'); st=$(mk 32)
  (umask 077; printf '%s' "$v" > "$TV/$tag.verifier"); remember "$v"; remember "$st"
  q="response_type=code&client_id=pkce-cli&redirect_uri=$CB&scope=openid&state=$st&code_challenge=$ch&code_challenge_method=S256"
  $CK -c "$J" -b "$J" -o "$TV/$tag.page" "$OIDC/auth?$q"
  act=$("$PYV" -I -c "import re,sys,html; s=open(sys.argv[1]).read(); m=re.search(r'<form[^>]*id=\"kc-form-login\"[^>]*action=\"([^\"]+)\"',s); print(html.unescape(m.group(1)) if m else '')" "$TV/$tag.page")
  out=$($CK -c "$J" -b "$J" -o /dev/null -D - -d username=asha --data-urlencode "password@$SEC/kc/asha-pw" -d credentialId= "$act")
  echo "$out" | $G -i '^location:' | tr -d '\r' | sed 's/^[Ll]ocation: //' > "$TV/$tag.loc"
  (umask 077; "$PYV" -I -c "import sys,urllib.parse as u; print(u.parse_qs(u.urlsplit(open(sys.argv[1]).read().strip()).query)['code'][0],end='')" "$TV/$tag.loc" > "$TV/$tag.code" 2>/dev/null)
  remember "$(cat "$TV/$tag.code" 2>/dev/null)"
  local code; code=$($CK -o "$TV/$tag.json" -w '%{http_code}' -d grant_type=authorization_code -d client_id=pkce-cli --data-urlencode "code@$TV/$tag.code" --data-urlencode "redirect_uri=$CB" --data-urlencode "code_verifier@$TV/$tag.verifier" $OIDC/token)
  chmod 600 "$TV/$tag.json"; keep "$TV/$tag.json" "$TV/$tag"; echo "STATUS $code"; }
# refresh RTFILE OUT — grant_type=refresh_token for pkce-cli; prints status + the answer's names or error; OUT.rt/.at kept when present
refresh() { local code; code=$($CK -o "$TV/$2.json" -w '%{http_code}' -d grant_type=refresh_token -d client_id=pkce-cli --data-urlencode "refresh_token@$1" $OIDC/token)
  chmod 600 "$TV/$2.json"; keep "$TV/$2.json" "$TV/$2"; echo "STATUS $code $(err "$TV/$2.json")"; }
# differs NEW OLD — is the refresh token that came back a different string from the one sent (yes/no; never the strings)
differs() { [ -f "$1" ] || { echo "(none came back)"; return; }; cmp -s "$1" "$2" && echo no || echo yes; }
# shape RESPONSEJSON — the token response's member names, expires_in / refresh_expires_in, and each token's SHAPE (parts, header alg / typ,
# claim count + names, aud SORTED, azp, typ, exp - iat); the kid / sub / sid / jti VALUES never; the refresh token's string never (a length)
shape() { "$PYV" -I -c '
import json,sys,base64
d=json.load(open(sys.argv[1])); b=lambda s: json.loads(base64.urlsafe_b64decode(s+"="*(-len(s)%4)))
print("  response members %d %s · token_type %s · expires_in %s · refresh_expires_in %s" % (len(d), sorted(d), d.get("token_type"), d.get("expires_in"), d.get("refresh_expires_in")))
for k in ("access_token","refresh_token"):
    t=d[k].split("."); h=b(t[0]); p=b(t[1]); a=p.get("aud"); a=sorted(a if isinstance(a,list) else [a])
    print("  %s: parts %d · header alg %s typ %s · claims %d %s · typ %s · azp %s · aud %s · exp-iat %s s%s" % (k, len(t), h.get("alg"), h.get("typ"), len(p), sorted(p), p.get("typ"), p.get("azp"), a, p["exp"]-p["iat"], (" · length %d" % len(d[k])) if k=="refresh_token" else ""))' "$1"; }
# intro TOKENFILE — RFC 7662 at Keycloak, asked by tiffinbox-rs (its credentials in the form): status · active · member count
intro() { local o=$H/run/intro.json code
  code=$($CK -o "$o" -w '%{http_code}' --data-urlencode "token@$1" -d client_id=tiffinbox-rs --data-urlencode "client_secret@$SEC/kc/sec-rs" $OIDC/token/introspect)
  echo "STATUS $code $("$PYV" -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(('active %s · %d members' % (d['active'], len(d))) if 'active' in d else ('error %s' % d.get('error')))" "$o" 2>/dev/null)"; }
# userinfo TOKENFILE — Keycloak's userinfo with the bearer token: status + WWW-Authenticate (Keycloak's words)
userinfo() { local hf=$H/run/ui.h; : > "$hf"
  $CK -o /dev/null -D "$hf" -H @<(printf 'Authorization: Bearer %s\n' "$(cat "$1")") $OIDC/userinfo > /dev/null 2>&1
  local w; w=$($G -i '^WWW-Authenticate:' "$hf" | tr -d '\r' | sed 's/^[^:]*: //'); echo "STATUS $(head -1 "$hf" | awk '{print $2}')${w:+ WWW-Authenticate: $w}"; }
# revoke TOKENFILE HINT — RFC 7009 at Keycloak for pkce-cli (public: client_id in the form); status
revoke() { $CK -o "$H/run/rv.json" -w 'STATUS %{http_code}' -d client_id=pkce-cli -d "token_type_hint=$2" --data-urlencode "token@$1" $OIDC/revoke; }
# kcwords — the distinct (type · error · reason) rows of REFRESH_TOKEN_ERROR / USER_INFO_REQUEST_ERROR on the realm's event list (Keycloak's own words)
kcwords() { sleep 1; kcadmin; $CK -o $H/run/ev.json -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/events?max=500"; "$PYV" -I -c "
import json,sys,collections
c=collections.Counter((e.get('type'), e.get('error'), (e.get('details') or {}).get('reason')) for e in json.load(open(sys.argv[1])) if e.get('type') in ('REFRESH_TOKEN_ERROR','USER_INFO_REQUEST_ERROR'))
for (t,er,r),n in sorted(c.items(), key=lambda x: str(x[0])): print('  %s · error %s · reason %s · x%d' % (t, er, r, n))" $H/run/ev.json; }

# api PORT PATH TOKENFILE|- — status + WWW-Authenticate (the run's port masked to <port>) + body length; never the body
api() { local port=$1 path=$2 tf=$3; shift 3; local hf=$H/run/api.h bf=$H/run/api.b
  rm -f "$hf" "$bf"; : > "$hf"; : > "$bf"
  if [ "$tf" = - ]; then $CK -o "$bf" -D "$hf" -H 'Accept: application/json' "$@" http://127.0.0.1:$port$path > /dev/null 2>&1
  else $CK -o "$bf" -D "$hf" -H 'Accept: application/json' -H @<(printf 'Authorization: Bearer %s\n' "$(cat "$tf")") "$@" http://127.0.0.1:$port$path > /dev/null 2>&1; fi
  local s w; s=$(head -1 "$hf" | awk '{print $2}'); w=$($G -i '^WWW-Authenticate:' "$hf" | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#127.0.0.1:<port>#g")
  echo "STATUS ${s:-none}${w:+ WWW-Authenticate: $w} body: <$(wc -c < "$bf" | tr -d ' ') bytes>"; }

# tb LABEL JAR PORT [args] — TiffinBox under env -i from $H/run/LABEL with its own config tree (600, generated). Started in THIS shell (never
# with & + a bare wait: ev27's hang); waits for Started + readiness, each wait bounded. A start that EXITS is reported (return 1), never retried.
tb() { local label=$1 jar=$2 port=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod -R 700 "$run/secrets"
  (umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
   openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi"
   if [ -n "${TB_RS_SECRET:-}" ]; then mkdir -p "$run/secrets/spring/security/oauth2/resourceserver/opaquetoken"; cp "$TB_RS_SECRET" "$run/secrets/spring/security/oauth2/resourceserver/opaquetoken/client-secret"; fi) || die "secrets"
  for f in shutdown-token remember-me-key users/asha users/ravi; do remember "$(cat "$run/secrets/tiffinbox/$f")"; done
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US -jar "$jar" \
     --tiffinbox.port=$port --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { echo "  $label EXITED before its Started line"; return 1; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || die "$label: not ready"; sleep 0.1; done
  echo "  $label up on $port (Started read, readiness 200)"; }
# stop LABEL — TERM, a bounded poll (30 s), then KILL; never a bare wait
stop() { local label=$1 p i=0; p=$(cat "$H/run/$label/pid" 2>/dev/null) || return 0; kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p 2>/dev/null; break; }; sleep 0.05; done
  PIDS=$(echo " $PIDS " | sed "s/ $p / /g"); true; }
chain() { "$PYV" -I -c '
import re,sys
s=open(sys.argv[1]).read()
for m in re.finditer(r"Will secure (.*?) with filters: (.*)", s):
    names=[x.strip() for x in m.group(2).split(",")]
    print(f"  chain [{m.group(1)}]: {len(names)} filters")' "$H/run/$1/jvm.log"; }

# issuer LABEL [args] — after/'s tiffinbox-issuer boot jar under env -i from $H/run/LABEL on 127.0.0.1:21720. Its shipped yaml registers
# tiffinbox-batch (client_credentials); THIS RUN adds ON THE COMMAND LINE a second client "web" (client-id tiffinbox-web: authorization_code +
# refresh_token, PKCE required, consent off, client_secret_basic) and Boot's user "asha"; every secret ({noop} + a run value) in its config tree.
issuer() { local lbl=$1; shift; local run=$H/run/$lbl i=0 p cs pre=--spring.security.oauth2.authorizationserver.client.web
  [ "$(listeners $IP)" = 0 ] || die "$IP is bound before $lbl"
  rm -rf "$run"; cs=$run/secrets/spring/security/oauth2/authorizationserver/client
  mkdir -p "$cs/batch/registration" "$cs/web/registration" "$run/secrets/spring/security/user"; chmod -R 700 "$run/secrets"
  (umask 077; printf '{noop}%s' "$(cat "$SEC/sec-issuer")" > "$cs/batch/registration/client-secret"; printf '{noop}%s' "$(cat "$SEC/sec-issuer-web")" > "$cs/web/registration/client-secret"
   cat "$SEC/issuer-user-pw" > "$run/secrets/spring/security/user/password")
  (cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$PWD" LANG=en_US.UTF-8 perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US \
     -jar "$IJAR" --server.port=$IP --server.address=127.0.0.1 --spring.security.user.name=asha \
     $pre.registration.client-id=tiffinbox-web $pre.registration.client-authentication-methods=client_secret_basic \
     $pre.registration.authorization-grant-types=authorization_code,refresh_token $pre.registration.redirect-uris=$CB $pre.registration.scopes=openid,orders.read \
     $pre.require-proof-key=true $pre.require-authorization-consent=false "$@" > jvm.log 2>&1) &
  p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started IssuerApp in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { echo "  $lbl EXITED before its Started line"; $G -E 'Exception|Caused' "$run/jvm.log" | head -3; return 1; }; i=$((i+1)); [ $i -lt 1800 ] || die "$lbl: no Started line"; sleep 0.1; done
  echo "  $lbl up on $IP — its own log: $($G -oE 'Started IssuerApp in [0-9.]+ seconds' "$run/jvm.log")"; }
# ssignin TAG — the issuer's authorization_code + PKCE flow by curl (form login as Boot's user, CSRF from the login page); TAG.json/.rt (600)
ssignin() { local tag=$1 J=$TV/$1.jar v ch q loc st; : > "$J"; chmod 600 "$J"; v=$(mk 64); st=$(mk 32); (umask 077; printf '%s' "$v" > "$TV/$tag.ver"); remember "$v"; remember "$st"
  ch=$(printf '%s' "$v" | openssl dgst -sha256 -binary | openssl base64 | tr '+/' '-_' | tr -d '=\n')
  q="response_type=code&client_id=tiffinbox-web&redirect_uri=$CB&scope=openid%20orders.read&state=$st&code_challenge=$ch&code_challenge_method=S256"
  $CK -c "$J" -b "$J" -o /dev/null -D "$TV/h1" "$I/oauth2/authorize?$q"
  $CK -c "$J" -b "$J" -o "$TV/login.html" $I/login
  (umask 077; "$PYV" -I -c "import re,sys; m=re.search(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read()); open(sys.argv[2],'w').write(m.group(1))" "$TV/login.html" "$TV/csrf")
  remember "$(cat "$TV/csrf")"
  $CK -c "$J" -b "$J" -o /dev/null -D "$TV/h2" -d username=asha --data-urlencode "password@$SEC/issuer-user-pw" --data-urlencode "_csrf@$TV/csrf" $I/login
  loc=$($G -i '^location:' "$TV/h2" | tr -d '\r' | sed 's/^[^:]*: //')
  $CK -c "$J" -b "$J" -o /dev/null -D "$TV/h3" "$loc"
  (umask 077; "$PYV" -I -c "import sys,urllib.parse as u; l=[x for x in open(sys.argv[1]).read().splitlines() if x.lower().startswith('location:')][0].split(':',1)[1].strip(); print(u.parse_qs(u.urlsplit(l).query)['code'][0],end='')" "$TV/h3" > "$TV/$tag.code")
  remember "$(cat "$TV/$tag.code")"
  local code; code=$($CK -o "$TV/$tag.json" -w '%{http_code}' -H @"$SEC/web.hdr" -d grant_type=authorization_code --data-urlencode "code@$TV/$tag.code" --data-urlencode "redirect_uri=$CB" --data-urlencode "code_verifier@$TV/$tag.ver" $I/oauth2/token)
  chmod 600 "$TV/$tag.json"; keep "$TV/$tag.json" "$TV/$tag"
  echo "STATUS authorize $(head -1 "$TV/h1" | awk '{print $2}') · login $(head -1 "$TV/h2" | awk '{print $2}') · back $(head -1 "$TV/h3" | awk '{print $2}') · token $code $(err "$TV/$tag.json")"; }
# srefresh RTFILE OUT — grant_type=refresh_token at the issuer (tiffinbox-web, Basic)
srefresh() { local code; code=$($CK -o "$TV/$2.json" -w '%{http_code}' -H @"$SEC/web.hdr" -d grant_type=refresh_token --data-urlencode "refresh_token@$1" $I/oauth2/token)
  chmod 600 "$TV/$2.json"; keep "$TV/$2.json" "$TV/$2"; echo "STATUS $code $(err "$TV/$2.json")"; }
# opaque RTFILE — is the issuer's refresh token a JWT? BY A TEST: its dot-separated part count, and whether its first part decodes as a JSON header
opaque() { "$PYV" -I -c '
import sys,json,base64
t=open(sys.argv[1]).read().strip(); ps=t.split(".")
try: json.loads(base64.urlsafe_b64decode(ps[0]+"="*(-len(ps[0])%4))); hdr="yes"
except Exception: hdr="no"
print("parts %d · first part decodes as a JSON header: %s · a JWT: %s · length %d · characters outside the base64url alphabet: %d" % (len(ps), hdr, "yes" if (len(ps)==3 and hdr=="yes") else "no", len(t), sum(1 for c in t if not (c.isalnum() or c in "-_"))))' "$1"; }
# itok OUT — tiffinbox-batch's client_credentials token from the issuer (Basic, the shipped registration), 600; prints the status
itok() { local code; code=$($CK -o "$1.json" -w '%{http_code}' -H @"$SEC/batch.hdr" -d grant_type=client_credentials -d scope=orders.read $I/oauth2/token)
  chmod 600 "$1.json"; keep "$1.json" "$1"; cp "$1.at" "$1" 2>/dev/null; chmod 600 "$1" 2>/dev/null; echo "$code"; }
