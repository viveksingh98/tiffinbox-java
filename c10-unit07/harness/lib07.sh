# c10-unit07/harness/lib07.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. tb / termstop / listeners as c10-unit05/harness/lib05.sh (unit 04's users: every TiffinBox start gets Asha's and Ravi's
# passwords generated per run into its config tree, secrets/tiffinbox/users/, 600); who() hands a curl config line to curl on standard
# input, never on a command line; demo() = the user Asha with the FIXTURE's demo password (a password no run accepts), from a 600 file.
G=/usr/bin/grep
CURL=/usr/bin/curl
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox" "$run/secrets/tiffinbox/users"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" \
     && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi") || die "secrets"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { tail -20 "$run/jvm.log" | mask07 >&2; die "$label exited before its Started line"; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  JV=$run/jvm.log; UDIR=$run/secrets/tiffinbox/users; RUN=$run
  echo "  $label up on $port ($(basename "$x")'s jar)"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "  $label stopped by SIGTERM (exit $rc)"; }
who() { printf 'user = "%s:%s"\n' "$1" "$(head -1 "$UDIR/$(echo $1 | tr A-Z a-z)")"; }
# demo USER: the curl config line for USER with the fixture's demo password (written once per run into $RUN/secrets/demo.cfg, 600)
demo() { [ -f "$RUN/secrets/demo-pw" ] || (umask 077; python3 -I -c "import sys
for l in open(sys.argv[1]):
    if l.startswith('U10 decoded: demo:'): open(sys.argv[2],'w').write(l.rstrip('\n')[18:])" "$FIX" "$RUN/secrets/demo-pw")
  printf 'user = "%s:%s"\n' "$1" "$(head -1 "$RUN/secrets/demo-pw")"; }
st() { $CURL -q -sS -K - -o /dev/null -w '%{http_code}' --max-time 10 "$1"; }
