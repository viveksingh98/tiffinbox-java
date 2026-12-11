#!/bin/bash
# lib06.sh — Course 11 unit 06: sourced by harness/life06.sh and exercise/check.sh (never run alone). Needs P (the receipt's scratch folder), H (this
# folder), V (the LABELLED copy of ../c11-unit04/after holding harness/u06/U06LifecycleIT.java). Every container these functions make is a
# Testcontainers PostgreSQL of ONE session; each session id is appended to $P/sessions.txt and each volume name to $P/volumes.txt the moment it
# is known, so receipts.sh's trap removes exactly this run's own (never the org.testcontainers=true label, never another container).
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
SOCK="unix://$HOME/.orbstack/run/docker.sock"
# u06_mvn METHOD LOG HOLDSECONDS — one Surefire container-tests run of one harness method on the labelled copy (offline, Ryuk off, en-US).
u06_mvn() { DH=$SOCK bash "$H/build06.sh" "$V" "$2" -pl tiffinbox-web -am test-compile surefire:test@container-tests \
    -Dtest="U06LifecycleIT#$1" -Dsurefire.failIfNoSpecifiedTests=false \
    -DargLine="-Duser.language=en -Duser.country=US -Duser.home=$P/home -Du06.hold=$3"; }
u06_vols() { $DK volume ls -q | wc -l | tr -d ' '; }
# u06_events SESSION SINCE UNTIL — Docker's events for ONE session (label filter = the printed id), per action, in a fixed order (S11.27)
u06_events() { local a n out=""; local all; all=$($DK events --since "$2" --until "$3" --filter "label=org.testcontainers.sessionId=$1" --filter type=container --format '{{.Action}}' 2>&1)
  for a in create start stop kill die destroy; do n=$(printf '%s\n' "$all" | /usr/bin/grep -cx "$a"); out="$out$a=$n "; done; echo "${out% }"; }
# u06_hold LABEL — start the hold method in the background and wait (up to 300 s) for its session line. Sets: S C FP MP SINCE LOG.
u06_hold() { LOG=$P/logs/$1.log; SINCE=$(( $(date +%s) - 1 )); u06_mvn hold "$LOG" 900 > /dev/null 2>&1 & MP=$!
  local n=0 l=""; while [ $n -lt 300 ]; do l=$(/usr/bin/grep -m1 '^U06LIFE hold session ' "$LOG" 2>/dev/null); [ -n "$l" ] && break
    kill -0 $MP 2>/dev/null || break; sleep 1; n=$((n+1)); done
  S=$(echo "$l" | awk '{print $4}'); C=$(echo "$l" | awk '{print $6}'); FP=$(echo "$l" | awk '{print $8}')
  [ -n "$S" ] && echo "$S" >> "$P/sessions.txt"
  [ -n "$C" ] && $DK inspect --format '{{range .Mounts}}{{.Name}}{{"\n"}}{{end}}' "$C" 2>/dev/null | awk 'NF' >> "$P/volumes.txt"
  [ -n "$S" ]; }
# u06_kill — SIGKILL the fork (only if its command line is inside this run's scratch folder), wait for Maven. Sets RC KILLED.
u06_kill() { KILLED=no; if ps -o args= -p "$FP" 2>/dev/null | /usr/bin/grep -qF "$P/"; then kill -9 "$FP" && KILLED=yes; fi; wait $MP; RC=$?; }
# u06_shapes — assert the shapes the masks replace (ids, session, ports, ages, names, log time / pid): prints the failures, 0 = all held
SH_ID12='^[0-9a-f]{12}$'; SH_ID64='^[0-9a-f]{64}$'; SH_UUID='^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
u06_is() { printf '%s' "$2" | /usr/bin/grep -Eq "$1"; }
