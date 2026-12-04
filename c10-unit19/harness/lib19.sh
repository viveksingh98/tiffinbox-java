# c10-unit19/harness/lib19.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. c10-unit17/harness/lib17.sh's start / stop / sign-in helpers with this unit's names and ports, the reader /read19/whoami
# (harness/Read19.java, compiled beside the jar, on the run's class path only) and redis-cli inside the c10u19-redis container: a session id,
# a cookie value, a CSRF token or a password is NEVER printed — md5 prefixes only; every session id and cookie value this harness reads is
# also written to the run's secrets/ids file (600) so the secrets scan knows it as a run value.
# The remember-me cookie is read like a session cookie: md5 prefix only, the value to secrets/ids.
G=/usr/bin/grep
CURL=/usr/bin/curl
CH="$CURL -q --http1.1 -sS --max-time 15 -H Accept:text/html"
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
REDIS_IMG=redis@sha256:7958cfbb9d152f87dadfbc89f1b0b15938f0b81ff8982feb327476f4911935c3
RC="docker -H $DOCKER_HOST exec c10u19-redis redis-cli"
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }
m5() { printf '%s' "$1" | md5 | cut -c1-12; }
remember() { [ -n "$1" ] && (umask 077; mkdir -p "$H/run/ids/secrets"; printf '%s\n' "$1" >> "$H/run/ids/secrets/ids"); true; }
# masks every UUID (a Spring Session id) on the way to the output
maskid() { sed -E 's/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/<session>/g'; }

# tb LABEL PORT JARDIR [args] — TiffinBox from its extracted jar (+ the reader's classes, $RD) under env -i from $H/run/LABEL (shutdown token,
# users, remember-me key: generated, 600; USERSFROM=dir copies another start's users so two JVMs share the passwords, KEYFROM=file
# copies another start's remember-me key); unit 19's band only
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  { [ $port -ge 21580 ] && [ $port -le 21588 ] && [ $port != 21582 ]; } || die "port $port outside unit 19's JVM ports"
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox" "$run/secrets/tiffinbox/users"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token" && openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key") || die "secrets"
  if [ -n "${USERSFROM:-}" ]; then (umask 077 && cp "$USERSFROM"/asha "$USERSFROM"/ravi "$run/secrets/tiffinbox/users/") || die "users"
  else (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi") || die "users"; fi
  if [ -n "${KEYFROM:-}" ]; then (umask 077 && cp "$KEYFROM" "$run/secrets/tiffinbox/remember-me-key") || die "key"; fi
  shasum -a 256 < "$run/secrets/tiffinbox/remember-me-key" | cut -c1-12 >> "$H/run/keys-seen"
  echo "java <$(basename "$x")'s jar + the reader> --tiffinbox.port=$port $*" > "$run/cmd"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "$RD:$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || die "$label exited before its Started line"; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  i=0; until [ "$($CURL -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness)" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || die "$label: not ready"; sleep 0.1; done
  echo "$p" >> "$H/run/pids-seen"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
# SIGTERM first — the exit status is the record (143 = 128 + 15)
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "  $label stopped by SIGTERM (exit $rc)"; }

