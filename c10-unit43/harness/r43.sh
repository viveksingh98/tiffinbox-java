#!/bin/bash
# r43.sh — ev43 2026-12-10: unit 43's RECEIPT, one run (the S7B probe's u43.sh, extended to F1-F8 as CHECK rows, each with its PLANT).
# usage: P=<work folder> bash r43.sh RUN      P holds the trees: after (the edited c10-tiffinbox), before (= c10-unit41/after, tree 46ea239e),
# the LABELLED copies ln43 (after minus the @Component line of TiffinBoxOAuth2Users = no account link), ph43 (after minus the .headers(...)
# customizer), pms (after minus @EnableMethodSecurity), p41 (after with H2's MockMvc built WITHOUT springSecurity()), tp1 (after minus the one
# token on the owner-only GET line); each packaged / buildable offline; and m2-run (the seed clone).
# Each process and its port named BEFORE it starts (unit 43 band 21820-21829, the issuer on 21840 = STYLE-CONTRACT §P's spare band):
#   (1) tiffinbox-issuer (after's jar) on 127.0.0.1:21840; (2) Keycloak BY DIGEST, --pull never, container c10u43-kc, 127.0.0.1:21825;
#   (3) TiffinBox on 127.0.0.1:21820 - after, then ln43, then ph43, then before: ONE JVM AT A TIME on +0 (the realm's one redirect URI);
#   (4) offline Maven JVMs (one at a time) for F6 / F7 / F8 - after the servers of (3) are stopped, except F7 which needs (1) and after.
# Every list read prints status + entry COUNT only. Codes, states, tokens, cookies, passwords: 600 files under the run folder, never printed.
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"; . "$here/lib43.sh"; run=${1:-r1}
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
IMG=keycloak/keycloak@sha256:7e66a96e4739239070aeaf72e4c5decf0f7f682cfc725b9f7ea2b336eaba38b3; KCN=c10u43-kc; KP=21825; IP=21840; TP=21820
R=$P/run/r43-$run; S=$R/secrets; rm -rf $R; mkdir -p $S; chmod 700 $R $S; LB=T43-$run
counts() { echo "images $(docker images -q | wc -l | tr -d ' ') volumes $(docker volume ls -q | wc -l | tr -d ' ') running $(docker ps -q | wc -l | tr -d ' ')"; }
cleanup() { [ -f $S/issuer.pid ] && { kill -TERM $(cat $S/issuer.pid) 2>/dev/null; sleep 2; kill -9 $(cat $S/issuer.pid) 2>/dev/null; rm -f $S/issuer.pid; }
  for l in $LB-after $LB-ln43 $LB-ph43 $LB-before; do stoptb $l 2>/dev/null; done; docker rm -fv $KCN > /dev/null 2>&1; true; }
