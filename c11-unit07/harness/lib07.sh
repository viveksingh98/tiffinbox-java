#!/bin/bash
# lib07.sh — Course 11 unit 07: sourced by harness/verify07.sh, orders07.sh, shapes07.sh and exercise/check.sh (never run alone). Needs P (the
# receipt's scratch folder) and H (this folder). Every session id a run prints (the census line 'EV07CENSUS … tcSession <uuid>') or creates in
# its window is appended to $P/sessions.txt the moment it is known, so receipts.sh's trap removes exactly this run's own containers (never the
# org.testcontainers=true label, never another container).
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
SOCK="unix://$HOME/.orbstack/run/docker.sock"
SH_UUID='^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
u07_is() { printf '%s' "$2" | /usr/bin/grep -Eq "$1"; }
# u07_build TREE LOG [mvn args] — offline against the run's seed clone $P/m2; JDK 25; en-US; Ryuk off; Docker only if DH is set; the guard first.
u07_build() { local tree=$1 log=$2; shift 2
  ( export JAVA_HOME=/opt/homebrew/opt/openjdk@25; export PATH="$JAVA_HOME/bin:$PATH"; export HOME="$P/home"; mkdir -p "$P/home"
    export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
    export DOCKER_HOST=${DH:-unix:///nonexistent/docker.sock}; export TESTCONTAINERS_RYUK_DISABLED=true
    cd "$tree" || exit 9
    bash "$H/guard07.sh" > "$log.guard" 2>&1 || { cat "$log.guard"; echo GUARD HIT; exit 8; }
    echo "BUILD $(date +%s) args=$*" > "$log"
    mvn -o -B -Dmaven.repo.local="$P/m2" "$@" >> "$log" 2>&1; rc=$?
    echo "EXIT $rc $(date +%s)" >> "$log"; exit $rc ); }
# u07_load LABEL — S11.26: the 1-minute load at a container run's start; above 8 the run waits (60 s polls, at most 20) and, still above 8,
# is NOT RUN ("not measured at this load"). The value goes to $P/loads.txt, never into a capture.
u07_load() { local i=0 l1; while :; do l1=$(sysctl -n vm.loadavg | awk '{print $2}'); awk -v l=$l1 'BEGIN{exit !(l<=8)}' && break
    i=$((i+1)); [ $i -le 20 ] || { echo "$1: NOT RUN - 1-minute load above 8 after 20 polls (not measured at this load, S11.26)"; return 4; }; sleep 60; done
  echo "$1 load1 $l1" >> "$P/loads.txt"; }
# u07_it TREE LABEL TESTS [mvn args] — one Surefire container-tests run (test-compile surefire:test@container-tests) of TESTS on TREE (a
# LABELLED copy carrying the census listener), Docker by DH (default the OrbStack socket). Sets SINCE UNTIL RC LOG.
u07_it() { local tree=$1 lab=$2 tests=$3; shift 3; LOG=$P/logs/$lab.log; u07_load "$lab" || { RC=4; return 4; }
  rm -rf "$tree/tiffinbox-web/target/surefire-reports" "$tree/tiffinbox-web/target/surefire-reports-it"   # no report of an earlier run counted
  SINCE=$(( $(date +%s) - 1 )); DH=${DH:-$SOCK} u07_build "$tree" "$LOG" -pl tiffinbox-web -am test-compile surefire:test@container-tests \
    -Dtest="$tests" -Dsurefire.failIfNoSpecifiedTests=false -DargLine="-Duser.language=en -Duser.country=US" "$@" > /dev/null 2>&1; RC=$?
  UNTIL=$(date +%s); /usr/bin/grep -oE 'tcSession [0-9a-f-]{36}' "$LOG" | awk '{print $2}' | sort -u >> "$P/sessions.txt"; }
# u07_sessions_printed LOG — the session ids the census printed in LOG (shape asserted: a UUID each)
u07_sessions_printed() { /usr/bin/grep -oE 'tcSession [0-9a-f-]{36}' "$1" | awk '{print $2}' | sort -u; }
# u07_events LABEL SINCE UNTIL IDS... — S11.27: wait until UNTIL + 3 s, then Docker's events in [SINCE, UNTIL+3] for each of the run's OWN
# session ids into $P/ev/LABEL (Action|id|image|TimeNano); then ev07.py sums them. Removes what the sessions left (by session id) and prints
# the count left BEFORE that removal, and the image pull events of the window.
u07_events() { local lab=$1 s=$2 u=$(( $3 + 3 )); shift 3; mkdir -p "$P/ev"; rm -f "$P/ev/$lab"
  while [ "$(date +%s)" -le "$u" ]; do sleep 1; done
  local left=0 id c
  for id in "$@"; do u07_is "$SH_UUID" "$id" || continue
    $DK events --since "$s" --until "$u" --filter type=container --filter "label=org.testcontainers.sessionId=$id" \
      --format '{{.Action}}|{{.Actor.ID}}|{{.Actor.Attributes.image}}|{{.TimeNano}}' >> "$P/ev/$lab"
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && { left=$((left + $(echo $c | wc -w))); $DK rm -fv $c > /dev/null 2>&1; }; done
  python3 -I -B "$H/ev07.py" "$lab" "$P/ev/$lab" "${SHAREDFP:-}"
  echo "EVENTS $lab: sessions $(for id in "$@"; do u07_is "$SH_UUID" "$id" && echo x; done | wc -l | tr -d ' ') · left by session label after the run $left · image pull events in the window $($DK events --since "$s" --until "$u" --filter type=image --filter event=pull --format x | wc -l | tr -d ' ')"; }
# u07_sum TARGETDIR LABEL — per execution from Surefire's XML reports: classes · tests · failures · errors · skipped; per class tests/F/E for -it
u07_sum() { python3 -I - "$1" "$2" <<'PY'
import glob, sys, xml.etree.ElementTree as ET
for d, run in (("surefire-reports", "default-test"), ("surefire-reports-it", "container-tests")):
    fs = sorted(glob.glob(f"{sys.argv[1]}/{d}/TEST-*.xml"))
    if not fs: continue
    t = f = e = s = 0; rows = []
    for x in fs:
        r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors")); s += int(r.get("skipped"))
        rows.append(f"{r.get('name').split('.')[-1]} {r.get('tests')}/{r.get('failures')}/{r.get('errors')}")
    print(f"{sys.argv[2]}: {run}: {len(fs)} classes · {t} tests · {f} failures · {e} errors · {s} skipped")
    if d.endswith("-it"): print(f"{sys.argv[2]}: {run} per class (tests/failures/errors): " + ", ".join(rows))
PY
}
# u07_mask — stdin → stdout: ports, ctx@ / MergedContextConfiguration@ hashes, H2's uuid, Surefire's Time elapsed (the census's tcSession
# and sharedFp are cut by the caller before this)
u07_mask() { sed -E 's/localhost:[0-9]+/localhost:<port>/g; s/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/g; s/ mapped [0-9]+/ mapped <port>/g; s/@[0-9a-f]{6,8}\b/@<hash>/g; s/jdbc:h2:mem:[0-9a-f-]+/jdbc:h2:mem:<uuid>/g; s/Time elapsed: [0-9.]+ s/Time elapsed: <masked>/g'; }
