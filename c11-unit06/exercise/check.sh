#!/bin/bash
# exercise/check.sh ANSWER — X1, run by receipts.sh (needs P H V). ANSWER = solution | near-miss-rm-f (the script exercise/ANSWER.sh).
# Makes the BROKEN state fresh for each answer: U06LifecycleIT#hold, its fork SIGKILLed (K1's route) → one leftover of this run's session.
# Reads, before and after the answer: the leftover count by this run's session label AND the volume count (docker volume ls -q | wc -l)
# against the count before the kill run, AND the foreign containers (every container that was not this session's) still present - never an
# exit code alone. Verdicts: SOLVED (0 left, volumes equal, 0 foreign removed) · NOT SOLVED (a leftover) · REFUSED (0 left but a volume left,
# or a foreign container removed). After the verdict a refused answer's volume is removed by the name read off this run's own container.
set -u; E=$(cd "$(dirname "$0")" && pwd); . "$H/lib06.sh"; A=$1
verdict() { local l=$1 v=$2 f=$3
  if [ "$f" != 0 ]; then echo "REFUSED ($f foreign container(s) removed)"; elif [ "$l" != 0 ]; then echo "NOT SOLVED ($l left)";
  elif [ "$v" != "$VOL0" ]; then echo "REFUSED (0 left but the volume count is $v, not $VOL0: a volume left)"; else echo SOLVED; fi; }
VOL0=$(u06_vols); FOR0=$($DK ps -aq --no-trunc | sort)
u06_hold "x-$A" || { echo "$A: no session line from the hold - VOID"; exit 1; }
u06_kill; sleep 3
MV=$($DK inspect --format '{{range .Mounts}}{{.Name}}{{end}}' "$C" 2>/dev/null)
FOR1=$(printf '%s\n' "$FOR0" | /usr/bin/grep -vx "$C")
l=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$S" | wc -l | tr -d ' '); v=$(u06_vols)
echo "broken (for $A): the fork SIGKILLed (its command line inside this run's scratch folder: $KILLED · Maven exit $RC) · left by the run's session $l · volumes before the kill run $VOL0, now $v · $(verdict "$l" "$v" 0)"
T0=$(( $(date +%s) - 1 ))
o=$(DK="$DK" OWN="$S" bash "$E/$A.sh" 2>&1)
sleep 3; T1=$(date +%s)
l=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$S" | wc -l | tr -d ' '); v=$(u06_vols)
gone=$(comm -23 <(printf '%s\n' "$FOR1" | awk 'NF') <($DK ps -aq --no-trunc | sort) | wc -l | tr -d ' ')
echo "$A: exercise/$A.sh printed $(printf '%s\n' "$o" | awk 'NF' | wc -l | tr -d ' ') line(s) · left by the run's session $l · volumes $v (before the kill run $VOL0) · foreign containers removed $gone · EVENTS session <session>: $(u06_events "$S" "$T0" "$T1") · $(verdict "$l" "$v" "$gone")"
if [ -n "$MV" ] && $DK volume inspect "$MV" > /dev/null 2>&1; then $DK volume rm "$MV" > /dev/null 2>&1
  echo "$A: cleanup - the leftover's volume (its name read off this run's own container before the answer) removed after the verdict · volumes now $(u06_vols) · equal to before: $([ "$(u06_vols)" = "$VOL0" ] && echo yes || echo no)"; fi
