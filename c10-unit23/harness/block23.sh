#!/bin/bash
# block23.sh — ev23's BLOCK (S10.88): mvn -o -B verify WITH the ITs x3 (each only at load < 8, printed), then plants H, P, W x3 with the control.
# usage: block23.sh TREE   (a cp -c copy of the edited c10-tiffinbox; verify23.sh / plants23.sh / guard.sh beside this file)
S=$(cd "$(dirname "$0")" && pwd); src=$1
load1() { uptime | sed 's/.*load averages*: //' | awk '{print $1}'; }
for i in 1 2 3; do
  n=0; while awk -v l="$(load1)" 'BEGIN{exit !(l>=8)}'; do n=$((n+1)); [ $n -le 40 ] || { echo "load >= 8 for 20 min - verify $i not run"; exit 4; }; echo "  load $(load1) >= 8 - waiting 30 s"; sleep 30; done
  bash "$S/verify23.sh" "$src" v$i; echo "  rc $?"
  grep -E 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+, Time.*ElasticsearchIT' "$S/log/verify-v$i.log" | sed 's/^\[[A-Z]*\] /  ElasticsearchIT (read off the log): /; s/, Time elapsed: [0-9.]* s//'
done
for r in 1 2 3; do bash "$S/plants23.sh" "$src" $r; done
