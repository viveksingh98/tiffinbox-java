#!/bin/bash
# exercise/check.sh DIR LABEL — Course 11 unit 05's exercise: "Which layer answers this question? Move one test down a layer."
# Runs DIR's MonthlyBillTest.java (if any) ALONE on a fresh LABELLED copy of $P/after (= ../c11-unit04/after) + the census (harness/census,
# unit 03's), web module, offline, `clean test -Dtest=MonthlyBillTest`. Reads THREE things, never the exit alone (RED #20):
#   (1) Surefire's XML for MonthlyBillTest: tests / failures / errors;
#   (2) the class's LAYER, read off its census context by harness/layers05.py (its LAYER lines printed: both runs' layer counts);
#   (3) the assertion line in the answer's source, byte for byte: assertThat(new Customer("Ravi", 2, 120, "VEG").monthlyBill()).isEqualTo(7200);
# Verdicts: SOLVED (green, layer "no context", the assertion present) · NOT SOLVED - the question still rides the whole application (green,
# a full layer) · REFUSED - near miss: the test deleted (no report) · REFUSED - near miss: moved down with the assertion removed · RED (a failure).
# Exit 0 only for SOLVED. Needs P (with after/ and m2/) and H (the harness folder) from receipts.sh.
set -u; : "${P:?}" "${H:?}"; d=$1 v=$2
X=$P/ex-$v; rm -rf "$X"; cp -c -R "$P/after" "$X" 2>/dev/null || cp -R "$P/after" "$X"; rm -rf "$X"/*/target
TT=$X/tiffinbox-web/src/test; mkdir -p "$TT/java/census"; cp "$H/census/Census.java" "$TT/java/census/"
sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$TT/resources/META-INF/spring.factories"; rm -f "$TT/resources/META-INF/spring.factories.bak"
src=$d/MonthlyBillTest.java; [ -f "$src" ] && cp "$src" "$TT/java/com/tiffinbox/web/"
ann=$( [ -f "$src" ] && awk '/^class /{exit} /^@/{print}' "$src" | paste -sd' ' - ); ann=${ann:-none}
asrt=0; [ -f "$src" ] && asrt=$(/usr/bin/grep -cF 'assertThat(new Customer("Ravi", 2, 120, "VEG").monthlyBill()).isEqualTo(7200);' "$src")
bash "$H/build05.sh" "$X" "$P/logs/ex-$v.log" -pl tiffinbox-web -am clean test -Dtest=MonthlyBillTest -Dsurefire.failIfNoSpecifiedTests=false > /dev/null 2>&1; rc=$?
x=$X/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.MonthlyBillTest.xml
if [ -f "$x" ]; then res=$(python3 -I -c 'import sys,xml.etree.ElementTree as E; r=E.parse(sys.argv[1]).getroot(); print(r.get("tests"), int(r.get("failures"))+int(r.get("errors")))' "$x"); else res="none none"; fi
set -- $res; tests=$1 bad=$2
lay=$(python3 -I -B "$H/layers05.py" "$P/logs/ex-$v.log" "$X/tiffinbox-web/target/surefire-reports" 2>/dev/null)
line=$(echo "$lay" | /usr/bin/grep -E '^  MonthlyBillTest · ' | sed 's/^  //')
counts=$(echo "$lay" | /usr/bin/grep -E '^  LAYER ' | sed -E 's/^  LAYER ([^:]+): ([0-9]+ \/ [0-9]+) .*/\1 \2/' | paste -sd',' - | sed 's/,/, /g')
layer=${line##* · }
if [ "$tests" = none ]; then verdict="REFUSED - near miss: the test deleted (no report for MonthlyBillTest)"
elif [ "$bad" != 0 ]; then verdict="RED (the assertion failed)"
elif [ "$asrt" = 0 ]; then verdict="REFUSED - near miss: moved down with the assertion removed (green, $layer, asks nothing)"
elif [ "$layer" = "no context" ]; then verdict="SOLVED"
else verdict="NOT SOLVED - the question still rides the whole application ($layer)"; fi
echo "maven exit $rc · class annotations: $ann · the assertion line in the source: $asrt · Surefire: tests ${tests} · failures+errors ${bad} · census row: ${line:-none} · layer counts of this run: ${counts:-none} · $verdict"
rm -rf "$X"
[ "$verdict" = SOLVED ]
