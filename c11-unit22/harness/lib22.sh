#!/bin/bash
# lib22.sh — Course 11 unit 22: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder) and H (this folder). Unit 18's
# lib18.sh form. m22 TREE NAME GOALS... — offline Maven on $P/TREE (-pl tiffinbox-web -am) with the run's own seed clone, JDK 25, en-US,
# Docker at no socket (no container: none of these runs needs one). The log is $P/logs/NAME.log, closed by MAVEN-EXIT.
m22() { local t=$1 n=$2; shift 2; local log="$P/logs/$n.log"
  { bash "$H/guard22.sh" 2>&1; echo "RUN $n tree=$t goals=$*"; } > "$log"
  (cd "$P/$t" && DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am "$@" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; return $rc; }
# xmlsave NAME TREE — keep a run's Surefire XML (the next run on the same tree overwrites target/)
xmlsave() { mkdir -p "$P/xml/$1"; cp "$P/$2"/tiffinbox-web/target/surefire-reports/TEST-*.xml "$P/xml/$1/" 2>/dev/null; }
# mask — run-varying values by their shape: Surefire's elapsed time; the foreign customer names other test classes make per run
# (a-, p-, r-, u36- + 8 hex) and the fixed test's own (zb-<8 hex>, zf<6 hex>) - BLUE A4 #22's list.
mask() { sed -E 's/ -- Time elapsed: [0-9.,]+ s//; s/, Time elapsed: [0-9.,]+ s//; s/(^|[^A-Za-z0-9])(a|p|r|u36|zb)-[0-9a-f]{8}/\1\2-<hex8>/g; s/zf[0-9a-f]{6}/zf<hex6>/g; s/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?Z/<machine date-time>/g'; }
# shape — a value the mask should have caught and did not
shape() { /usr/bin/grep -nE '[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:|Time elapsed|(^|[^A-Za-z0-9])(a|p|r|u36|zb)-[0-9a-f]{8}|zf[0-9a-f]{6}' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
# runline NAME — one run's line, derived from its own log and Surefire XML: maven exit, tests / F / E, the seed Surefire printed (or the order
# asked), the positions of FeedTest's and CustomerFieldsTest's 'Running' lines (lesson 32: "before" = before in THIS run's own order), the
# context count the suite printed, Downloading from, and each red test id.
runline() { local n=$1 L="$P/logs/$1.log" o="$P/logs/$1.order"
  /usr/bin/grep -E '^\[INFO\] Running com' "$L" | awk '{print $3}' > "$o"
  local fe=$(/usr/bin/grep -nx 'com.tiffinbox.web.FeedTest' "$o" | head -1 | cut -d: -f1) fi=$(/usr/bin/grep -nx 'com.tiffinbox.web.CustomerFieldsTest' "$o" | head -1 | cut -d: -f1)
  local rel="n/a"; [ -n "$fe" ] && [ -n "$fi" ] && { [ "$fe" -lt "$fi" ] && rel="the feed test before the fields test" || rel="the fields test before the feed test"; }
  local sd=$(/usr/bin/grep -o 'runOrder.random.seed=[0-9]*' "$L" | head -1 | sed 's/.*=//')
  local tot=$(python3 -I -B "$H/rows22.py" "$P/xml/$n" total)
  echo "$n: maven exit $(sed -n 's/^MAVEN-EXIT \([0-9]*\).*/\1/p' "$L") · $tot · seed ${sd:-none (fixed order)} · classes run $(wc -l < "$o" | tr -d ' ') · feed@${fe:-none} fields@${fi:-none}: $rel · $(/usr/bin/grep -oE 'context cache: [0-9]+ contexts loaded' "$L" | tail -1) · Downloading from $(/usr/bin/grep -c 'Downloading from' "$L")"
  python3 -I -B "$H/rows22.py" "$P/xml/$n" red | awk 'NF' | sed "s/^/  [$n] /"; }
