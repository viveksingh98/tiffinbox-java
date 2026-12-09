#!/bin/bash
# u40.sh — ev40 2026-12-09, unit 40 (TLS and Transport) on the NEW anchor (TREE, default tn = after/: c10-tiffinbox + application-tls.yaml) and,
# for the chain compare, the tree BEFORE this unit (BTREE, default ta = before/). = the S6B probe's u40c.sh (curl 8.7.1, keytool per run, the
# password in 600 files only, never printed) with: lib40.sh (band 21790-21799); every start checks ITS OWN pid and log (tb removes the run folder
# first; tbtls waits on the pid file tb writes for THIS start - the probe's stale-pid race, u40b-r3 / u40c-r1 void); T1's cause lines printed
# UNSORTED in the log's own order (RED #971, BLOCK (2c)); T0's chain line on both trees diffed (#980, (2d)); Chrome in BOTH visiting orders, a
# fresh profile each (#972, (3) / (3b)), both launch flags printed in each capture; the TransportSecurity reader ts40.py ("no file" and "reader
# failed" are different words, #981). usage: P=... RUN=r1 bash u40.sh [rows]      rows default: T0 T0S T1 T1C T2
# Ports: 21790 (T0 / T0B / T0S), 21792 (T1 / T1C), 21793 (T2), 21797-21798 (Chrome DevTools). One TiffinBox JVM at a time.
#   T0  NO profile, ./tls/tiffinbox.p12 AND the bundle's password file present: plain http? https to that port? the cookie; then the same start on
#       BTREE; the two chain lines ("Will secure any request with filters: ...") compared byte for byte
#   T0S T0 + --server.servlet.session.cookie.secure=true (ONE key): the Set-Cookie over plain http
#   T1  --spring.profiles.active=tls, ./tls/ present, NO password file: the start stops - the cause lines in the log's own order
#   T1C the profile with the password at the CLASSIC key's path secrets/server/ssl/key-store-password (the exercise's wrong answer (a))
#   T2  the profile + the password at secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password: trust, protocol, HSTS on both hosts read,
#       Asha's sign-in Set-Cookie (the tree carries NO server.servlet.session.cookie.secure key: BLOCK (2b)), the JDK client, plain http to the
#       TLS port; then sealed Chrome three times, a fresh profile each: FWD (localhost, 127.0.0.1, tiffin.test), REV (tiffin.test, 127.0.0.1,
#       localhost), UNTRUSTED (no trust flag)
set -u; : "${P:?}"; : "${RUN:?}"
H=$(cd "$(dirname "$0")" && pwd)
. "$H/lib40.sh"
TREE=${TREE:-tn}; BTREE=${BTREE:-ta}
ROWS=${*:-T0 T0S T1 T1C T2}
CT="/usr/bin/curl -q -sS --max-time 20"
CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
echo "u40 $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · $(/usr/bin/curl --version | head -1 | cut -c1-40) · rows: $ROWS"
bash "$H/guard.sh" | tail -1
K=$P/run/tls40; rm -rf "$K"; mkdir -p "$K"; chmod 700 "$K"
(umask 077; openssl rand -hex 16 | tr -d '\n' > $K/pw
 $JAVA_HOME/bin/keytool -genkeypair -alias tiffinbox -keyalg RSA -keysize 2048 -storetype PKCS12 -keystore $K/ks.p12 -storepass:file $K/pw -dname CN=localhost -ext SAN=dns:localhost,dns:tiffin.test,ip:127.0.0.1 -validity 2 > $K/kt.out 2>&1
 $JAVA_HOME/bin/keytool -exportcert -rfc -alias tiffinbox -keystore $K/ks.p12 -storepass:file $K/pw -file $K/cert.pem >> $K/kt.out 2>&1)
