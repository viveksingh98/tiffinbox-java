#!/bin/bash
# core30.sh — ev30 BLOCK (2) + S10.2, one JVM at a time on 127.0.0.1:21690-21699. usage: P=... bash core30.sh RUN
#   tw = after/ + harness/tw.diff (the S5A probe's filed harness tree, as unit 29 filed it; never shipped). probe.s5a.order picks the owner line's word.
#   Ac = tw, no probe.s5a.order       (the owner line as shipped: hasAuthority("OWNER"))   — the hook's CONTROL
#   F  = tw, probe.s5a.order=role     (hasRole("OWNER") on the owner line)                — the hook; ONE thing changed vs Ac: the method word
#   G  = tw, probe.s5a.ms=true        (method security on, the harness's five method checks, HTTP Basic)
#   F2 = tw, probe.s5a.order=role2    (hasRole("ROLE_OWNER")) — the exercise's wrong solution: the start, expected to stop
#   T  = the issuer (after/'s tiffinbox-issuer jar, unit 27) on 21697 + J = tw with unit 25's profile "resource-server", issuer-uri ON THE COMMAND
#        LINE, method security on, on 21698 — the token's claims NAMES and the authorities TiffinBox reads from it; never a token, kid, sub, jti or secret
#   S10.2: B = before/'s web jar, Aa = after/'s web jar, no profile — filters and WARN / ERROR lines by text with FULL logger names
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib30.sh"
echo "== core $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
echo "-- Ac control: tw, no probe.s5a.order (hasAuthority(\"OWNER\") as shipped)"; tb Ac tw 21691 || exit 1; chain Ac
req Ac 21691 GET /revenue Asha; req Ac 21691 GET /revenue Ravi; req Ac 21691 GET /probe/s5a/whoami Asha; req Ac 21691 GET /probe/s5a/whoami Ravi
stoptb Ac
echo "-- F the hook: tw, probe.s5a.order=role (hasRole(\"OWNER\") on the owner line)"; tb F tw 21692 --probe.s5a.order=role || exit 1; chain F
req F 21692 GET /revenue Asha; req F 21692 GET /revenue Ravi; req F 21692 GET /probe/s5a/whoami Asha; req F 21692 GET /probe/s5a/whoami Ravi
stoptb F
echo "  Ac's and F's WARN / ERROR lines by text: lines $(warns Ac | wc -l | tr -d ' ') vs $(warns F | wc -l | tr -d ' ') · differing lines $(diff <(warns Ac) <(warns F) | $G -c '^[<>]')"
echo "-- G method level: tw, probe.s5a.ms=true (HTTP Basic)"; tb G tw 21693 --probe.s5a.ms=true || exit 1
for w in Asha Ravi; do for e in role authority scope scope-bare scope-role; do req G 21693 GET /probe/s5a/$e $w; done; done
stoptb G
echo "-- F2 the wrong solution: tw, probe.s5a.order=role2 (hasRole(\"ROLE_OWNER\") on the owner line)"
tb F2 tw 21694 --probe.s5a.order=role2 && { echo "  F2 STARTED (not expected)"; req F2 21694 GET /revenue Asha; stoptb F2; }
echo "  F2's refusal (exception class + message containing 'should not start with ROLE_', sorted unique):"
$G -oE "[A-Za-z.]+(Exception|Error): [A-Za-z_]+ should not start with ROLE_[^\"]*" $P/run/F2/jvm.log | sed -E 's/ *$//' | sort -u | sed 's/^/    /'
echo "  F2 java process left: $(kill -0 $(cat $P/run/F2/pid) 2>/dev/null && echo yes || echo no)"
# ---- T + J: the issuer's token (u30tok, the S5A probe's filed u30tok.sh re-taken on unit 29's after + this unit's test)
IJAR=$P/ta/tiffinbox-issuer/target/tiffinbox-issuer-1.0.0.jar; IP=21697; I=http://127.0.0.1:$IP; SX=$P/secrets/u30; mkdir -p $SX; chmod 700 $P/secrets $SX
echo "-- T the issuer (after/'s tiffinbox-issuer jar, md5 $(md5 -q $IJAR | cut -c1-12)) + J = tw, profile resource-server, issuer-uri on the command line"
(umask 077; openssl rand -hex 16 | tr -d '\n' > $SX/sec-issuer
 printf 'Authorization: Basic %s\n' "$(printf 'tiffinbox-batch:%s' "$(cat $SX/sec-issuer)" | base64)" > $SX/basic.hdr)
