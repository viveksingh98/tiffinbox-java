#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 11's exercise check (bash and zsh -f). VARIANT is exercise (the broken files in exercise/),
# solution or refused (exercise/solution/, exercise/refused/); YOUR copies of TiffinBoxCodes.java and TiffinBoxSecurity.java are the ones
# in that folder.
# 1. Compiles your two files and the receipts' receipt-only route (../harness/src/com/tiffinbox/web/ReceiptOutbox.java - OWNER only,
#    profile "receipt", never in the jar) against the jar in JARDIR (unit 11's tree) into RUNDIR/classes, first on the class path (they
#    shadow the jar's classes; never in the jar).
# 2. Starts TiffinBox on 127.0.0.1:PORT under env -i on an H2 FILE database in RUNDIR (a run flag) with the shutdown token, Asha's, Ravi's
#    and Gita's passwords and the remember-me key generated into the config tree (600 files); stops it; adds Gita to app_user with
#    enabled FALSE through H2's own shell (the app's own store, no password); starts it again with the profile "receipt" (the runner
#    stores Gita's first hash from her file) and waits for readiness.
# 3. Asha signs in through the form with her password (the password and the CSRF token from 600 files). Gita asks for a code
#    (POST /ott/generate); Asha (the OWNER) reads it through the receipt-only route straight into a 600 file - never printed; it is
#    submitted (POST /login/ott) in a fresh session.
# PASS only when javac exits 0 AND Asha's password sign-in lands on / AND Gita's code is refused (/login?error). SIGTERM stops; the
# run's secrets, codes, jars and database deleted. A code, a password or a cookie is never printed.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes" "$R/db"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; for u in asha ravi gita; do openssl rand -hex 16 > "$R/secrets/tiffinbox/users/$u"; done
 openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxCodes.java" "$VD/TiffinBoxSecurity.java" \
    "$HERE/../harness/src/com/tiffinbox/web/ReceiptOutbox.java" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $V/TiffinBoxCodes.java $V/TiffinBoxSecurity.java + the receipt-only route: exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s)"
if [ "$jrc" != 0 ]; then rm -rf "$R/secrets"; echo "FAIL: your files do not compile"; exit 1; fi
B=http://127.0.0.1:$PORT; P=""
start() { ( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    "--tiffinbox.jdbc-url=jdbc:h2:file:./db/tb;DB_CLOSE_DELAY=-1" "$@" > "$R/jvm.log" 2>&1 ) &
  P=$!; i=0
  while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets" "$R/db"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
  # Boot logs Started before the ApplicationRunners run (unit 08's runner stores the first hashes): wait for readiness, set after them
  i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "$B/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done; }
stop() { kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; RC=$?; }
csrf() { $C -q -sS --max-time 10 -c "$1" -b "$1" -o "$R/secrets/page.html" "$B$2"
  python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+(m.group(1) if m else '')+'\n')" "$R/secrets/page.html" "$R/secrets/csrf"; }
(umask 077; : > "$R/secrets/j1"; : > "$R/secrets/j2"; : > "$R/secrets/j3")
start; stop; rc1=$RC
H2=$(ls "$X"/lib/h2-[0-9]*.jar)
ins=$(cd "$R/db" && "$JAVA_HOME/bin/java" -cp "$H2" org.h2.tools.Shell -url 'jdbc:h2:file:./tb' -user '' -password '' -sql "INSERT INTO app_user (username, enabled, authority) VALUES ('Gita', FALSE, 'CUSTOMER')" 2>&1 | tr -d '\r' | sed -E 's/, [0-9]+ ms\)/)/' | head -1)
echo "   start 1 (Flyway makes the tables) stopped by SIGTERM (exit $rc1) · H2's shell: INSERT Gita, enabled FALSE -> $ins"
start --spring.profiles.active=receipt
csrf "$R/secrets/j1" /login; (umask 077; tr -d '\n' < "$R/secrets/tiffinbox/users/asha" > "$R/secrets/pwform")
a=$($C -q -sS --max-time 10 -c "$R/secrets/j1" -b "$R/secrets/j1" -o /dev/null -w '%{http_code} %{redirect_url}' -H @"$R/secrets/csrf" --data-urlencode username=Asha --data-urlencode "password@$R/secrets/pwform" "$B/login")
csrf "$R/secrets/j2" /login
g=$($C -q -sS --max-time 10 -c "$R/secrets/j2" -b "$R/secrets/j2" -o /dev/null -w '%{http_code}' -H @"$R/secrets/csrf" --data-urlencode username=Gita "$B/ott/generate")
(umask 077; printf 'user = "Asha:%s"\n' "$(head -1 "$R/secrets/tiffinbox/users/asha")" > "$R/secrets/asha.curl")
r=$($C -q -sS --max-time 10 -K "$R/secrets/asha.curl" -o "$R/secrets/code" -w '%{http_code}' "$B/receipt/outbox/Gita")
shape="no code"; [ "$r" = 200 ] && shape=$(python3 -I -c "import re,sys;c=open(sys.argv[1]).read();print(len(c),'characters, UUID shape:',bool(re.fullmatch(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',c)))" "$R/secrets/code")
s="(not submitted: no code read)"
if [ "$r" = 200 ]; then csrf "$R/secrets/j3" /login/ott
  s=$($C -q -sS --max-time 10 -c "$R/secrets/j3" -b "$R/secrets/j3" -o /dev/null -w '%{http_code} %{redirect_url}' -H @"$R/secrets/csrf" --data-urlencode "token@$R/secrets/code" "$B/login/ott"); fi
stop; rc2=$RC
echo "   Asha's password sign-in (the form) -> $a · Gita asks for a code -> $g · the OWNER reads it through the receipt-only route -> $r ($shape) · Gita's code submitted -> $s · stopped by SIGTERM (exit $rc2)" | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/g'
rm -rf "$R/secrets" "$R/db"
case "$a" in *"$B/") ;; *) echo "FAIL: password sign-in no longer works - Asha's form sign-in did not land on / (a provider registered as a @Bean switches the UserDetailsService off: no password provider is left)"; exit 1;; esac
case "$s" in *"/login?error") ;; *) echo "FAIL: the disabled user Gita signed in with her code - the provider does not check the account's status"; exit 1;; esac
echo "PASS: javac exit 0, Asha's password sign-in works, the disabled user Gita's code refused (/login?error)"; exit 0
