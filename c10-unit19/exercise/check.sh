#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT REDISPORT - unit 19's exercise check (bash and zsh -f), BEHAVIOURAL. JARDIR = after/'s extracted jar
# (receipts.sh builds .harness/x/after); VARIANT is exercise (exercise/, as shipped), solution or refused (exercise/solution/, exercise/refused/);
# REDISPORT = a Redis on 127.0.0.1 (the receipts start c10u19-redis on 21582 and empty it before each check).
# 1. Starts TiffinBox on 127.0.0.1:PORT under env -i, the profile redis-session, Redis by URL, with that folder's exercise19.yaml as an
#    additional config location (its spring.session.data.redis.repository-type is the learner's answer). Passwords and keys generated into
#    the run's config tree (600 files); nothing is ever printed but counts, statuses and the route's own words.
# 2. Signs Ravi in twice (two cookie jars: ravi1, ravi2), asks both while warm, then sends the folder's act (the file "act") from ravi1 with
#    ravi1's CSRF token, then asks ravi1's and ravi2's cookies again (GET /v3/api-docs: signed in 200, no session 401).
# PASS only when the act answers 200 AND ravi1 AND ravi2 are refused (401) afterwards. FAIL on a 409 (no indexed store), and FAIL when
# ravi2's old cookie still answers 200 (the act ended only the session it was sent with - POST /logout alone).
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; RP=$5; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl; ACT=$(cat "$VD/act")
echo "$V: exercise19.yaml repository-type: $(sed -n 's/^ *repository-type: *//p' "$VD/exercise19.yaml") · act: $ACT"
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi"; openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
cp "$VD/exercise19.yaml" "$R/exercise19.yaml"
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    --spring.profiles.active=redis-session --spring.data.redis.url="redis://127.0.0.1:$RP" \
    --spring.config.additional-location="file:$R/exercise19.yaml" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 1; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
B=http://127.0.0.1:$PORT
token() { $C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$1" -b "$1" -o "$R/secrets/page" "$B$2"; sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$R/secrets/page" | head -1; rm -f "$R/secrets/page"; }
signin() { J=$R/secrets/$1; T=$(token "$J" /login)
  (umask 077; printf 'username=Ravi&_csrf=%s&password=' "$T" > "$R/secrets/form"; tr -d '\n' < "$R/secrets/tiffinbox/users/ravi" >> "$R/secrets/form")
  $C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' --data-binary @"$R/secrets/form" "$B/login" | sed -E 's#http://127\.0\.0\.1:[0-9]+#<host>#'; rm -f "$R/secrets/form"; }
ask() { $C -q -sS --http1.1 --max-time 15 -b "$R/secrets/$1" -o /dev/null -w '%{http_code}' "$B/v3/api-docs"; }
S1=$(signin ravi1); S2=$(signin ravi2)
W1=$(ask ravi1); W2=$(ask ravi2)
T=$(token "$R/secrets/ravi1" /logout); (umask 077; printf '_csrf=%s' "$T" > "$R/secrets/act")
case "$ACT" in
  "POST /account/sessions/end-all") U=/account/sessions/end-all;;
  "POST /logout") U=/logout;;
  *) kill -TERM "$P"; echo "FAIL: act '$ACT' (POST /account/sessions/end-all or POST /logout)"; exit 2;;
esac
AS=$($C -q -sS --http1.1 --max-time 15 -b "$R/secrets/ravi1" -c "$R/secrets/ravi1" -o "$R/body" -w '%{http_code}' --data-binary @"$R/secrets/act" "$B$U")
AB=$(tr -d '\n' < "$R/body" | cut -c1-80)
A1=$(ask ravi1); A2=$(ask ravi2)
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   sign-ins: ravi1 $S1 · ravi2 $S2 · warm: ravi1 $W1 ravi2 $W2 · $ACT: $AS '$AB' · after: ravi1 $A1 · ravi2 $A2 · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets" "$R/body"
if [ "$AS" = 409 ]; then echo "FAIL: the end-all answered 409 - this run's session repository is not indexed by principal name"; exit 1; fi
if [ "$A2" = 200 ]; then echo "FAIL: ravi2's old cookie still answers 200 - only the session the request was sent with ended"; exit 1; fi
if [ "$AS" != 200 ] || [ "$A1" != 401 ] || [ "$A2" != 401 ] || [ "$W1" != 200 ] || [ "$W2" != 200 ]; then echo "FAIL: act $AS, ravi1 $W1 -> $A1, ravi2 $W2 -> $A2"; exit 1; fi
echo "PASS: one POST ended both of Ravi's sessions (ravi1 and ravi2 refused, 401)"; exit 0
