#!/bin/bash
# gate.sh — ev38 load gate (copy of c10-unit36/harness/gate.sh) (ev30-finish-prompt's load rule, as EV30B's b-gate.sh): start when the 1-minute AND the 5-minute load are both
# < 8; if that holds the run back more than 10 minutes, start anyway once the 1-minute load is < 12 and SAY SO on the GATE line. uptime
# printed at the head. usage: gate.sh CMD...
loads() { sysctl -n vm.loadavg | awk '{print $2, $3}'; }
t0=$(date +%s); why="1-min and 5-min < 8"
while :; do
  l=$(loads)
  echo "$l" | awk '{exit !($1<8 && $2<8)}' && break
  if [ $(( $(date +%s) - t0 )) -gt 600 ] && echo "$l" | awk '{exit !($1<12)}'; then why="LOAD GATE HELD > 10 min; run anyway at 1-min < 12 (loads $l)"; break; fi
  sleep 15
done
echo "GATE $(date +%T) uptime: $(uptime | sed 's/.*load/load/') ($why) -> $*"
"$@"
