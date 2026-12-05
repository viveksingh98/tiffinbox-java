# c10-unit26/harness/lib26.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never TiffinBox's.
# Keycloak BY THE DIGEST already on this Mac (`--pull never`), 127.0.0.1:21740 only, container c10s4b-u26-kc, removed with its volumes (`rm -fv`)
# at the end of every run (its realm key dies with it). The realm "tiffinbox" by one admin-REST POST with run-generated values (600 files under
# $SEC/kc) holds THREE confidential clients and no person (the realm's events ON, so Keycloak's own reasons can be read off its event list):
#   tiffinbox-batch  service account only (standard flow / implicit / direct access grants OFF — read back), an audience mapper adding
#                    "tiffinbox-api" (unit 24's form). The run ADDS a second mapper "aud-tiffinbox-rs" mid-run (the unit's audience step).
#   tiffinbox-web    a second service account WITHOUT any mapper (Keycloak's default audience only)
#   tiffinbox-rs     NO flow at all (no service account): only credentials, the ones TiffinBox's opaque path introspects with
# TiffinBox runs from a jar under env -i with its own config tree (600). Nothing printed is a value: names, statuses, lengths, counts.
G=/usr/bin/grep
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3
KCN=c10s4b-u26-kc; KP=21740; K=http://127.0.0.1:$KP; KL=http://localhost:$KP; ISS=$K/realms/tiffinbox
NEVER=21729   # never bound: the "provider down at start" issuer points here
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
dk() { docker -H "$DOCKER_HOST" "$@"; }
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
counts() { echo "images $(dk images -q | wc -l | tr -d ' ') volumes $(dk volume ls -q | wc -l | tr -d ' ')"; }
remember() { [ -n "$1" ] && (umask 077; printf '%s\n' "$1" >> "$SEC/ids.code"); true; }

