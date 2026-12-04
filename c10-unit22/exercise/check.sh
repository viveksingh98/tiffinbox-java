# c10-unit22/exercise/check.sh — the exercise's BEHAVIOURAL check (runs under bash AND zsh -f; no arrays, every expansion quoted).
# usage: EX_TREE=<after/> EX_M2=<a cp -c clone of the seed> EX_WORK=<an empty scratch folder> <shell> check.sh FILE [FILE]
# Each FILE (TiffinBoxOAuth2Users.java and/or TiffinBoxSecurity.java) replaces its namesake in a cp -c copy of after/; the unit's test runs offline
# (exercise/mvn-tests.sh — the Maven line lives in a bash file): OAuth2AccountLinkTest — the provider's asha through TiffinBox's OIDC user
# service opens /dashboard (200, OWNER among her authorities), a provider user with NO app_user row (kiran) does not (403). PASS only when the
# test ran and its three methods passed; otherwise FAIL with each method's verdict read off surefire's report (a failure's expected/actual).
here="$(cd "$(dirname "$0")" && pwd)"
[ -n "${EX_TREE:-}" ] && [ -d "$EX_TREE" ] && [ -n "${EX_M2:-}" ] && [ -n "${EX_WORK:-}" ] || { echo "FAIL (EX_TREE, EX_M2, EX_WORK must be set)"; exit 2; }
[ -n "${1:-}" ] || { echo "FAIL (no file given)"; exit 2; }
rm -rf "$EX_WORK"; mkdir -p "$EX_WORK"; cp -c -R "$EX_TREE" "$EX_WORK/tree" || { echo "FAIL (copy)"; exit 2; }
rm -rf "$EX_WORK/tree/tiffinbox-web/target"
for f in "$@"; do
  [ -f "$f" ] || { echo "FAIL (no such file: $f)"; exit 2; }
  case "$(basename "$f")" in TiffinBoxOAuth2Users.java|TiffinBoxSecurity.java) ;; *) echo "FAIL (not a file of this exercise: $f)"; exit 2;; esac
  cp "$f" "$EX_WORK/tree/tiffinbox-web/src/main/java/com/tiffinbox/web/$(basename "$f")"
done
/bin/bash "$here/mvn-tests.sh" "$EX_WORK/tree" "$EX_M2" > "$EX_WORK/mvn.log" 2>&1
r="$EX_WORK/tree/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.OAuth2AccountLinkTest.xml"
if [ ! -f "$r" ]; then echo "FAIL ( OAuth2AccountLinkTest did not run )"; exit 1; fi
verdict="$(/usr/bin/python3 -I "$here/verdict.py" "$r")"
case "$verdict" in *FAIL*|*ERROR*) echo "FAIL ($verdict )"; exit 1;; esac
n="$(/usr/bin/grep -o 'tests="[0-9]*"' "$r" | head -1)"
[ "$n" = 'tests="3"' ] || { echo "FAIL ($verdict ; $n )"; exit 1; }
echo "PASS ($verdict )"; exit 0
