# c10-unit04/harness/lib04.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. c10-unit02/harness/lib02.sh (itself ported from the Section 1 probe and BLUE C10-S1) with this unit's ports and folders, and
# the two users: every TiffinBox start gets Asha's and Ravi's passwords generated per run into its config tree (secrets/tiffinbox/users/,
# 600), and cred() signs in as $WHO (Asha by default; Boot's generated user when WHO=user, before/'s tree). Every credential is handed to
# curl on standard input or from a 600 file - never on a command line.
G=/usr/bin/grep
CURL=/usr/bin/curl
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
ALP='%m %U%q %s %b "%{User-Agent}i"'
SEC=--logging.level.org.springframework.security=DEBUG
EXP=--management.endpoints.web.exposure.include=health,mappings,prometheus
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }

# tb LABEL PORT JARDIR [args] — TiffinBox under env -i from $H/run/LABEL with a generated shutdown token (600, a config tree file)
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token") || die "token"
  if [ -z "${NOUSERS:-}" ]; then mkdir -p "$run/secrets/tiffinbox/users"; chmod 700 "$run/secrets/tiffinbox/users"
    (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi") || die "users"; fi
  echo "java <JL> -cp ${CPX:+<harness>:}<jar> com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port <access log> $*" > "$run/cmd"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "${CPX:+$CPX:}$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port \
     --server.tomcat.accesslog.enabled=true --server.tomcat.accesslog.directory="$PWD" --server.tomcat.accesslog.prefix=access \
     --server.tomcat.accesslog.suffix=.log --server.tomcat.accesslog.rotate=false --server.tomcat.accesslog.buffered=false \
     "--server.tomcat.accesslog.pattern=$ALP" "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { [ -n "${EXPECTFAIL:-}" ] && { wait $p 2>/dev/null; echo "  $label exited before its Started line (exit $?) - expected"; forget $p; return 0; }; tail -20 "$run/jvm.log" | mask04 >&2; die "$label exited before its Started line"; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  touch "$run/access.log"
  echo "  $label up on $port ($(basename "$x")'s jar${CPX:+, with the harness classes on the class path})"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
# Course 10's stop (from U02): SIGTERM first — the exit status and Boot's graceful lines are the record
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "  $label stopped by SIGTERM (exit $rc)"; }
genpw() { python3 -I -c "import re,sys,os;m=re.search(r'Using generated security password: (\S+)',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1)+'\n')" "$1" "$2"; }
# cred: the curl config line for $WHO on the JVM whose run folder setjv chose (Asha / Ravi: the config tree's file; user: Boot's generated one)
cred() { case "${WHO:-Asha}" in user) printf 'user = "user:%s"\n' "$(head -1 "$PWF")";; *) printf 'user = "%s:%s"\n' "${WHO:-Asha}" "$(head -1 "$UDIR/$(echo ${WHO:-Asha} | tr A-Z a-z)")";; esac; }
mark() { A0=$(wc -l < "$AL" | tr -d ' '); J0=$(wc -l < "$JV" | tr -d ' '); }
show() { sleep 0.2; tail -n +$((A0+1)) "$AL" | sed 's/^/   access: /'; tail -n +$((J0+1)) "$JV" | $G -E 'o\.s\.s\.|PROBE handler-ran' | sed -E 's/^[0-9T:.+-]+ +[A-Z]+ +[0-9]+ --- \[[^]]*\] //' | cut -c1-200 | sed 's/^/   log: /'; }
# decisions per dispatch (S10.27 / R.598): the REQUEST and ERROR lines Spring Security printed for one request
dec() { tail -n +$(( $1 + 1 )) "$JV" | $G -E 'Securing (POST|GET)|Using default entry point|Invalid CSRF|Responding with 403|AccessDeniedHandlerImpl|Sending AnonymousAuthenticationToken.*entry point|Sending UsernamePasswordAuthenticationToken.*access denied|Failed to authorize|Saved request|Set SecurityContextHolder to anonymous|Authorization denied|PROBE handler-ran' | sed -E 's/^[0-9T:.+-]+ +[A-Z]+ +[0-9]+ --- \[[^]]*\] //; s/(AnonymousAuthenticationToken|UsernamePasswordAuthenticationToken) \[[^]]*\]/\1 [...]/; s/@[0-9a-f]{6,}//g; s/org\.springframework\.security\.web\.authentication\.www\./o.s.s.w.a.www./' | cut -c1-170 | sed 's/^/   log: /'; }