trap cleanup EXIT
chk() { local name=$1 want=$2 got=$3; echo "CHECK ${name} · want: ${want} · got: ${got} -> $([ "$want" = "$got" ] && echo PASS || echo FAIL)"; }
lst() { local b=$S/l.b s n; s=$($CK -o $b -w '%{http_code}' -H 'Accept: application/json' "$@" http://127.0.0.1:$TP/api/v1/customers)
  n=$($PY -I -c 'import json,sys
try: d=json.load(open(sys.argv[1])); print(len(d) if isinstance(d,list) else "not a list")
except Exception: print("no JSON")' $b 2>/dev/null); rm -f $b; echo "${s}·${n}"; }
loc() { $G -i '^location:' "$1" | tr -d '\r' | sed 's/^[^:]*: //' | head -1; }
shape() { $PY -I -c 'import sys,urllib.parse as u
l=sys.stdin.read().strip(); p=u.urlsplit(l); q=sorted(u.parse_qs(p.query))
print((p.netloc and "http://"+p.netloc or "")+p.path+(" query names "+str(q) if q else ""))' | sed -E "s#:$KP#:<KP>#g; s#:$TP#:<TP>#g; s#:$IP#:<IP>#g"; }
mask() { sed -E "s#$P#<P>#g; s#$HOME#<HOME>#g; s/jar md5 [0-9a-f]+/jar md5 <m>/"; }
echo "r43 $run head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$here/guard43.sh" | tail -1
for p in $KP $IP $TP; do [ "$(listeners $p)" = 0 ] || die "$p bound before the start"; done
docker ps -a --format '{{.Names}}' | grep -qx $KCN && die "a container $KCN exists"
B0=$(counts); echo "before: $B0"
for t in after before ln43 ph43; do echo "  tree $t: web jar $( [ -f $P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar ] && echo present || echo MISSING) · vs after (target/ excluded): $(diff -r --exclude=target $P/after $P/$t | grep -c '^[<>]') changed lines"; done
(umask 077; for f in admin-pw asha-pw zoe-pw issuer-secret; do openssl rand -hex 16 | tr -d '\n' > $S/$f; done; openssl rand -hex 24 | tr -d '\n' > $S/client-secret
 printf 'KC_BOOTSTRAP_ADMIN_USERNAME=c10admin\nKC_BOOTSTRAP_ADMIN_PASSWORD=%s\n' "$(cat $S/admin-pw)" > $S/admin.env)
echo "== (1) tiffinbox-issuer (after's jar) on 127.0.0.1:$IP"
mkdir -p $S/iss/secrets/spring/security/oauth2/authorizationserver/client/batch/registration; chmod -R 700 $S/iss
(umask 077; printf '{noop}%s' "$(cat $S/issuer-secret)" > $S/iss/secrets/spring/security/oauth2/authorizationserver/client/batch/registration/client-secret)
(cd $S/iss && exec env -i PATH=/usr/bin:/bin HOME="$PWD" LANG=en_US.UTF-8 perl -e 'alarm 900; exec @ARGV' $JAVA_HOME/bin/java -jar $P/after/tiffinbox-issuer/target/tiffinbox-issuer-1.0.0.jar --server.port=$IP --server.address=127.0.0.1 > jvm.log 2>&1) &
echo $! > $S/issuer.pid; i=0
until [ "$($CK -o /dev/null -w '%{http_code}' http://127.0.0.1:$IP/.well-known/openid-configuration 2>/dev/null)" = 200 ]; do kill -0 $(cat $S/issuer.pid) 2>/dev/null || { echo "  issuer EXITED"; exit 1; }; i=$((i+1)); [ $i -lt 1500 ] || die "issuer not up"; sleep 0.2; done
echo "  issuer up: /.well-known/openid-configuration 200"
echo "== (2) Keycloak by digest on 127.0.0.1:$KP, container $KCN (image present by digest: $(docker image inspect $IMG > /dev/null 2>&1 && echo yes || echo no); --pull never)"
docker run -d --pull never --name $KCN -p 127.0.0.1:$KP:8080 --env-file $S/admin.env $IMG start-dev --http-port=8080 > /dev/null || die "docker run"
i=0; until [ "$($CK -o /dev/null -w '%{http_code}' http://127.0.0.1:$KP/realms/master 2>/dev/null)" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || die "keycloak not ready"; sleep 0.5; done
echo "  ready: /realms/master 200 · published: $(docker port $KCN | sed -E "s/$KP/<KP>/" | tr '\n' ' ')"
$CK -o $S/token.json -d client_id=admin-cli -d username=c10admin -d grant_type=password --data-urlencode "password@$S/admin-pw" http://127.0.0.1:$KP/realms/master/protocol/openid-connect/token
(umask 077; $PY -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" $S/token.json > $S/bearer.hdr)
$PY -I "$here/realm43.py" $S $TP
echo "  create realm (one POST /admin/realms; client tiffinbox-web, users asha and zoe - zoe is an account this receipt creates, TiffinBox has no row for her): $($CK -o /dev/null -w '%{http_code}' -H @$S/bearer.hdr -H 'Content-Type: application/json' --data @$S/realm.json http://127.0.0.1:$KP/admin/realms)"
rm -f $S/realm.json $S/token.json $S/bearer.hdr
echo "== the issuer's machine token (client tiffinbox-batch, scope orders.read)"
(umask 077; $PY -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'tiffinbox-batch:'+open(sys.argv[1],'rb').read().strip()).decode())" $S/issuer-secret > $S/basic.hdr)
s=$($CK -o $S/itok.json -w '%{http_code}' -H @$S/basic.hdr -d grant_type=client_credentials -d scope=orders.read http://127.0.0.1:$IP/oauth2/token)
(umask 077; $PY -I -c "import json,sys; open(sys.argv[2],'w').write(json.load(open(sys.argv[1])).get('access_token',''))" $S/itok.json $S/itok 2>/dev/null; rm -f $S/itok.json $S/basic.hdr
 printf 'Authorization: Bearer %s\n' "$(cat $S/itok)" > $S/itok.hdr
 $PY -I -c "import sys; t=open(sys.argv[1]).read().strip(); c=t[-2]; print('Authorization: Bearer '+t[:-2]+('A' if c!='A' else 'B')+t[-1])" $S/itok > $S/itok-bad.hdr)
echo "  POST /oauth2/token -> ${s} · token $( [ -s $S/itok ] && echo present || echo absent) (its length is the issuer's, not printed)"
kcsecret() { mkdir -p "$1/secrets/spring/security/oauth2/client/registration/keycloak"; (umask 077; cp $S/client-secret "$1/secrets/spring/security/oauth2/client/registration/keycloak/client-secret"); }
start() { local lb=$1 tree=$2; TB_PRE=kcsecret tb $lb $tree $TP --spring.profiles.active=oauth2,resource-server \
  --spring.security.oauth2.client.provider.keycloak.issuer-uri=http://127.0.0.1:$KP/realms/tiffinbox \
  --spring.security.oauth2.resourceserver.jwt.issuer-uri=http://127.0.0.1:$IP 2>&1 | mask; [ "$(listeners $TP)" = 1 ] || { echo "  ($lb) not listening"; exit 1; }; }
walk() { local who=$1 jar=$S/jar-$1 h=$S/h; (umask 077; : > $jar)
  $CK -c $jar -b $jar -D $h -o /dev/null http://127.0.0.1:$TP/oauth2/authorization/keycloak; local l1; l1=$(loc $h)
  echo "  $who 1 GET /oauth2/authorization/keycloak -> $(head -1 $h | awk '{print $2}') · Location $(echo "$l1" | shape)"
  $CK -c $jar -b $jar -D $h -o $S/kc.html "$l1"
  local act; act=$($PY -I -c "import re,sys,html; s=open(sys.argv[1]).read(); m=re.search(r'<form[^>]*id=\"kc-form-login\"[^>]*action=\"([^\"]+)\"',s); print(html.unescape(m.group(1)) if m else '')" $S/kc.html)
  echo "  $who 2 GET <Keycloak auth> -> $(head -1 $h | awk '{print $2}') · kc-form-login: $([ -n "$act" ] && echo yes || echo no)"
  [ -n "$act" ] || return 1
  $CK -c $jar -b $jar -D $h -o $S/kc2.html -d username=$who --data-urlencode password@$S/$who-pw -d credentialId= "$act"; local l2; l2=$(loc $h)
  echo "  $who 3 POST credentials -> $(head -1 $h | awk '{print $2}') · Location $(echo "$l2" | shape)"
  [ -n "$l2" ] || { rm -f $S/kc.html $S/kc2.html; return 1; }
  $CK -c $jar -b $jar -D $h -o /dev/null "$l2"; local l3; l3=$(loc $h)
  echo "  $who 4 GET <TiffinBox callback> -> $(head -1 $h | awk '{print $2}') · Location $(echo "$l3" | shape)"
  rm -f $h $S/kc.html $S/kc2.html; }
hd() { $CK -D $S/h -o /dev/null "$1"; printf 'csp=%s|ref=%s|xfo=%s' "$($G -i '^content-security-policy:' $S/h | tr -d '\r' | sed 's/^[^:]*: //')" "$($G -i '^referrer-policy:' $S/h | tr -d '\r' | sed 's/^[^:]*: //')" "$($G -i '^x-frame-options:' $S/h | tr -d '\r' | sed 's/^[^:]*: //')"; rm -f $S/h; }
WANT="csp=frame-ancestors 'none'|ref=same-origin|xfo=DENY"
# pause LB CSRF(yes|no) KEY(yes|no) DAYS(yes|no) — Asha's session writes a pause for Ravi; prints status [+ the problem type if 4xx]
pause() { local lb=$1 c=$2 k=$3 d=$4 a=() q=""; [ $c = yes ] && a+=(-H @$P/run/$lb/hdr/csrf-Asha); [ $k = yes ] && a+=(-H "Idempotency-Key: \"ev43-$run-$lb-$c$k$d\""); [ $d = yes ] && q="?days=1"
  local st; st=$($CK -b $P/run/$lb/jar-Asha -o $S/p.b -w '%{http_code}' -X POST ${a[@]+"${a[@]}"} -H 'Accept: application/json' "http://127.0.0.1:$TP/api/v1/customers/Ravi/pauses$q")
  local ty; ty=$($PY -I -c 'import json,sys
try: print(json.load(open(sys.argv[1])).get("type","no type member"))
except Exception: print("no JSON body")' $S/p.b 2>/dev/null); rm -f $S/p.b; case $st in 4*) echo "${st} type=${ty}";; *) echo "${st}";; esac; }
echo "== (3a) TiffinBox AFTER (the edited anchor) on +0, profiles oauth2 + resource-server, no datasource key given"
start $LB-after after
chain $LB-after
echo "  active profiles: $(grep -oE 'The following [0-9]+ profiles? (is|are) active: .*' $P/run/$LB-after/jvm.log | head -1 | sed 's/.*active: //')"
echo "  datasource the start used: $(grep -oE 'jdbc:[a-z0-9]+:[a-z]+' $P/run/$LB-after/full.log | sort -u | tr '\n' ' ')· PostgreSQL / Redis started by this receipt: none"
H=$P/run/$LB-after/hdr
echo "== F1 social login + the account link (units 21, 22): Asha's Keycloak sign-in by curl's walk (curl plays the browser)"
walk asha
chk "F1 after: asha's walk, GET /dashboard" 200 "$($CK -b $S/jar-asha -o /dev/null -w '%{http_code}' http://127.0.0.1:$TP/dashboard)"
walk zoe
chk "F1z after: zoe's walk (a receipt-made account, no TiffinBox row = no OWNER authority), GET /dashboard" 403 "$($CK -b $S/jar-zoe -o /dev/null -w '%{http_code}' http://127.0.0.1:$TP/dashboard)"
echo "== F2 the issuer's token (units 27, 25)"
t4=$($CK -o $S/o.b -w '%{http_code}' -H 'Accept: application/json' -H @$S/itok.hdr http://127.0.0.1:$TP/api/v1/orders); n4=$($PY -I -c 'import json,sys
try: d=json.load(open(sys.argv[1])); print(len(d.get("items", [])) if isinstance(d, dict) else "not an object")
except Exception: print("no JSON")' $S/o.b 2>/dev/null); rm -f $S/o.b
chk "F2 after: the machine token GET /api/v1/orders (status·items)" "200·5" "${t4}·${n4}"
t3=$($CK -o /dev/null -D $S/h -w '%{http_code}' -H @$S/itok-bad.hdr http://127.0.0.1:$TP/api/v1/orders); w3=$($G -i '^www-authenticate:' $S/h | tr -d '\r' | sed 's/^[^:]*: //' | cut -d, -f1); rm -f $S/h
chk "PLANT F2 after: the same request, one character of the token's signature changed (must FAIL)" "200·5" "${t3} (${w3})"
echo "== F3 the list closed (unit 43, one token on the owner-only GET line): status·entries"
F3() { local tag=$1 lb=$2; local h=$P/run/$lb/hdr
  chk "${tag} Ravi (Basic) GET /api/v1/customers" "403·no JSON" "$(lst -H @$h/Ravi)"
  chk "${tag} Kiran (Basic) GET /api/v1/customers" "403·no JSON" "$(lst -H @$h/Kiran)"
  chk "${tag} zoe (her Keycloak session) GET /api/v1/customers" "403·no JSON" "$(lst -b $S/jar-zoe)"
  chk "${tag} the machine token GET /api/v1/customers" "403·no JSON" "$(lst -H @$S/itok.hdr)"; }
F3 "F3 after:" $LB-after
chk "F3 after: Asha (Basic) GET /api/v1/customers" "200·4" "$(lst -H @$H/Asha)"
chk "F3 after: Asha (her Keycloak session) GET /api/v1/customers" "200·4" "$(lst -b $S/jar-asha)"
chk "F3 after: the machine token GET /api/v1/customers/Ravi" 403 "$($CK -o /dev/null -w '%{http_code}' -H @$S/itok.hdr http://127.0.0.1:$TP/api/v1/customers/Ravi)"
chk "F3 after: Ravi (Basic) GET /api/v1/customers/Ravi (his own record)" 200 "$($CK -o /dev/null -w '%{http_code}' -H @$H/Ravi -H 'Accept: application/json' http://127.0.0.1:$TP/api/v1/customers/Ravi)"
chk "F3 after: anonymous GET /api/v1/customers, Accept application/json" 401 "$($CK -o /dev/null -w '%{http_code}' -H 'Accept: application/json' http://127.0.0.1:$TP/api/v1/customers)"
chk "F3 after: the same, Accept text/html (one header changed)" 302 "$($CK -o /dev/null -w '%{http_code}' -H 'Accept: text/html' http://127.0.0.1:$TP/api/v1/customers)"
echo "== F4 CSRF (unit 36): Asha signs in on the form; a keyed pause write (?days=1, a valid Idempotency-Key) with her session"
signin $LB-after $TP Asha
f4a=$(pause $LB-after no yes yes); chk "F4 after: the keyed write WITHOUT the CSRF token, POST /api/v1/customers/Ravi/pauses?days=1 (status)" 403 "${f4a%% *}"; echo "  F4 that answer whole: ${f4a}"
f4b=$(pause $LB-after yes yes yes); chk "PLANT F4 after: the same write WITH the CSRF token (status; must FAIL)" 403 "${f4b%% *}"; echo "  F4 that answer whole: ${f4b}"
echo "  F4 cause of the S7B probe's 400 (its write: the token, no key, no days): with the token, no key, ?days=1 -> $(pause $LB-after yes no yes) · with the token, a key, no days -> $(pause $LB-after yes yes no)"
echo "== F5 the headers (unit 39) on GET /login"
chk "F5 after: GET /login" "$WANT" "$(hd http://127.0.0.1:$TP/login)"
if [ "${CLIENT:-1}" = 1 ]; then
  echo "== F7 Course 9's generated client (ApiApi) with the issuer's token and without (tp43 = after + the LABELLED ProbeS7BClientTest, harness/)"
  rm -rf $P/tp43; cp -c -R "$(cd $P/after && pwd -P)" $P/tp43; rm -rf $P/tp43/*/target; cp "$here/ProbeS7BClientTest.java" $P/tp43/tiffinbox-client/src/test/java/com/tiffinbox/client/
  echo "  tp43 vs after (target/ excluded): $(diff -rq --exclude=target $P/after $P/tp43 | mask)"
  TAG=tp43-$run bash "$here/client43.sh" tp43 http://127.0.0.1:$TP $S/itok > $R/client.out 2>&1
  echo "  $(grep -E '^build .* exit' $R/client.out | sed 's/^build //' | mask | cut -d' ' -f1,9-)"
  o1=$(grep -oE 'S7BCLIENT with-token orderPage[^>]*-> .*' $P/log/build-tp43-$run.log | head -1 | sed 's/.*-> //'); o2=$(grep -oE 'S7BCLIENT no-token orderPage[^>]*-> .*' $P/log/build-tp43-$run.log | head -1 | sed 's/.*-> //')
  grep -oE 'S7BCLIENT .*' $P/log/build-tp43-$run.log | sed 's/^/  /'
  chk "F7 after: the client's orderPage WITH the token" "200 · items 5" "$o1"
  chk "PLANT F7 after: the same call WITHOUT the token (must FAIL)" "200 · items 5" "$o2"
fi
stoptb $LB-after
echo "== (3b) LABELLED copy ln43 (after minus the account link's @Component) on +0 - not TiffinBox"
start $LB-ln43 ln43
walk asha > $S/ln.txt 2>&1; sed 's/^/  ln43 /' $S/ln.txt; rm -f $S/ln.txt
chk "PLANT F1 ln43 (LABELLED copy, no account link): asha's walk, GET /dashboard (must FAIL)" 200 "$($CK -b $S/jar-asha -o /dev/null -w '%{http_code}' http://127.0.0.1:$TP/dashboard)"
stoptb $LB-ln43
echo "== (3c) LABELLED copy ph43 (after minus the .headers(...) customizer) on +0 - not TiffinBox"
start $LB-ph43 ph43
chk "PLANT F5 ph43 (LABELLED copy, no headers customizer): GET /login (must FAIL)" "$WANT" "$(hd http://127.0.0.1:$TP/login)"
stoptb $LB-ph43
echo "== (3d) TiffinBox BEFORE (c10-unit41/after = TiffinBox as shipped, tree 46ea239e) on +0 - the hook"
start $LB-before before
walk zoe > $S/z.txt 2>&1; sed 's/^/  before /' $S/z.txt; rm -f $S/z.txt
echo "  HOOK before: zoe (her Keycloak session) GET /api/v1/customers -> $(lst -b $S/jar-zoe)"
F3 "PLANT F3 before (TiffinBox as shipped, must FAIL):" $LB-before
stoptb $LB-before
cleanup; trap - EXIT
echo "== F6 / F8 the anchor's own tests, run offline here (reports read; one Maven JVM at a time; no server of this receipt running)"
rep() { grep -oE 'Tests run: [0-9]+, Failures: [0-9]+' $P/$1/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.$2.txt 2>/dev/null || echo 'NO REPORT'; }
trow() { local t=$1 cls=$2; rm -rf $P/$t/tiffinbox-web/target/surefire-reports
  TAG=$t-$run bash "$here/build.sh" $t test -pl tiffinbox-web -am -Dtest=$cls -Dsurefire.failIfNoSpecifiedTests=false > $R/$t.out 2>&1
  echo "  $t: $(grep -E '^build .* exit' $R/$t.out | sed -E 's/^build [^ ]+ \([^)]*\): //')"
  grep -E '^\[ERROR\]   [A-Za-z]+\.[A-Za-z]+:[0-9]+' $P/log/build-$t-$run.log | sed 's/^\[ERROR\] */    red: /' | sed -E 's/ +$//'; }
trow after MethodSecurityTest,SecurityTestToolkitTest,SecurityHeadersTest
chk "F6 after: MethodSecurityTest report" "Tests run: 3, Failures: 0" "$(rep after MethodSecurityTest)"
chk "F8 after: SecurityTestToolkitTest report" "Tests run: 12, Failures: 0" "$(rep after SecurityTestToolkitTest)"
chk "F8h after: SecurityHeadersTest report" "Tests run: 2, Failures: 0" "$(rep after SecurityHeadersTest)"
trow pms MethodSecurityTest
chk "PLANT F6 pms (LABELLED copy, no @EnableMethodSecurity): MethodSecurityTest report (must FAIL)" "Tests run: 3, Failures: 0" "$(rep pms MethodSecurityTest)"
trow p41 SecurityTestToolkitTest
chk "PLANT F8 p41 (LABELLED copy, H2's MockMvc without springSecurity()): SecurityTestToolkitTest report (must FAIL)" "Tests run: 12, Failures: 0" "$(rep p41 SecurityTestToolkitTest)"
trow tp1 SecurityTestToolkitTest
chk "PLANT F8 tp1 (LABELLED copy, the one token removed): SecurityTestToolkitTest report (must FAIL)" "Tests run: 12, Failures: 0" "$(rep tp1 SecurityTestToolkitTest)"
trow ph43 SecurityHeadersTest
chk "PLANT F8h ph43 (LABELLED copy, no headers customizer): SecurityHeadersTest report (must FAIL)" "Tests run: 2, Failures: 0" "$(rep ph43 SecurityHeadersTest)"
sleep 1; echo "after: containers c10u43-*: $(docker ps -a --format '{{.Names}}' | grep -c '^c10u43-') · $(counts) · equal to before: $([ "$(counts)" = "$B0" ] && echo yes || echo no) · listeners $KP/$IP/$TP: $(listeners $KP)/$(listeners $IP)/$(listeners $TP)"
echo "r43 $run tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
