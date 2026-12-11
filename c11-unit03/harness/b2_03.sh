#!/bin/bash
# b2_03.sh — Course 11 unit 03's BLOCK 2 receipt part: "the tree's own slice tests", CONTAINERS ON, labelled as such. Only the three ITs
# the table needs (RedisDatastoreIT, MongoDatastoreIT, ElasticsearchIT), with their own @Import / @ServiceConnection / @ActiveProfiles,
# run by name in tiffinbox-web's default-test execution (`clean test -Dtest=…`: a named -Dtest overrides the execution's includes; the
# whole `verify` is not needed for a census), on a fresh copy of after/ + the census (spring.factories key). Docker on OrbStack, images
# present by digest, no pull, Ryuk off by env, loopback with a Docker-picked port as unit 02's ITs bind them. A poller reads `docker ps`
# once a second (each container's Ports, its shape asserted BEFORE the port is masked); cleanup by the run's OWN Testcontainers session
# ids (unit 02's verify02.sh form), never by the org.testcontainers=true label. The 1-minute load goes to the .run file, never here.
# Prints counts and the census rows; never a port, a container id or a session id.
set -u; : "${P:?}" "${H:?}"
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
d=$P/tb2; rm -rf "$d"; cp -c -R "$P/after" "$d" 2>/dev/null || cp -R "$P/after" "$d"; rm -rf "$d"/*/target
t=$d/tiffinbox-web/src/test; mkdir -p "$t/java/census"; cp "$H/census/Census.java" "$t/java/census/"
sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$t/resources/META-INF/spring.factories"; rm -f "$t/resources/META-INF/spring.factories.bak"
ITS="RedisDatastoreIT,MongoDatastoreIT,ElasticsearchIT"
echo "== BLOCK 2 — \"the tree's own slice tests\" (CONTAINERS ON; the census definition is BLOCK 1's, printed below; these rows carry each IT's own @Import / @ServiceConnection / profile, so they are NOT Block 1's bare rows)"
echo "  the LABELLED tree vs after/ (target/ excluded): $(diff -rq --exclude=target "$P/after" "$d" | sed -E "s#$P/##g; s#^Only in ([^:]*): #\1/#; s#^Files .*/(spring.factories) and .*#\1 (changed)#" | sed 's#.*/src/test/##' | LC_ALL=C sort | paste -sd' ' -)"
for c in RedisDatastoreIT MongoDatastoreIT ElasticsearchIT; do f=$(find "$d/tiffinbox-web/src/test/java" -name "$c.java"); echo "  $c's class annotations: $(awk '/^class /{exit} /^@/{print}' "$f" | sed 's/^\*\///' | paste -sd' ' -) · @ServiceConnection fields: $(/usr/bin/grep -c '@ServiceConnection' "$f")"; done
vb=$($DK volume ls -q | wc -l | tr -d ' '); ib=$($DK images -q | wc -l | tr -d ' ')
echo "b2 load1 $(sysctl -n vm.loadavg | awk '{print $2}')" >> "$P/loads.txt"
since=$(date +%s); rm -f "$P/b2.stop"
( while [ ! -f "$P/b2.stop" ]; do $DK ps -a --format '{{.Names}}|{{.Ports}}|{{.Label "org.testcontainers.sessionId"}}|{{.Image}}' 2>/dev/null | awk -F'|' '$3!=""'; sleep 1; done ) > "$P/b2.ports.raw" &
pp=$!
DH=unix://$HOME/.orbstack/run/docker.sock bash "$H/build03.sh" "$d" "$P/logs/b2.log" -pl tiffinbox-web -am clean test -Dsurefire.runOrder=alphabetical \
  "-Dtest=$ITS" -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true "-DargLine=-Duser.language=en -Duser.country=US" > /dev/null 2>&1; rc=$?
touch "$P/b2.stop"; wait $pp 2>/dev/null; until=$(date +%s)
ids=$( { cut -d'|' -f3 "$P/b2.ports.raw"; $DK events --since $since --until $until --filter event=create --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}'; } | awk 'NF' | sort -u)
left=0; starts=0
for id in $ids; do n=$($DK events --since $since --until $until --filter label=org.testcontainers.sessionId=$id --filter event=start --format x | wc -l | tr -d ' ')
  starts=$((starts+n)); c=$($DK ps -aq --filter label=org.testcontainers.sessionId=$id); [ -n "$c" ] && { left=$((left+$(echo $c | wc -w))); $DK rm -fv $c > /dev/null 2>&1; }; done
echo "  maven exit $rc · Testcontainers sessions seen $(echo $ids | wc -w | tr -d ' ') · container starts by those sessions $starts · left after the run $left (removed by session id) · volumes unchanged: $([ "$vb" = "$($DK volume ls -q | wc -l | tr -d " ")" ] && echo yes || echo NO) · images unchanged: $([ "$ib" = "$($DK images -q | wc -l | tr -d " ")" ] && echo yes || echo NO)"
python3 -I - "$P/b2.ports.raw" <<'PY'
import re, sys
seen = {}
for line in open(sys.argv[1]):
    p = line.rstrip("\n").split("|")
    if len(p) < 4 or not p[1]: continue
    m = re.search(r"->(\d+)/tcp", p[1]); inner = {"6379": "Redis", "27017": "MongoDB", "9200": "Elasticsearch"}.get(m.group(1) if m else "", "other")
    seen.setdefault(p[0], (p[1], inner))
bad = 0
for name, (ports, img) in sorted(seen.items(), key=lambda kv: kv[1][1]):
    parts = [x.strip() for x in ports.split(",") if "->" in x]
    ok = len(parts) == 1 and re.fullmatch(r"127\.0\.0\.1:\d+->\d+/tcp", parts[0]) is not None
    bad += not ok
    print(f"  the {img} container: Ports {re.sub(r':[0-9]+->', ':<port>->', ports)} -> {'published on loopback only, one port (shape asserted before masking)' if ok else 'NOT loopback-only / not one published port'}")
print(f"  containers with Ports {len(seen)} · one published port each, on loopback only: {len(seen) - bad} · other: {bad}")
PY
python3 -I "$H/sum03.py" "$P/logs/b2.log" "$d/tiffinbox-web/target/surefire-reports" "$d/tiffinbox-web/pom.xml" "$P/m2" | sed 's/^/  /'
rm -rf "$d"
