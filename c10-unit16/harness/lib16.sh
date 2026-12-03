# c10-unit16/harness/lib16.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. c10-unit10/harness/lib10.sh's start / stop helpers with this unit's names and ports, plus the session helpers of the Section 3
# probe (s3-probe-2026-12-03/scripts/lib.sh) and BLUE's D4 form (s3-blue-2026-12-03/scripts/jvms.sh (c)): a session id, a cookie value, a
# CSRF token or a password is NEVER printed — md5 prefixes only; every session id this harness reads is also written to the run's
# secrets/ids file (600) so the secrets scan knows it as a run value.
G=/usr/bin/grep
CURL=/usr/bin/curl
CH="$CURL -q --http1.1 -sS --max-time 15 -H Accept:text/html"
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
m5() { printf '%s' "$1" | md5 | cut -c1-12; }
remember() { [ -n "$1" ] && (umask 077; mkdir -p "$H/run/ids/secrets"; printf '%s\n' "$1" >> "$H/run/ids/secrets/ids"); true; }

# tb LABEL PORT JARDIR [args] — TiffinBox (or its labelled copy) under env -i from $H/run/LABEL (shutdown token, users, remember-me key:
# generated, 600); unit 16's band only (21550-21558; 21559 never bound)
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  { [ $port -ge 21550 ] && [ $port -le 21558 ]; } || die "port $port outside unit 16's band"
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox" "$run/secrets/tiffinbox/users"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" \
     && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi" && openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key") || die "secrets"
  shasum -a 256 < "$run/secrets/tiffinbox/remember-me-key" | cut -c1-12 >> "$H/run/keys-seen"
  echo "java <$(basename "$x")'s jar> --tiffinbox.port=$port $*" > "$run/cmd"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port --server.tomcat.accesslog.enabled=true --server.tomcat.accesslog.directory="$PWD" \
     --server.tomcat.accesslog.prefix=access --server.tomcat.accesslog.suffix=.log --server.tomcat.accesslog.rotate=false \
     --server.tomcat.accesslog.buffered=false "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || die "$label exited before its Started line"; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  i=0; until [ "$($CURL -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || die "$label: not ready"; sleep 0.1; done
  echo "$p" >> "$H/run/pids-seen"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
# SIGTERM first — the exit status is the record (143 = 128 + 15)
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "stopped by SIGTERM (exit $rc)"; }

# a cookie's md5 prefix from a curl jar (the value goes to secrets/ids, never to the output)
ck() { local v; v=$(awk -v n="$2" '$6==n{print $7}' "$1" 2>/dev/null | tail -1); [ -z "$v" ] && { echo "absent"; return; }; remember "$v"; echo "md5:$(m5 "$v")"; }
# the hidden _csrf field of a saved page (to stdout for a variable only, never echoed)
csrf_from() { sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$1" | head -1; }
st() { head -1 "$1" | tr -d '\r' | cut -d' ' -f2; }
locn() { $G -i '^location:' "$1" | tr -d '\r' | cut -d' ' -f2 | sed -E 's/;jsessionid=[0-9A-Fa-f]+/;jsessionid=<session>/g; s#http://127\.0\.0\.1:[0-9]+#<host>#'; }
idin() { $G -i '^location:' "$1" | $G -oE ';jsessionid=[0-9A-F]+' | head -1 | cut -d= -f2; }
pwform() { (umask 077; printf 'username=%s&_csrf=%s&password=' "$2" "$3" > "$H/run/form/secrets/form"; tr -d '\n' < "$1" >> "$H/run/form/secrets/form") || die "form"; }
# login LABEL USER JAR PORT — form sign-in with the page's CSRF field: "STATUS → Location · cookie before → after" (md5 prefixes)
login() { local label=$1 user=$2 jar=$3 port=$4 low tok before out; low=$(echo $user | tr A-Z a-z); mkdir -p "$H/run/form/secrets"
  $CH -c $jar -b $jar -o $H/run/form/secrets/page http://127.0.0.1:$port/login; before=$(ck $jar JSESSIONID); tok=$(csrf_from $H/run/form/secrets/page)
  pwform $H/run/$label/secrets/tiffinbox/users/$low $user "$tok"
  $CH -c $jar -b $jar -o /dev/null -D $H/run/form/h ${RM:+--data remember-me=on} --data-binary @$H/run/form/secrets/form http://127.0.0.1:$port/login
  rm -f $H/run/form/secrets/form $H/run/form/secrets/page
  echo "$(st $H/run/form/h) → $(locn $H/run/form/h) · JSESSIONID before $before after $(ck $jar JSESSIONID)"; }
# who JAR PORT [ID] — /copy16/whoami with the jar (or on ;jsessionid=ID): status, Location, principal or the expired body, its session md5
who() { local u=http://127.0.0.1:$2/copy16/whoami; [ -n "${3:-}" ] && u="$u;jsessionid=$3"
  $CH -b $1 -c $1 -D $H/run/form/hw -o $H/run/form/pw "$u"
  echo "$(st $H/run/form/hw)$( l=$(locn $H/run/form/hw); [ -n "$l" ] && echo " → $l")$( $G -oE 'principal=[A-Za-z]+' $H/run/form/pw | head -1 | sed 's/^/ /')$( $G -oE 'This session has been expired[^.]*' $H/run/form/pw | sed 's/^/ body: "/; s/$/"/')"; }
# basic USER PWFILE JAR|- URL — a Basic GET (credential on standard input); prints "STATUS +N Set-Cookie: JSESSIONID"
basic() { local jar=$3 j=""; [ "$jar" != - ] && j="-c $jar -b $jar"
  printf 'user = "%s:%s"\n' "$1" "$(tr -d '\n' < "$2")" | $CURL -q --http1.1 -sS --max-time 15 -K - $j -D $H/run/form/hb -o /dev/null "$4"
  echo "$(st $H/run/form/hb) +$($G -ci '^set-cookie: JSESSIONID' $H/run/form/hb) Set-Cookie: JSESSIONID"; }
logout() { $CH -b $1 -c $1 -o $H/run/form/secrets/lo http://127.0.0.1:$2/logout; local t; t=$(csrf_from $H/run/form/secrets/lo); rm -f $H/run/form/secrets/lo
  (umask 077; printf '_csrf=%s' "$t" > $H/run/form/secrets/lf)
  $CH -b $1 -c $1 -o /dev/null -D $H/run/form/hl --data-binary @$H/run/form/secrets/lf http://127.0.0.1:$2/logout; rm -f $H/run/form/secrets/lf
  echo "POST /logout $(st $H/run/form/hl) → $(locn $H/run/form/hl)"; }
