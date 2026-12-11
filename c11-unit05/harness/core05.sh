#!/bin/bash
# core05.sh — Course 11 unit 05's core receipt (NO container: Docker points nowhere): L1 the layers of `package`, L3 by subject (a NAME rule,
# labelled), L4 the missing base. P holds after/ (a copy of ../c11-unit04/after = c11-tiffinbox), m2/ (the seed clone); H = this folder.
# ONE run of record: a LABELLED copy of after/ + the census (harness/census/Census.java = unit 03's, package `census`, added to the web tests'
# spring.factories key), `mvn clean package` of the whole reactor, offline, en-US (the POMs' own argLine; no -DargLine given).
set -u; : "${P:?}" "${H:?}"
A=$P/after; C=$P/c-after
cp -c -R "$A" "$C" 2>/dev/null || cp -R "$A" "$C"; rm -rf "$C"/*/target
TT=$C/tiffinbox-web/src/test; mkdir -p "$TT/java/census"; cp "$H/census/Census.java" "$TT/java/census/"
sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$TT/resources/META-INF/spring.factories"; rm -f "$TT/resources/META-INF/spring.factories.bak"
echo "== L1 — the layers of \`package\` (Surefire, default-test), read off the census"
echo "  the LABELLED census copy vs after/ (target/ excluded), files added or changed: $(diff -rq --exclude=target "$A" "$C" | sed -E "s#$P/##g; s#^Only in ([^:]*): #\1/#; s#^Files .*/(spring.factories) and .*#\1 (changed)#" | sed 's#.*/src/test/##' | LC_ALL=C sort | paste -sd' ' -) · spring.factories carries the census: $(/usr/bin/grep -c '^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport,census.Census$' "$TT/resources/META-INF/spring.factories")"
bash "$H/build05.sh" "$C" "$P/logs/pkg.log" clean package > /dev/null 2>&1; rc=$?
echo "  mvn -o clean package (the whole reactor): maven exit $rc · Downloading from: $(/usr/bin/grep -c 'Downloading from' "$P/logs/pkg.log")"
echo "  per module, Surefire's result line in the log (the tests that module's package phase runs):"
for m in tiffinbox-core tiffinbox-web tiffinbox-client tiffinbox-issuer; do
  s=$(awk -v m="$m" '/^\[INFO\] --- surefire:.*@ /{cur=$(NF-1)} cur==m && (/^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$/ || /No tests to run/){l=$0} END{print l}' "$P/logs/pkg.log" | sed -E 's/^\[[A-Z]+\] //')
  echo "    $m: ${s:-no Surefire line} · TEST-*.xml reports: $(ls "$C/$m/target/surefire-reports"/TEST-*.xml 2>/dev/null | wc -l | tr -d ' ')"; done