SPKI=$(openssl x509 -in $K/cert.pem -pubkey -noout | openssl pkey -pubin -outform der 2>/dev/null | openssl dgst -sha256 -binary | base64)
echo "  keystore: $([ -s $K/ks.p12 ] && echo "PKCS12 made (keytool, this run's own; bytes not printed: they differ per run)" || echo ABSENT) · password file mode $(stat -f %Lp $K/pw) · cert: $(openssl x509 -in $K/cert.pem -noout -subject -ext subjectAltName 2>/dev/null | tr '\n' ' ' | tr -s ' ') · SPKI sha256 computed ($(printf %s "$SPKI" | wc -c | tr -d ' ') chars, a public-key hash, not printed)"
pre_ks() { mkdir -p "$1/tls"; cp $K/ks.p12 "$1/tls/tiffinbox.p12"; }
pre_bundle() { pre_ks "$1"; (umask 077; mkdir -p "$1/secrets/spring/ssl/bundle/jks/tiffinbox/keystore"; cp $K/pw "$1/secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password"); }
pre_classic() { pre_ks "$1"; (umask 077; mkdir -p "$1/secrets/server/ssl"; cp $K/pw "$1/secrets/server/ssl/key-store-password"); }
mask() { sed -E "s#$P#<P>#g; s/(https?-[a-z]+-nio-127\.0\.0\.1-)[0-9]+/\1<port>/g; s/:2179[0-9]([^0-9]|$)/:<port>\1/g; s/port 2179[0-9]/port <port>/g"; }
# tbtls LABEL TREE PORT args — tb() in the background (its readiness wait speaks plain http and cannot pass over TLS); waits for THIS start's
# pid file (tb removes the run folder, so an older pid cannot be read), then for the Started line or that pid's exit
tbtls() { local L=$1 i; rm -rf "$P/run/$L"; tb "$@" > $P/run/tb-$L.out 2>&1 & local TBP=$!
  for i in $(seq 1 1200); do sleep 0.1; [ -f $P/run/$L/pid ] || continue; grep -qE 'Started TiffinBox' $P/run/$L/jvm.log 2>/dev/null && break; kill -0 $(cat $P/run/$L/pid) 2>/dev/null || break; done
  kill $TBP 2>/dev/null; wait $TBP 2>/dev/null
  echo "  $L: this start's pid file read ($([ -f $P/run/$L/pid ] && echo present || echo ABSENT)) · log $([ -f $P/run/$L/jvm.log ] && echo "this start's own (run folder made by this start)" || echo ABSENT)"
  if grep -qE 'Started TiffinBox' $P/run/$L/jvm.log; then echo "  $L: Started line read · $(grep -oE 'Tomcat started on port[s]? .*' $P/run/$L/jvm.log | head -1 | cut -c1-120 | mask) · profiles: $(grep -oE 'following [0-9]+ profiles? (is|are) active: .*' $P/run/$L/jvm.log | head -1 | cut -c1-80)$(grep -q 'No active profile set' $P/run/$L/jvm.log && echo 'No active profile set')"
  else echo "  $L: NO Started line · JVM alive: $(kill -0 $(cat $P/run/$L/pid) 2>/dev/null && echo yes || echo no)"; return 1; fi; }
# order LABEL — the start's exception and "Caused by" lines IN THE LOG'S OWN ORDER (no sort, no uniq; line numbers of the log kept apart)
order() { grep -nE '^(Caused by: |[a-z][a-zA-Z0-9.]*(Exception|Error): |[a-z][a-zA-Z0-9.]*Exception$)' $P/run/$1/jvm.log | cut -c1-230 | mask > $P/run/order-$1.txt
  echo "  $1 cause lines in the log's own order (no sort): $(wc -l < $P/run/order-$1.txt | tr -d ' ') lines"
  sed -E 's/^[0-9]+:/    /' $P/run/order-$1.txt; }
untils() { local u=$1 i; for i in $(seq 1 300); do [ "$($CT -k -o /dev/null -w '%{http_code}' $u/actuator/health/readiness 2>/dev/null)" = 200 ] && return 0; sleep 0.2; done; return 1; }
cookie() { local run=$1 base=$2; shift 2; local J=$run/jar-c; (umask 077; : > $J; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwform)
  $CT "$@" -c $J -b $J -o $run/login.html $base/login; csrf $run/login.html $run/secrets/tok
  $CT "$@" -c $J -b $J -D $run/lh -o /dev/null --data-urlencode username=Asha --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $base/login
  rm -f $run/secrets/pwform $run/secrets/tok
  echo "POST /login -> $(head -1 $run/lh | tr -d '\r' | sed 's/ *$//') · $(grep -i '^set-cookie:' $run/lh | tr -d '\r' | sed -E 's/^[^:]*: //; s/^([^=]+)=[^;]*/\1=<masked>/' | tr '\n' '|')"; }
csrf() { $PY -I -c "import re,sys,os;t=open(sys.argv[1]).read();m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',t) or re.search(r'value=\"([^\"]+)\"[^>]*name=\"_csrf\"',t);os.umask(0o077);open(sys.argv[2],'w').write(m.group(1) if m else '')" "$1" "$2"; }
chrome() { local tag=$1 run=$2 DP=$3; shift 3; local cdir=$run/chrome-$tag extra=() CPID i
  rm -rf "$cdir"; mkdir -p "$cdir"; chmod 700 "$cdir"
  [ $tag != untrusted ] && extra=(--ignore-certificate-errors-spki-list=$SPKI)
  echo "-- Chrome $tag (a fresh profile, made for this visit list only)"
  echo "   launch flag (i): $([ $tag != untrusted ] && echo "--ignore-certificate-errors-spki-list=<this run's key hash> (trusts ONE key, not a trust store)" || echo 'none (no trust flag)')"
  echo "   launch flag (ii): --host-resolver-rules='MAP tiffin.test 127.0.0.1, MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' with --proxy-bypass-list='localhost;127.0.0.1;tiffin.test' (makes the name tiffin.test reach this machine)"
  echo "   visiting order: $(for s in "$@"; do echo "$s" | sed -E 's/^[a-z]+:([^=]+)=.*/\1/'; done | paste -sd' ' - | sed 's/ / -> /g')"
  "$CH" --headless=new --user-data-dir="$cdir/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1;tiffin.test' --host-resolver-rules='MAP tiffin.test 127.0.0.1, MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' ${extra[@]+"${extra[@]}"} --remote-debugging-address=127.0.0.1 --remote-debugging-port=$DP --log-net-log="$cdir/netlog.json" about:blank > $cdir/chrome.out 2>&1 &
  CPID=$!
  /opt/homebrew/bin/node "$H/cdp40.mjs" $DP https://localhost:21793 $run/secrets/pwchrome "$@" 2>&1 | sed -E "s/Chrome\/[0-9.]+/Chrome\/<version>/; s#:21793([^0-9]|$)#:<port>\1#g" | grep -vE '^\[[^]]*\]   (document.title|child frames)' | grep -vE 'GET data:image/' | cut -c1-300
  for i in $(seq 1 100); do kill -0 $CPID 2>/dev/null || break; sleep 0.1; done; kill $CPID 2>/dev/null; wait $CPID 2>/dev/null; sleep 0.8
  echo "   the profile's TransportSecurity file (ts40.py): $($PY -I "$H/ts40.py" "$cdir/profile" 2>&1)"
  echo "   Chrome ($tag) processes left: $(pgrep -f "user-data-dir=$cdir/profile" | wc -l | tr -d ' ') · NetLog (netlog6.py): $($PY -I "$H/netlog6.py" $cdir/netlog.json 2>&1 | sed -E 's#:21793([^0-9]|$)#:<port>\1#g' | grep -oE 'TCP connects OFF loopback [0-9]+')"
  grep -h '' /dev/null; $PY -I "$H/netlog6.py" $cdir/netlog.json > $P/run/netlog-$RUN-$tag.txt 2>&1
  rm -rf "$cdir"; }
for row in $ROWS; do case $row in
T0) echo "== T0: the NEW anchor ($TREE), NO profile; ./tls/tiffinbox.p12 and the bundle's password file both present"
  TB_PRE=pre_bundle tb T0 $TREE 21790 > $P/run/tb-T0.out 2>&1; tail -1 $P/run/tb-T0.out | sed -E 's/ on 21790/ on <port>/; s/^/ /'
  echo "   profiles: $(grep -oE 'No active profile set.*|following [0-9]+ profiles? (is|are) active: .*' $P/run/T0/jvm.log | head -1 | cut -c1-90) · $(grep -oE 'Tomcat started on port[s]? .*' $P/run/T0/jvm.log | head -1 | cut -c1-80 | mask)"
  echo "   http://127.0.0.1:<port>/login -> $($CT -o /dev/null -w '%{http_code} http_version=%{http_version}' http://127.0.0.1:21790/login)"
  $CT -o /dev/null --cacert $K/cert.pem https://localhost:21790/login > $K/e0 2>&1; echo "   https://localhost:<port>/login (--cacert) -> curl exit $? · $(head -1 $K/e0 | cut -c1-100)"
  echo "   Asha signs in over plain http: $(cookie $P/run/T0 http://127.0.0.1:21790)"
  chainline T0 > $P/run/chainline-after.txt; chain T0 | sed 's/^/ /'
  stoptb T0
  echo "== T0B: the tree BEFORE this unit ($BTREE), the same start (no profile, ./tls/ and the password file present) - for the chain line (2d)"
  TB_PRE=pre_bundle tb T0B $BTREE 21790 > $P/run/tb-T0B.out 2>&1; tail -1 $P/run/tb-T0B.out | sed -E 's/ on 21790/ on <port>/; s/^/ /'
  chainline T0B > $P/run/chainline-before.txt; chain T0B | sed 's/^/ /'
  echo "   T0's chain line, after/ vs before/ (diff of the two DEBUG lines 'Will secure any request with filters: ...'): $(diff $P/run/chainline-before.txt $P/run/chainline-after.txt > /dev/null && echo 'byte-equal (0 differing lines)' || echo "DIFFER ($(diff $P/run/chainline-before.txt $P/run/chainline-after.txt | grep -c '^[<>]') lines)") · bytes $(wc -c < $P/run/chainline-after.txt | tr -d ' ') / $(wc -c < $P/run/chainline-before.txt | tr -d ' ') · filters named $(sed 's/.*filters: //' $P/run/chainline-after.txt | tr ',' '\n' | wc -l | tr -d ' ')"
  stoptb T0B;;
