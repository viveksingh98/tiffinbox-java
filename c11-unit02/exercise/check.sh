#!/bin/bash
# exercise/check.sh DIR — Course 11 unit 02's exercise: DIR/FeedTwinTest.java runs beside FeedTest on a copy of ../after (offline, clean,
# the run's seed clone $P/m2 when receipts.sh calls it). Both classes stay green in every answer, so the exit code alone tells nothing: the check
# reads the WITNESS's count (the last "context cache: N contexts loaded" line) AND the twin's test report. PASS only if: 1 context loaded,
# FeedTwinTest's report shows its one test theTwinSeesTheFeed run and passed, FeedTest passed. Refused by name: "no test" (the class ran no test).
set -u; d=$1; U=$(cd "$(dirname "$0")/.." && pwd); : "${P:?}" "${H:=$U/harness}"; export H
W=$P/ex; rm -rf "$W"; cp -c -R "$P/after" "$W" 2>/dev/null || cp -R "$P/after" "$W"; rm -rf "$W"/*/target
cp "$d/FeedTwinTest.java" "$W/tiffinbox-web/src/test/java/com/tiffinbox/web/FeedTwinTest.java"
bash "$H/build02.sh" "$W" "$P/logs/ex.log" -pl tiffinbox-web -am clean test -Dsurefire.runOrder=alphabetical -Dtest=FeedTest,FeedTwinTest -Dsurefire.failIfNoSpecifiedTests=false > /dev/null 2>&1; rc=$?
last=$(/usr/bin/grep '^context cache:' "$P/logs/ex.log" | tail -1 | sed -E 's/^context cache: ([0-9]+) contexts loaded.*/\1/')
r=$W/tiffinbox-web/target/surefire-reports
tw=$(python3 -I -c 'import sys,os,xml.etree.ElementTree as E
f=sys.argv[1]+"/TEST-com.tiffinbox.web.FeedTwinTest.xml"
if not os.path.exists(f): print("none"); sys.exit()
r=E.parse(f).getroot(); n=[c.get("name") for c in r.iter("testcase")]; bad=int(r.get("failures"))+int(r.get("errors"))+int(r.get("skipped"))
print(("theTwinSeesTheFeed-ok" if n==["theTwinSeesTheFeed"] and bad==0 else ("no-test" if not n else "other:"+",".join(n)+":bad"+str(bad))))' "$r")
ft=$(python3 -I -c 'import sys,xml.etree.ElementTree as E
r=E.parse(sys.argv[1]+"/TEST-com.tiffinbox.web.FeedTest.xml").getroot(); print("ok" if int(r.get("failures"))+int(r.get("errors"))==0 else "FAILED")' "$r" 2>/dev/null || echo none)
rm -rf "$W"
verdict=FAIL; why=""
if [ "$tw" = no-test ] || [ "$tw" = none ]; then why="REFUSED: no test - the twin ran no test (sharing the context by removing what it tests is not the answer)"
elif [ "$tw" != theTwinSeesTheFeed-ok ] || [ "$ft" != ok ]; then why="a test failed ($tw / FeedTest $ft)"
elif [ "$last" = 1 ]; then verdict=PASS; why="the witness: 1 contexts loaded - the twin reused FeedTest's context"
else why="the witness: $last contexts loaded - the twin still splits the cache"; fi
echo "maven exit $rc · witness ${last:-none} · twin $tw · FeedTest $ft · $verdict: $why"
[ $verdict = PASS ]
