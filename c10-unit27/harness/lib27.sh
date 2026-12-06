# c10-unit27/harness/lib27.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never TiffinBox's.
# No Keycloak and no container in unit 27: the provider is TiffinBox's own issuer (tiffinbox-issuer's boot jar, Spring Authorization Server under
# Spring Boot) in ITS OWN JVM on 127.0.0.1:21720, its client secret generated per run into ITS config tree (600). TiffinBox runs from its jar under
# env -i with its own config tree (600). Nothing printed is a value: names, statuses, counts, md5 PREFIXES of a kid (8 hex), never a token, a kid,
# a jti, a sub value or a secret.
G=/usr/bin/grep
IP=21720; I=http://127.0.0.1:$IP
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
remember() { [ -n "$1" ] && (umask 077; printf '%s\n' "$1" >> "$SEC/ids.code"); true; }
# hdrs — the Basic header files (genuine and a reversed secret = the wrong one), 600, built from $SEC/sec-issuer
hdrs() { (umask 077
  "$PYV" -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'tiffinbox-batch:'+open(sys.argv[1],'rb').read().strip()).decode())" "$SEC/sec-issuer" > "$SEC/basic.hdr"
  "$PYV" -I -c "import base64,sys; print('Authorization: Basic '+base64.b64encode(b'tiffinbox-batch:'+open(sys.argv[1],'rb').read().strip()[::-1]).decode())" "$SEC/sec-issuer" > "$SEC/basic-wrong.hdr"); }
