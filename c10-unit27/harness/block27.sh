#!/bin/bash
# block27.sh — ev27's BLOCK (S10.88 / §U27 order (1)): mvn -o -B verify WITH the ITs x3 (each only when the 1-minute AND the 5-minute load < 8,
# printed), then the plant with its control (only at 1-minute load < 8). usage: block27.sh TREE
S=$(cd "$(dirname "$0")" && pwd); src=$1
loads() { sysctl -n vm.loadavg | awk '{print $2, $3}'; }
for i in 1 2 3; do
  n=0; while loads | awk '{exit !($1>=8 || $2>=8)}'; do n=$((n+1)); [ $n -le 40 ] || { echo "load >= 8 for 20 min - verify $i not run"; exit 4; }; echo "  load $(loads) >= 8 - waiting 30 s"; sleep 30; done
  echo "  load before verify $i (1-min 5-min): $(loads)"
  bash "$S/verify27.sh" "$src" v$i; echo "  rc $?"
done
n=0; while loads | awk '{exit !($1>=8)}'; do n=$((n+1)); [ $n -le 40 ] || { echo "load >= 8 for 20 min - plants not run"; exit 4; }; echo "  load $(loads) >= 8 - waiting 30 s"; sleep 30; done
echo "  load before the plant round (1-min 5-min): $(loads)"
bash "$S/plants27.sh" "$src" 1
