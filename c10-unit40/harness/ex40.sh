#!/bin/bash
# ex40.sh — ev40 2026-12-09: the measuring half of exercise/check.sh (run by it with /bin/bash, from bash AND zsh -f). usage:
#   P=... TREE=tn PORT=21799 bash ex40.sh DIR
# Makes this run's keystore (keytool, PKCS12; the password in a 600 file under $P, never printed), a copy of the tree's
# tiffinbox-web/src/main/resources/ and README.md (the "project" the answer may edit), then runs DIR/answer.sh RUN_FOLDER PROJECT PASSWORD_FILE
# (the answer places files: ./tls/tiffinbox.p12 is already in RUN_FOLDER). Prints, one per line, what check.sh decides on:
#   value grep - the files of the project copy (every file under resources/ and README.md) holding the password's value
#   args       - DIR/args lines naming a password (the start carries no other argument; the JVM runs under env -i: no environment variable)
#   classic    - whether a file sits at the CLASSIC key's path secrets/server/ssl/key-store-password in the run folder
#   start      - Started (and the connector's scheme) or STOPPED (with "Error creating SSLContext" present or not); not tried after a value hit
#   curl       - GET https://localhost:<port>/login with --cacert <this run's cert>: status and http_version
set -u; : "${P:?}"; d=$1; TREE=${TREE:-tn}; PORT=${PORT:-21799}
H=$(cd "$(dirname "$0")" && pwd); . "$H/lib40.sh"
tag=ex$PORT; K=$P/run/k-$tag; S=$P/run/src-$tag; rm -rf "$K" "$S"; mkdir -p "$K" "$S/tiffinbox-web/src/main"; chmod 700 "$K"
(umask 077; openssl rand -hex 16 | tr -d '\n' > $K/pw
 $JAVA_HOME/bin/keytool -genkeypair -alias tiffinbox -keyalg RSA -keysize 2048 -storetype PKCS12 -keystore $K/ks.p12 -storepass:file $K/pw -dname CN=localhost -ext SAN=dns:localhost,ip:127.0.0.1 -validity 2 > $K/kt.out 2>&1
 $JAVA_HOME/bin/keytool -exportcert -rfc -alias tiffinbox -keystore $K/ks.p12 -storepass:file $K/pw -file $K/cert.pem >> $K/kt.out 2>&1)
cp -c -R "$P/$TREE/tiffinbox-web/src/main/resources" "$S/tiffinbox-web/src/main/resources"; cp "$P/$TREE/README.md" "$S/README.md"
ans() { mkdir -p "$1/tls"; cp $K/ks.p12 "$1/tls/tiffinbox.p12"; [ -f "$d/answer.sh" ] && (umask 077; /bin/bash "$d/answer.sh" "$1" "$S" "$K/pw"); true; }
# the answer runs first on a dry folder, so the value grep sees the project as the answer left it (no JVM needed for a hit)
dry=$P/run/dry-$tag; rm -rf "$dry"; mkdir -p "$dry"; ans "$dry"
hits=$(grep -rlF -f $K/pw "$S" 2>/dev/null | sed "s#^$S/##" | sort | paste -sd' ' -)
echo "value grep: files holding the password's value: $(grep -rlF -f $K/pw "$S" 2>/dev/null | wc -l | tr -d ' ')${hits:+ ($hits)}"
argn=$(grep -ci 'password' "$d/args" 2>/dev/null); echo "args: start arguments naming a password: ${argn:-0} · environment: env -i (no password variable)"
echo "classic: a file at secrets/server/ssl/key-store-password: $([ -f "$dry/secrets/server/ssl/key-store-password" ] && echo yes || echo no)"
rm -rf "$dry"
if [ -n "$hits" ]; then echo "start: not tried (the value grep hit)"; echo "curl: not tried"; rm -rf "$K" "$S"; exit 0; fi
TB_PRE=ans; L=EX$PORT; rm -rf "$P/run/$L"; tb $L $TREE $PORT --spring.profiles.active=tls $(cat "$d/args" 2>/dev/null) > $P/run/tb-$L.out 2>&1 & TBP=$!
for i in $(seq 1 1200); do sleep 0.1; [ -f $P/run/$L/pid ] || continue; grep -qE 'Started TiffinBox' $P/run/$L/jvm.log 2>/dev/null && break; kill -0 $(cat $P/run/$L/pid) 2>/dev/null || break; done
kill $TBP 2>/dev/null; wait $TBP 2>/dev/null
if grep -qE 'Started TiffinBox' $P/run/$L/jvm.log 2>/dev/null; then
  echo "start: Started · $(grep -oE 'Tomcat started on port [0-9]+ \([a-z]+\)' $P/run/$L/jvm.log | head -1 | sed -E 's/port [0-9]+/port <port>/')"
  for i in $(seq 1 100); do [ "$(/usr/bin/curl -q -s -k -o /dev/null -w '%{http_code}' https://localhost:$PORT/actuator/health/readiness)" = 200 ] && break; sleep 0.2; done
  echo "curl: GET https://localhost:<port>/login --cacert <this run's cert> -> $(/usr/bin/curl -q -sS --max-time 20 -o /dev/null -w '%{http_code} http_version=%{http_version}' --cacert $K/cert.pem https://localhost:$PORT/login 2>&1 | head -1)"
else echo "start: STOPPED · Error creating SSLContext in its log: $(grep -q 'Error creating SSLContext' $P/run/$L/jvm.log 2>/dev/null && echo yes || echo no)"; echo "curl: not tried (nothing listens)"; fi
stoptb $L; rm -rf "$K" "$S" "$P/run/$L"
