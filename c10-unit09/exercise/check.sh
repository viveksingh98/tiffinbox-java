#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 09's exercise check (bash and zsh -f). VARIANT is exercise (the broken file in exercise/),
# solution or refused (exercise/solution/, exercise/refused/); YOUR copy of TiffinBoxSecurity.java is the one in that folder.
# 1. S10.5 first: your TiffinBoxSecurity.java must not give remember-me a literal key (.key("...")) - or the check FAILS by name,
#    nothing started. The key belongs in the config tree (secrets/tiffinbox/remember-me-key), generated, never committed.
# 2. Compiles your file against the jar in JARDIR (unit 09's tree) into RUNDIR/classes, first on the class path (it shadows the jar's
#    class; never in the jar), starts TiffinBox on 127.0.0.1:PORT under env -i with the shutdown token, Asha's and Ravi's passwords and
#    the remember-me key generated into the config tree (600 files), waits for readiness, signs Asha in through the form with
#    remember-me ticked (the password and the CSRF token from 600 files), then asks GET /revenue with ONLY the remember-me cookie.
# PASS only when no literal key AND javac exits 0 AND the sign-in set a remember-me cookie AND that cookie alone gets 200. SIGTERM stop;
# the run's secrets (jars included) deleted. A cookie value is never printed.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl
n=$(grep -cE '\.key\( *"[^"]*" *\)' "$VD/TiffinBoxSecurity.java")
echo "TiffinBoxSecurity.java: lines giving remember-me a literal key $n"
if [ "$n" != 0 ]; then echo "FAIL: a literal remember-me key in the source ($n line(s): .key(\"...\")) - a key committed signs anyone's cookie (S10.5); read it from the config tree"; exit 1; fi
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi"; openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key"; : > "$R/secrets/jar")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxSecurity.java" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $V/TiffinBoxSecurity.java: exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s)"
if [ "$jrc" != 0 ]; then rm -rf "$R/secrets"; echo "FAIL: TiffinBoxSecurity.java does not compile"; exit 1; fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
# Boot logs Started before the ApplicationRunners run (unit 08's runner stores Asha's first hash): wait for readiness, set after them
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
B=http://127.0.0.1:$PORT; J=$R/secrets/jar
$C -q -sS --max-time 10 -c "$J" -b "$J" -o "$R/secrets/login.html" "$B/login"
python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+(m.group(1) if m else '')+'\n')" "$R/secrets/login.html" "$R/secrets/csrf"
(umask 077; tr -d '\n' < "$R/secrets/tiffinbox/users/asha" > "$R/secrets/pwform")
s=$($C -q -sS --max-time 10 -c "$J" -b "$J" -o /dev/null -w '%{http_code}' -H @"$R/secrets/csrf" --data-urlencode username=Asha --data-urlencode "password@$R/secrets/pwform" --data-urlencode remember-me=on "$B/login")
(umask 077; grep '	remember-me	' "$J" > "$R/secrets/rm")
rmc=$(grep -c '	remember-me	' "$R/secrets/rm")
a=$($C -q -sS --max-time 10 -b "$R/secrets/rm" -o /dev/null -w '%{http_code}' "$B/revenue")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   POST /login as Asha, the box ticked -> $s · remember-me cookies set $rmc · that cookie alone GET /revenue -> $a · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ "$rmc" = 0 ]; then echo "FAIL: no remember-me cookie after a sign-in with remember-me ticked - the chain has no rememberMe(...)"; exit 1; fi
if [ "$a" != 200 ]; then echo "FAIL: the remember-me cookie alone GET /revenue -> $a"; exit 1; fi
echo "PASS: no literal key, javac exit 0, the cookie alone signed Asha in (200) - its key came from the config tree"; exit 0
