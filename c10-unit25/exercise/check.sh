# c10-unit25/exercise/check.sh — the exercise's BEHAVIOURAL check (runs under bash AND zsh -f; no arrays, every expansion quoted).
# usage: EX_TREE=<after/> EX_M2=<a cp -c clone of the seed> EX_WORK=<an empty scratch folder> <shell> check.sh FILE
# FILE is application-resource-server.yaml (it replaces the profile's yaml) or TiffinBoxSecurity.java (it replaces the security class) in a cp -c
# copy of after/; exercise/AudienceExerciseTest.java is added and run offline (exercise/mvn-tests.sh — the Maven line lives in a bash file):
# a token minted for another API (aud [account]) must be refused 401 AND TiffinBox's own (aud [tiffinbox-api, account]) answered 200.
# PASS only when the test ran and both methods passed; else FAIL with the verdict off surefire's report, and the wrong solution NAMED when the
# file carries it (hasAuthority("SCOPE_profile"): a scope every token from this provider carries, not the audience).
# Depends on (#510): mvn and a JDK 25 on PATH as the caller sets them (receipts.sh exports JAVA_HOME=/opt/homebrew/opt/openjdk@25), /usr/bin/python3, cp -c.
here="$(cd "$(dirname "$0")" && pwd)"
[ -n "${EX_TREE:-}" ] && [ -d "$EX_TREE" ] && [ -n "${EX_M2:-}" ] && [ -n "${EX_WORK:-}" ] || { echo "FAIL (EX_TREE, EX_M2, EX_WORK must be set)"; exit 2; }
f="${1:-}"; [ -n "$f" ] || { echo "FAIL (no file given)"; exit 2; }
[ -f "$f" ] || { echo "FAIL (no such file: $f)"; exit 2; }
case "$(basename "$f")" in
  application-resource-server.yaml) dst="tiffinbox-web/src/main/resources/application-resource-server.yaml";;
  TiffinBoxSecurity.java) dst="tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java";;
  *) echo "FAIL (not a file of this exercise: $f)"; exit 2;;
esac
rm -rf "$EX_WORK"; mkdir -p "$EX_WORK"; cp -c -R "$EX_TREE" "$EX_WORK/tree" || { echo "FAIL (copy)"; exit 2; }
rm -rf "$EX_WORK/tree/tiffinbox-web/target"
cp "$f" "$EX_WORK/tree/$dst"
cp "$here/AudienceExerciseTest.java" "$EX_WORK/tree/tiffinbox-web/src/test/java/com/tiffinbox/web/AudienceExerciseTest.java"
named=""
if /usr/bin/grep -qE 'hasAuthority\("SCOPE_profile"\)' "$f"; then
  named=' ; REFUSED BY NAME: hasAuthority("SCOPE_profile") checks a scope every token from this provider carries - not who the token was minted for'
fi
/bin/bash "$here/mvn-tests.sh" "$EX_WORK/tree" "$EX_M2" > "$EX_WORK/mvn.log" 2>&1
r="$EX_WORK/tree/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.AudienceExerciseTest.xml"
if [ ! -f "$r" ]; then echo "FAIL ( AudienceExerciseTest did not run$named )"; exit 1; fi
verdict="$(/usr/bin/python3 -I "$here/verdict.py" "$r")"
case "$verdict" in *FAIL*|*ERROR*) echo "FAIL ($verdict$named )"; exit 1;; esac
n="$(/usr/bin/grep -o 'tests="[0-9]*"' "$r" | head -1)"
[ "$n" = 'tests="2"' ] || { echo "FAIL ($verdict ; $n )"; exit 1; }
[ -n "$named" ] && { echo "FAIL ($verdict$named )"; exit 1; }
echo "PASS ($verdict )"; exit 0