# a cookie's md5 prefix from a curl jar (the value goes to secrets/ids, never to the output)
ckv() { awk -v n="$2" '$6==n{print $7}' "$1" 2>/dev/null | tail -1; }
ck() { local v; v=$(ckv "$1" "$2"); [ -z "$v" ] && { echo "absent"; return; }; remember "$v"; echo "md5:$(m5 "$v")"; }
cookies() { awk 'NF>=7 && ($1 !~ /^#/ || $1 ~ /^#HttpOnly_/){print $6}' "$1" 2>/dev/null | sort -u | paste -sd' ' -; }
csrf_from() { sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$1" | head -1; }
st() { head -1 "$1" | tr -d '\r' | cut -d' ' -f2; }
locn() { $G -i '^location:' "$1" | tr -d '\r' | cut -d' ' -f2 | sed -E 's#http://127\.0\.0\.1:[0-9]+#<host>#'; }
pwform() { (umask 077; printf 'username=%s&_csrf=%s&password=' "$2" "$3" > "$H/run/form/secrets/form"; tr -d '\n' < "$1" >> "$H/run/form/secrets/form") || die "form"; }
# login LABEL USER JAR PORT — form sign-in with the page's CSRF field (RM=1 adds remember-me=on): "STATUS → Location"; the POST's headers kept in $H/run/form/h
login() { local label=$1 user=$2 jar=$3 port=$4 low tok; low=$(echo $user | tr A-Z a-z); mkdir -p "$H/run/form/secrets"
  $CH -c $jar -b $jar -o $H/run/form/secrets/page http://127.0.0.1:$port/login; tok=$(csrf_from $H/run/form/secrets/page)
  pwform $H/run/$label/secrets/tiffinbox/users/$low $user "$tok"; [ -n "${RM:-}" ] && printf '&remember-me=on' >> "$H/run/form/secrets/form"
  $CH -c $jar -b $jar -o /dev/null -D $H/run/form/h --data-binary @$H/run/form/secrets/form http://127.0.0.1:$port/login
  rm -f $H/run/form/secrets/form $H/run/form/secrets/page
  echo "$(st $H/run/form/h) → $(locn $H/run/form/h)"; }
setcookie() { $G -i '^set-cookie' "$1" | tr -d '\r' | sed -E 's/=[^;]+/=<value>/' | paste -sd' ' -; }
# who JAR PORT — /read19/whoami with the jar: status (+ Location) and the reader's line; the server's full session md5 kept in $H/run/form/sm
who() { $CH -b $1 -c $1 -D $H/run/form/hw -o $H/run/form/pw "http://127.0.0.1:$2/read19/whoami"
  $G -oE 'session-md5=[0-9a-f]+' $H/run/form/pw | cut -d= -f2 > $H/run/form/sm
  echo "$(st $H/run/form/hw)$( l=$(locn $H/run/form/hw); [ -n "$l" ] && echo " → $l")$( [ "$(st $H/run/form/hw)" = 200 ] && tr -d '\n' < $H/run/form/pw | sed 's/^/ /')"; }
logout() { $CH -b $1 -c $1 -o $H/run/form/secrets/lo http://127.0.0.1:$2/logout; local t; t=$(csrf_from $H/run/form/secrets/lo); rm -f $H/run/form/secrets/lo
  (umask 077; printf '_csrf=%s' "$t" > $H/run/form/secrets/lf)
  $CH -b $1 -c $1 -o /dev/null -D $H/run/form/hl --data-binary @$H/run/form/secrets/lf http://127.0.0.1:$2/logout; rm -f $H/run/form/secrets/lf
  echo "POST /logout $(st $H/run/form/hl) → $(locn $H/run/form/hl)"; }
# hget KEY FIELD FILE — a hash field's raw bytes to FILE (redis-cli --raw adds one newline; it is taken off)
hget() { $RC --raw HGET "$1" "$2" | python3 -I -c 'import sys; d=sys.stdin.buffer.read(); sys.stdout.buffer.write(d[:-1] if d.endswith(b"\n") else d)' > "$3"; }
# PTTL rounded up to whole seconds (TTL itself floors, and the read lands a few milliseconds after the write); ttl10 = rounded up to 10 s
# (the capture's reads land within seconds of the writes: 2091-2100 s left reads 2100, so three runs print the same number)
ttlup() { local ms; ms=$($RC PTTL "$1"); echo $(( (ms + 999) / 1000 )); }
ttl10() { local ms; ms=$($RC PTTL "$1"); [ "$ms" -lt 0 ] && { echo "$ms"; return; }; echo $(( (ms + 9999) / 10000 * 10 )); }
