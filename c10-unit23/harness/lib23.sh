# c10-unit23/harness/lib23.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never TiffinBox's.
# Keycloak BY THE DIGEST already on this Mac (`--pull never`), 127.0.0.1:21622 only, container c10s4-u23-kc, removed with its volumes (`rm -fv`)
# at the end of every run. Its realm "tiffinbox" by one admin-REST POST with run-generated values (600 files under $SEC/kc): the CONFIDENTIAL
# client "tiffinbox-web" (redirects 127.0.0.1:21620/login/oauth2/code/keycloak AND …/keycloak-plain — the harness's no-openid registration;
# post-logout redirects 127.0.0.1:21620/*), the user "Asha" (stored by Keycloak as asha — U22's measurement) and "kiran", and the realm's event
# list ON (eventsEnabled), read on the provider (S10.103). c10-unit22/harness/lib22.sh with this unit's ports, names and redirects.
# TiffinBox runs from a jar under env -i with its own config tree (600) - the client secret ONLY as the config tree's file
# secrets/spring/security/oauth2/client/registration/keycloak/client-secret (and …/keycloak-plain/client-secret for the harness variant), never
# on a command line. Nothing printed is a value: names, statuses, lengths, md5 prefixes.
G=/usr/bin/grep
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3
KCN=c10s4-u23-kc; KP=21622; K=http://127.0.0.1:$KP; TP=21620; T=http://127.0.0.1:$TP
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
CH="/usr/bin/curl -q --http1.1 -sS --max-time 20 -H Accept:text/html"
dk() { docker -H "$DOCKER_HOST" "$@"; }
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
counts() { echo "images $(dk images -q | wc -l | tr -d ' ') volumes $(dk volume ls -q | wc -l | tr -d ' ')"; }
m5() { printf '%s' "$1" | md5 | cut -c1-12; }
remember() { [ -n "$1" ] && (umask 077; printf '%s\n' "$1" >> "$SEC/ids.code"); true; }   # the scan knows it as a run value
ck() { local v; v=$(awk -v n="$2" '$6==n{print $7}' "$1" 2>/dev/null | tail -1); [ -z "$v" ] && { echo "absent"; return; }; remember "$v"; echo "md5:$(m5 "$v")"; }
hdr() { $G -i "^$1:" | tr -d '\r' | sed "s/^[^:]*: //" | head -1; }
st() { $G -o 'STATUS [0-9]*'; }
# shape LOCATION — scheme://host/path + query NAMES; a value only for the names that carry none of the run's secrets, else its length
shape() { "$PYV" -I -c '
import sys,urllib.parse as u
l=sys.argv[1].strip(); p=u.urlsplit(l); q=u.parse_qs(p.query, keep_blank_values=True)
safe={"response_type","client_id","scope","redirect_uri","code_challenge_method","error","error_description","iss"}
print(f"{p.scheme}://{p.netloc}{p.path} " + " ".join(f"{k}={v[0]}" if k in safe else f"{k}=<{len(v[0])}>" for k,v in q.items()))' "$1"; }
# the page's alert text (the login page's error message), read off the HTML
alert() { "$PYV" -I -c 'import re,sys,html,collections; s=open(sys.argv[1]).read(); c=collections.Counter(html.unescape(x).strip() for x in re.findall(r"class=\"alert[^\"]*\"[^>]*>([^<]+)",s)); print(" | ".join("%r in %d alert element(s)" % (k,v) for k,v in sorted(c.items())) or "no alert element")' "$1"; }

kcstart() {  # prints the KC capture body; leaves $SEC/kc/{asha-pw,client-secret,admin-pw,bearer.hdr,code-lifespan}
  local S=$SEC/kc i code t0 t1; mkdir -p "$S"; chmod 700 "$SEC" "$S"
  [ "$(listeners $KP)" = 0 ] || die "$KP is bound before Keycloak"
  for p in 21629; do [ "$(listeners $p)" = 0 ] || die "$p (never bound) is bound"; done
  dk ps -a --format '{{.Names}}' | $G -qx "$KCN" && die "a container $KCN already exists (another run of this unit?)"
  (umask 077; for f in admin-pw asha-pw kiran-pw; do openssl rand -hex 16 | tr -d '\n' > "$S/$f"; done; openssl rand -hex 24 | tr -d '\n' > "$S/client-secret"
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
S=sys.argv[1]; pw=open(S+'/asha-pw').read().strip(); sec=open(S+'/client-secret').read().strip()
realm={"realm":"tiffinbox","enabled":True,"eventsEnabled":True,"enabledEventTypes":[],
 "clients":[
  {"clientId":"tiffinbox-web","protocol":"openid-connect","enabled":True,"publicClient":False,"secret":sec,
   "clientAuthenticatorType":"client-secret","standardFlowEnabled":True,"directAccessGrantsEnabled":False,
   "redirectUris":["http://127.0.0.1:21620/login/oauth2/code/keycloak","http://127.0.0.1:21620/login/oauth2/code/keycloak-plain"],
   "attributes":{"post.logout.redirect.uris":"http://127.0.0.1:21620/*"}}],
 "users":[{"username":"Asha","enabled":True,"email":"asha@tiffinbox.test","emailVerified":True,"firstName":"Asha","lastName":"Owner",
   "credentials":[{"type":"password","value":pw,"temporary":False}]},
  {"username":"kiran","enabled":True,"email":"kiran@tiffinbox.test","emailVerified":True,"firstName":"Kiran","lastName":"Guest",
   "credentials":[{"type":"password","value":open(S+'/kiran-pw').read().strip(),"temporary":False}]}]}
json.dump(realm,open(S+'/realm.json','w'))
EOF
  echo "create realm (one POST /admin/realms): $($CK -o /dev/null -w '%{http_code}' -H @"$S/bearer.hdr" -H 'Content-Type: application/json' --data @"$S/realm.json" $K/admin/realms)"
  $CK -o "$S/realm-read.json" -H @"$S/bearer.hdr" $K/admin/realms/tiffinbox
  "$PYV" -I -c "import json,sys; r=json.load(open(sys.argv[1])); print('realm read back:', {k:r.get(k) for k in ('accessTokenLifespan','accessCodeLifespan','eventsEnabled')}); open(sys.argv[2],'w').write(str(r.get('accessCodeLifespan')))" "$S/realm-read.json" "$S/code-lifespan"
  $CK -o "$S/clients.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/clients?clientId=tiffinbox-web"
  "$PYV" -I -c "import json,sys; c=json.load(open(sys.argv[1]))[0]; print('client tiffinbox-web read back: publicClient=%s clientAuthenticatorType=%s standardFlow=%s redirectUris=%s post.logout.redirect.uris=%s' % (c.get('publicClient'),c.get('clientAuthenticatorType'),c.get('standardFlowEnabled'),sorted(c.get('redirectUris')),c.get('attributes',{}).get('post.logout.redirect.uris','unset')))" "$S/clients.json"
  $CK -o "$S/users.json" -H @"$S/bearer.hdr" "$K/admin/realms/tiffinbox/users?briefRepresentation=true"
  "$PYV" -I -c "import json,sys; print('users read back (username as Keycloak stores it; created as Asha and kiran):', sorted(u['username'] for u in json.load(open(sys.argv[1]))))" "$S/users.json"
  echo "client: tiffinbox-web (confidential); users: 2 (Asha has a TiffinBox row, kiran has none)"; }
kcadmin() { local S=$SEC/kc
  $CK -o "$S/token.json" -d client_id=admin-cli -d username=c10admin -d grant_type=password --data-urlencode "password@$S/admin-pw" $K/realms/master/protocol/openid-connect/token
  "$PYV" -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" "$S/token.json" > "$S/bearer.hdr"; }
kcevents() {  # the provider's own event list for the realm: (type, clientId), oldest first; errors by their error code
  kcadmin; $CK -o "$SEC/kc/events.json" -H @"$SEC/kc/bearer.hdr" "$K/admin/realms/tiffinbox/events?max=100"
  "$PYV" -I -c 'import json,sys; e=json.load(open(sys.argv[1]))[::-1]; print(len(e), [(x.get("type"), x.get("clientId")) + ((x["error"],) if x.get("error") else ()) for x in e])' "$SEC/kc/events.json"; }
kcstop() {  # rm -fv; counts equal
  dk rm -fv $KCN > /dev/null 2>&1
  local i=0; while [ "$(listeners $KP)" != 0 ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
  echo "removed: $KCN (rm -fv) · containers named c10s4-u23-*: $(dk ps -a --format '{{.Names}}' | $G -c '^c10s4-u23-') · listeners on $KP: $(listeners $KP)"
  local now; now=$(counts); echo "after: $now · equal to before: $([ "$now" = "$(cat "$H/run/counts-before" 2>/dev/null)" ] && echo yes || echo no)"; }

# tb LABEL JAR [args] — TiffinBox (the jar) under env -i from $H/run/LABEL on 21620 with its own config tree (600: shutdown token, users,
# remember-me key — generated; CLIENTSECRET=1 adds the realm's client secret as the config tree's file). Waits for Started + readiness.
tb() { local label=$1 jar=$2; shift 2; local run=$H/run/$label i=0
  [ "$(listeners $TP)" = 0 ] || die "$TP is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod -R 700 "$run/secrets"
  (umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
   openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi"
   if [ -n "${CLIENTSECRET:-}" ]; then mkdir -p "$run/secrets/spring/security/oauth2/client/registration/keycloak"
     cp "$SEC/kc/client-secret" "$run/secrets/spring/security/oauth2/client/registration/keycloak/client-secret"
     if [ -n "${PLAINREG:-}" ]; then mkdir -p "$run/secrets/spring/security/oauth2/client/registration/keycloak-plain"
       cp "$SEC/kc/client-secret" "$run/secrets/spring/security/oauth2/client/registration/keycloak-plain/client-secret"; fi; fi; true) || die "secrets"
  for f in shutdown-token remember-me-key users/asha users/ravi; do remember "$(cat "$run/secrets/tiffinbox/$f")"; done
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US -jar "$jar" \
     --tiffinbox.port=$TP --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { echo "  $label EXITED before its Started line"; return 1; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 $T/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || die "$label: not ready"; sleep 0.1; done
  echo "  $label up on $TP (Started read, readiness 200)"; }
tbstop() { local label=$1 p i=0; p=$(cat "$H/run/$label/pid" 2>/dev/null) || return 0; kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null
  PIDS=$(echo " $PIDS " | sed "s/ $p / /g"); [ "$(listeners $TP)" = 0 ] || die "$label still listening"; }
# chain LABEL — the printed filter chain (DEBUG): count + names, read off the JVM's log (the log itself is never filed)
chain() { "$PYV" -I -c '
import re,sys
s=open(sys.argv[1]).read()
for m in re.finditer(r"Will secure (.*?) with filters: (.*)", s):
    names=[x.strip() for x in m.group(2).split(",")]
    print(f"  chain [{m.group(1)}]: {len(names)} filters: {names}")' "$H/run/$1/jvm.log"; }
# kclogin JAR PAGEFILE [USER] — POST USER's (default asha)'s credentials to the Keycloak form in PAGEFILE; echoes the Location it answers (kept in the run's secrets)
kclogin() { local jar=$1 page=$2 who=${3:-asha} act
  act=$("$PYV" -I -c "import re,sys,html; s=open(sys.argv[1]).read(); m=re.search(r'<form[^>]*id=\"kc-form-login\"[^>]*action=\"([^\"]+)\"',s); print(html.unescape(m.group(1)) if m else '')" "$page")
  [ -z "$act" ] && { echo "NOFORM"; return 1; }
  $CH -c "$jar" -b "$jar" -o /dev/null -D - -d username=$who --data-urlencode "password@$SEC/kc/$who-pw" -d credentialId= "$act" | hdr location; }
