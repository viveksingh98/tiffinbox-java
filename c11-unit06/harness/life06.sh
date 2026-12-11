#!/bin/bash
# life06.sh — Course 11 unit 06, BLOCK ev06 items 1-4 on ONE receipt (containers on, loopback, Ryuk off by env): a PostgreSQL held by
# U06LifecycleIT#hold → C1-C3 (ps / inspect / logs) while the JVM is alive → K1 the fork SIGKILLed (Surefire's lines, the container still up by
# its session label, Docker's EVENTS for that session) → C4 `docker rm -fv` by session id (0 left, the volume count before = after) → L1 the
# same container never stopped by the test (#leak), a normal JVM exit → R1 Testcontainers' Ryuk line and where Ryuk is switched off.
# Prints the capture: every id, session, port, status age, random name, log time / pid MASKED, each shape asserted first (a failed shape is
# printed as SHAPE FAILED and the value is still never printed). Needs P H V (receipts.sh). Raw logs stay in $P/logs.
set -u; . "$H/lib06.sh"
fail=0; bad() { echo "  SHAPE FAILED: $1"; fail=1; }
PULL0=$(( $(date +%s) - 1 ))
echo "== the held container: U06LifecycleIT#hold (harness/u06/, package u06 - outside com.tiffinbox) on a LABELLED copy of ../c11-unit04/after;"
echo "   Surefire's container-tests execution, offline; TESTCONTAINERS_RYUK_DISABLED=true by env; PostgreSQL by the anchor's digest on 127.0.0.1, a port Docker picks"
VOL0=$(u06_vols); FOR0=$($DK ps -aq --no-trunc | sort)
u06_hold k1 || { echo "K1: no session line from the hold - VOID (the container did not start)"; exit 1; }
C12=$(printf '%s' "$C" | cut -c1-12)
u06_is "$SH_UUID" "$S" || bad "session id"; u06_is "$SH_ID64" "$C" || bad "container id"; u06_is '^[0-9]+$' "$FP" || bad "fork pid"
echo "shapes before masking: session = a UUID, container = 64 hex, the fork's pid = digits: $([ $fail = 0 ] && echo held || echo NOT held)"
echo
echo "== C1-C3: three of the four commands, run from outside while the test JVM is alive"
raw=$($DK ps -a --filter "label=org.testcontainers.sessionId=$S" --format '{{.ID}}|{{.Image}}|{{.Status}}|{{.Ports}}|{{.Names}}')
rows=$(printf '%s\n' "$raw" | awk 'NF' | wc -l | tr -d ' ')
IFS='|' read -r id img st po nm <<EOF
$raw
EOF
[ "$id" = "$C12" ] || bad "ps ID is not the container's 12-hex id"; u06_is '^Up [0-9a-zA-Z ]+$' "$st" || bad "status age"
u06_is '^127\.0\.0\.1:[0-9]+->5432/tcp$' "$po" || bad "ports"; u06_is '^[a-z]+_[a-z]+$' "$nm" || bad "random name"
PORT=$(printf '%s' "$po" | sed -E 's/^127\.0\.0\.1:([0-9]+)->.*/\1/')
echo "C1 \$ docker ps -a --filter label=org.testcontainers.sessionId=<session> --format '{{.ID}}|{{.Image}}|{{.Status}}|{{.Ports}}|{{.Names}}'"
echo "   rows $rows · <id12>|$img|$(printf '%s' "$st" | sed -E 's/^Up .*/Up <age>/')|$(printf '%s' "$po" | sed "s/:$PORT->/:<port>->/")|<name>"
nl=$($DK inspect --format '{{len .Config.Labels}}' "$C")
lab=$($DK inspect --format '{{json .Config.Labels}}' "$C" | sed "s/$S/<session>/g")
cimg=$($DK inspect --format '{{.Config.Image}}' "$C"); iid=$($DK inspect --format '{{.Image}}' "$C")
nm2=$($DK inspect --format '{{len .Mounts}}' "$C"); mt=$($DK inspect --format '{{range .Mounts}}{{.Type}} {{.Destination}} {{.Name}};{{end}}' "$C")
mname=$(printf '%s' "$mt" | awk '{print $3}' | tr -d ';'); u06_is "$SH_ID64" "$mname" || bad "volume name"
pb=$($DK inspect --format '{{json .HostConfig.PortBindings}}' "$C"); np=$($DK inspect --format '{{json .NetworkSettings.Ports}}' "$C")
ar=$($DK inspect --format '{{.HostConfig.AutoRemove}}' "$C")
envs=$($DK inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$C" | /usr/bin/grep '^POSTGRES_')
pw=$(printf '%s\n' "$envs" | /usr/bin/grep '^POSTGRES_PASSWORD=' | cut -d= -f2-); u06_is '^[A-Za-z0-9]+$' "$pw" || bad "password shape"
echo "C2 \$ docker inspect <id>"
echo "   labels: $nl · {{json .Config.Labels}} = $lab"
echo "   Config.Image = $cimg · the same reference in the anchor's PostgreSQL ITs: $(/usr/bin/grep -rlF "$cimg" ../c11-tiffinbox/tiffinbox-web/src/test 2>/dev/null | wc -l | tr -d ' ') files"
echo "   Image = $iid"
echo "   Mounts: $nm2 · $(printf '%s' "$mt" | sed -E 's/ [0-9a-f]{64};/ <volume>;/g') (an anonymous volume: the image declares $($DK image inspect --format '{{json .Config.Volumes}}' "$cimg"))"
echo "   HostConfig.PortBindings = $pb · NetworkSettings.Ports = $(printf '%s' "$np" | sed "s/\"$PORT\"/\"<port>\"/g") · AutoRemove = $ar"
echo "   Config.Env, the POSTGRES_ names: $(printf '%s\n' "$envs" | cut -d= -f1 | LC_ALL=C sort | tr '\n' ' ')· POSTGRES_PASSWORD=<pw> (Testcontainers' value, its shape [A-Za-z0-9]+ asserted, never printed)"
lg=$($DK logs "$C" 2>&1); nr=$(printf '%s\n' "$lg" | /usr/bin/grep -c 'database system is ready to accept connections')
last=$(printf '%s\n' "$lg" | /usr/bin/grep 'database system is ready to accept connections' | tail -1)
u06_is '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3} UTC \[[0-9]+\] LOG:  database system is ready to accept connections$' "$last" || bad "log line"
echo "C3 \$ docker logs <id>  (the ready line)"
echo "   lines 'database system is ready to accept connections': $nr · the last: $(printf '%s' "$last" | sed -E 's/^[0-9-]+ [0-9:.]+ UTC \[[0-9]+\]/<time> UTC [<pid>]/')"
echo "   the password in the container's log: $(printf '%s\n' "$lg" | /usr/bin/grep -cF "$pw") lines"
VOLH=$(u06_vols)
echo
echo "== K1 — the SIGKILL leftover (Ryuk off)"
u06_kill
echo "K1 kill -9 <the fork's pid, as the test printed it> · its command line inside this run's scratch folder: $KILLED · Maven exit $RC"
echo "K1 Surefire: $(/usr/bin/grep -m1 -o 'The forked VM terminated without properly saying goodbye\. VM crash or System\.exit called?' "$LOG") ($(/usr/bin/grep -c 'The forked VM terminated without properly saying goodbye' "$LOG") lines)"
echo "K1 Surefire: $(/usr/bin/grep -m1 -o 'Process Exit Code: 137' "$LOG") ($(/usr/bin/grep -c 'Process Exit Code: 137' "$LOG") lines)"
echo "K1 the test's own stop line ('U06LIFE hold stopped by the test') in the log: $(/usr/bin/grep -c '^U06LIFE hold stopped by the test' "$LOG")"
sleep 3; NOW=$(date +%s)
raw2=$($DK ps -a --filter "label=org.testcontainers.sessionId=$S" --format '{{.ID}}|{{.Status}}|{{.Ports}}')
left=$(printf '%s\n' "$raw2" | awk 'NF' | wc -l | tr -d ' ')
IFS='|' read -r id2 st2 po2 <<EOF
$raw2
EOF
echo "K1 \$ docker ps -a --filter label=org.testcontainers.sessionId=<session>  (after the kill, read after S11.27's wait, once Maven returned)"
if [ "$left" = 0 ]; then echo "   rows 0 · the container is GONE"; else
  [ "$id2" = "$C12" ] || bad "K1 ps id"; echo "   rows $left · $( [ "$id2" = "$C12" ] && echo '<id12> (the same container as C1)' || echo '<id12> (NOT the container of C1)')|$(printf '%s' "$st2" | sed -E 's/^Up [0-9a-zA-Z ]+$/Up <age>/')|$(printf '%s' "$po2" | sed "s/:$PORT->/:<port>->/")"; fi
