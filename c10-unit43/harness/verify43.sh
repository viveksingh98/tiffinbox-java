#!/bin/bash
# verify41.sh — ev41 BLOCK (2) (copy of c10-unit40/harness/verify40.sh; own-test list changed and rep43.sh run on the copy before it is deleted): mvn -o -B clean verify WITH the ITs on a cp -c copy of a tree, one run per call, uptime printed first (twin of
# c10-unit30/harness/verify30.sh). Counts read off THIS run's own log. usage: P=... verify35.sh TREE TAG
set -u; : "${P:?}"; S=$(cd "$(dirname "$0")" && pwd)
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
src=$P/$1; tag=$2; w=$P/w-$tag; log=$P/log/verify-$tag.log; mkdir -p $P/log
rm -rf "$w"; cp -c -R "$src" "$w"; rm -rf "$w"/*/target "$w"/target
# ev43: the LABELLED client probe test is never part of the anchor: removed from the copy if present (printed)
pt="$w"/tiffinbox-client/src/test/java/com/tiffinbox/client/ProbeS7BClientTest.java; [ -f "$pt" ] && { rm -f "$pt"; echo "ev43: ProbeS7BClientTest.java was present in the source tree and was removed from this copy"; }
echo "== verify $tag $(date '+%F %T %Z') · uptime: $(uptime | sed 's/.*load averages*: //')"
bash "$S/guard43.sh" | tail -1; bash "$S/guard43.sh" >/dev/null || { echo "GUARD HIT - $tag not started"; exit 3; }
(cd "$w" && env TESTCONTAINERS_RYUK_DISABLED=true mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" clean verify > "$log" 2>&1); rc=$?
left=$(docker ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' '); docker ps -aq --filter label=org.testcontainers=true | xargs docker rm -fv >/dev/null 2>&1
red=$(grep -E '^\[ERROR\]   [A-Za-z0-9]+(Test|IT)\.[A-Za-z0-9]+' "$log" | sed 's/^\[ERROR\]   //' | cut -d: -f1 | sort -u | paste -sd' ' -)
per=$(awk '/^\[INFO\] Building TiffinBox/{m=$0; sub(/^\[INFO\] Building /,"",m); sub(/ 1\.0\.0.*/,"",m)} /^\[INFO\] --- (surefire|failsafe):/{p=$3; sub(/:.*/,"",p)} /^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$/{print m" ("p"): "$4$5$6$7$8$9$10$11}' "$log" | sed 's/,$//' | paste -sd';' -)
reactor=$(grep -E '^\[INFO\] TiffinBox[A-Za-z ]* \.+ ' "$log" | sed 's/\[INFO\] //; s/ \.\.*/:/; s/ \[.*//' | paste -sd',' -)
own=$(for t in SecurityTestToolkitTest ResourceServerOpaqueTest MethodSecurityTest SecurityHeadersTest; do f=$(ls "$w"/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$t.xml 2>/dev/null | head -1); [ -n "$f" ] && python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(sys.argv[2]+":"+g("tests")+"/"+g("failures")+"F"+g("errors")+"E")' "$f" $t || echo "$t:absent"; done | paste -sd' ' -)
echo "verify $tag: exit $rc · reactor: $reactor"
echo "verify $tag: per module (runner): $per"
echo "verify $tag: the ITs' Flyway history, each IT's own print: CustomerEntityRepositoryIT (PostgreSQL) rows $(grep -m1 -oE '^IT flyway_schema_history: [0-9]+ rows' "$log" | grep -oE '[0-9]+') · last entry '$(grep -m1 -E '^IT flyway_schema_history: ' "$log" | sed -E 's/.*, ([^,]*)\]$/\1/')' · CustomerAggregatesIT (H2) rows $(grep -m1 -oE '^JDBC IT flyway_schema_history: rows [0-9]+' "$log" | grep -oE '[0-9]+$') · last entry '$(grep -m1 -E '^JDBC IT flyway_schema_history: ' "$log" | sed -E 's/.*, ([^,]*)\]$/\1/')'"
echo "verify $tag: $own · Downloading $(grep -c 'Downloading from' "$log") · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$log" | tail -1) · red: ${red:-none} · tc containers left $left · uptime after: $(uptime | sed 's/.*load averages*: //')"
echo "verify $tag: rep43.sh over this copy's surefire reports (default-test; the *IT reports sit in surefire-reports-it):"; P="$P" bash "$S/rep43.sh" "w-$tag" | sed "s/^/  /"
rm -rf "$w"
exit $rc
