#!/bin/bash
# verify27.sh — ev27 BLOCK (a): mvn -o -B verify WITH the ITs on a cp -c copy of a tree, one run per call, uptime printed first. The reactor's
# module lines and every module's test counts are read off THIS run's own log (nothing typed).
# usage: verify27.sh TREE_DIR TAG    (TREE_DIR = a c10-tiffinbox-shaped tree; the copy and the log go under $S; $S/m2-run = a cp -c clone of the seed)
set -u
S=$(cd "$(dirname "$0")" && pwd)
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
src=$1; tag=$2; w=$S/w-$tag; log=$S/log/verify-$tag.log
rm -rf "$w"; cp -c -R "$src" "$w"; rm -rf "$w"/*/target
echo "== verify $tag $(date -u +%FT%TZ) · uptime: $(uptime | sed 's/.*load averages*: //')"
"$S/guard.sh" | tail -1; "$S/guard.sh" >/dev/null || { echo "GUARD HIT - $tag not started"; exit 3; }
t0=$(date +%s)
(cd "$w" && env TESTCONTAINERS_RYUK_DISABLED=true mvn -o -B -Dmaven.repo.local="$S/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" clean verify > "$log" 2>&1); rc=$?
left=$(docker ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' '); docker ps -aq --filter label=org.testcontainers=true | xargs docker rm -fv >/dev/null 2>&1
cnt() { grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$1" | sed 's/^\[[A-Z]*\] Tests run: //; s/, Failures: /F/; s/, Errors: /E/; s/, Skipped: /S/' | paste -sd'|' -; }
red=$(grep -E '^\[ERROR\]   [A-Za-z0-9]+(Test|IT)\.[A-Za-z0-9]+' "$log" | sed 's/^\[ERROR\]   //' | cut -d: -f1 | sort -u | paste -sd' ' -)
# per module: the summary "Tests run:" line printed after each module's surefire / failsafe block, keyed by the module's Building line
per=$(awk '/^\[INFO\] Building TiffinBox/{m=$0; sub(/^\[INFO\] Building /,"",m); sub(/ 1\.0\.0.*/,"",m)} /^\[INFO\] --- (surefire|failsafe):/{p=$3; sub(/:.*/,"",p)} /^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$/{print m" ("p"): "$4$5$6$7$8$9$10$11}' "$log" | sed 's/,$//' | paste -sd';' -)
reactor=$(grep -E '^\[INFO\] TiffinBox[A-Za-z ]* \.+ ' "$log" | sed 's/\[INFO\] //; s/ \.\.*/:/; s/ \[.*//' | paste -sd',' -)
nmod=$(grep -cE '^\[INFO\] TiffinBox[A-Za-z ]* \.+ ' "$log")
nt=$(for c in IssuerTokenTest; do f=$(ls "$w"/tiffinbox-issuer/target/surefire-reports/TEST-com.tiffinbox.issuer.$c.xml 2>/dev/null | head -1); [ -n "$f" ] && python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(sys.argv[2]+":"+g("tests")+"/"+g("failures")+"F"+g("errors")+"E")' "$f" $c || echo "$c:absent"; done; for c in OpenApiSpecTest ResourceServerOpaqueTest ResourceServerJwtTest; do f=$(ls "$w"/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$c.xml 2>/dev/null | head -1); [ -n "$f" ] && python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(sys.argv[2]+":"+g("tests")+"/"+g("failures")+"F"+g("errors")+"E")' "$f" $c || echo "$c:absent"; done | paste -sd' ' -)
echo "verify $tag: exit $rc · $(( $(date +%s)-t0 )) s · reactor lines ($nmod): $reactor"
echo "verify $tag: Tests run summary lines in log order: $(cnt "$log")"
echo "verify $tag: per module (plugin): $per"
echo "verify $tag: $nt · Downloading $(grep -c 'Downloading from' "$log") · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$log" | tail -1) · red: ${red:-none} · tc containers left $left · uptime after: $(uptime | sed 's/.*load averages*: //')"
exit $rc
