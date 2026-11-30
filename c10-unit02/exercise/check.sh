#!/bin/sh
# check.sh JARDIR PORT STOPSCRIPT RUNDIR - the exercise's check (bash and zsh -f). Starts TiffinBox on 127.0.0.1:PORT under env -i with a
# generated shutdown token (a 600 config-tree file) and reads Boot's generated password into RUNDIR/generated (600); runs
# STOPSCRIPT PORT PID TOKENFILE RUNDIR; PASS only when the JVM is gone with exit 143 AND both graceful lines are in its log.
X=$1; PORT=$2; STOP=$3; R=$4
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
python3 -I -c "import re,sys,os;m=re.search(r'Using generated security password: (\S+)',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1)+'\n')" "$R/jvm.log" "$R/generated"
echo "TiffinBox up on $PORT; running $(basename "$(dirname "$STOP")")/$(basename "$STOP")"
sh "$STOP" "$PORT" "$P" "$R/secrets/tiffinbox/shutdown-token" "$R"
i=0; while kill -0 "$P" 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done
if kill -0 "$P" 2>/dev/null; then
  echo "FAIL: TiffinBox is still running after the stop (200 polls of 0.05 s) - the check stops it by SIGTERM"
  kill -TERM "$P"; wait "$P" 2>/dev/null; exit 1; fi
wait "$P" 2>/dev/null; rc=$?
c=$(grep -c 'Commencing graceful shutdown' "$R/jvm.log"); g=$(grep -c 'Graceful shutdown complete' "$R/jvm.log")
echo "the JVM is gone: exit $rc · 'Commencing graceful shutdown' $c · 'Graceful shutdown complete' $g"
if [ "$rc" = 137 ]; then echo "FAIL: SIGKILL (exit 137) - no graceful shutdown: the JVM was killed, not stopped"; exit 1; fi
if [ "$rc" = 143 ] && [ "$c" = 1 ] && [ "$g" = 1 ]; then echo "PASS: stopped by SIGTERM, Boot's graceful shutdown logged"; exit 0; fi
echo "FAIL: exit $rc with $c / $g graceful lines - not Boot's graceful shutdown"; exit 1