# ---- THE CSRF CLIENT (S10.22, brief ⚑ The CSRF client) -----------------------------------------------------------------------
CSHAPE='^[A-Za-z0-9_-]{96}$'
# csrf_obtain URL JAR TOKFILE [signed]: GET URL with a 600 jar; the hidden _csrf read by a python3 -I reader into a 600 file, never printed
csrf_obtain() { local url=$1 jar=$2 tok=$3 b=$H/tmp/obtain.b; [ -f "$jar" ] || (umask 077; : > "$jar")
  if [ "${4:-}" = signed ]; then cred | $CURL -q -sS -K - -c "$jar" -b "$jar" -H 'Accept: text/html' -o "$b" -w '%{http_code}' "$url"; else $CURL -q -sS -c "$jar" -b "$jar" -o "$b" -w '%{http_code}' "$url"; fi
  python3 -I -c "import re,sys,os;m=re.findall(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m[0] if m else '');print(' · _csrf fields',len(m),'· length',len(m[0]) if m else 0,'· alphabet [A-Za-z0-9_-] only:',bool(m) and all(c.isalnum() or c in '_-' for c in m[0]))" "$b" "$tok"
  chmod 600 "$tok"; rm -f "$b"; }
# csrf_write TOKFILE curl-args... : refuses (exit 1, nothing sent) when the token file is absent, empty, not 600 or not of the measured shape
csrf_write() { local f=$1; shift
  if [ ! -f "$f" ] || [ ! -s "$f" ] || [ "$(stat -f %Lp "$f")" != 600 ] || ! $G -qE "$CSHAPE" "$f"; then echo "CSRF token missing — write not sent"; return 1; fi
  (umask 077; printf 'X-CSRF-TOKEN: %s\n' "$(cat "$f")" > "$H/tmp/csrfhdr")
  cred | $CURL -q -sS -K - -c "$JAR" -b "$JAR" -H @"$H/tmp/csrfhdr" "$@"; }