kcstart() {
  local S=$SEC/kc i code t0 t1; mkdir -p "$S"; chmod 700 "$SEC" "$S"
  [ "$(listeners $KP)" = 0 ] || die "$KP is bound before Keycloak"
  [ "$(listeners $NEVER)" = 0 ] || die "$NEVER (never bound) is bound"
  dk ps -a --format '{{.Names}}' | $G -qx "$KCN" && die "a container $KCN already exists (another run of this unit?)"
  (umask 077; for f in admin-pw sec-batch sec-web sec-rs; do openssl rand -hex 16 | tr -d '\n' > "$S/$f"; done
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
  kcadmin
  "$PYV" -I - "$S" <<'EOF'
import json,sys
S=sys.argv[1]
aud={"name":"aud-tiffinbox-api","protocol":"openid-connect","protocolMapper":"oidc-audience-mapper","config":{"included.custom.audience":"tiffinbox-api","access.token.claim":"true","id.token.claim":"false"}}
def cl(cid, sec, mappers, sa):
    return {"clientId":cid,"protocol":"openid-connect","enabled":True,"publicClient":False,"secret":open(S+'/'+sec).read().strip(),
      "clientAuthenticatorType":"client-secret","standardFlowEnabled":False,"implicitFlowEnabled":False,"directAccessGrantsEnabled":False,
      "serviceAccountsEnabled":sa,"protocolMappers":mappers}
realm={"realm":"tiffinbox","enabled":True,"eventsEnabled":True,"enabledEventTypes":["INTROSPECT_TOKEN","INTROSPECT_TOKEN_ERROR","CLIENT_LOGIN","REVOKE_GRANT"],
  "clients":[cl("tiffinbox-batch","sec-batch",[aud],True), cl("tiffinbox-web","sec-web",[],True), cl("tiffinbox-rs","sec-rs",[],False)]}
json.dump(realm,open(S+'/realm.json','w'))
EOF
  echo "create realm (one POST /admin/realms): $($CK -o /dev/null -w '%{http_code}' -H @"$S/bearer.hdr" -H 'Content-Type: application/json' --data @"$S/realm.json" $K/admin/realms)"
  $CK -o "$S/realm-read.json" -H @"$S/bearer.hdr" $K/admin/realms/tiffinbox
  "$PYV" -I -c "import json,sys; r=json.load(open(sys.argv[1])); print('realm settings (read back):', {k:r.get(k) for k in ('accessTokenLifespan',)})" "$S/realm-read.json"
  $CK -o "$S/users.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/users?briefRepresentation=true"
  "$PYV" -I -c "import json,sys; u=json.load(open(sys.argv[1])); print('GET /users (Keycloak leaves service-account users out of this list): %d entries' % len(u))" "$S/users.json"
  for c in tiffinbox-batch tiffinbox-web tiffinbox-rs; do
    $CK -o "$S/c-$c.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/clients?clientId=$c"
    "$PYV" -I -c "
import json,sys
c=json.load(open(sys.argv[1]))[0]; sa=sys.argv[2]!='tiffinbox-rs'
w={'standardFlowEnabled':False,'implicitFlowEnabled':False,'directAccessGrantsEnabled':False,'serviceAccountsEnabled':sa,'publicClient':False}
print('client %s read back: %s · serviceAccountsEnabled %s · mappers %s' % (c['clientId'], 'flags AS REQUIRED' if all(c.get(k) is v for k,v in w.items()) else 'flags NOT AS REQUIRED', c.get('serviceAccountsEnabled'), sorted(m['name'] for m in c.get('protocolMappers',[]))))
open(sys.argv[3],'w').write(c['id'])" "$S/c-$c.json" $c "$S/id-$c"
    echo "  its service-account user (GET /clients/{id}/service-account-user): $($CK -o "$S/sau-$c.json" -w '%{http_code}' -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/clients/$(cat "$S/id-$c")/service-account-user") $("$PYV" -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(d.get('username') or d.get('error') or d.get('errorMessage') or '')" "$S/sau-$c.json" 2>/dev/null)"
  done
  $CK -o "$S/realm-ev.json" -H @"$S/bearer.hdr" $K/admin/realms/tiffinbox
  "$PYV" -I -c "import json,sys; r=json.load(open(sys.argv[1])); print('realm events (read back): eventsEnabled %s · types %s · accessTokenLifespan %s' % (r.get('eventsEnabled'), sorted(r.get('enabledEventTypes',[])), r.get('accessTokenLifespan')))" "$S/realm-ev.json"; }
kcadmin() { local S=$SEC/kc
  $CK -o "$S/token.json" -d client_id=admin-cli -d username=c10admin -d grant_type=password --data-urlencode "password@$S/admin-pw" $K/realms/master/protocol/openid-connect/token
  "$PYV" -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" "$S/token.json" > "$S/bearer.hdr"; }
# tok OUT CLIENT [BASE] — a client_credentials token for CLIENT (from BASE: the issuer host the request names); OUT.json + OUT (the string), 600
tok() { local out=$1 c=$2 base=${3:-$K} sec code; case $c in tiffinbox-batch) sec=$SEC/kc/sec-batch;; tiffinbox-rs) sec=$SEC/kc/sec-rs;; *) sec=$SEC/kc/sec-web;; esac
  code=$($CK -o "$out.json" -w '%{http_code}' -d grant_type=client_credentials -d client_id=$c --data-urlencode "client_secret@$sec" $base/realms/tiffinbox/protocol/openid-connect/token)
  "$PYV" -I -c "import json,sys; open(sys.argv[2],'w').write(json.load(open(sys.argv[1])).get('access_token',''))" "$out.json" "$out" 2>/dev/null; chmod 600 "$out" "$out.json"
  remember "$(cat "$out")"; echo "$code"; }
