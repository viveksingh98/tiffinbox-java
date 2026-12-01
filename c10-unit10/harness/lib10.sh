# c10-unit10/harness/lib10.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. c10-unit09/harness/lib09.sh's start, stop, credential and CSRF-client helpers with this unit's names: every TiffinBox start
# gets Asha's and Ravi's passwords AND the remember-me key generated per run into its config tree (secrets/tiffinbox/, 600) — since unit 09
# TiffinBox does not start without secrets/tiffinbox/remember-me-key — and waits for readiness after its Started line (unit 08's hazard:
# Boot logs Started before the ApplicationRunners that store the first hashes). Every credential is handed to curl on standard input or
# from a 600 file — never on a command line, never printed.
G=/usr/bin/grep
CURL=/usr/bin/curl
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }

# tb LABEL PORT JARDIR [args] — TiffinBox under env -i from $H/run/LABEL (shutdown token, users, remember-me key: generated, 600)
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox" "$run/secrets/tiffinbox/users"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" \
     && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi" && openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key") || die "secrets"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { tail -20 "$run/jvm.log" | mask10 >&2; die "$label exited before its Started line"; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  i=0; until [ "$($CURL -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || die "$label: not ready"; sleep 0.1; done
  echo "  $label up on 127.0.0.1:$port (the anchor's jar; readiness 200)"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
# SIGTERM first — the exit status is the record (143 = 128 + 15)
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "  $label stopped by SIGTERM (exit $rc)"; }
# cred: the curl config line for $WHO from the users folder $UDIR (Asha / Ravi), or a password generated for the attempt (secrets/try/, 600)
cred() { local w=${WHO:-Asha} low f; low=$(echo $w | tr A-Z a-z); f="$UDIR/$low"
  if [ ! -f "$f" ]; then f="$TRY/$low"; [ -f "$f" ] || (umask 077; mkdir -p "$TRY"; openssl rand -hex 16 > "$f"); fi
  printf 'user = "%s:%s"\n' "$w" "$(head -1 "$f")"; }

# ---- THE CSRF CLIENT (S10.22; c10-unit09's, unchanged) ------------------------------------------------------------------------------
CSHAPE='^[A-Za-z0-9_-]{96}$'
# csrf_obtain URL JAR TOKFILE: GET URL with a 600 jar; the hidden _csrf read by a python3 -I reader into a 600 file, never printed
csrf_obtain() { local url=$1 jar=$2 tok=$3 b=$H/tmp/obtain.b; [ -f "$jar" ] || (umask 077; : > "$jar")
  $CURL -q -sS -c "$jar" -b "$jar" -o "$b" -w '%{http_code}' "$url"
  python3 -I -c "import re,sys,os;m=re.findall(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m[0] if m else '');print(' · _csrf fields',len(m),'· length',len(m[0]) if m else 0,'· alphabet [A-Za-z0-9_-] only:',bool(m) and all(c.isalnum() or c in '_-' for c in m[0]))" "$b" "$tok"
  chmod 600 "$tok"; rm -f "$b"; }
# csrf_write TOKFILE curl-args... : refuses (exit 1, nothing sent) when the token file is absent, empty, not 600 or not of the measured shape
csrf_write() { local f=$1; shift
  if [ ! -f "$f" ] || [ ! -s "$f" ] || [ "$(stat -f %Lp "$f")" != 600 ] || ! $G -qE "$CSHAPE" "$f"; then echo "CSRF token missing — write not sent"; return 1; fi
  (umask 077; printf 'X-CSRF-TOKEN: %s\n' "$(cat "$f")" > "$H/tmp/csrfhdr")
  cred | $CURL -q -sS -K - -c "$JAR" -b "$JAR" -H @"$H/tmp/csrfhdr" "$@"; rm -f "$H/tmp/csrfhdr"; }