# ---- the census (the probe's reqs.sh, ported; CQ="" inside a CURL_HOME subshell reads the .curlrc - a signed-in census): 42 requests; per request status, masked headers, body, access lines, handler and decisions
census() { local BB=http://127.0.0.1:$1 OUT=$2 t=$H/tmp/r; : > "$OUT"; local HX=""; [ -n "${HTML:-}" ] && HX="Accept: text/html"
  printf 'name,mealsPerDay,pricePerMeal,mealType\nChitra,1,130,VEGAN\n' > "$t.csv"
  python3 -I -c "print('name,mealsPerDay,pricePerMeal,mealType'); [print(f'Big{i:07d},1,100,VEG') for i in range(60000)]" > "$t.big.csv"
  CSS=$(cat $H/css-path)
  one() { local label=$1; shift; local a0 j0 w rc
    a0=$(wc -l < "$AL"); j0=$(wc -l < "$JV")
    if [ -n "$HX" ]; then w=$($CURL ${CQ--q} --http1.1 -sS -D "$t.h" -o "$t.b" -w "%{http_code} %{content_type} %{size_download}" --max-time 10 -H "$HX" "$@" 2>"$t.e"); rc=$?
    else w=$($CURL ${CQ--q} --http1.1 -sS -D "$t.h" -o "$t.b" -w "%{http_code} %{content_type} %{size_download}" --max-time 10 "$@" 2>"$t.e"); rc=$?; fi
    sleep 0.15
    # per-start bodies signed in (LANE EV04-FINISH): Actuator's JSON -> members and dispatcher rows sorted; Prometheus -> its families (jvm_gc_* out), size masked (harness/canon04.py)
    local cmx="s/^//" amx="s/^//"; case "$label" in "GET /actuator"|"GET /actuator/mappings") [ "${w%% *}" = 200 ] && python3 -I -B harness/canon04.py json "$t.b" > "$t.c" && mv "$t.c" "$t.b";;
      "GET /actuator/prometheus") if [ "${w%% *}" = 200 ]; then python3 -I -B harness/canon04.py prom "$t.b" > "$t.c" && mv "$t.c" "$t.b"; w=$(echo "$w" | sed -E 's/ [0-9]+$/ <per-start-size>/')
        cmx='s/^Content-Length: .*/Content-Length: <per-start-size>/'; amx='s/ 200 [0-9]+ "/ 200 <per-start-size> "/'; fi;; esac
    local em=cat; case "$label" in *bill-link*|"GET /api/v1/orders"|"GET /api/v1/orders/1") em="sed -E s/^ETag:.*/ETag:<per-start-body>/";; esac
    { echo "== $label -> $w (curl exit $rc)"
      tr -d '\r' < "$t.h" | $em | sed -E "$cmx" | sed -E 's/[0-9a-f]{8}-[0-9a-f]{4}-[1-9a-f][0-9a-f]{3}-[0-9a-f]{4}-[0-9a-f]{12}/<uuid>/g; s/^([Dd]ate): .*/\1: <masked>/; s/(JSESSIONID=)[^;]*/\1<session>/; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/^(Expires|Keep-Alive): .*/\1: <masked>/' | $G -v '^$'
      local n; n=$(wc -c < "$t.b" | tr -d ' ')
      if [ "$n" -le 400 ]; then echo "body: $(tr -d '\r' < "$t.b" | tr '\n' '~' | sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/"timestamp":"[^"]*"/"timestamp":"<t>"/g; s/(id=.created.>)[^<]*/\1<created>/g; s/(name="_csrf" type="hidden" value=")[^"]*/\1<csrf>/g; s/(type="hidden" name="_csrf" value=")[^"]*/\1<csrf>/g; s/(sig=)[A-Za-z0-9_%-]+/\1<sig>/g; s/(expires=)[0-9]+/\1<exp>/g; s/\"(cursor|next)\":\"[^\"]*\"/\"\1\":\"<cursor>\"/g; s/(cursor=)[A-Za-z0-9_%.-]+/\1<cursor>/g; s/[0-9a-f]{8}-[0-9a-f]{4}-[1-9a-f][0-9a-f]{3}-[0-9a-f]{4}-[0-9a-f]{12}/<uuid>/g')"; else echo "body: $n B md5 $(sed -E 's/(name="_csrf" type="hidden" value=")[^"]*/\1<csrf>/g; s/(type="hidden" name="_csrf" value=")[^"]*/\1<csrf>/g; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/(sig=)[A-Za-z0-9_%-]+/\1<sig>/g; s/(expires=)[0-9]+/\1<exp>/g; s/\"(cursor|next)\":\"[^\"]*\"/\"\1\":\"<cursor>\"/g; s/(cursor=)[A-Za-z0-9_%.-]+/\1<cursor>/g; s/[0-9a-f]{8}-[0-9a-f]{4}-[1-9a-f][0-9a-f]{3}-[0-9a-f]{4}-[0-9a-f]{12}/<uuid>/g' "$t.b" | md5 -q) head $(head -c 120 "$t.b" | tr '\n\r' '~~')"; fi
      tail -n +$((a0+1)) "$AL" | sed -E "$amx" | sed 's/^/access: /'
      tail -n +$((j0+1)) "$JV" | $G -E 'PROBE handler-ran|Securing|Invalid CSRF|AccessDeniedHandlerImpl|entry point|Saved request|Failed to authorize|Redirecting to|MaxUploadSize|FileSizeLimitExceeded|SizeLimitExceeded|at org\.springframework\.security\.web\.csrf\.CsrfFilter\.doFilterInternal' | sed -E 's/^[0-9T:.+-]+ +[A-Z]+ +[0-9]+ --- \[[^]]*\] //; s/^[[:space:]]+//; s/(AnonymousAuthenticationToken) \[[^]]*\]/\1 [...]/; s/@[0-9a-f]{6,}//g' | sort | uniq -c | sed -E 's/^ +/log: /' | cut -c1-230
    } >> "$OUT"; }
  one "GET /customers" "$BB/customers"
  one "GET /customers/Ravi" "$BB/customers/Ravi"
  one "POST /customers (JSON, a fresh name)" -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Asha","mealsPerDay":1,"pricePerMeal":110,"mealType":"VEG"}' "$BB/customers"
  one "GET /revenue" "$BB/revenue"
  one "GET /kitchen" "$BB/kitchen"
  one "GET /dashboard (Accept: application/json)" -H 'Accept: application/json' "$BB/dashboard"
  one "GET /dashboard (Accept: text/html)" -H 'Accept: text/html' "$BB/dashboard"
  one "GET /customers/new" -H 'Accept: text/html' "$BB/customers/new"
  one "POST /customers (the form)" -X POST -H 'Content-Type: application/x-www-form-urlencoded' --data-binary 'name=Bina&mealsPerDay=2&pricePerMeal=100&mealType=VEGAN' "$BB/customers"
  one "POST /customers/import (a two-line CSV)" -X POST -F "file=@$t.csv;type=text/csv;filename=two.csv" "$BB/customers/import"
  one "POST /customers/import (over-limit, $(wc -c < $t.big.csv | tr -d ' ') B)" -X POST -F "file=@$t.big.csv;type=text/csv;filename=big.csv" "$BB/customers/import"
  one "GET /api/v1/customers" "$BB/api/v1/customers"
  one "GET /api/v1/customers/Ravi" "$BB/api/v1/customers/Ravi"
  one "PATCH /api/v1/customers/Priya (merge)" -X PATCH -H 'Content-Type: application/merge-patch+json' --data-binary '{"mealsPerDay":3}' "$BB/api/v1/customers/Priya"
  one "PATCH /api/v1/customers/Sunil (json-patch)" -X PATCH -H 'Content-Type: application/json-patch+json' --data-binary '[{"op":"replace","path":"/mealsPerDay","value":2}]' "$BB/api/v1/customers/Sunil"
  one "POST /api/v1/customers/Meera/pauses?days=2 (keyed)" -X POST -H 'Idempotency-Key: "c10u04-census-1"' "$BB/api/v1/customers/Meera/pauses?days=2"
  one "POST /api/v1/customers/Meera/pauses?days=2 (same key, a second client)" -X POST -H 'User-Agent: second-client' -H 'Idempotency-Key: "c10u04-census-1"' "$BB/api/v1/customers/Meera/pauses?days=2"
  one "GET /api/v1/customers/Meera/pauses/1" "$BB/api/v1/customers/Meera/pauses/1"
  one "GET /api/v1/customers/Ravi/bill" "$BB/api/v1/customers/Ravi/bill"
  one "GET /api/v1/customers/Ravi/bill-link" "$BB/api/v1/customers/Ravi/bill-link"
  one "GET /api/v1/customers/Ravi/bill/signed (no signature)" "$BB/api/v1/customers/Ravi/bill/signed"
  one "POST /api/v1/billing-runs" -X POST "$BB/api/v1/billing-runs"
  one "GET /api/v1/billing-runs/00000000-0000-0000-0000-000000000000" "$BB/api/v1/billing-runs/00000000-0000-0000-0000-000000000000"
  one "GET /api/v1/orders" "$BB/api/v1/orders"
  one "GET /api/v1/orders/1" "$BB/api/v1/orders/1"
  one "GET /v3/api-docs" "$BB/v3/api-docs"
  one "GET /v3/api-docs.yaml" "$BB/v3/api-docs.yaml"
  one "GET /v3/api-docs/swagger-config" "$BB/v3/api-docs/swagger-config"
  one "GET /swagger-ui.html" "$BB/swagger-ui.html"
  one "GET /actuator" "$BB/actuator"
  one "GET /actuator/health" "$BB/actuator/health"
  one "GET /actuator/health/readiness" "$BB/actuator/health/readiness"
  one "GET /actuator/prometheus" "$BB/actuator/prometheus"
  one "GET /actuator/mappings" "$BB/actuator/mappings"
  one "GET /css/tiffinbox-<md5>.css (the stylesheet)" "$BB$CSS"
  one "GET /css/tiffinbox-<md5>.css (If-Modified-Since)" -H 'If-Modified-Since: Fri, 01 Jan 2100 00:00:00 GMT' "$BB$CSS"
  one "GET /error" "$BB/error"
  one "GET /nowhere" "$BB/nowhere"
  one "GET /login" "$BB/login"
  one "OPTIONS /customers (preflight from http://evil.test:21439, PUT)" -X OPTIONS -H 'Origin: http://evil.test:21439' -H 'Access-Control-Request-Method: PUT' "$BB/customers"
  local a0; a0=$(wc -l < "$AL"); : > "$t.h"; : > "$t.b"
  perl -e '$SIG{ALRM}=sub{kill "TERM",$pid; exit 3}; alarm 6; $pid=open(my $c,"-|",@ARGV) or die; $s=0; while(defined($l=<$c>)){print $l; if($l=~/^\r?\n$/){last if $s} else {$s=1}} kill "TERM",$pid; exit 0' \
    $CURL ${CQ--q} --noproxy '*' --http1.1 -sS -N -D "$t.h" -H 'Accept: text/event-stream' "$BB/customers/feed" > "$t.b" 2>"$t.e"; local frc=$?
  { echo "== GET /customers/feed (headers + first event, alarm 6 s) -> $(tr -d '\r' < "$t.h" | head -1 | cut -d' ' -f2) (reader exit $frc)"
    tr -d '\r' < "$t.h" | sed -E 's/^([Dd]ate): .*/\1: <masked>/; s/(JSESSIONID=)[^;]*/\1<session>/; s/^(Expires|Keep-Alive): .*/\1: <masked>/' | $G -v '^$'; echo "body: $(tr -d '\r' < "$t.b" | tr '\n' '~' | cut -c1-300)"; } >> "$OUT"
  one "POST /shutdown (no token, last)" -X POST "$BB/shutdown"
  rm -f "$t".*; }

