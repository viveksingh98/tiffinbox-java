#!/bin/bash
# block26.sh — ev26's BLOCK (S10.88): mvn -o -B verify WITH the ITs x3 (each only when the 1-minute AND the 5-minute load < 8, printed — #485),
# then plants A, B, C x3 with the control (each round only at 1-minute load < 8). usage: block26.sh TREE
S=$(cd "$(dirname "$0")" && pwd); src=$1
loads() { sysctl -n vm.loadavg | awk '{print $2, $3}'; }
for i in 1 2 3; do
  n=0; while loads | awk '{exit !($1>=8 || $2>=8)}'; do n=$((n+1)); [ $n -le 40 ] || { echo "load >= 8 for 20 min - verify $i not run"; exit 4; }; echo "  load $(loads) >= 8 - waiting 30 s"; sleep 30; done
  echo "  load before verify $i (1-min 5-min): $(loads)"
  bash "$S/verify26.sh" "$src" v$i; echo "  rc $?"
  grep -E 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+, Time.*ElasticsearchIT' "$S/log/verify-v$i.log" | sed 's/^\[[A-Z]*\] /  ElasticsearchIT (read off the log): /; s/, Time elapsed: [0-9.]* s//'
done
# plants: the 1-minute load only (each round's four parallel test JVMs lift the 5-minute average by themselves; ev26's measured choice, README)
for r in 1 2 3; do
  n=0; while loads | awk '{exit !($1>=8)}'; do n=$((n+1)); [ $n -le 40 ] || { echo "load >= 8 for 20 min - plants $r not run"; exit 4; }; echo "  load $(loads) >= 8 - waiting 30 s"; sleep 30; done
  echo "  load before plants round $r (1-min 5-min): $(loads)"
  bash "$S/plants26.sh" "$src" $r
done
