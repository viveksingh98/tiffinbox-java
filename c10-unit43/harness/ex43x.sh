#!/bin/bash
# ex43x.sh — Course 10 unit 43: the exercise's RUN, for exercise/check.sh (the WIP's ex43.sh rows, for ONE answer file). usage:
#   P=<receipts.sh scratch> bash ex43x.sh ANSWER.java      P holds tn (after/, packaged: its issuer jar is used) and m2-run (the seed clone).
# The answer = a TiffinBoxSecurity.java. A copy of tn with that one file in place is built offline (web module + core; cached per answer md5,
# so bash and zsh -f share one build), then: the issuer (tn's jar) on 127.0.0.1:21840, the answer's web jar on 127.0.0.1:21828 (+8, the
# exercise), profile resource-server, one JVM at a time. Rows (statuses and counts only): Ravi, Kiran (Basic) and the machine token -> 403 on
# GET /api/v1/customers; Asha (Basic) -> 200·4; the machine token -> 200 on GET /api/v1/orders; Ravi -> 200 on his own GET
# /api/v1/customers/Ravi. Prints one "ROW … -> PASS|FAIL" line per row and "rows: N PASS M FAIL". Never prints a password or a token.
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"; . "$here/lib43.sh"
ans=$1; [ -f "$ans" ] || { echo "rows: no answer file"; exit 2; }
m=$(md5 -q "$ans" | cut -c1-12); x=x-$m; SEC=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
IP=21840; XP=21828; R=$P/run/ex-$m-$$; S=$R/secrets; rm -rf $R; mkdir -p $S; chmod 700 $R $S
if [ ! -f $P/$x/tiffinbox-web/target/tiffinbox-web-1.0.0.jar ]; then
  rm -rf $P/$x; cp -c -R $P/tn $P/$x; rm -rf $P/$x/*/target; cp "$ans" $P/$x/$SEC
  TAG=$x bash "$here/build.sh" $x package -DskipTests -pl tiffinbox-web -am > $R/build.out 2>&1 || { echo "rows: the answer does not build ($(grep -E '^build .* exit' $R/build.out | sed -E 's/^build [^ ]+ \([^)]*\): //'))"; exit 2; }
fi
cleanup() { [ -f $S/issuer.pid ] && { kill -TERM $(cat $S/issuer.pid) 2>/dev/null; sleep 1; kill -9 $(cat $S/issuer.pid) 2>/dev/null; rm -f $S/issuer.pid; }; stoptb X43-$m-$$ 2>/dev/null; rm -rf $R $P/run/X43-$m-$$; true; }
trap cleanup EXIT
for p in $IP $XP; do [ "$(listeners $p)" = 0 ] || { echo "rows: port $p bound before the start"; exit 2; }; done
(umask 077; openssl rand -hex 16 | tr -d '\n' > $S/issuer-secret)
mkdir -p $S/iss/secrets/spring/security/oauth2/authorizationserver/client/batch/registration; chmod -R 700 $S/iss
(umask 077; printf '{noop}%s' "$(cat $S/issuer-secret)" > $S/iss/secrets/spring/security/oauth2/authorizationserver/client/batch/registration/client-secret)
(cd $S/iss && exec env -i PATH=/usr/bin:/bin HOME="$PWD" LANG=en_US.UTF-8 perl -e 'alarm 600; exec @ARGV' $JAVA_HOME/bin/java -jar $P/tn/tiffinbox-issuer/target/tiffinbox-issuer-1.0.0.jar --server.port=$IP --server.address=127.0.0.1 > jvm.log 2>&1) &
echo $! > $S/issuer.pid; i=0
until [ "$($CK -o /dev/null -w '%{http_code}' http://127.0.0.1:$IP/.well-known/openid-configuration 2>/dev/null)" = 200 ]; do kill -0 $(cat $S/issuer.pid) 2>/dev/null || { echo "rows: the issuer exited"; exit 2; }; i=$((i+1)); [ $i -lt 1500 ] || { echo "rows: the issuer is not up"; exit 2; }; sleep 0.2; done
(umask 077; $PY -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'tiffinbox-batch:'+open(sys.argv[1],'rb').read().strip()).decode())" $S/issuer-secret > $S/basic.hdr)
$CK -o $S/itok.json -H @$S/basic.hdr -d grant_type=client_credentials -d scope=orders.read http://127.0.0.1:$IP/oauth2/token
(umask 077; $PY -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1])).get('access_token',''))" $S/itok.json > $S/itok.hdr); rm -f $S/itok.json $S/basic.hdr
lst() { local b=$S/l.b s n; s=$($CK -o $b -w '%{http_code}' -H 'Accept: application/json' "$@" http://127.0.0.1:$XP/api/v1/customers)
  n=$($PY -I -c 'import json,sys
try: d=json.load(open(sys.argv[1])); print(len(d) if isinstance(d,list) else "not a list")
except Exception: print("no JSON")' $b 2>/dev/null); rm -f $b; echo "${s}·${n}"; }
ok=0; bad=0
row() { local name=$1 want=$2 got=$3 v; [ "$want" = "$got" ] && { v=PASS; ok=$((ok+1)); } || { v=FAIL; bad=$((bad+1)); }; echo "ROW ${name} · want ${want} · got ${got} -> ${v}"; }
tb X43-$m-$$ $x $XP --spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=http://127.0.0.1:$IP > $R/tb.out 2>&1
[ "$(listeners $XP)" = 1 ] || { echo "rows: the answer's TiffinBox did not start ($(grep -E 'EXITED|not ready' $R/tb.out | head -1 | sed 's/^ *//'))"; exit 2; }
h=$P/run/X43-$m-$$/hdr
row "Ravi (Basic) GET /api/v1/customers" "403·no JSON" "$(lst -H @$h/Ravi)"
row "Kiran (Basic) GET /api/v1/customers" "403·no JSON" "$(lst -H @$h/Kiran)"
row "machine token GET /api/v1/customers" "403·no JSON" "$(lst -H @$S/itok.hdr)"
row "Asha (Basic) GET /api/v1/customers" "200·4" "$(lst -H @$h/Asha)"
row "machine token GET /api/v1/orders" 200 "$($CK -o /dev/null -w '%{http_code}' -H 'Accept: application/json' -H @$S/itok.hdr http://127.0.0.1:$XP/api/v1/orders)"
row "Ravi (Basic) GET /api/v1/customers/Ravi (his own record)" 200 "$($CK -o /dev/null -w '%{http_code}' -H 'Accept: application/json' -H @$h/Ravi http://127.0.0.1:$XP/api/v1/customers/Ravi)"
echo "rows: $ok PASS $bad FAIL"
