#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 12's exercise check (bash and zsh -f). VARIANT is exercise (the broken file in exercise/),
# solution, refused/no-entry-point or refused/global; YOUR copy of TiffinBoxSecurity.java is the one in that folder.
# 1. Compiles your file against the jar in JARDIR (unit 12's tree) into RUNDIR/classes, first on the class path (it shadows the jar's
#    class; never in the jar).
# 2. Starts TiffinBox on 127.0.0.1:PORT under env -i with the shutdown token, Asha's and Ravi's passwords and the remember-me key
#    generated into the config tree and Asha enrolled by the anchor's own `java scripts/TotpCode.java --new` (600 files); waits for
#    readiness.
# 3. Asha signs in through the form with her password (the password and the CSRF token from 600 files); then, with that ONE session,
#    GET /actuator/prometheus and GET /revenue.
# PASS only when javac exits 0 AND the Actuator answers 302 with factor.type=totp in Location (200 and 403 fail) AND /revenue answers
# 200 (the global annotation fails here). SIGTERM stops; the run's secrets and jars deleted. A password, a code or a cookie is never printed.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused/no-entry-point|refused/global) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution, refused/no-entry-point or refused/global)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl; TOTPJ=$HERE/../after/scripts/TotpCode.java
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/secrets/tiffinbox/totp" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users" "$R/secrets/tiffinbox/totp"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; for u in asha ravi; do openssl rand -hex 16 > "$R/secrets/tiffinbox/users/$u"; done
 openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key"; cd "$R" && "$JAVA_HOME/bin/java" "$TOTPJ" --new secrets/tiffinbox/totp/asha > /dev/null)
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxSecurity.java" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $V/TiffinBoxSecurity.java: exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s) · Asha enrolled by scripts/TotpCode.java --new: $([ -s "$R/secrets/tiffinbox/totp/asha" ] && echo yes || echo no) (mode $(stat -f %Lp "$R/secrets/tiffinbox/totp/asha"))"
if [ "$jrc" != 0 ]; then rm -rf "$R/secrets"; echo "FAIL: your file does not compile"; exit 1; fi
B=http://127.0.0.1:$PORT
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!; i=0
while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "$B/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
J="$R/secrets/jar"; (umask 077; : > "$J")
$C -q -sS --max-time 10 -c "$J" -b "$J" -o "$R/secrets/page.html" "$B/login"
python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1) if m else '')" "$R/secrets/page.html" "$R/secrets/csrf"
(umask 077; tr -d '\n' < "$R/secrets/tiffinbox/users/asha" > "$R/secrets/pwform")
s=$($C -q -sS --max-time 10 -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' --data-urlencode username=Asha --data-urlencode "password@$R/secrets/pwform" --data-urlencode "_csrf@$R/secrets/csrf" "$B/login")
a=$($C -q -sS --max-time 10 -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' "$B/actuator/prometheus")
r=$($C -q -sS --max-time 10 -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' "$B/revenue")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; RC=$?
echo "   Asha's password sign-in (the form) -> $s · then, the same session: GET /actuator/prometheus -> $a · GET /revenue -> $r · stopped by SIGTERM (exit $RC)" | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/g; s/ +·/ ·/g'
rm -rf "$R/secrets"
case "$s" in *"$B/") ;; *) echo "FAIL: Asha's password sign-in did not land on /"; exit 1;; esac
case "$a" in 200*) echo "FAIL: the Actuator opened with the password alone - it does not ask for the second factor"; exit 1;; 403*) echo "FAIL: the Actuator answered 403 - the factor is required but nothing sends her to the code page (the entry point line is missing)"; exit 1;; 302*factor.type=totp*) ;; *) echo "FAIL: the Actuator did not send her to the code page"; exit 1;; esac
case "$r" in "200 "*|200) ;; *) echo "FAIL: /revenue no longer answers 200 to her password session - the second factor is asked for everywhere (a global requirement), not only by the Actuator"; exit 1;; esac
echo "PASS: javac exit 0, the password alone is sent to the code page by the Actuator (302, factor.type=totp), /revenue stays 200"; exit 0
