#!/bin/sh
# check.sh JARDIR PORT RUNDIR TiffinBoxSecurity.java - unit 05's exercise check (bash and zsh -f). Compiles YOUR TiffinBoxSecurity.java
# against the jar in JARDIR (unit 04's tree) into RUNDIR/classes, which go FIRST on the class path, so your class replaces the jar's own.
# Starts that TiffinBox on 127.0.0.1:PORT under env -i, Asha's and Ravi's passwords generated into the config tree (600 files) and handed
# to curl on standard input, never on a command line. Asks GET /revenue as Ravi (CUSTOMER) and as Asha (OWNER). PASS only when javac
# exits 0 AND Ravi gets 403 AND Asha gets 200 - the route for the owner only. Refuses by name the chain that lets Ravi in. SIGTERM stop.
X=$(cd "$1" && pwd); PORT=$2; R=$3; CH=$4
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$CH" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $(basename "$(dirname "$CH")")/$(basename "$CH"): exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s)"
if [ "$jrc" != 0 ]; then grep -A3 ' error: ' "$R/javac.log" | sed -E 's#^.*/(TiffinBoxSecurity\.java)#\1#; s/^/   /' | head -4
  rm -rf "$R/secrets"; echo "FAIL: TiffinBoxSecurity.java does not compile"; exit 1; fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
yours=$([ -f "$R/classes/com/tiffinbox/web/TiffinBoxSecurity.class" ] && echo yes || echo no)
ra=$(printf 'user = "Ravi:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/ravi")" | /usr/bin/curl -q -sS -K - -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/revenue")
as=$(printf 'user = "Asha:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/asha")" | /usr/bin/curl -q -sS -K - -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/revenue")
an=$(/usr/bin/curl -q -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/revenue")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "your class first on the class path: $yours · Ravi GET /revenue -> $ra · Asha GET /revenue -> $as · anonymous -> $an · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ "$ra" = 200 ] && [ "$an" != 401 ]; then echo "FAIL: Ravi 200 and anonymous $an - the route is open to everyone (permitAll); the rule is: the owner only"; exit 1; fi
if [ "$ra" = 200 ]; then echo "FAIL: Ravi 200 - anyone signed in reads revenue (authenticated); the rule is: the owner only"; exit 1; fi
if [ "$ra" != 403 ]; then echo "FAIL: Ravi $ra (403 expected)"; exit 1; fi
if [ "$as" != 200 ]; then echo "FAIL: Asha $as (200 expected) - the owner must still read revenue"; exit 1; fi
echo "PASS: javac exit 0, Ravi 403, Asha 200 - /revenue for the owner only"; exit 0