T0S) echo "== T0S: T0 + --server.servlet.session.cookie.secure=true (one key)"
  TB_PRE=pre_bundle tb T0S $TREE 21790 --server.servlet.session.cookie.secure=true > $P/run/tb-T0S.out 2>&1; tail -1 $P/run/tb-T0S.out | sed -E 's/ on 21790/ on <port>/; s/^/ /'
  echo "   Asha signs in over plain http: $(cookie $P/run/T0S http://127.0.0.1:21790)"
  stoptb T0S;;
T1) echo "== T1: $TREE --spring.profiles.active=tls, ./tls/ present, NO password file"
  TB_PRE=pre_ks tbtls T1 $TREE 21792 --spring.profiles.active=tls; order T1
  stoptb T1;;
T1C) echo "== T1C: $TREE --spring.profiles.active=tls with the password file at the CLASSIC key's path (secrets/server/ssl/key-store-password) - the exercise's wrong answer (a)"
  TB_PRE=pre_classic tbtls T1C $TREE 21792 --spring.profiles.active=tls; order T1C
  stoptb T1C;;
T2) echo "== T2: $TREE --spring.profiles.active=tls + the password in TiffinBox's own config tree (secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password)"
  echo "   the tree's application-tls.yaml names server.servlet.session.cookie.secure: $(grep -c 'secure:' $P/$TREE/tiffinbox-web/src/main/resources/application-tls.yaml) lines · application.yaml: $(grep -c 'secure:' $P/$TREE/tiffinbox-web/src/main/resources/application.yaml) lines · start arguments naming it: 0"
  TB_PRE=pre_bundle tbtls T2 $TREE 21793 --spring.profiles.active=tls
  U=https://localhost:21793; untils $U && echo "   readiness over https (-k): 200" || echo "   readiness over https: NOT 200"
  echo "-- trust (GET /login)"
  $CT -o /dev/null $U/login > $K/c1 2>&1; echo "   no --cacert, no -k -> curl exit $? · $(head -1 $K/c1 | cut -c1-110)"
  echo "   --cacert <this run's cert> -> $($CT -o /dev/null -w '%{http_code} http_version=%{http_version}' --cacert $K/cert.pem $U/login) · exit $?"
  echo "   -k -> $($CT -o /dev/null -w '%{http_code} http_version=%{http_version}' -k $U/login)"
  echo "-- protocol: --http1.1 -> $($CT -o /dev/null -w '%{http_code} http_version=%{http_version}' --http1.1 --cacert $K/cert.pem $U/login) · (no flag) -> $($CT -o /dev/null -w '%{http_code} http_version=%{http_version}' --cacert $K/cert.pem $U/login)"
  for host in localhost 127.0.0.1; do $CT -D $K/h -o /dev/null --cacert $K/cert.pem https://$host:21793/login
    echo "   https://$host:<port>/login -> $(head -1 $K/h | tr -d '\r' | sed 's/ *$//') · $(grep -iE '^(strict-transport-security|x-frame-options|x-content-type-options):' $K/h | tr -d '\r' | tr '\n' '|')"; done
  echo "-- (2b) Asha signs in over https, NO cookie.secure key anywhere: $(cookie $P/run/T2 $U --cacert $K/cert.pem)"
  echo "-- the JDK client (TlsClient.java)"; $JAVA_HOME/bin/java "$H/TlsClient.java" $U/login $K/cert.pem 2>&1 | sed -E 's/21793/<port>/g'
  echo "-- plain http to the TLS port: $(/usr/bin/curl -q -sS --max-time 10 -o $K/pb -w '%{http_code}' http://127.0.0.1:21793/login) · body $(head -c 100 $K/pb | tr '\n' ' ')"
  run=$P/run/T2; (umask 077; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwchrome)
  chrome FWD $run 21797 hsts:http-localhost-before=http://localhost:21793/login open:https-localhost=https://localhost:21793/login hsts:http-localhost-after=http://localhost:21793/login open:https-127=https://127.0.0.1:21793/login hsts:http-127-after=http://127.0.0.1:21793/login hsts:http-tiffin-before=http://tiffin.test:21793/login open:https-tiffin=https://tiffin.test:21793/login hsts:http-tiffin-after=http://tiffin.test:21793/login
  chrome REV $run 21798 hsts:http-tiffin-before=http://tiffin.test:21793/login open:https-tiffin=https://tiffin.test:21793/login hsts:http-tiffin-after=http://tiffin.test:21793/login open:https-127=https://127.0.0.1:21793/login hsts:http-127-after=http://127.0.0.1:21793/login hsts:http-localhost-before=http://localhost:21793/login open:https-localhost=https://localhost:21793/login hsts:http-localhost-after=http://localhost:21793/login
  chrome untrusted $run 21797 open:https-localhost-untrusted=https://localhost:21793/login
  rm -f $run/secrets/pwchrome
  stoptb T2;;
esac; done
(umask 077; cp $K/pw $P/run/tlspw-$RUN)   # kept (600) for the scan only
rm -f $K/pw $K/ks.p12
echo "u40 $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
