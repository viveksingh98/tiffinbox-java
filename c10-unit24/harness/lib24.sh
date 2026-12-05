# c10-unit24/harness/lib24.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness.
# Keycloak BY THE DIGEST already on this Mac (`--pull never`), 127.0.0.1:21740 only, container c10s4b-u24-kc, removed with its volumes
# (`rm -fv`) at the end of every run — its realm key dies with it, so a token it signed verifies against nothing afterwards.
# The realm "tiffinbox" by one admin-REST POST with run-generated values (600 files under $SEC/kc) holds ONE client and NO user:
#   tiffinbox-batch  confidential; service account only (standard flow OFF, direct access grants OFF — read back and printed, ⚑S4B-1);
#                    an audience mapper adding "tiffinbox-api" (the probe's kc4b.sh form, spring-security-complete/_research/s4b-probe-2026-12-05)
# No user exists in this realm: no token with a person behind it can be issued by it at all.
G=/usr/bin/grep
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3
KCN=c10s4b-u24-kc; KP=21740; K=http://127.0.0.1:$KP; KL=http://localhost:$KP
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
JAVA=/opt/homebrew/opt/openjdk@25/bin/java
dk() { docker -H "$DOCKER_HOST" "$@"; }
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
counts() { echo "images $(dk images -q | wc -l | tr -d ' ') volumes $(dk volume ls -q | wc -l | tr -d ' ')"; }
jrun() { "$JAVA" -Duser.language=en -Duser.country=US -cp "$CP" "$@" 2>&1 | $G -v '^WARNING\|SLF4J'; }

kcstart() {  # prints the KC capture body
  local S=$SEC/kc i code t0 t1; mkdir -p "$S"; chmod 700 "$SEC" "$S"
  [ "$(listeners $KP)" = 0 ] || die "$KP is bound before Keycloak"
  dk ps -a --format '{{.Names}}' | $G -qx "$KCN" && die "a container $KCN already exists (another run of this unit?)"
  (umask 077; for f in admin-pw sec-batch; do openssl rand -hex 16 | tr -d '\n' > "$S/$f"; done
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
S=sys.argv[1]
aud={"name":"aud-tiffinbox-api","protocol":"openid-connect","protocolMapper":"oidc-audience-mapper","config":{"included.custom.audience":"tiffinbox-api","access.token.claim":"true","id.token.claim":"false"}}
realm={"realm":"tiffinbox","enabled":True,
 "clients":[{"clientId":"tiffinbox-batch","protocol":"openid-connect","enabled":True,"publicClient":False,"secret":open(S+'/sec-batch').read().strip(),
   "clientAuthenticatorType":"client-secret","standardFlowEnabled":False,"implicitFlowEnabled":False,"directAccessGrantsEnabled":False,
   "serviceAccountsEnabled":True,"protocolMappers":[aud]}]}
json.dump(realm,open(S+'/realm.json','w'))
EOF
  echo "create realm (one POST /admin/realms): $($CK -o /dev/null -w '%{http_code}' -H @"$S/bearer.hdr" -H 'Content-Type: application/json' --data @"$S/realm.json" $K/admin/realms)"
  $CK -o "$S/realm-read.json" -H @"$S/bearer.hdr" $K/admin/realms/tiffinbox
  "$PYV" -I -c "import json,sys; r=json.load(open(sys.argv[1])); print('realm settings (read back):', {k:r.get(k) for k in ('accessTokenLifespan','revokeRefreshToken')})" "$S/realm-read.json"
  $CK -o "$S/users.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/users?briefRepresentation=true"
  "$PYV" -I -c "import json,sys; u=json.load(open(sys.argv[1])); print('users in the realm (read back):', len(u), sorted(x['username'] for x in u))" "$S/users.json"
  dk stats --no-stream --format 'stats after the realm {{.Name}} mem {{.MemUsage}} cpu {{.CPUPerc}} pids {{.PIDs}}' $KCN; }

kcflags() {  # BLOCK 1, second half: tiffinbox-batch's flags READ BACK from the realm (never the values the script sent)
  local S=$SEC/kc
  $CK -o "$S/batch-client.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/clients?clientId=tiffinbox-batch"
  "$PYV" -I - "$S/batch-client.json" <<'EOF'
import json,sys
c=json.load(open(sys.argv[1]))
print(f"clients named tiffinbox-batch: {len(c)}")
c=c[0]
want={"standardFlowEnabled":False,"implicitFlowEnabled":False,"directAccessGrantsEnabled":False,"serviceAccountsEnabled":True,"publicClient":False}
for k,v in want.items(): print(f"  {k} = {c.get(k)} (required {v}): {'OK' if c.get(k) is v else 'WRONG'}")
print(f"  protocol mappers: {sorted(m['name'] for m in c.get('protocolMappers',[]))}")
print("batch flags:", "ALL AS REQUIRED" if all(c.get(k) is v for k,v in want.items()) else "NOT AS REQUIRED")
EOF
}

kcstop() {  # rm -fv; counts equal; the issuer gone
  dk rm -fv $KCN > /dev/null 2>&1
  local i=0; while [ "$(listeners $KP)" != 0 ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
  echo "removed: $KCN (rm -fv) · containers named c10s4b-*: $(dk ps -a --format '{{.Names}}' | $G -c '^c10s4b-') · listeners on $KP: $(listeners $KP)"
  local now; now=$(counts); echo "after: $now · equal to before: $([ "$now" = "$(cat "$H/run/counts-before" 2>/dev/null)" ] && echo yes || echo no)"
  local c rc; c=$($CK -o /dev/null -w '%{http_code}' $K/realms/tiffinbox/.well-known/openid-configuration 2>/dev/null); rc=$?
  echo "the issuer after the removal: GET $K/realms/tiffinbox/.well-known/openid-configuration -> status $c, curl exit $rc ($([ $rc = 7 ] && echo 'connection refused: the issuer and its key set are gone' || echo 'NOT gone'))"; }