# ---- the four surfaces (the boundary's bnd-surfaces.sh: S10.26's third ETag mask) ------------------------------------------------------
apisurf() { local BB=http://127.0.0.1:$1 out=$2 t=$H/tmp/as; : > "$out"
  a1() { local label=$1; shift; local w; w=$($CURL ${CQ--q} --http1.1 -sS -D "$t.h" -o "$t.b" -w '%{http_code} %{content_type} %{size_download}' --max-time 10 "$@")
    local em=cat; case "$label" in *bill-link*|"GET /api/v1/orders"|"GET /api/v1/orders/1") em="sed -E s/^ETag:.*/ETag:<per-start-body>/";; esac
    { echo "== $label -> $w"; tr -d '\r' < "$t.h" | $em | sed -E 's/^([Dd]ate): .*/\1: <masked>/; s/(JSESSIONID=)[^;]*/\1<session>/; s/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/^(Expires|Keep-Alive): .*/\1: <masked>/' | $G -v '^$'
      sed -E 's/(127\.0\.0\.1|localhost):[0-9]{4,5}/\1:<port>/g; s/(sig=)[A-Za-z0-9_%-]+/\1<sig>/g; s/(expires=)[0-9]+/\1<exp>/g; s/"(cursor|next)":"[^"]*"/"\1":"<cursor>"/g; s/(cursor=)[A-Za-z0-9_%.-]+/\1<cursor>/g' "$t.b" > "$t.m"
      local n; n=$(wc -c < "$t.m" | tr -d ' '); if [ "$n" -le 400 ]; then echo "body: $(tr '\n' '~' < "$t.m")"; else echo "body: $n B md5 $(md5 -q "$t.m")"; fi; } >> "$out"; }
  a1 "GET /api/v1/customers" "$BB/api/v1/customers"
  a1 "GET /api/v1/customers/Ravi" "$BB/api/v1/customers/Ravi"
  a1 "GET /api/v1/customers/Ravi/bill" "$BB/api/v1/customers/Ravi/bill"
  a1 "GET /api/v1/customers/Ravi/bill-link" "$BB/api/v1/customers/Ravi/bill-link"
  a1 "GET /api/v1/customers/Ravi/bill/signed (no signature)" "$BB/api/v1/customers/Ravi/bill/signed"
  a1 "GET /api/v1/customers/Meera/pauses/1" "$BB/api/v1/customers/Meera/pauses/1"
  a1 "GET /api/v1/billing-runs/<zero uuid>" "$BB/api/v1/billing-runs/00000000-0000-0000-0000-000000000000"
  a1 "GET /api/v1/orders" "$BB/api/v1/orders"
  a1 "GET /api/v1/orders/1" "$BB/api/v1/orders/1"
  a1 "GET /v3/api-docs" "$BB/v3/api-docs"
  rm -f "$t".*; }
