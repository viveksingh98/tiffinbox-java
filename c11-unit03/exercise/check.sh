#!/bin/bash
# exercise/check.sh DIR NAME — Course 11 unit 03's exercise: "Make this @JsonTest load."
# DIR/CustomerJsonTest.java (package probe03, outside com.tiffinbox) runs alone on a fresh copy of ../c11-unit02/after (offline, clean, the
# run's seed clone $P/m2 when receipts.sh calls it). PASS only if ALL hold: Surefire's XML says 1 test, 0 errors, 0 failures; AND the log
# carries BOTH round-trip lines, byte for byte: the JSON text read into Customer[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG],
# and that Customer written back to the same JSON text (RED #20: the check reads the round trip, never the exit alone). A failed load prints
# the settings record's validation line (TiffinBoxProperties: the field, the rejected value, the message). NAME keeps parallel answers apart.
set -u; d=$1; n=${2:-x}; U=$(cd "$(dirname "$0")/.." && pwd); : "${P:?}" "${H:=$U/harness}"; export H
W=$P/ex-$n; rm -rf "$W"; cp -c -R "$P/after" "$W" 2>/dev/null || cp -R "$P/after" "$W"; rm -rf "$W"/*/target
mkdir -p "$W/tiffinbox-web/src/test/java/probe03"; cp "$d/CustomerJsonTest.java" "$W/tiffinbox-web/src/test/java/probe03/"
log=$P/logs/ex-$n.log
bash "$H/build03.sh" "$W" "$log" -pl tiffinbox-web -am clean test -Dtest=CustomerJsonTest -Dsurefire.failIfNoSpecifiedTests=false "-DargLine=-Duser.language=en -Duser.country=US" > /dev/null 2>&1; rc=$?
ann=$(/usr/bin/grep -E '^@JsonTest' "$d/CustomerJsonTest.java" | head -1)
r=$W/tiffinbox-web/target/surefire-reports
rep=$(python3 -I -c 'import sys,os,xml.etree.ElementTree as E
f=sys.argv[1]+"/TEST-probe03.CustomerJsonTest.xml"
if not os.path.exists(f): print("none"); sys.exit()
r=E.parse(f).getroot(); print("tests %s errors %s failures %s" % (r.get("tests"), r.get("errors"), r.get("failures")))' "$r")
RAVI='{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"}'; REC='Customer[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG]'
rd=$(/usr/bin/grep -cxF "U03 EXERCISE read $RAVI -> $REC" "$log"); wr=$(/usr/bin/grep -cxF "U03 EXERCISE wrote $REC -> $RAVI" "$log")
val=$(/usr/bin/grep -h "Field error in object 'tiffinbox'" "$r/probe03.CustomerJsonTest.txt" 2>/dev/null | tail -1 | sed -E "s/.*(Field error in object 'tiffinbox' on field '[^']+': rejected value \[[^]]*\]).*; default message \[([^]]*)\]$/\1; default message [\2]/")
verdict=FAIL
if [ "$rep" != "tests 1 errors 0 failures 0" ]; then why="the context did not load: ${val:-no TiffinBoxProperties validation line found}"
elif [ "$rd$wr" != 11 ]; then why="REFUSED: no round trip - exit 0 and a green report, but the round-trip lines read ${rd} and ${wr} (both must be 1): a pass is the round trip, never the exit alone"
else verdict=PASS; why="loaded; round trip both ways: read $RAVI -> $REC · wrote $REC -> $RAVI"; fi
rm -rf "$W"
echo "maven exit $rc · ${ann:-no @JsonTest line} · report: $rep · $verdict: $why"
[ $verdict = PASS ]
