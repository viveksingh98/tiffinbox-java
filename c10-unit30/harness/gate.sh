#!/bin/bash
# gate.sh — ev30: wait until the 1-minute AND the 5-minute load are both < 8 (printed), then run the command. Gives up after 40 polls of 15 s.
loads() { sysctl -n vm.loadavg | awk '{print $2, $3}'; }
n=0; while loads | awk '{exit !($1>=8 || $2>=8)}'; do n=$((n+1)); [ $n -le 40 ] || { echo "GATE load $(loads) still >= 8 - not run: $*"; exit 4; }; sleep 15; done
echo "GATE $(date +%T) uptime: $(uptime | sed 's/.*load/load/') (1-min and 5-min < 8) -> $*"
"$@"
