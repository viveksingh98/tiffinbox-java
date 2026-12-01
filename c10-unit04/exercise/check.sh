#!/bin/sh
# check.sh JARDIR PORT RUNDIR CHAIN.java - unit 04's exercise check (bash and zsh -f). Compiles CHAIN.java (package c10ex, class
# ExerciseChain) against the jar in JARDIR - unit 02's tree, which declares no chain of its own; then starts that TiffinBox on
# 127.0.0.1:PORT under env -i with the chain beside it (--spring.main.sources), a generated shutdown token in a 600 config-tree file, and
# reads Boot's generated password off its own log line into RUNDIR/generated (600). It asks GET /customers twice: anonymously, and signed in
# as Boot's user (the password handed to curl on standard input). PASS only when javac exits 0 AND the anonymous request answers 401 AND the
# signed-in one 200 - the rule "anyone signed in", decided by the chain you wrote. Stops TiffinBox by SIGTERM.
X=$(cd "$1" && pwd); PORT=$2; R=$3; CH=$4
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$CH" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $(basename "$(dirname "$CH")")/$(basename "$CH"): exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s)"
if [ "$jrc" != 0 ]; then
  grep -A3 ' error: ' "$R/javac.log" | sed -E 's#^.*/(ExerciseChain\.java)#\1#; s/^/   /' | head -4
  rm -rf "$R/secrets"; echo "FAIL: the chain does not compile on the pin (Spring Security 7.1.3)"; exit 1; fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    --spring.main.sources=c10ex.ExerciseChain > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
python3 -I -c "import re,sys,os;m=re.search(r'Using generated security password: (\S+)',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1)+'\n')" "$R/jvm.log" "$R/generated"
an=$(/usr/bin/curl -q -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/customers")
si=$(printf 'user = "user:%s"\n' "$(head -1 "$R/generated")" | /usr/bin/curl -q -sS -K - -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/customers")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "anonymous GET /customers -> $an · signed in (Boot's user) GET /customers -> $si · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets" "$R/generated"
if [ "$an" = 200 ] && [ "$si" = 200 ]; then echo "FAIL: anonymous 200 - the chain lets everyone in (permitAll); the rule is: anyone signed in"; exit 1; fi
if [ "$an" != 401 ]; then echo "FAIL: anonymous $an (401 expected)"; exit 1; fi
if [ "$si" != 200 ]; then echo "FAIL: signed in $si (200 expected)"; exit 1; fi
echo "PASS: javac exit 0, anonymous 401, signed in 200 - authorizeHttpRequests, anyone signed in"; exit 0
