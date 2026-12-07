#!/bin/bash
# plants30.sh — ev30 BLOCK (1) plant + control on the anchor change (tb = after/): ONE method word on the owner line, nothing else.
#   plant   : .requestMatchers("/revenue", "/kitchen", "/dashboard").hasRole("OWNER")   -> AuthorityNamesTest expected red on Asha's line
#   control : the owner line as shipped, hasAuthority("OWNER") (one thing changed: the method word) -> green
# Only tiffinbox-web's AuthorityNamesTest runs (core built first, its tests filtered out). usage: P=... plants30.sh
set -u; : "${P:?}"; S=$(cd "$(dirname "$0")" && pwd)
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
SEC=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
OWNER='                .requestMatchers("/revenue", "/kitchen", "/dashboard").hasAuthority("OWNER")'
for v in plant control; do
  w=$P/p-$v; rm -rf $w; cp -c -R $P/tb $w; rm -rf $w/*/target
  python3 -I - "$w/$SEC" "$v" "$OWNER" <<'PY'
import sys
f, v, owner = sys.argv[1:4]
s = open(f).read(); assert s.count(owner + "\n") == 1
if v == "plant": s = s.replace(owner + "\n", owner.replace('hasAuthority("OWNER")', 'hasRole("OWNER")') + "\n")
open(f, "w").write(s)
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (diff vs tb, lines starting < or >):"
  diff $P/tb/$SEC $w/$SEC | grep -E '^[<>]' | sed 's/^/   /'
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest=AuthorityNamesTest -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E '^\[ERROR\]   AuthorityNamesTest\.[A-Za-z]+:[0-9]+' $log | sed -E 's/^\[ERROR\]   /   red: /' | sort
  rm -rf $w
done
