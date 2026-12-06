# c10-unit27/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# "TiffinBox's batch job asks for orders.write and gets invalid_scope. Get it a token."
# The learner's file (batch-token-request.txt) says HOW the batch job asks: client-authentication-method and scope. The file is APPLIED to a
# FRESH issuer (tiffinbox-issuer's boot jar, its shipped application.yaml, a generated secret in its config tree, 127.0.0.1:21721): one
# client_credentials request built from the file. PASS only on 200. A file that moves the credentials into the form (client_secret_post) is
# REFUSED BY NAME: the registration allows client_secret_basic only.
# Depends on: the env EX_H EX_SEC EX_IJAR EX_PY set by receipts.sh, /usr/bin/curl, java on JAVA_HOME, perl (the 300 s alarm), sed.
f=$1; H=$EX_H; S=$EX_SEC; P=21721
meth=$(sed -n 's/^client-authentication-method: *//p' "$f"); sc=$(sed -n 's/^scope: *//p' "$f")
run=$H/run/EX; rm -rf "$run"; mkdir -p "$run/secrets/spring/security/oauth2/authorizationserver/client/batch/registration"; chmod -R 700 "$run/secrets"
(umask 077; printf '{noop}%s' "$(cat "$S/sec-issuer")" > "$run/secrets/spring/security/oauth2/authorizationserver/client/batch/registration/client-secret")
(cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US -jar "$EX_IJAR" \
   --server.port=$P --server.address=127.0.0.1 > jvm.log 2>&1) &
xp=$!; i=0; until grep -q 'Started IssuerApp in' "$run/jvm.log" 2>/dev/null; do i=$((i+1)); [ $i -lt 900 ] || break; sleep 0.1; done
case $meth in
  client_secret_basic) st=$(/usr/bin/curl -q -sS --max-time 30 -o "$S/ex.json" -w '%{http_code}' -H @"$S/basic.hdr" -d grant_type=client_credentials -d "scope=$sc" "http://127.0.0.1:$P/oauth2/token") ;;
  client_secret_post)  st=$(/usr/bin/curl -q -sS --max-time 30 -o "$S/ex.json" -w '%{http_code}' -d grant_type=client_credentials -d "scope=$sc" -d client_id=tiffinbox-batch --data-urlencode "client_secret@$S/sec-issuer" "http://127.0.0.1:$P/oauth2/token") ;;
  *) st=none; : > "$S/ex.json" ;;
esac
chmod 600 "$S/ex.json"; "$EX_PY" -I -c "import json,sys; open(sys.argv[2],'a').write(json.load(open(sys.argv[1])).get('access_token','')+'\n')" "$S/ex.json" "$S/ids.code" 2>/dev/null
e=$("$EX_PY" -I -c "import json,sys; print(json.load(open(sys.argv[1])).get('error') or '')" "$S/ex.json" 2>/dev/null)
kill -TERM $xp 2>/dev/null; wait $xp 2>/dev/null
if [ "$st" = 200 ]; then printf 'PASS ( %s · scope %s · POST /oauth2/token 200 )' "$meth" "$sc"; exit 0; fi
printf 'FAIL ( %s · scope %s · POST /oauth2/token %s %s )' "$meth" "$sc" "$st" "$e"
[ "$meth" = client_secret_post ] && printf ' ; REFUSED BY NAME: client_secret_post (the registration allows client_secret_basic only)'
exit 1
