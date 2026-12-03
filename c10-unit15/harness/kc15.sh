#!/bin/bash
# kc15.sh start|stop — Course 10 unit 15's identity provider: Keycloak BY THE RECORDED DIGEST (--pull never), published on 127.0.0.1:21545
# only, container c10u15-keycloak. Realm "tiffinbox" with TWO SAML clients and one user (Asha), every password generated per run (600):
#   client 1 = this unit's service provider (entity id http://127.0.0.1:21540/saml2/service-provider-metadata/keycloak): signed AuthnRequests
#              required, checked with the SP's certificate (generated per run by lib15.sh), AuthnStatement on, IdP-initiated name "tiffinbox";
#   client 2 = ANOTHER service provider (entity id urn:c10u15:another-sp), IdP-initiated name "another", its ACS = this SP's ACS URL —
#              Keycloak's own configuration: a response Keycloak signs for client 2 carries Audience urn:c10u15:another-sp. Nothing is forged.
# Needs: U15_SECRETS (the run's secrets folder, 700), DOCKER_HOST. Adapted from BLUE U15's kcb.sh (ports 21940/21945 → 21540/21545).
set -u
S=${U15_SECRETS:?U15_SECRETS}/kc; mkdir -p "$S"; chmod 700 "$U15_SECRETS" "$S"
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3
K=http://127.0.0.1:21545; SP=http://127.0.0.1:21540
C="/usr/bin/curl --http1.1 -sS --max-time 30"
dk() { docker -H "$DOCKER_HOST" "$@"; }
umask 077
if [ "${1:-}" = stop ]; then
  [ -n "$(dk ps -aq --filter name=c10u15-keycloak)" ] && dk rm -fv c10u15-keycloak > /dev/null && echo "  keycloak removed (rm -fv)"
  exit 0
fi
openssl rand -hex 16 | tr -d '\n' > "$S/admin-pw"
openssl rand -hex 16 | tr -d '\n' > "$S/asha-pw"
printf 'KC_BOOTSTRAP_ADMIN_USERNAME=c10admin\nKC_BOOTSTRAP_ADMIN_PASSWORD=%s\n' "$(cat "$S/admin-pw")" > "$S/admin.env"
dk run -d --pull never --name c10u15-keycloak -p 127.0.0.1:21545:8080 --env-file "$S/admin.env" "$IMG" start-dev --http-port=8080 > /dev/null || exit 2
code=000; i=0
while [ $i -lt 90 ]; do code=$($C -o /dev/null -w '%{http_code}' $K/realms/master 2>/dev/null); [ "$code" = 200 ] && break; sleep 2; i=$((i+1)); done
echo "  keycloak: GET /realms/master -> $code · published $(dk port c10u15-keycloak | tr '\n' ' ')· image $(dk inspect -f '{{.Image}}' c10u15-keycloak | cut -c1-19)…"
[ "$code" = 200 ] || exit 3
$C -o "$S/token.json" -d client_id=admin-cli -d username=c10admin -d grant_type=password --data-urlencode "password@$S/admin-pw" $K/realms/master/protocol/openid-connect/token
python3 -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" "$S/token.json" > "$S/bearer.hdr"
python3 -I - "$S" "$U15_SECRETS/sp/sp-cert.pem" "$SP" <<'EOF'
import json,sys
S,certf,sp=sys.argv[1:4]
pw=open(S+'/asha-pw').read().strip()
cert=''.join(l for l in open(certf).read().splitlines() if '-----' not in l)
def client(cid, name, signed_requests):
    a={"saml_idp_initiated_sso_url_name":name,"saml.assertion.signature":"true","saml.server.signature":"true",
       "saml.client.signature":"true" if signed_requests else "false","saml.authnstatement":"true","saml_name_id_format":"username",
       "saml.force.name.id.format":"true","saml_assertion_consumer_url_post":sp+"/login/saml2/sso/keycloak"}
    if signed_requests: a["saml.signing.certificate"]=cert
    return {"clientId":cid,"protocol":"saml","enabled":True,"redirectUris":[sp+"/*"],"attributes":a,
            "protocolMappers":[{"name":"email","protocol":"saml","protocolMapper":"saml-user-property-mapper",
              "config":{"user.attribute":"email","attribute.name":"email","attribute.nameformat":"Basic"}}]}
realm={"realm":"tiffinbox","enabled":True,
 "clients":[client(sp+"/saml2/service-provider-metadata/keycloak","tiffinbox",True), client("urn:c10u15:another-sp","another",False)],
 "users":[{"username":"asha","enabled":True,"email":"asha@tiffinbox.test","emailVerified":True,"firstName":"Asha","lastName":"Owner",
   "credentials":[{"type":"password","value":pw,"temporary":False}]}]}
json.dump(realm,open(S+'/realm.json','w'))
EOF
echo "  realm tiffinbox (2 SAML clients, 1 user): POST -> $($C -o /dev/null -w '%{http_code}' -H @"$S/bearer.hdr" -H 'Content-Type: application/json' --data @"$S/realm.json" $K/admin/realms)"
echo "  IdP metadata: GET -> $($C -o "$S/idp-metadata.xml" -w '%{http_code}' $K/realms/tiffinbox/protocol/saml/descriptor) · WantAuthnRequestsSigned=$(grep -o 'WantAuthnRequestsSigned="[a-z]*"' "$S/idp-metadata.xml" | cut -d'"' -f2)"
