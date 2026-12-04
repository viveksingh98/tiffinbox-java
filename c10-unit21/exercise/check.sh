# c10-unit21/exercise/check.sh — the exercise's BEHAVIOURAL check (runs under bash AND zsh -f; no arrays, every expansion quoted).
# usage: EX_TREE=<after/> EX_M2=<a cp -c clone of the seed> EX_WORK=<an empty scratch folder> <shell> check.sh <the learner's TiffinBoxSecurity.java>
# The learner's file replaces TiffinBoxSecurity.java in a cp -c copy of after/; the unit's two tests run offline (exercise/mvn-tests.sh — the
# Maven line lives in a bash file): OAuth2LoginTest (the profile's "Sign in with" reaches the provider, PKCE + nonce on the address) and
# NoOAuth2ClientByDefaultTest (the default run has no registration and still starts). PASS only when BOTH ran and passed; otherwise FAIL with
# each test's verdict read off surefire's report.
learner="$1"; here="$(cd "$(dirname "$0")" && pwd)"
[ -f "$learner" ] || { echo "FAIL (no such file: $learner)"; exit 2; }
[ -n "${EX_TREE:-}" ] && [ -d "$EX_TREE" ] && [ -n "${EX_M2:-}" ] && [ -n "${EX_WORK:-}" ] || { echo "FAIL (EX_TREE, EX_M2, EX_WORK must be set)"; exit 2; }
rm -rf "$EX_WORK"; mkdir -p "$EX_WORK"; cp -c -R "$EX_TREE" "$EX_WORK/tree" || { echo "FAIL (copy)"; exit 2; }
rm -rf "$EX_WORK/tree/tiffinbox-web/target"
cp "$learner" "$EX_WORK/tree/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java"
/bin/bash "$here/mvn-tests.sh" "$EX_WORK/tree" "$EX_M2" > "$EX_WORK/mvn.log" 2>&1
verdict=""; ok=1
for t in OAuth2LoginTest NoOAuth2ClientByDefaultTest; do
  r="$EX_WORK/tree/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$t.xml"
  if [ ! -f "$r" ]; then v="did not run"; ok=0
  elif /usr/bin/grep -q '<error' "$r"; then v="ERROR $(/usr/bin/grep -o 'NoSuchBeanDefinitionException' "$EX_WORK/tree/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.$t.txt" | head -1)"; ok=0
  elif /usr/bin/grep -q '<failure' "$r"; then v="FAIL"; ok=0
  else v="green"; fi
  verdict="$verdict $t:$v"
done
if [ "$ok" = 1 ]; then echo "PASS ($verdict )"; exit 0; fi
echo "FAIL ($verdict )"; exit 1
