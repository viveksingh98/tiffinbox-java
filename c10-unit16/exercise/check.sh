#!/bin/sh
# check.sh COPYDIR PORT RUNDIR VARIANT - unit 16's exercise check (bash and zsh -f). COPYDIR = the labelled copy's extracted jar (receipts.sh builds
# .harness/x/copy); VARIANT is exercise (exercise/Exercise16.java, as shipped), solution or refused (exercise/solution/, exercise/refused/).
# 1. Compiles that folder's Exercise16.java against the copy (javac) and starts the copy on 127.0.0.1:PORT under env -i with the attack's OTHER
#    three relaxings (session id in the address only, URL rewriting on, the firewall's ';' rule relaxed) - the session-fixation setting is
#    YOUR Exercise16.java's. Passwords and keys generated into the run's config tree (600 files); nothing is ever printed but md5 prefixes.
# 2. Runs the attack's five requests (curl plays both people): the attacker asks /dashboard with no cookie and takes the id the redirect hands
#    him; the victim (her own cookie jar) opens the sign-in page on his id and signs in as Asha on it; she asks /copy16/whoami (the address
#    her sign-in's redirect gives her); the attacker asks /copy16/whoami on HIS id.
# PASS only when Asha's own whoami answers 200 principal=Asha (the sign-in still works) AND the attacker's answers anything but principal=Asha.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl
echo "$V: Exercise16.java's session settings: $(grep -oE 'sessionFixation\([^;]*\)|maximumSessions\([0-9]+\)|s -> \{ \}' "$VD/Exercise16.java" | tr '\n' ' ')"
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi"; openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/Exercise16.java" > "$R/javac.log" 2>&1 || { rm -rf "$R/secrets"; echo "FAIL: Exercise16.java does not compile"; exit 1; }
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    --server.servlet.session.tracking-modes=url --copy16.url-rewriting=true --copy16.allow-semicolon=true > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: the copy exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
B=http://127.0.0.1:$PORT; VJ=$R/secrets/victim.jar
(umask 077; : > "$VJ")
# 1 the attacker: /dashboard with no cookie; the id the redirect hands him
L1=$($C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -o /dev/null -w '%{redirect_url}' "$B/dashboard")
ATT=$(printf '%s' "$L1" | grep -oE ';jsessionid=[0-9A-F]+' | head -1 | cut -d= -f2)
if [ -z "$ATT" ]; then kill -TERM "$P"; wait "$P" 2>/dev/null; rm -rf "$R/secrets"; echo "   the redirect handed the attacker no id"; echo "PASS: no session id was handed out"; exit 0; fi
(umask 077; printf '%s\n' "$ATT" > "$R/secrets/attacker-id")
# 2-3 the victim opens the sign-in page on his id and signs in as Asha
$C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$VJ" -b "$VJ" -o "$R/secrets/page" "$B/login;jsessionid=$ATT"
TOK=$(sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$R/secrets/page" | head -1)
(umask 077; printf 'username=Asha&_csrf=%s&password=' "$TOK" > "$R/secrets/form"; tr -d '\n' < "$R/secrets/tiffinbox/users/asha" >> "$R/secrets/form")
L3=$($C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$VJ" -b "$VJ" -o /dev/null -w '%{http_code} %{redirect_url}' --data-binary @"$R/secrets/form" "$B/login;jsessionid=$ATT")
NEW=$(printf '%s' "$L3" | grep -oE ';jsessionid=[0-9A-F]+' | head -1 | cut -d= -f2)
# 4 her own whoami: the address her redirect gives her (url mode carries the id there), with her jar
if [ -n "$NEW" ]; then VW=$($C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$VJ" -b "$VJ" "$B/copy16/whoami;jsessionid=$NEW"); else VW=$($C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -c "$VJ" -b "$VJ" "$B/copy16/whoami"); fi
VP=$(printf '%s' "$VW" | grep -oE 'principal=[A-Za-z]+' | head -1)
# 5 the attacker uses his id
AW=$($C -q -sS --http1.1 --max-time 15 -H 'Accept: text/html' -o "$R/secrets/aw" -w '%{http_code}' "$B/copy16/whoami;jsessionid=$ATT")
AP=$(grep -oE 'principal=[A-Za-z]+' "$R/secrets/aw" | head -1)
SAME=no; [ "$NEW" = "$ATT" ] && SAME=yes
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   attacker's id handed by the redirect: yes · her sign-in: $(printf '%s' "$L3" | cut -d' ' -f1), the redirect carries his id: $SAME · her whoami: ${VP:-none} · the attacker's whoami on his id: $AW ${AP:-no principal} · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ "$VP" != principal=Asha ]; then echo "FAIL: Asha's own sign-in did not hold (her whoami: ${VP:-none}) - the fix must keep her signed in"; exit 1; fi
if [ "$AP" = principal=Asha ]; then echo "FAIL: the attacker's id still signs in as Asha (principal=Asha) - the sign-in kept the session it found"; exit 1; fi
echo "PASS: Asha signed in on a new id; the attacker's id answers $AW, no principal"; exit 0
