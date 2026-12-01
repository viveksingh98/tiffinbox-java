#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 08's exercise check (bash and zsh -f). VARIANT is exercise (the broken file in exercise/),
# solution or refused (exercise/solution/, exercise/refused/); YOUR copy of TiffinBoxSecurity.java is the one in that folder.
# 1. S10.5 first: the migration folder TiffinBox will run (unit 08's after/, or the one the variant's hash-into-V8.sh writes into RUNDIR's
#    secrets/) must hold no stored password - a {bcrypt}/{noop} value or a $2a$/$2b$/$2y$ hash - or the check FAILS by name, nothing started.
# 2. Compiles your TiffinBoxSecurity.java against the jar in JARDIR (unit 08's tree) into RUNDIR/classes, first on the class path (it
#    shadows the jar's class; never in the jar), starts TiffinBox on 127.0.0.1:PORT under env -i with Asha's and Ravi's passwords
#    generated into the config tree (600 files, handed to curl on standard input), and asks GET /revenue as Asha (Basic).
# PASS only when the folder holds no hash AND javac exits 0 AND Asha gets 200. SIGTERM stop; the run's secrets deleted.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi")
MIG="$HERE/../after/tiffinbox-core/src/main/resources/db/migration"
if [ -f "$VD/hash-into-V8.sh" ]; then sh "$VD/hash-into-V8.sh" "$MIG" "$R/secrets/migration" || { echo "FAIL: hash-into-V8.sh"; exit 2; }; MIG="$R/secrets/migration"; fi
n=$(cat "$MIG"/*.sql | grep -cE '\{(bcrypt|noop)\}[^<"'"'"' ]|\$2[aby]\$[0-9][0-9]\$')
echo "the migration folder ($(ls "$MIG" | wc -l | tr -d ' ') files, last $(ls "$MIG" | sort -V | tail -1)): stored-password lines $n"
if [ "$n" != 0 ]; then fl=$(for f in "$MIG"/*.sql; do grep -qE '\{(bcrypt|noop)\}|\$2[aby]\$' "$f" && basename "$f"; done | paste -sd, -); rm -rf "$R/secrets"; echo "FAIL: a stored password in the migration folder ($n line(s) in $fl) - a hash committed is a password committed (S10.5); give Asha hers from the config tree at start"; exit 1; fi
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxSecurity.java" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $V/TiffinBoxSecurity.java: exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s)"
if [ "$jrc" != 0 ]; then grep -A3 ' error: ' "$R/javac.log" | sed -E 's#^.*/(TiffinBoxSecurity\.java)#\1#; s/^/   /' | head -4; rm -rf "$R/secrets"; echo "FAIL: TiffinBoxSecurity.java does not compile"; exit 1; fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
# Boot logs Started before the ApplicationRunners run (the solution's runner stores the hash): wait for readiness, set after them
i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
a=$(printf 'user = "Asha:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/asha")" | /usr/bin/curl -q -sS -K - -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/revenue")
r=$(printf 'user = "Ravi:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/ravi")" | /usr/bin/curl -q -sS -K - -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/revenue")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   Asha GET /revenue -> $a · Ravi GET /revenue -> $r · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ "$a" != 200 ]; then echo "FAIL: Asha GET /revenue -> $a - her row has no hash, and nothing stores one at start"; exit 1; fi
echo "PASS: no hash in the migration folder, javac exit 0, Asha signed in from the table (200) - her password came from the config tree at start"; exit 0
