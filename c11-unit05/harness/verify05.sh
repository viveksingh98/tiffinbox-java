#!/bin/bash
# verify05.sh (unit 04's verify04.sh, its own build05.sh + the layer read of L2) TREE LABEL [mvn args] — step B's runner: `mvn clean verify` of TREE's web module WITH the six ITs (Docker on OrbStack, images present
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
DH=unix://$HOME/.orbstack/run/docker.sock bash "$H/build05.sh" "$tree" "$out/build.log" -pl tiffinbox-web -am clean verify "$@" > /dev/null 2>&1; rc=$?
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
# ---- L2: the layer of `verify` (unit 05). The census copy's log carries TWO forks' census lines (default-test, then container-tests): each
# fork numbers its contexts from 1, so the log is cut at the container-tests execution's own Maven line and each half read apart.
awk '/^\[INFO\] --- surefire:[^ ]*:test \(container-tests\) @ tiffinbox-web ---$/{f=1} !f' "$out/build.log" > "$out/half-default.log"
awk '/^\[INFO\] --- surefire:[^ ]*:test \(container-tests\) @ tiffinbox-web ---$/{f=1} f' "$out/build.log" > "$out/half-it.log"
echo "$label: the log cut at the container-tests execution's line: found $(/usr/bin/grep -c '^\[INFO\] --- surefire:[^ ]*:test (container-tests) @ tiffinbox-web ---$' "$out/build.log") · census class lines before / after the cut: $(/usr/bin/grep -c '^CENSUS class=' "$out/half-default.log") / $(/usr/bin/grep -c '^CENSUS class=' "$out/half-it.log")"
echo "$label: -- L2, the container-tests execution's layers (harness/layers05.py over surefire-reports-it + the census lines after the cut):"
python3 -I -B "$H/layers05.py" "$out/half-it.log" "$tree/tiffinbox-web/target/surefire-reports-it" > "$out/l2.txt"; l2=$?
sed "s/^/$label:   /" "$out/l2.txt"; echo "$label:   layers05 exit $l2"
python3 -I -B "$H/layers05.py" "$out/half-default.log" "$tree/tiffinbox-web/target/surefire-reports" > "$out/l1v.txt"; l1=$?
echo "$label: -- the same run's default-test execution, for the 207 (layers05 exit $l1): $(/usr/bin/grep -E '^(SUM of the layers|DERIVED tests that start the whole)' "$out/l1v.txt" | paste -sd'|' -)"
python3 -I - "$out/l1v.txt" "$out/l2.txt" "$label" <<'PY'
import re, sys
a, b, lab = open(sys.argv[1]).read(), open(sys.argv[2]).read(), sys.argv[3]
def full(t): m = re.search(r"^DERIVED tests that start the whole application \(full MOCK \+ full RANDOM_PORT\): (\d+) of (\d+)$", t, re.M); return (int(m.group(1)), int(m.group(2))) if m else (None, None)
fa, ta = full(a); fb, tb = full(b)
if None in (fa, fb): print(f"{lab}: DERIVED (both executions of this verify run): not derivable"); sys.exit()
print(f"{lab}: DERIVED (both executions of this verify run, default-test + container-tests): tests that start the whole application {fa + fb} of {ta + tb} · of them in container-tests: {fb}")
fulls = re.findall(r"^  (\w+) · (\d+) · ctx#\d+ · .* · full (?:MOCK|RANDOM_PORT)$", b, re.M)
print(f"{lab}: container-tests classes on a full context: {len(fulls)} · " + " ".join(f"{c} ({n} test{'s' if n != '1' else ''})" for c, n in fulls))
PY
exit $rc
