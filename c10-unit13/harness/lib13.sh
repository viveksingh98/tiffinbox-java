# c10-unit13/harness/lib13.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. c10-unit12/harness/lib12.sh with this unit's names (unit 13 adds nothing to tb(): the passkey origin is a start argument,
# --tiffinbox.webauthn.origin=http://localhost:<port>): every TiffinBox start gets the shutdown token, Asha's and Ravi's
# passwords and the remember-me key generated per run into its config tree (secrets/tiffinbox/, 600) and - unit 12 - Asha ENROLLED by
# the anchor's own shipped program, `java scripts/TotpCode.java --new secrets/tiffinbox/totp/asha` (base32, 600, never printed); it waits
# for readiness after its Started line (unit 08's hazard). cred() signs in as $WHO from the config tree's file. totp() asks the shipped
# authenticator (`java scripts/TotpCode.java <secret file>`) for the current code straight into a 600 file - a code is never on a command
# line, never in a process list, never printed. Every credential, cookie jar, code and secret is a 600 file.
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
    (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi") || die "users"
    # USERSFROM (a 600 folder): an earlier JVM's password files handed to this one - on a FILE database a row keeps its FIRST hash (unit 08)
    if [ -n "${USERSFROM:-}" ]; then (umask 077 && cp "$USERSFROM"/* "$run/secrets/tiffinbox/users/") || die "users from"; fi; fi
  # (unit 09) the remember-me key - the config tree's secrets/tiffinbox/remember-me-key (600), generated per JVM; KEYFILE (a 600
  # file) hands an earlier JVM's key to this one (the restart beat); the key is never printed, never an argument, never committed
  if [ -n "${KEYFILE:-}" ]; then (umask 077 && cp "$KEYFILE" "$run/secrets/tiffinbox/remember-me-key") || die "key"; else (umask 077 && openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key") || die "key"; fi
  # (unit 12) Asha's TOTP secret: enrolled by the anchor's shipped program (TOTPJ = <tree>/scripts/TotpCode.java), the file 600, never printed
  if [ -z "${NOTOTP:-}" ]; then mkdir -p "$run/secrets/tiffinbox/totp"; chmod 700 "$run/secrets/tiffinbox/totp"
    (cd "$run" && umask 077 && $JAVA_HOME/bin/java "$TOTPJ" --new secrets/tiffinbox/totp/asha > enrol.out 2>&1) || die "enrol"; fi
  # TBPW: a 600 file holding the run's PostgreSQL password -> the config tree's spring/datasource/password (600), never an argument
  if [ -n "${TBPW:-}" ]; then mkdir -p "$run/secrets/spring/datasource"; chmod 700 "$run/secrets/spring" "$run/secrets/spring/datasource"; (umask 077 && cp "$TBPW" "$run/secrets/spring/datasource/password") || die "pw"; fi
  echo "java <JL> ${JX:-} -cp ${CPX:+<harness>:}<jar> com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port <access log> $*" > "$run/cmd"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL ${JX:-} -cp "${CPX:+$CPX:}$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port \
     --server.tomcat.accesslog.enabled=true --server.tomcat.accesslog.directory="$PWD" --server.tomcat.accesslog.prefix=access \
     --server.tomcat.accesslog.suffix=.log --server.tomcat.accesslog.rotate=false --server.tomcat.accesslog.buffered=false \
     "--server.tomcat.accesslog.pattern=$ALP" "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { [ -n "${EXPECTFAIL:-}" ] && { wait $p 2>/dev/null; echo "  $label exited before its Started line (exit $?) - expected"; forget $p; return 0; }; tail -20 "$run/jvm.log" | python3 -I -B harness/gate13.py mask "$H/run" >&2; die "$label exited before its Started line"; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  # Course 10, unit 08 (EV08's hazard, binding since): Boot logs its Started line BEFORE the ApplicationRunners run - the runner that stores the first hashes - so a
  # sign-in in that window is refused; wait for readiness (ACCEPTING_TRAFFIC is set after the runners), which answers anyone
  i=0; until [ "$($CURL -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || die "$label: not ready"; sleep 0.1; done
  touch "$run/access.log"
  echo "  $label up on $port ($(basename "$x")'s jar${CPX:+, with the harness classes on the class path})"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
# Course 10's stop (from U02): SIGTERM first — the exit status and Boot's graceful lines are the record
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "  $label stopped by SIGTERM (exit $rc)"; }
genpw() { python3 -I -c "import re,sys,os;m=re.search(r'Using generated security password: (\S+)',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1)+'\n')" "$1" "$2"; }
# cred: the curl config line for $WHO on the JVM whose run folder setjv chose (Asha / Ravi: the config tree's file; user: Boot's generated one)
cred() { local w=${WHO:-Asha} low f; low=$(echo $w | tr A-Z a-z); f="$UDIR/$low"
  if [ ! -f "$f" ]; then f="$TRY/$low"; [ -f "$f" ] || (umask 077; mkdir -p "$TRY"; openssl rand -hex 16 > "$f"); fi
  printf 'user = "%s:%s"\n' "$w" "$(head -1 "$f")"; }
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
    python3 -I -B harness/gate13.py mask /nonexistent < $H/tmp/pg.b > $H/tmp/pg.m; echo "body md5 $(md5 -q $H/tmp/pg.m) · _csrf fields $($G -c 'name="_csrf"' $H/tmp/pg.m)" >> "$out"; done; rm -f $H/tmp/pg.b $H/tmp/pg.m; }
# the seven: c5-unit11/curlset.sh PORT TOKENFILE, never edited (its md5 pinned); it stops the JVM last when its POST /shutdown is accepted
seven() { [ "$(md5 -q "$D/c5-unit11/curlset.sh")" = bfa34552cb762f099b6a389386324468 ] || die "curlset.sh md5"; sh "$D/c5-unit11/curlset.sh" "$1" "$2" > "$3"; }
# the old surface: c9-unit21/receipts.sh's oldsurface2, read from that file at run time (13 requests)
eval "$(sed -n '/^oldsurface2() {/,/^  rm -f "\$t".\*; }$/p' "$D/c9-unit21/receipts.sh")"
type oldsurface2 >/dev/null 2>&1 || die "oldsurface2 not read from c9-unit21/receipts.sh"
# the old surface's /customers/new body holds the session's CSRF field (its attribute order is type, name, value): oldsurface2 hashes
# the raw body, so inside this subshell md5 -q hashes the body after gate v3's field mask (either attribute order) — c9-unit21 untouched
oldsurf() { ( U=$H; J=tmp; md5() { if [ "$1" = -q ]; then python3 -I -B harness/gate13.py mask /nonexistent < "$2" | /sbin/md5 -q; else /sbin/md5 "$@"; fi; }; oldsurface2 "$1" "$2" ); }

# ---- unit 12's authenticator and step (unit 13 uses them to read /actuator/mappings and to show what opens the Actuator) ---------------------------------------------------------------------------------------
# totp RUNLABEL FILE: the shipped authenticator's code for this step into FILE (600); prints its SHAPE only
totp() { (umask 077; $JAVA_HOME/bin/java "$TOTPJ" "$H/run/$1/secrets/tiffinbox/totp/asha" > "$2") || die "totp"; echo "<6 digits> ($(tr -d '\n' < "$2" | wc -c | tr -d ' ') characters, all digits: $($G -qxE '[0-9]{6}' "$2" && echo yes || echo no), from scripts/TotpCode.java)"; }
# freshstep: wait until a step later than the last one used in this JVM, with at least 3 s left in it (a code is accepted once per step
# per user - RFC 6238 section 5.2 - so a beat that needs a fresh code waits for a fresh step; LASTSTEP=0 at every start; never printed)
LASTSTEP=0
freshstep() { local now s; while :; do now=$(date +%s); s=$((now / 30)); [ $s -gt $LASTSTEP ] && [ $((now % 30)) -le 26 ] && break; sleep 0.5; done; LASTSTEP=$s; }
