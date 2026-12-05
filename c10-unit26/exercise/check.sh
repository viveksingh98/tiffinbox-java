# c10-unit26/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh while its Keycloak
# (127.0.0.1:21740) and TiffinBox H (21724, the shipped opaque profile, its introspection-uri set on the command line) are up.
# The starting point: the realm's tiffinbox-batch with ONE audience mapper (exercise/batch-mappers.json) and the shipped application-opaque.yaml.
# The learner changes ONE file:
#   a mapper list (*.json)  -> it REPLACES tiffinbox-batch's mappers (exercise/apply.py), a fresh batch token asks H
#   an opaque yaml (*.yaml) -> the starting mappers are set, then a fresh TiffinBox X (21726) runs with THAT file as its opaque profile
#                              (spring.config.additional-location), the client named by its client-id with that client's secret in X's config tree
# PASS only when GET /api/v1/customers with the fresh token answers 200. A yaml whose client-id is tiffinbox-batch is REFUSED BY NAME.
# Depends on: the env EX_H EX_SEC EX_K EX_JAR EX_PY set by receipts.sh, /usr/bin/curl, java on JAVA_HOME, perl (the 300 s alarm).
f=$1; H=$EX_H; S=$EX_SEC; K=$EX_K; ISS=$K/realms/tiffinbox; here=$(cd "$(dirname "$0")" && pwd)
tokfresh() { /usr/bin/curl -q -sS --max-time 30 -o "$S/ex-tok.json" -d grant_type=client_credentials -d client_id=tiffinbox-batch --data-urlencode "client_secret@$S/kc/sec-batch" "$ISS/protocol/openid-connect/token"
  "$EX_PY" -I -c "import json,sys; open(sys.argv[2],'w').write(json.load(open(sys.argv[1]))['access_token'])" "$S/ex-tok.json" "$S/ex-tok"; chmod 600 "$S/ex-tok" "$S/ex-tok.json"
  cat "$S/ex-tok" >> "$S/ids.code"; echo >> "$S/ids.code"; }
ask() { /usr/bin/curl -q -sS --max-time 30 -o /dev/null -D "$S/ex.h" -H 'Accept: application/json' -H "Authorization: Bearer $(cat "$S/ex-tok")" "http://127.0.0.1:$1/api/v1/customers" > /dev/null 2>&1
  st=$(head -1 "$S/ex.h" | awk '{print $2}'); why=$(grep -i '^WWW-Authenticate:' "$S/ex.h" | sed -n 's/.*error_description="\([^"]*\)".*/\1/p'); }
case $f in
  *.json) m=$("$EX_PY" -I "$here/apply.py" "$K" "$S" "$f"); tokfresh; ask 21724; port=H ;;
  *.yaml) m=$("$EX_PY" -I "$here/apply.py" "$K" "$S" "$here/batch-mappers.json"); cid=$(sed -n 's/^ *client-id: *//p' "$f")
          run=$H/run/X; rm -rf "$run"; mkdir -p "$run"; cp -R "$H/run/H/secrets" "$run/secrets"; chmod -R go-rwx "$run/secrets"
          case $cid in tiffinbox-batch) sf=$S/kc/sec-batch;; tiffinbox-rs) sf=$S/kc/sec-rs;; *) sf=$S/kc/sec-web;; esac
          cp "$sf" "$run/secrets/spring/security/oauth2/resourceserver/opaquetoken/client-secret"
          mkdir -p "$run/conf"; cp "$f" "$run/conf/application-opaque.yaml"
          (cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" JAVA_HOME="$JAVA_HOME" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US -jar "$EX_JAR" \
             --tiffinbox.port=21726 --spring.profiles.active=opaque --spring.config.additional-location=file:./conf/ \
             --spring.security.oauth2.resourceserver.opaquetoken.introspection-uri="$ISS/protocol/openid-connect/token/introspect" > jvm.log 2>&1) &
          xp=$!; i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:21726/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 900 ] || break; sleep 0.2; done
          tokfresh; ask 21726; port="X (client-id $cid)"; kill -TERM $xp 2>/dev/null; wait $xp 2>/dev/null ;;
esac
if [ "$st" = 200 ]; then printf 'PASS ( %s · %s GET /api/v1/customers 200 )' "$m" "$port"; exit 0; fi
printf 'FAIL ( %s · %s GET /api/v1/customers %s "%s" )' "$m" "$port" "${st:-none}" "$why"
[ "${cid:-}" = tiffinbox-batch ] && printf ' ; REFUSED BY NAME: client-id tiffinbox-batch (introspecting with the token'"'"'s own client)'
exit 1
