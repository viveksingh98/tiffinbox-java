#!/bin/bash
# verify26.sh — ev26 BLOCK (a) / (c): mvn -o -B verify WITH the ITs on a cp -c copy of a tree, one run per call, uptime printed first.
# usage: verify26.sh TREE_DIR TAG    (TREE_DIR = a c10-tiffinbox-shaped tree; the copy and the log go under $S)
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
nt=$(for c in ResourceServerOpaqueTest OpaqueProfileYamlTest ResourceServerJwtTest NoResourceServerByDefaultTest ResourceServerProfileYamlTest OpenApiSpecTest NoOAuth2ClientByDefaultTest OidcLogoutTest; do f=$(ls "$w"/tiffinbox-web/target/*-reports/TEST-com.tiffinbox.web.$c.xml 2>/dev/null | head -1); [ -n "$f" ] && python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(sys.argv[2]+":"+g("tests")+"/"+g("failures")+"F"+g("errors")+"E")' "$f" $c || echo "$c:absent"; done | paste -sd' ' -)
echo "verify $tag: exit $rc · $(( $(date +%s)-t0 )) s · Tests run lines (web | web ITs | client): $(cnt "$log") · $nt · Downloading $(grep -c 'Downloading from' "$log") · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$log" | tail -1) · red: ${red:-none} · tc containers left $left · uptime after: $(uptime | sed 's/.*load averages*: //')"
exit $rc