pages() { local BB=http://127.0.0.1:$1 out=$2; : > "$out"
  for pth in /customers/new /dashboard; do $CURL ${CQ--q} -sS --max-time 10 -H 'Accept: text/html' -o $H/tmp/pg.b -w "== GET $pth (Accept: text/html) -> %{http_code} %{size_download}\n" "$BB$pth" >> "$out"
    python3 -I -B harness/gate04.py mask /nonexistent < $H/tmp/pg.b > $H/tmp/pg.m; echo "body md5 $(md5 -q $H/tmp/pg.m) · _csrf fields $($G -c 'name="_csrf"' $H/tmp/pg.m)" >> "$out"; done; rm -f $H/tmp/pg.b $H/tmp/pg.m; }
# the seven: c5-unit11/curlset.sh PORT TOKENFILE, never edited (its md5 pinned); it stops the JVM last when its POST /shutdown is accepted
seven() { [ "$(md5 -q "$D/c5-unit11/curlset.sh")" = bfa34552cb762f099b6a389386324468 ] || die "curlset.sh md5"; sh "$D/c5-unit11/curlset.sh" "$1" "$2" > "$3"; }
# the old surface: c9-unit21/receipts.sh's oldsurface2, read from that file at run time (13 requests)
eval "$(sed -n '/^oldsurface2() {/,/^  rm -f "\$t".\*; }$/p' "$D/c9-unit21/receipts.sh")"
type oldsurface2 >/dev/null 2>&1 || die "oldsurface2 not read from c9-unit21/receipts.sh"
# the old surface's /customers/new body holds the session's CSRF field (its attribute order is type, name, value): oldsurface2 hashes
# the raw body, so inside this subshell md5 -q hashes the body after gate v3's field mask (either attribute order) — c9-unit21 untouched
oldsurf() { ( U=$H; J=tmp; md5() { if [ "$1" = -q ]; then python3 -I -B harness/gate04.py mask /nonexistent < "$2" | /sbin/md5 -q; else /sbin/md5 "$@"; fi; }; oldsurface2 "$1" "$2" ); }
