#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 13's exercise check (bash and zsh -f). VARIANT is exercise (the broken file in exercise/),
# solution or refused/ip-allowed-origin; YOUR copy of TiffinBoxSecurity.java is the one in that folder.
# 1. Compiles your file against the jar in JARDIR (unit 13's tree) into RUNDIR/classes, first on the class path (it shadows the jar's
#    class; never in the jar).
# 2. Starts TiffinBox on PORT under env -i with the shutdown token, Asha's and Ravi's passwords and the remember-me key generated into
#    the config tree (600 files), Asha enrolled by the anchor's scripts/TotpCode.java --new, and the passkey origin
#    --tiffinbox.webauthn.origin=http://localhost:PORT; waits for readiness.
# 3. A sealed headless Chrome (a profile of its own under RUNDIR, dead proxy, resolver map with EXCLUDE 127.0.0.1 and localhost) with
#    DevTools' VIRTUAL AUTHENTICATOR - a test device - signs Asha in with her password and tries to register a passkey on Spring
#    Security's default page, first at http://127.0.0.1:PORT, then at http://localhost:PORT (harness/cdp13.mjs register).
# PASS only when javac exits 0 AND the authenticator ends up holding a credential whose relying party is localhost. The browser decides
# the relying party: an IP address is refused by Chrome itself ("This is an invalid domain") when the page asks it to create the
# credential - nothing is sent back to the server to register, whatever the server's allowedOrigins say. SIGTERM stops; the run's secrets, credentials and Chrome's profile deleted. Nothing secret is printed.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd); CDPORT=${CDPORT:-21527}
case "$V" in exercise) VD=$HERE;; solution|refused/ip-allowed-origin) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused/ip-allowed-origin)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl; TOTPJ=$HERE/../after/scripts/TotpCode.java; CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
[ -x "$CH" ] && node --version > /dev/null 2>&1 || { echo "FAIL: Chrome or node absent - this check needs a browser"; exit 2; }
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/secrets/tiffinbox/totp" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users" "$R/secrets/tiffinbox/totp"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; for u in asha ravi; do openssl rand -hex 16 > "$R/secrets/tiffinbox/users/$u"; done
 openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key"; cd "$R" && "$JAVA_HOME/bin/java" "$TOTPJ" --new secrets/tiffinbox/totp/asha > /dev/null)
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxSecurity.java" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $V/TiffinBoxSecurity.java: exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s) · the relying party in your file: $(grep -oE 'rpId\("[^"]*"\)' "$VD/TiffinBoxSecurity.java") · allowedOrigins: $(grep -oE 'allowedOrigins\([^;]*\)\);' "$VD/TiffinBoxSecurity.java" | sed 's/));$/)/')"
if [ "$jrc" != 0 ]; then rm -rf "$R/secrets"; echo "FAIL: your file does not compile"; exit 1; fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" --tiffinbox.webauthn.origin="http://localhost:$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!; i=0
while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
mkdir -p "$R/secrets/chrome"; chmod 700 "$R/secrets/chrome"
"$CH" --headless=new --user-data-dir="$R/secrets/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port="$CDPORT" about:blank > "$R/chrome.out" 2>&1 &
CP=$!
node "$HERE/../harness/cdp13.mjs" register "$CDPORT" "$R/secrets/tiffinbox/users/asha" "$R/secrets/run-values" "http://127.0.0.1:$PORT" "http://localhost:$PORT" > "$R/cdp.out" 2>&1; nrc=$?
i=0; while kill -0 "$CP" 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill "$CP" 2>/dev/null; wait "$CP" 2>/dev/null
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; RC=$?
grep -E '^\[(127\.0\.0\.1|localhost)\]' "$R/cdp.out" | sed -E 's/^/   /'
echo "   the browser walk exit $nrc · TiffinBox stopped by SIGTERM (exit $RC)"
rm -rf "$R/secrets"
if [ "$nrc" = 0 ]; then echo "PASS: javac exit 0, Asha registered a passkey whose relying party is the NAME localhost (at http://localhost)"; exit 0; fi
if grep -q 'rpId("127\.0\.0\.1")' "$VD/TiffinBoxSecurity.java"; then
  if grep -q 'allowedOrigins([^;]*127\.0\.0\.1' "$VD/TiffinBoxSecurity.java"; then echo "FAIL: the relying party is still an IP address - allowing its origin on the server changes nothing: the browser refuses to make a credential for an IP relying party ('invalid domain')"; exit 1; fi
  echo "FAIL: the relying party is an IP address - the browser refuses it ('invalid domain'); a relying party is a name"; exit 1; fi
echo "FAIL: no passkey was registered for the relying party localhost"; exit 1
