#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 17's exercise check (bash and zsh -f). JARDIR = after/'s extracted jar (receipts.sh builds
# .harness/x/after: Spring Session's Redis starter on the class path); VARIANT is exercise (exercise/exercise17.yaml, as shipped), solution or
# refused (exercise/solution/, exercise/refused/).
# 1. Starts TiffinBox on 127.0.0.1:PORT under env -i, the default run (no profile), NO Redis anywhere, with that folder's exercise17.yaml as an
#    additional config location: its spring.autoconfigure.exclude list replaces TiffinBox's whole. Passwords and keys generated into the run's
#    config tree (600 files); nothing is ever printed but counts and statuses.
# 2. Signs in as Asha (curl, the sign-in page's CSRF field), then reads the cookie jar's names and counts the log's RedisConnectionFailure lines.
# PASS only when the sign-in answers 302 to / AND the session cookie is Tomcat's JSESSIONID AND the log names no RedisConnectionFailureException.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl
echo "$V: exercise17.yaml: $(grep -cE '^ +- org\.' "$VD/exercise17.yaml") exclusion names, SessionDataRedisAutoConfiguration $(grep -c SessionDataRedisAutoConfiguration "$VD/exercise17.yaml"), store-type keys $(grep -cE '^ +store-type:' "$VD/exercise17.yaml")"
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi"; openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
cp "$VD/exercise17.yaml" "$R/exercise17.yaml"
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    --spring.config.additional-location="file:$R/exercise17.yaml" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 1; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
B=http://127.0.0.1:$PORT; J=$R/secrets/jar
$C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$J" -b "$J" -o "$R/secrets/page" "$B/login"
TOK=$(sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$R/secrets/page" | head -1)
(umask 077; printf 'username=Asha&_csrf=%s&password=' "$TOK" > "$R/secrets/form"; tr -d '\n' < "$R/secrets/tiffinbox/users/asha" >> "$R/secrets/form")
S=$($C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' --data-binary @"$R/secrets/form" "$B/login" | sed -E 's#http://127\.0\.0\.1:[0-9]+#<host>#')
CK=$(awk 'NF>=7 && ($1 !~ /^#/ || $1 ~ /^#HttpOnly_/){print $6}' "$J" | sort -u | tr '\n' ' ' | sed 's/ $//')
HE=$($C -q -s -o /dev/null -w '%{http_code}' --max-time 5 "$B/actuator/health")
sleep 0.3
RF=$(grep -c 'RedisConnectionFailureException' "$R/jvm.log")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   sign-in: $S · cookies: ${CK:-none} · health $HE · RedisConnectionFailureException lines: $RF · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ "$S" != "302 <host>/" ]; then echo "FAIL: the sign-in answered $S - the default run still keeps its sessions in Redis, and there is no Redis"; exit 1; fi
if [ "$CK" != JSESSIONID ] || [ "$RF" != 0 ]; then echo "FAIL: signed in, but the session is not Tomcat's (cookies: ${CK:-none}, Redis failures: $RF)"; exit 1; fi
echo "PASS: the default run signs in with Tomcat's JSESSIONID and never asks Redis"; exit 0
