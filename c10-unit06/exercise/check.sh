#!/bin/sh
# check.sh JARDIR PORT RUNDIR ExerciseAsync.java - unit 06's exercise check (bash and zsh -f). Compiles YOUR ExerciseAsync.java against
# the jar in JARDIR (unit 06's tree) into RUNDIR/classes and starts that TiffinBox with it on 127.0.0.1:PORT under env -i (named by
# --spring.main.sources; never in the jar), Asha's and Ravi's passwords generated into the config tree (600 files) and handed to curl on
# standard input, never on a command line. A file jvm.flags beside your source, if present, goes on the java command line (before the
# main class). Asks GET /exercise/who as Asha three times. PASS only when javac exits 0 AND the task answers Asha 3 of 3 AND the strategy
# printed is ThreadLocalSecurityContextHolderStrategy - Spring Security's default, the one TiffinBox ships. Refuses by name the
# inheritable mode (Asha 3 of 3, but the strategy InheritableThreadLocal...). SIGTERM stop.
X=$(cd "$1" && pwd); PORT=$2; R=$3; SRC=$4
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
FL=""; [ -f "$(dirname "$SRC")/jvm.flags" ] && FL=$(head -1 "$(dirname "$SRC")/jvm.flags")
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$SRC" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $(basename "$(dirname "$SRC")")/$(basename "$SRC"): exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s) · jvm.flags: ${FL:-none}"
if [ "$jrc" != 0 ]; then grep -A3 ' error: ' "$R/javac.log" | sed -E 's#^.*/(ExerciseAsync\.java)#\1#; s/^/   /' | head -4
  rm -rf "$R/secrets"; echo "FAIL: ExerciseAsync.java does not compile"; exit 1; fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US $FL \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    --spring.main.sources=c10u06ex.ExerciseAsync > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
n=0; st=""
for k in 1 2 3; do
  b=$(printf 'user = "Asha:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/asha")" | /usr/bin/curl -q -sS -K - -w ' %{http_code}' "http://127.0.0.1:$PORT/exercise/who")
  echo "   Asha GET /exercise/who #$k -> $b"
  case "$b" in *'"task":"Asha"'*' 200') n=$((n+1));; esac
  st=$(echo "$b" | sed -nE 's/.*"strategy":"([^"]*)".*/\1/p')
done
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "the task answered Asha: $n of 3 · strategy: $st · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
case "$st" in *InheritableThreadLocal*) echo "FAIL: the strategy is $st - the inheritable mode (MODE_INHERITABLETHREADLOCAL) copies the context into every new thread, a pooled one too; wrap the executor instead"; exit 1;; esac
if [ "$n" != 3 ]; then echo "FAIL: the task answered Asha $n of 3 - the @Async task does not see the caller's context"; exit 1; fi
if [ "$st" != org.springframework.security.core.context.ThreadLocalSecurityContextHolderStrategy ]; then echo "FAIL: strategy $st (Spring Security's default expected)"; exit 1; fi
echo "PASS: javac exit 0, the task answered Asha 3 of 3, strategy ThreadLocalSecurityContextHolderStrategy - the executor carries the context"; exit 0
