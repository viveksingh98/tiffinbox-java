#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 10's exercise check (bash and zsh -f). VARIANT is exercise (the broken post.sh in exercise/),
# solution or refused (exercise/solution/, exercise/refused/); YOUR post.sh (and a TiffinBoxSecurity.java, if you put one there) is the
# one in that folder.
# 1. S10.34 / S10.35 first: no .java or .sh file in the folder (this check.sh aside) may switch CSRF off - a csrf(...disable...) line or an ignoringRequestMatchers line FAILS
#    the check by name, nothing started. The 403 is the protection working; the fix belongs in the client.
# 2. Starts TiffinBox (the jar in JARDIR = unit 09's tree; your TiffinBoxSecurity.java, if any, compiled first on the class path) on
#    127.0.0.1:PORT under env -i with the shutdown token, Asha's and Ravi's passwords and the remember-me key generated into the config
#    tree (600 files), waits for readiness, runs YOUR post.sh (a Basic POST /customers as Asha, the customer Kiran), then asks
#    GET /api/v1/customers/Kiran as Asha.
# PASS only when no CSRF-disabling line AND post.sh's POST answers 201 AND Kiran is then stored (200). SIGTERM stop; the run's secrets
# deleted. A password or token is never printed.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl
n=$(find "$VD" -maxdepth 1 -type f \( -name '*.java' -o -name '*.sh' \) ! -name check.sh -exec cat {} + | grep -cE 'csrf\(.*(disable|ignoringRequestMatchers)|ignoringRequestMatchers')
echo "$V: lines switching CSRF off (csrf(...disable...) or ignoringRequestMatchers) $n"
if [ "$n" != 0 ]; then echo "FAIL: CSRF switched off ($n line(s)) - that removes the protection instead of sending its token (S10.34); send the CSRF client's token"; exit 1; fi
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi"; openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
if [ -f "$VD/TiffinBoxSecurity.java" ]; then
  "$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxSecurity.java" > "$R/javac.log" 2>&1 || { rm -rf "$R/secrets"; echo "FAIL: TiffinBoxSecurity.java does not compile"; exit 1; }
fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
# Boot logs Started before the ApplicationRunners run (unit 08's runner stores Asha's first hash): wait for readiness, set after them
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
B=http://127.0.0.1:$PORT
s=$(sh "$VD/post.sh" "$B" "$R/secrets")
k=$(printf 'user = "Asha:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/asha")" | $C -q -sS -K - --max-time 10 -o /dev/null -w '%{http_code}' "$B/api/v1/customers/Kiran")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   post.sh: Basic POST /customers as Asha -> $s · then GET /api/v1/customers/Kiran -> $k · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ "$s" != 201 ]; then echo "FAIL: the Basic POST answered $s - without the session's CSRF token TiffinBox refuses a write (403)"; exit 1; fi
if [ "$k" != 200 ]; then echo "FAIL: Kiran is not stored ($k)"; exit 1; fi
echo "PASS: CSRF on, the POST carried the session's token: 201, Kiran stored (200)"; exit 0
