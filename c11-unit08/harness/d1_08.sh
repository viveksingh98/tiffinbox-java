#!/bin/bash
# d1_08.sh — Course 11 unit 08, BLOCK ev08 item 4: the dev-time app. On a copy of after/ ($P/dev) with its OWN repository clone ($P/m2d):
# first the Javadoc's command as is, BEFORE any install (does it run on a fresh clone?), then `-N install` and `-pl tiffinbox-core install`
# (the brief's hazard), a generated config tree (umask 077, deleted at the end), then `spring-boot:test-run -Dspring-boot.run.main-class=
# devtime.TestTiffinBoxApp` on 127.0.0.1:22170. The guard first; Boot's start lines (durations masked); Flyway's count read off its line;
# the listener by lsof; GET /actuator/health; the bean container's EVENTS by its session; SIGTERM to the app JVM -> kill / die / destroy,
# docker ps -a by session empty, Maven's exit line. Interrupt-safe: the trap (here and receipts.sh's) leaves 0 containers and 0 listeners.
set -u; . "$H/lib08.sh"
T=$P/dev; SEC=$T/tiffinbox-web/secrets; MVNPID=""
d1_trap() { [ -n "$MVNPID" ] && kill -TERM $MVNPID 2>/dev/null
  for p in $(lsof -nP -t -iTCP:22170-22179 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  for id in $(sort -u "$P/sessions.txt" | /usr/bin/grep -E "$SH_UUID"); do c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  rm -rf "$SEC"; }
trap d1_trap EXIT
cp -c -R "$P/after" "$T" 2>/dev/null || cp -R "$P/after" "$T"; cp -c -R "$SEED" "$P/m2d" 2>/dev/null || cp -R "$SEED" "$P/m2d"
echo "EXPECT d1: the guard clean first · the Javadoc's command before any install: refused (tiffinbox-core is in no repository) · installs exit 0 · PostgreSQL as a bean (1 start) · Flyway's count read · the listener 127.0.0.1:22170 only · health UP · SIGTERM -> kill/die/destroy, 0 left, 0 listeners · Maven prints exit code 143"
echo "d1: guard: $(bash "$H/guard08.sh" | tail -1 | sed -E 's/load1 [0-9.]+ · //')"
echo "d1: the seed holds com/tiffinbox: $([ -d "$SEED/com/tiffinbox" ] && echo yes || echo no)"
M2=$P/m2d u08_build "$T" "$P/logs/d1-noinstall.log" -pl tiffinbox-web spring-boot:test-run -Dspring-boot.run.main-class=devtime.TestTiffinBoxApp > /dev/null 2>&1
echo "d1: the Javadoc's command, no install first: maven exit $? · [ERROR] lines naming com.tiffinbox:tiffinbox-core $(/usr/bin/grep '^\[ERROR\]' "$P/logs/d1-noinstall.log" | /usr/bin/grep -c 'com.tiffinbox:tiffinbox-core') · containers started 0 (no app ran)"
M2=$P/m2d u08_build "$T" "$P/logs/d1-ip.log" -N install -DskipTests > /dev/null 2>&1; echo "d1: -N install -DskipTests (own repository clone) · maven exit $? · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$P/logs/d1-ip.log")"
M2=$P/m2d u08_build "$T" "$P/logs/d1-ic.log" -pl tiffinbox-core install -DskipTests > /dev/null 2>&1; echo "d1: -pl tiffinbox-core install -DskipTests · maven exit $? · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$P/logs/d1-ic.log")"
(umask 077; mkdir -p "$SEC/tiffinbox/users"; openssl rand -hex 16 > "$SEC/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$SEC/tiffinbox/remember-me-key"
 for x in asha ravi meera sunil kiran; do openssl rand -hex 16 | tr -d '\n' > "$SEC/tiffinbox/users/$x"; done)