echo "K1 EVENTS session <session> (label filter = the session the test printed), the run's start to the kill + S11.27's wait: $(u06_events "$S" "$SINCE" "$NOW")"
echo "K1 volumes: before the run $VOL0 · while held $VOLH · after the kill $(u06_vols)"
echo
echo "== C4 — the fourth command: remove by the session id, volume included"
T2=$(( $(date +%s) - 1 ))
rm4=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$S" | xargs $DK rm -fv 2>&1)
echo "C4 \$ docker ps -aq --filter label=org.testcontainers.sessionId=<session> | xargs docker rm -fv"
echo "   printed: $(printf '%s\n' "$rm4" | awk 'NF' | wc -l | tr -d ' ') line(s) · $(printf '%s\n' "$rm4" | awk 'NF' | sed "s/^$C12\$/<id12>/" | tr '\n' ' ')"
sleep 3; NOW2=$(date +%s)
echo "C4 left by the session label: $($DK ps -aq --filter "label=org.testcontainers.sessionId=$S" | wc -l | tr -d ' ') · the container's volume: $($DK volume inspect "$mname" > /dev/null 2>&1 && echo still there || echo gone)"
echo "C4 EVENTS session <session>, rm -fv to + S11.27's wait: $(u06_events "$S" "$T2" "$NOW2")"
VOL1=$(u06_vols); echo "C4 volumes (docker volume ls -q | wc -l): before the run $VOL0 · after rm -fv $VOL1 · equal: $([ "$VOL0" = "$VOL1" ] && echo yes || echo no)"
echo
echo "== L1 — the normal exit: U06LifecycleIT#leak starts the same PostgreSQL and never stops it; the JVM exits normally"
echo "L1 stop() calls in the leak method's source: $(sed -n '/void leak()/,/^    }/p' "$H/u06/U06LifecycleIT.java" | /usr/bin/grep -c '\.stop()')"
VOLL=$(u06_vols); SL=$(( $(date +%s) - 1 )); u06_mvn leak "$P/logs/l1.log" 0 > /dev/null 2>&1; RCL=$?; END=$(date +%s)
S2=$(/usr/bin/grep -m1 '^U06LIFE leak session ' "$P/logs/l1.log" | awk '{print $4}'); [ -n "$S2" ] && echo "$S2" >> "$P/sessions.txt"
u06_is "$SH_UUID" "$S2" || bad "L1 session id"
sleep 3; NOWL=$(date +%s)
dt=$($DK events --since "$SL" --until "$NOWL" --filter "label=org.testcontainers.sessionId=$S2" --filter type=container --filter event=destroy --format '{{.Time}}' | tail -1)
echo "L1 Maven exit $RCL · the summary line '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0': $(/usr/bin/grep -cx '\[INFO\] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0' "$P/logs/l1.log") · the session line printed: $([ -n "$S2" ] && echo yes || echo no) · a different session from K1's: $([ "$S2" != "$S" ] && echo yes || echo no)"
echo "L1 \$ docker ps -a --filter label=org.testcontainers.sessionId=<session>  (read after S11.27's wait, once Maven returned): rows $($DK ps -aq --filter "label=org.testcontainers.sessionId=$S2" | wc -l | tr -d ' ')"
echo "L1 EVENTS session <session>, the run's start to its end + S11.27's wait: $(u06_events "$S2" "$SL" "$NOWL")"
echo "L1 the destroy event before Maven returned: $([ -n "$dt" ] && [ "$dt" -le "$END" ] && echo yes || echo no) · volumes before $VOLL · after $(u06_vols) · equal: $([ "$VOLL" = "$(u06_vols)" ] && echo yes || echo no)"
echo "L1 READ (the jar, not a capture of who ran): org/testcontainers/utility/JVMHookResourceReaper.class in the run's testcontainers-2.0.5.jar: $(unzip -l "$P/m2/org/testcontainers/testcontainers/2.0.5/testcontainers-2.0.5.jar" 2>/dev/null | /usr/bin/grep -c 'org/testcontainers/utility/JVMHookResourceReaper.class')"
echo
echo "== R1 — Ryuk"
echo "R1 Testcontainers' line, as this run prints it: $(/usr/bin/grep -m1 -o '^Ryuk has been disabled\..*' "$LOG") (K1 log $(/usr/bin/grep -c '^Ryuk has been disabled\.' "$LOG") · L1 log $(/usr/bin/grep -c '^Ryuk has been disabled\.' "$P/logs/l1.log"))"
echo "R1 where Ryuk is switched off: c11-unit06/receipts.sh:$(/usr/bin/grep -n '^export DOCKER_HOST=.* TESTCONTAINERS_RYUK_DISABLED=true$' "$H/../receipts.sh" | cut -d: -f1) and harness/build06.sh:$(/usr/bin/grep -n 'TESTCONTAINERS_RYUK_DISABLED=true' "$H/build06.sh" | cut -d: -f1) (env) · the tree's own instruction: ../c11-tiffinbox/README.md:$(/usr/bin/grep -n '^export TESTCONTAINERS_RYUK_DISABLED=true$' ../c11-tiffinbox/README.md | cut -d: -f1) · TESTCONTAINERS_RYUK_DISABLED in the tree's poms / src / properties: $(/usr/bin/grep -rl 'RYUK' ../c11-tiffinbox --include=pom.xml --include='*.java' --include='*.properties' --include='*.yaml' 2>/dev/null | wc -l | tr -d ' ') files"
echo "R1 Ryuk ON: NOT MEASURED - images named testcontainers/ryuk on this machine: $($DK image ls -q 'testcontainers/ryuk' | wc -l | tr -d ' ') (starting it would pull; nothing is pulled)"
echo
echo "== the window: image pull events since this part began: $($DK events --since "$PULL0" --until "$(date +%s)" --filter type=image --filter event=pull --format '{{.Action}}' | wc -l | tr -d ' ') · containers present before this part and gone after: $(comm -23 <(echo "$FOR0" | awk 'NF') <($DK ps -aq --no-trunc | sort) | wc -l | tr -d ' ')"
echo "shapes: $([ $fail = 0 ] && echo 'every mask shape held' || echo 'SHAPE FAILED')"
exit $fail