run=$P/run/I; rm -rf $run; mkdir -p $run/secrets/spring/security/oauth2/authorizationserver/client/batch/registration; chmod -R 700 $run/secrets
(umask 077; printf '{noop}%s' "$(cat $SX/sec-issuer)" > $run/secrets/spring/security/oauth2/authorizationserver/client/batch/registration/client-secret)
[ "$(listeners $IP)" = 0 ] || die "$IP bound"
(cd $run && exec env -i PATH=/usr/bin:/bin HOME="$PWD" LANG=en_US.UTF-8 perl -e 'alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US \
   -jar $IJAR --server.port=$IP --server.address=127.0.0.1 > jvm.log 2>&1) &
echo $! > $run/pid; i=0
while ! $G -q 'Started IssuerApp in' $run/jvm.log 2>/dev/null; do kill -0 $(cat $run/pid) 2>/dev/null || die "issuer exited"; i=$((i+1)); [ $i -lt 3000 ] || die "issuer no Started"; sleep 0.1; done
echo "  issuer up on $IP (Started IssuerApp read)"
code=$($CK -o $SX/t1.json -w '%{http_code}' -H @$SX/basic.hdr -d grant_type=client_credentials -d scope=orders.read $I/oauth2/token)
$PY -I -c "import json,sys,os; os.umask(0o077); open(sys.argv[2],'w').write(json.load(open(sys.argv[1])).get('access_token',''))" $SX/t1.json $SX/t1 2>/dev/null; chmod 600 $SX/t1 $SX/t1.json
echo "  token (client_credentials, scope orders.read): HTTP $code · $($PY -I -c '
import sys,json,base64,hashlib
raw=open(sys.argv[1]).read().strip(); t=raw.split(".")
p=json.loads(base64.urlsafe_b64decode(t[1]+"="*(-len(t[1])%4)))
print("shape %d dot-joined parts · claims %d %s · scope %s · role / authorities claims present: %s" % (len(t), len(p), sorted(p), p.get("scope"), [k for k in p if k in ("roles","role","authorities","realm_access","resource_access","groups")] or "none"))' $SX/t1)"
WHO_NAME=issuer-token
tb J tw 21698 --probe.s5a.ms=true --spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=$I || { stoptb I; exit 1; }
chain J
WHO_NAME=issuer-token req J 21698 GET /probe/s5a/whoami $SX/t1
for e in scope scope-bare scope-role role authority; do WHO_NAME=issuer-token req J 21698 GET /probe/s5a/$e $SX/t1; done
WHO_NAME=issuer-token req J 21698 GET /revenue $SX/t1
echo " the same JVM, HTTP Basic (Asha, then Ravi):"; for w in Asha Ravi; do req J 21698 GET /probe/s5a/whoami $w; req J 21698 GET /probe/s5a/authority $w; req J 21698 GET /probe/s5a/scope $w; done
stoptb J; stoptb I
rm -f $SX/t1 $SX/t1.json $SX/sec-issuer $SX/basic.hdr
# ---- S10.2: the default run before / after the anchor change
echo "-- S10.2: B = before/'s web jar, Aa = after/'s web jar, no profile"
tb B tbe 21695 || exit 1; chain B; req B 21695 GET /revenue Asha; req B 21695 GET /revenue Ravi; stoptb B
tb Aa ta 21696 || exit 1; chain Aa; req Aa 21696 GET /revenue Asha; req Aa 21696 GET /revenue Ravi; stoptb Aa
echo "  B vs Aa WARN / ERROR lines by text (full logger names): lines $(warns B | wc -l | tr -d ' ') vs $(warns Aa | wc -l | tr -d ' ') · differing lines $(diff <(warns B) <(warns Aa) | $G -c '^[<>]')"
echo "  Aa's WARN / ERROR lines (level logger : message, sorted):"; warns Aa | sed 's/^/    /'
echo "  of them from a logger under org.springframework.security (full name): $(secwarns Aa) (B: $(secwarns B))"
echo "== core $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
