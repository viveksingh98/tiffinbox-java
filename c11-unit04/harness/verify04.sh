#!/bin/bash
# verify04.sh (unit 02's verify02.sh, its own build04.sh: guard02 would refuse this unit's runner) TREE LABEL [mvn args] — step B's runner: `mvn clean verify` of TREE's web module WITH the six ITs (Docker on OrbStack, images present
# by digest, no pull; Ryuk off by env). The guard first; the 1-minute load at the build's start printed - above 8 the run waits (60 s polls, at
# most 20 min) and, still above 8, is NOT RUN ("not measured at this load", S11.26). A poller reads `docker ps` once a second: each container's
# Ports, masked after the shape check. Cleanup by the run's OWN Testcontainers session ids (read off the containers the poller saw, created
# inside the run's window), never by the org.testcontainers=true label. Prints counts per runner from the reports; never a port, never an id.
set -u; tree=$1 label=$2; shift 2; : "${P:?}" "${H:?}"
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
out=$P/v-$label; mkdir -p "$out"
i=0; while :; do l1=$(sysctl -n vm.loadavg | awk '{print $2}'); awk -v l=$l1 'BEGIN{exit !(l<=8)}' && break
  i=$((i+1)); [ $i -le 20 ] || { echo "$label: NOT RUN - 1-minute load $l1 > 8 after 20 polls (not measured at this load, S11.26)"; exit 4; }; sleep 60; done
echo "$label: started at a 1-minute load <= 8 (the value: $P/loads.txt, never in a capture)"; echo "$label load1 $l1" >> "$P/loads.txt"
vb=$($DK volume ls -q | wc -l | tr -d ' '); ib=$($DK images -q | wc -l | tr -d ' ')
since=$(date +%s); rm -f "$out/stop"
( while [ ! -f "$out/stop" ]; do $DK ps -a --format '{{.Names}}|{{.Ports}}|{{.Label "org.testcontainers.sessionId"}}|{{.Image}}' 2>/dev/null | awk -F'|' '$3!=""'; sleep 1; done ) > "$out/ports.raw" &
pp=$!
DH=unix://$HOME/.orbstack/run/docker.sock bash "$H/build04.sh" "$tree" "$out/build.log" -pl tiffinbox-web -am clean verify "$@" > /dev/null 2>&1; rc=$?
touch "$out/stop"; wait $pp 2>/dev/null; until=$(date +%s)
# ids = the poller's PLUS every container CREATED in the window that carries a session label (docker events; a container that lives under
# a second - the loser's - can fall between two polls: EV02-FIN run a saw 0 sessions where r2 / r4 saw 1)
ids=$( { cut -d'|' -f3 "$out/ports.raw"; $DK events --since $since --until $until --filter event=create --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}'; } | awk 'NF' | sort -u)
left=0; starts=0
for id in $ids; do n=$($DK events --since $since --until $until --filter label=org.testcontainers.sessionId=$id --filter event=start --format x | wc -l | tr -d ' ')
  starts=$((starts+n)); c=$($DK ps -aq --filter label=org.testcontainers.sessionId=$id); [ -n "$c" ] && { left=$((left+$(echo $c | wc -w))); $DK rm -fv $c > /dev/null 2>&1; }; done
echo "$label: maven exit $rc · Testcontainers sessions seen $(echo $ids | wc -w | tr -d ' ') · container starts by those sessions $starts · left after the run $left (removed by session id) · volumes unchanged: $([ "$vb" = "$($DK volume ls -q | wc -l | tr -d " ")" ] && echo yes || echo NO) · images unchanged: $([ "$ib" = "$($DK images -q | wc -l | tr -d " ")" ] && echo yes || echo NO)"
python3 -I - "$out/ports.raw" "$label" <<'PY'
import re, sys
seen = {}
for line in open(sys.argv[1]):
    p = line.rstrip("\n").split("|")
    if len(p) < 4 or not p[1]: continue
    seen.setdefault(p[0], (p[1], p[3].split("@")[0].split("/")[-1]))
bad = 0
for name, (ports, img) in sorted(seen.items(), key=lambda kv: kv[1][1]):
    parts = [x.strip() for x in ports.split(",") if "->" in x]   # published mappings only (an exposed, unpublished port such as ES's 9300/tcp has no "->")
    ok = len(parts) == 1 and re.fullmatch(r"127\.0\.0\.1:\d+->\d+/tcp", parts[0]) is not None
    bad += not ok
    print(f"{sys.argv[2]}:   {img}: Ports {re.sub(r':[0-9]+->', ':<port>->', ports)} -> {'published on loopback only, one port' if ok else 'NOT loopback-only / not one published port'}")
print(f"{sys.argv[2]}: containers with Ports {len(seen)} · one published port each, on loopback only: {len(seen) - bad} · other: {bad}")
PY
python3 -I - "$tree/tiffinbox-web/target" "$label" <<'PY'
import glob, sys, xml.etree.ElementTree as ET
for d, run in (("surefire-reports", "default-test"), ("surefire-reports-it", "container-tests")):
    fs = glob.glob(f"{sys.argv[1]}/{d}/TEST-*.xml"); t = f = e = s = 0
    for x in fs:
        r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors")); s += int(r.get("skipped"))
    print(f"{sys.argv[2]}:   {run}: {len(fs)} classes · {t} tests · {f} failures · {e} errors · {s} skipped")
PY
c=$(/usr/bin/grep -c '^context cache:' "$out/build.log"); echo "$label:   witness lines in the log: $c · last two: $(/usr/bin/grep '^context cache:' "$out/build.log" | tail -2 | sed 's/context cache: //' | paste -sd'|' -)"
/usr/bin/grep -o 'port is already allocated' "$out/build.log" | sort | uniq -c | sed "s/^ */$label:   docker said: /"
exit $rc