u08_load d1 || exit 0
LOG=$P/logs/d1.log; SINCE=$(( $(date +%s) - 1 ))
DH=$SOCK M2=$P/m2d u08_build "$T" "$LOG" -pl tiffinbox-web spring-boot:test-run -Dspring-boot.run.main-class=devtime.TestTiffinBoxApp -Dspring-boot.run.arguments=--tiffinbox.port=22170 > /dev/null 2>&1 &
MVNPID=$!; ok=0
for i in $(seq 1 240); do sleep 1; /usr/bin/grep -q 'Started TiffinBoxServer' "$LOG" 2>/dev/null && { ok=1; break; }; /usr/bin/grep -q '^EXIT ' "$LOG" 2>/dev/null && break; done
echo "d1: Boot's 'Started' line seen: $([ $ok = 1 ] && echo yes || echo no)"
SID=$($DK events --since "$SINCE" --until "$(date +%s)" --filter type=container --filter label=org.testcontainers=true --filter event=create --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}' | sort -u)
echo "$SID" | /usr/bin/grep -E "$SH_UUID" >> "$P/sessions.txt"
echo "d1: Testcontainers sessions created in the window: $(echo "$SID" | awk 'NF' | wc -l | tr -d ' ') (shape: a UUID each $(echo "$SID" | awk 'NF' | /usr/bin/grep -cvE "$SH_UUID" | sed 's/^0$/yes/'))"
SID=$(echo "$SID" | head -1)
echo "d1: listeners 22170-22179 (lsof): $(lsof -nP -iTCP:22170-22179 -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sort -u | tr '\n' ' ')"
APID=$(lsof -nP -t -iTCP:22170 -sTCP:LISTEN 2>/dev/null | head -1)
echo "d1: the app JVM's listening sockets: $(lsof -nP -a -p ${APID:-0} -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sort -u | wc -l | tr -d ' ') · $(lsof -nP -a -p ${APID:-0} -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sort -u | tr '\n' ' ')"
echo "d1: the container: $($DK ps -a --filter "label=org.testcontainers.sessionId=$SID" --format '{{.Image}} · {{.Ports}}' | sed -E 's/127\.0\.0\.1:[0-9]+->/127.0.0.1:<port>->/g; s/@sha256:[0-9a-f]{64}/@sha256:<digest>/')"
# readiness: Boot logs 'Started' BEFORE ApplicationReadyEvent flips readiness to ACCEPTING_TRAFFIC; a GET in that gap reads 503 OUT_OF_SERVICE
# (EV08c r1, at load). Poll (at most 60, 1 s apart) until 200, then read the status of record; the poll count is run-varying (.r-d1.run only).
for hp in $(seq 1 60); do [ "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:22170/actuator/health)" = 200 ] && break; sleep 1; done; echo "d1: health polls before 200: $hp" >> "$P/varying.txt"
echo "d1: GET /actuator/health -> $(curl -s -o "$P/health.body" -w '%{http_code}' http://127.0.0.1:22170/actuator/health) · body $(head -c 200 "$P/health.body")"
T0=$(date +%s); kill -TERM ${APID:-0} 2>/dev/null; echo "d1: SIGTERM -> the app JVM (the 22170 listener's pid)"
wait $MVNPID; MRC=$?; MVNPID=""; sleep 4; T1=$(date +%s)
echo "d1: maven (spring-boot:test-run) exit $MRC · its line: $(/usr/bin/grep -oE 'Process terminated with exit code: [0-9]+' "$LOG" | head -1) · $(/usr/bin/grep -oE 'BUILD (SUCCESS|FAILURE)' "$LOG" | tail -1)"
echo "d1: start lines:"; /usr/bin/grep -E 'Container is started|Successfully applied|Tomcat started on port|Started TiffinBoxServer' "$LOG" | sed -E 's/^.*\]? *[A-Za-z0-9.$]+ +: //' | sed -E 's/\(execution time [0-9:.]+s\)/(execution time <masked>)/; s/in [0-9.]+ seconds \(process running for [0-9.]+\)/in <N> seconds (process running for <N>)/' | u08_mask | sed 's/^/d1:   /'
echo "d1: Flyway's count read off its line: $(/usr/bin/grep -oE 'Successfully applied [0-9]+ migration' "$LOG" | head -1 | awk '{print $3}')"
echo "EVENTS d1 (session of the bean container, the whole window): $($DK events --since "$SINCE" --until "$T1" --filter type=container --filter "label=org.testcontainers.sessionId=$SID" --format '{{.Action}}' | /usr/bin/grep -E '^(create|start|die|destroy)$' | sort | uniq -c | awk '{printf "%s=%s ",$2,$1}')· kill>=1: $([ "$($DK events --since "$SINCE" --until "$T1" --filter type=container --filter "label=org.testcontainers.sessionId=$SID" --filter event=kill --format x | wc -l | tr -d ' ')" -ge 1 ] && echo yes || echo no) · after the SIGTERM: $($DK events --since "$T0" --until "$T1" --filter type=container --filter "label=org.testcontainers.sessionId=$SID" --format '{{.Action}}' | /usr/bin/grep -E '^(kill|die|destroy)$' | awk '!s[$0]++' | paste -sd' ' -) · image pull events $($DK events --since "$SINCE" --until "$T1" --filter type=image --filter event=pull --format x | wc -l | tr -d ' ')"
echo "d1: kills $($DK events --since "$SINCE" --until "$T1" --filter type=container --filter "label=org.testcontainers.sessionId=$SID" --filter event=kill --format x | wc -l | tr -d ' ')" >> "$P/varying.txt"
echo "d1: after: docker ps -a by the session $($DK ps -aq --filter "label=org.testcontainers.sessionId=$SID" | wc -l | tr -d ' ') · listeners 22170-22179 $(lsof -nP -iTCP:22170-22179 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' ')"
echo "d1: Boot's generated security password lines: $(/usr/bin/grep -c 'generated security password' "$LOG") · the generated config-tree values in the log: $(for f in "$SEC"/tiffinbox/shutdown-token "$SEC"/tiffinbox/remember-me-key "$SEC"/tiffinbox/users/*; do /usr/bin/grep -c -F "$(tr -d '\n' < "$f")" "$LOG"; done | awk '{s+=$1} END{print s+0}') · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$LOG")"
d1_trap; trap - EXIT
echo "d1: trap: containers by the session $($DK ps -aq --filter "label=org.testcontainers.sessionId=$SID" | wc -l | tr -d ' ') · listeners 22170-22179 $(lsof -nP -iTCP:22170-22179 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' ') · the config tree $([ -e "$SEC" ] && echo LEFT || echo gone)"
