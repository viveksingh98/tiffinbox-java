# c10-unit23/exercise/check.sh — the exercise's BEHAVIOURAL check (runs under bash AND zsh -f; no arrays, every expansion quoted).
# usage: EX_TREE=<after/> EX_M2=<a cp -c clone of the seed> EX_WORK=<an empty scratch folder> <shell> check.sh TiffinBoxSecurity.java
# The FILE replaces TiffinBoxSecurity.java in a cp -c copy of after/; the unit's test runs offline (exercise/mvn-tests.sh — the Maven line lives
# in a bash file): OidcLogoutTest — a signed-in OIDC user's POST /logout must answer 302 to the registration's end_session_endpoint carrying
# id_token_hint and post_logout_redirect_uri. PASS only when the test ran and passed; otherwise FAIL with its verdict read off surefire's report,
# and the wrong solution NAMED when the file carries it (deleteCookies("JSESSIONID") / invalidateHttpSession(true): TiffinBox's own session
# already ends on the default logout; the provider's does not, so "Sign in with" still signs Asha straight back in).
here="$(cd "$(dirname "$0")" && pwd)"
[ -n "${EX_TREE:-}" ] && [ -d "$EX_TREE" ] && [ -n "${EX_M2:-}" ] && [ -n "${EX_WORK:-}" ] || { echo "FAIL (EX_TREE, EX_M2, EX_WORK must be set)"; exit 2; }
f="${1:-}"; [ -n "$f" ] || { echo "FAIL (no file given)"; exit 2; }
[ -f "$f" ] || { echo "FAIL (no such file: $f)"; exit 2; }
[ "$(basename "$f")" = TiffinBoxSecurity.java ] || { echo "FAIL (not the file of this exercise: $f)"; exit 2; }
rm -rf "$EX_WORK"; mkdir -p "$EX_WORK"; cp -c -R "$EX_TREE" "$EX_WORK/tree" || { echo "FAIL (copy)"; exit 2; }
rm -rf "$EX_WORK/tree/tiffinbox-web/target"
cp "$f" "$EX_WORK/tree/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java"
named=""
if /usr/bin/grep -qE 'deleteCookies\("JSESSIONID"\)|invalidateHttpSession\(true\)' "$f"; then
  named=' ; REFUSED BY NAME: deleteCookies("JSESSIONID") / invalidateHttpSession(true) end only TiffinBox'"'"'s session - the provider still signs Asha back in'
fi
/bin/bash "$here/mvn-tests.sh" "$EX_WORK/tree" "$EX_M2" > "$EX_WORK/mvn.log" 2>&1
r="$EX_WORK/tree/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.OidcLogoutTest.xml"
if [ ! -f "$r" ]; then echo "FAIL ( OidcLogoutTest did not run$named )"; exit 1; fi
verdict="$(/usr/bin/python3 -I "$here/verdict.py" "$r")"
case "$verdict" in *FAIL*|*ERROR*) echo "FAIL ($verdict$named )"; exit 1;; esac
n="$(/usr/bin/grep -o 'tests="[0-9]*"' "$r" | head -1)"
[ "$n" = 'tests="1"' ] || { echo "FAIL ($verdict ; $n )"; exit 1; }
[ -n "$named" ] && { echo "FAIL ($verdict$named )"; exit 1; }
echo "PASS ($verdict )"; exit 0