# issuer LABEL [PORT] — the issuer's boot jar under env -i from $H/run/LABEL, the secret ({noop} + the run's value) in its config tree, Tomcat's
# access log on (the run folder; the pattern names the user agent, so the harness's own curl calls are told from TiffinBox's). Waits for Started.
issuer() { local label=$1 port=${2:-$IP} run=$H/run/$1 i=0 p
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/spring/security/oauth2/authorizationserver/client/batch/registration"; chmod -R 700 "$run/secrets"
  (umask 077; printf '{noop}%s' "$(cat "$SEC/sec-issuer")" > "$run/secrets/spring/security/oauth2/authorizationserver/client/batch/registration/client-secret")
  (cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$PWD" LANG=en_US.UTF-8 perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US \
     -jar "$IJAR" --server.port=$port --server.address=127.0.0.1 --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG \
     --server.tomcat.accesslog.enabled=true --server.tomcat.accesslog.directory="$PWD" --server.tomcat.accesslog.prefix=access --server.tomcat.accesslog.suffix=.log \
     '--server.tomcat.accesslog.pattern=%r %s %{User-Agent}i' --server.tomcat.accesslog.buffered=false > jvm.log 2>&1) &
  p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started IssuerApp in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { echo "  $label EXITED before its Started line"; tail -3 "$run/jvm.log"; return 1; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  echo "  $label up on $port — its own log: $($G -oE 'Started IssuerApp in [0-9.]+ seconds' "$run/jvm.log")"; }
# jwksget LABEL — GET /oauth2/jwks requests in the issuer's access log NOT made by curl (TiffinBox's fetches)
jwksget() { cat "$H/run/$1/access"*.log 2>/dev/null | $G "^GET /oauth2/jwks " | $G -vc "curl/"; }
kids() { $CK $I/oauth2/jwks | "$PYV" -I -c "import json,sys,hashlib; k=json.load(sys.stdin)['keys']; print('keys %d · %s · private members present: %s · kid md5 prefix %s' % (len(k), ['kty %s alg %s use %s kid <%d chars>' % (x['kty'],x.get('alg'),x.get('use'),len(x['kid'])) for x in k], [p for x in k for p in ('d','p','q','dp','dq','qi') if p in x] or 'none', [hashlib.md5(x['kid'].encode()).hexdigest()[:8] for x in k]))"; }
# err FILE — an OAuth answer by its member NAMES, the error code, or active
err() { "$PYV" -I -c "
import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: print('(no JSON body)'); sys.exit()
print(('error %s · error_description %s' % (d.get('error'), d.get('error_description'))) if 'error' in d else ('members %d %s' % (len(d), sorted(d))) + ((' · active %s' % d['active']) if 'active' in d else ''))" "$1"; }
# itok OUT [SCOPE] — a client_credentials token from the issuer (Basic, genuine); OUT.json + OUT (the string), 600; prints the status
itok() { local out=$1 sc=${2:-orders.read} code
  code=$($CK -o "$out.json" -w '%{http_code}' -H @"$SEC/basic.hdr" -d grant_type=client_credentials -d scope=$sc $I/oauth2/token)
  "$PYV" -I -c "import json,sys; open(sys.argv[2],'w').write(json.load(open(sys.argv[1])).get('access_token',''))" "$out.json" "$out" 2>/dev/null; chmod 600 "$out" "$out.json"
  remember "$(cat "$out")"; echo "$code"; }
# claims FILE — the token's header member NAMES, claim NAMES and the non-secret values (iss, aud, scope, exp-iat; sub compared with the client id, never printed)
claims() { "$PYV" -I -c '
import sys,json,base64
t=open(sys.argv[1]).read().strip().split(".")
d=lambda s: json.loads(base64.urlsafe_b64decode(s+"="*(-len(s)%4)))
h=d(t[0]); p=d(t[1]); a=p.get("aud"); a=sorted(a if isinstance(a,list) else [a])
print("parts %d · header members %s (alg %s) · claims %d %s · iss %s · aud %s · scope %s · exp-iat %s s · sub = the client id tiffinbox-batch: %s" % (len(t), sorted(h), h.get("alg"), len(p), sorted(p), p.get("iss"), a, p.get("scope"), p["exp"]-p["iat"], "yes" if p.get("sub")=="tiffinbox-batch" else "no"))' "$1"; }
# api PORT PATH TOKENFILE|- — status + WWW-Authenticate (the run's port masked to <port>) + body length; never the body
api() { local port=$1 path=$2 tf=$3; shift 3; local hf=$H/run/api.h bf=$H/run/api.b
  rm -f "$hf" "$bf"; : > "$hf"; : > "$bf"
  if [ "$tf" = - ]; then $CK -o "$bf" -D "$hf" -H 'Accept: application/json' "$@" http://127.0.0.1:$port$path > /dev/null 2>&1
  else $CK -o "$bf" -D "$hf" -H 'Accept: application/json' -H @<(printf 'Authorization: Bearer %s\n' "$(cat "$tf")") "$@" http://127.0.0.1:$port$path > /dev/null 2>&1; fi
  local s w; s=$(head -1 "$hf" | awk '{print $2}'); w=$($G -i '^WWW-Authenticate:' "$hf" | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#127.0.0.1:<port>#g")
  echo "STATUS ${s:-none}${w:+ WWW-Authenticate: $w} body: <$(wc -c < "$bf" | tr -d ' ') bytes>"; }
# auths LABEL — the authorities of the LAST bearer authentication TiffinBox set (its own DEBUG line, BearerTokenAuthenticationFilter: "Granted Authorities=[...]")
auths() { "$PYV" -I -c '
import re,sys
ls=[l for l in open(sys.argv[1]) if "Set SecurityContextHolder to JwtAuthenticationToken" in l]
m=re.search(r"Granted Authorities=\[(.*)\]", ls[-1]) if ls else None
print("authorities (TiffinBox'"'"'s own DEBUG line, sorted) %s" % (sorted(set(re.findall(r"authority=(\w+)|\b(SCOPE_[\w.]+)", m.group(1))) and sorted(a or b for a,b in re.findall(r"authority=(\w+)|\b(SCOPE_[\w.]+)", m.group(1)))) if m else "none"))' "$H/run/$1/jvm.log"; }
# tb LABEL JAR PORT [args] — TiffinBox under env -i from $H/run/LABEL with its own config tree (600, generated). Waits for Started + readiness.
tb() { local label=$1 jar=$2 port=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod -R 700 "$run/secrets"
  (umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
   openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi"
   if [ -n "${TB_RS_SECRET:-}" ]; then mkdir -p "$run/secrets/spring/security/oauth2/resourceserver/opaquetoken"; cp "$TB_RS_SECRET" "$run/secrets/spring/security/oauth2/resourceserver/opaquetoken/client-secret"; fi) || die "secrets"
  for f in shutdown-token remember-me-key users/asha users/ravi; do remember "$(cat "$run/secrets/tiffinbox/$f")"; done
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US -jar "$jar" \
     --tiffinbox.port=$port --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { echo "  $label EXITED before its Started line"; return 1; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || die "$label: not ready"; sleep 0.1; done
  echo "  $label up (Started read, readiness 200)"; }
tbstop() { local label=$1 p i=0; p=$(cat "$H/run/$label/pid" 2>/dev/null) || return 0; kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null
  PIDS=$(echo " $PIDS " | sed "s/ $p / /g"); true; }
chain() { "$PYV" -I -c '
import re,sys
s=open(sys.argv[1]).read()
for m in re.finditer(r"Will secure (.*?) with filters: (.*)", s):
    names=[x.strip() for x in m.group(2).split(",")]
    print(f"  chain [{m.group(1)}]: {len(names)} filters: {names}")' "$H/run/$1/jvm.log"; }