echo "  -- the layer table (harness/layers05.py over the web module's reports + the census lines):"
python3 -I -B "$H/layers05.py" "$P/logs/pkg.log" "$C/tiffinbox-web/target/surefire-reports" > "$P/l1.txt"; l1=$?
sed 's/^/  /' "$P/l1.txt"; echo "  layers05 exit $l1"
echo "  -- the witness's lines (ContextCacheReport, the tree's own): $(/usr/bin/grep -c '^context cache:' "$P/logs/pkg.log") · last: $(/usr/bin/grep '^context cache:' "$P/logs/pkg.log" | tail -1)"
echo "  -- the census's own fork line: locale $(sed -n 's/^CENSUS fork locale=\([^ ]*\) .*/\1/p' "$P/logs/pkg.log" | sort -u | paste -sd' ' -) · forks with a census: $(/usr/bin/grep -c '^CENSUS fork locale=' "$P/logs/pkg.log") · the POM's argLine tokens in the fork's JVM arguments: $(/usr/bin/grep -m1 '^CENSUS fork locale=' "$P/logs/pkg.log" | /usr/bin/grep -c -- '-Duser.language=en -Duser.country=US')"
echo "  -- the layer table's plants (each must move what it should; the checker reads these lines):"
PLANT=drop python3 -I -B "$H/layers05.py" "$P/logs/pkg.log" "$C/tiffinbox-web/target/surefire-reports" > "$P/pl-drop.txt"; d=$?
echo "  PLANT drop (one census class line dropped in memory): exit $d · $(/usr/bin/grep -E '^(DERIVED tests that start|  LAYER no context)' "$P/pl-drop.txt" | sed 's/^ *//; s/ · contexts.*//' | paste -sd'|' -)"
PLANT=dup python3 -I -B "$H/layers05.py" "$P/logs/pkg.log" "$C/tiffinbox-web/target/surefire-reports" > "$P/pl-dup.txt"; d=$?
echo "  PLANT dup (one class given a second context of another layer): exit $d · STOP lines $(/usr/bin/grep -c '^STOP ' "$P/pl-dup.txt")"
echo "== S11.21 bean check (_builders/s1checks11.py bean_check, census U02_CENSUS = CENSUS_BY_TREE['u02-bf2f8d8']; unit 04 measured the census unchanged) over the census lines"
python3 -I - "$P/logs/pkg.log" <<'PY' 2>&1 | sed 's/^/  /'
import sys, types
B = "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders/s1checks11.py"
src = open(B).read(); m = types.ModuleType("s1checks11"); exec(src.split('if __name__ == "__main__":')[0], m.__dict__)
for r in m.bean_check(open(sys.argv[1], errors="replace").read(), m.CENSUS_BY_TREE["u02-bf2f8d8"]):
    print(" · ".join(str(x) for x in r))
PY
echo "== L3 — by subject: a NAME rule (labelled as a name rule; it never decides a layer)"
python3 -I -B "$H/subject05.py" "$C/tiffinbox-web/target/surefire-reports" "$P/logs/pkg.log" | sed 's/^/  /'
echo "  PLANT word (the rule's last word dropped in memory): $(PLANT=word python3 -I -B "$H/subject05.py" "$C/tiffinbox-web/target/surefire-reports" | /usr/bin/grep '^BY NAME:')"
echo "== L4 — the missing base: tiffinbox-core"
echo "  tiffinbox-core's Surefire in this run: $(awk '/^\[INFO\] --- surefire:.*@ tiffinbox-core ---$/{f=1;next} f&&/^\[INFO\] ---/{f=0} f' "$P/logs/pkg.log" | sed -E 's/^\[[A-Z]+\] //' | /usr/bin/grep -v '^ *$' | paste -sd' ' -) · reports: $(ls "$C/tiffinbox-core/target/surefire-reports" 2>/dev/null | wc -l | tr -d ' ')"
echo "  files under tiffinbox-core/src/test in after/: $(find "$A/tiffinbox-core/src/test" -type f 2>/dev/null | wc -l | tr -d ' ') (the folder $( [ -d "$A/tiffinbox-core/src/test" ] && echo exists || echo 'does not exist')) · files under tiffinbox-core/src/main/java: $(find "$A/tiffinbox-core/src/main/java" -name '*.java' | wc -l | tr -d ' ') .java"
echo "  every pom.xml line that sets the locale argLine (grep -n '<argLine>' over after/'s pom.xml files):"
(cd "$A" && /usr/bin/grep -n '<argLine>' pom.xml */pom.xml) | sed 's/^/    /'
echo "  tiffinbox-core/pom.xml sets an argLine: $(/usr/bin/grep -c '<argLine>' "$A/tiffinbox-core/pom.xml")"
echo "  the pure method U05's exercise asks about (grep -n on after/): $(cd "$A" && /usr/bin/grep -n 'public int monthlyBill()' tiffinbox-core/src/main/java/com/tiffinbox/Customer.java | sed 's/:/ :/' | head -1) · its body: $(cd "$A" && /usr/bin/grep -A1 'public int monthlyBill()' tiffinbox-core/src/main/java/com/tiffinbox/Customer.java | tail -1 | sed 's/^ *//')"
echo "  test lines under after/ that call monthlyBill() (grep -n): $(cd "$A" && /usr/bin/grep -rn 'monthlyBill()' */src/test | cut -d: -f1,2 | sed 's#.*/##' | paste -sd' ' -) (each inside a full-context test, beside other questions; none asserts monthlyBill() alone)"
rm -rf "$C"