# claims FILE — the token's claim NAMES and the non-secret values (iss, aud SORTED, azp, scope SORTED — Keycloak orders it differently per start, ev20 — exp-iat); never sub / jti / sid / kid values
claims() { "$PYV" -I -c '
import sys,json,base64
t=open(sys.argv[1]).read().strip().split(".")
p=json.loads(base64.urlsafe_b64decode(t[1]+"="*(-len(t[1])%4)))
a=p.get("aud"); a=sorted(a if isinstance(a,list) else [a])   # SORTED: Keycloak orders aud differently per run (measured ev26)
print("claims %d %s · iss %s · aud %s · azp %s · scope %s · exp-iat %s s" % (len(p), sorted(p), p.get("iss"), a, p.get("azp"), " ".join(sorted(str(p.get("scope","")).split())), p["exp"]-p["iat"]))' "$1"; }
expof() { "$PYV" -I -c 'import sys,json,base64; t=open(sys.argv[1]).read().strip().split("."); print(json.loads(base64.urlsafe_b64decode(t[1]+"="*(-len(t[1])%4)))["exp"])' "$1"; }
# api PORT PATH TOKENFILE|- [curl args] — status + WWW-Authenticate (the run's port masked to <port>) + body length; never the body
api() { local port=$1 path=$2 tf=$3; shift 3; local hf=$H/run/api.h bf=$H/run/api.b
  rm -f "$hf" "$bf"; : > "$hf"; : > "$bf"
  if [ "$tf" = - ]; then $CK -o "$bf" -D "$hf" -H 'Accept: application/json' "$@" http://127.0.0.1:$port$path > /dev/null 2>&1
  else $CK -o "$bf" -D "$hf" -H 'Accept: application/json' -H @<(printf 'Authorization: Bearer %s\n' "$(cat "$tf")") "$@" http://127.0.0.1:$port$path > /dev/null 2>&1; fi
  local s w; s=$(head -1 "$hf" | awk '{print $2}'); w=$($G -i '^WWW-Authenticate:' "$hf" | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#127.0.0.1:<port>#g")
  echo "STATUS ${s:-none}${w:+ WWW-Authenticate: $w} body: <$(wc -c < "$bf" | tr -d ' ') bytes>"; }

kcstop() {
  dk rm -fv $KCN > /dev/null 2>&1
  local i=0; while [ "$(listeners $KP)" != 0 ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
  echo "removed: $KCN (rm -fv) · containers named c10s4b-*: $(dk ps -a --format '{{.Names}}' | $G -c '^c10s4b-') · listeners on $KP: $(listeners $KP)"
  local now; now=$(counts); echo "after: $now · equal to before: $([ "$now" = "$(cat "$H/run/counts-before" 2>/dev/null)" ] && echo yes || echo no)"; }

# introspect TOKENFILE|junk CLIENT|none — RFC 7662 at Keycloak: status, active, and the answer's member COUNT (never a value)
introspect() { local tf=$1 c=$2 sec code; local o=$H/run/intro.json
  case $c in tiffinbox-batch) sec=$SEC/kc/sec-batch;; tiffinbox-rs) sec=$SEC/kc/sec-rs;; tiffinbox-web) sec=$SEC/kc/sec-web;; *) sec="";; esac
  if [ "$tf" = junk ]; then printf 'not-a-token-at-all' > $H/run/junk; tf=$H/run/junk; fi
  if [ -n "$sec" ]; then code=$($CK -o "$o" -w '%{http_code}' --data-urlencode "token@$tf" -d client_id=$c --data-urlencode "client_secret@$sec" $ISS/protocol/openid-connect/token/introspect)
  else code=$($CK -o "$o" -w '%{http_code}' --data-urlencode "token@$tf" $ISS/protocol/openid-connect/token/introspect); fi
  echo "$code $("$PYV" -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(('active %s · %d names' % (d['active'], len(d))) if 'active' in d else ('error %s' % d.get('error')))" "$o" 2>/dev/null)"; }
# events TYPE — the count of TYPE on Keycloak's event list for the realm (admin REST, newest 500)
events() { kcadmin; $CK -o $H/run/ev.json -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/events?max=500"; "$PYV" -I -c "import json,sys; print(sum(1 for e in json.load(open(sys.argv[1])) if e.get('type')==sys.argv[2]))" $H/run/ev.json "$1"; }
# reasons — the distinct details.reason texts on the event list with their counts (Keycloak's own words)
reasons() { sleep 2; kcadmin; $CK -o $H/run/ev.json -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/events?max=500"; "$PYV" -I -c "
import json,sys,collections
c=collections.Counter((e.get('type'), e.get('clientId'), (e.get('details') or {}).get('reason')) for e in json.load(open(sys.argv[1])) if e.get('type','').startswith('INTROSPECT'))
for (t,cl,r),n in sorted(c.items(), key=lambda x:(str(x[0]))): print('  %s · client %s · reason %s · x%d' % (t, cl, r, n))" $H/run/ev.json; }

# tb LABEL JAR PORT [args] — TiffinBox under env -i from $H/run/LABEL with its own config tree (600: shutdown token, users, remember-me key —
# generated). Waits for Started + readiness. A start that EXITS is reported (return 1), never retried.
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
  echo "  $label up (Started read, readiness 200)"; }
tbstop() { local label=$1 p i=0; p=$(cat "$H/run/$label/pid" 2>/dev/null) || return 0; kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null
  PIDS=$(echo " $PIDS " | sed "s/ $p / /g"); true; }
chain() { "$PYV" -I -c '
import re,sys
s=open(sys.argv[1]).read()
for m in re.finditer(r"Will secure (.*?) with filters: (.*)", s):
    names=[x.strip() for x in m.group(2).split(",")]
    print(f"  chain [{m.group(1)}]: {len(names)} filters: {names}")' "$H/run/$1/jvm.log"; }
