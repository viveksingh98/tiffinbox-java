# c10-unit20/harness/lib20.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness.
# Keycloak BY THE DIGEST already on this Mac (`--pull never`), 127.0.0.1:21692 only, container c10s4-u20-kc, removed with its volumes
# (`rm -fv`) at the end of every run. The realm "tiffinbox" by one admin-REST POST with run-generated values (600 files under $SEC/kc):
# the public client "pkce-cli" (curl's walk, PKCE S256 required, redirect 127.0.0.1:21699/callback — never bound) and one user asha.
# The probe's kc.sh form (spring-security-complete/_research/s4-probe-2026-12-04/scripts/kc.sh) with the unit's port and container name;
# its confidential client tiffinbox-web is NOT created here (unit 20 runs no TiffinBox; its client secret would be one more run value).
G=/usr/bin/grep
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3
KCN=c10s4-u20-kc; KP=21692; K=http://127.0.0.1:$KP
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
dk() { docker -H "$DOCKER_HOST" "$@"; }
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
counts() { echo "images $(dk images -q | wc -l | tr -d ' ') volumes $(dk volume ls -q | wc -l | tr -d ' ')"; }

kcstart() {  # prints the KC capture body; leaves $SEC/kc/{asha-pw,code-lifespan}
  local S=$SEC/kc i code t0 t1; mkdir -p "$S"; chmod 700 "$SEC" "$S"
  [ "$(listeners $KP)" = 0 ] || die "$KP is bound before Keycloak"
  for p in 21698 21699; do [ "$(listeners $p)" = 0 ] || die "$p (never bound) is bound"; done
  dk ps -a --format '{{.Names}}' | $G -qx "$KCN" && die "a container $KCN already exists (another run of this unit?)"
  (umask 077; for f in admin-pw asha-pw; do openssl rand -hex 16 | tr -d '\n' > "$S/$f"; done
   printf 'KC_BOOTSTRAP_ADMIN_USERNAME=c10admin\nKC_BOOTSTRAP_ADMIN_PASSWORD=%s\n' "$(cat "$S/admin-pw")" > "$S/admin.env")
  echo "KEYCLOAK — keycloak/keycloak by digest ${IMG#*@}, --pull never, 127.0.0.1:$KP only, container $KCN"
  echo "image present before the start (docker image inspect by digest): $(dk image inspect "$IMG" > /dev/null 2>&1 && echo yes || echo no)"
  echo "before: $(counts) (counted again after the removal; must be equal)" ; counts > "$H/run/counts-before"
  t0=$(date +%s)
  dk run -d --pull never --name $KCN -p 127.0.0.1:$KP:8080 --env-file "$S/admin.env" "$IMG" start-dev --http-port=8080 > /dev/null || die "docker run"
  for i in $(seq 1 180); do code=$($CK -o /dev/null -w '%{http_code}' $K/realms/master 2>/dev/null); [ "$code" = 200 ] && break; sleep 1; done
  t1=$(date +%s); echo "ready: GET /realms/master -> $code after $((t1-t0)) s (read, never slept for)"
  echo "published: $(dk port $KCN | tr '\n' ' ')"
  echo "version: $(dk exec $KCN /opt/keycloak/bin/kc.sh --version 2>/dev/null | $G -i '^keycloak' | head -1)"
  $CK -o "$S/token.json" -d client_id=admin-cli -d username=c10admin -d grant_type=password --data-urlencode "password@$S/admin-pw" $K/realms/master/protocol/openid-connect/token
  "$PYV" -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" "$S/token.json" > "$S/bearer.hdr"
  "$PYV" -I - "$S" <<'EOF'
import json,sys
S=sys.argv[1]; pw=open(S+'/asha-pw').read().strip()
realm={"realm":"tiffinbox","enabled":True,
 "clients":[{"clientId":"pkce-cli","protocol":"openid-connect","enabled":True,"publicClient":True,"standardFlowEnabled":True,
   "directAccessGrantsEnabled":False,"redirectUris":["http://127.0.0.1:21699/callback"],"attributes":{"pkce.code.challenge.method":"S256"}}],
 "users":[{"username":"asha","enabled":True,"email":"asha@tiffinbox.test","emailVerified":True,"firstName":"Asha","lastName":"Owner",
   "credentials":[{"type":"password","value":pw,"temporary":False}]}]}
json.dump(realm,open(S+'/realm.json','w'))
EOF
  echo "create realm (one POST /admin/realms): $($CK -o /dev/null -w '%{http_code}' -H @"$S/bearer.hdr" -H 'Content-Type: application/json' --data @"$S/realm.json" $K/admin/realms)"
  $CK -o "$S/realm-read.json" -H @"$S/bearer.hdr" $K/admin/realms/tiffinbox
  "$PYV" -I -c "import json,sys; r=json.load(open(sys.argv[1])); print('realm lifetimes (configured, read back):', {k:r.get(k) for k in ('accessTokenLifespan','ssoSessionIdleTimeout','accessCodeLifespan','accessCodeLifespanLogin')}); open(sys.argv[2],'w').write(str(r.get('accessCodeLifespan')))" "$S/realm-read.json" "$S/code-lifespan"
  echo "clients in the realm (names): $("$PYV" -I -c "import json,sys,subprocess; print(sorted(c['clientId'] for c in json.load(open(sys.argv[1])).get('clients',[]) if c['clientId'] in ('pkce-cli','tiffinbox-web')))" "$S/realm.json") · users created: 1 (asha)"
  dk stats --no-stream --format 'stats after the realm {{.Name}} mem {{.MemUsage}} cpu {{.CPUPerc}} pids {{.PIDs}}' $KCN; }

kcstop() {  # rm -fv; counts equal
  dk rm -fv $KCN > /dev/null 2>&1
  local i=0; while [ "$(listeners $KP)" != 0 ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
  echo "removed: $KCN (rm -fv) · containers named c10s4-u20-*: $(dk ps -a --format '{{.Names}}' | $G -c '^c10s4-u20-') · listeners on $KP: $(listeners $KP)"
  local now; now=$(counts); echo "after: $now · equal to before: $([ "$now" = "$(cat "$H/run/counts-before" 2>/dev/null)" ] && echo yes || echo no)"; }
