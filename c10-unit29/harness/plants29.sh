#!/bin/bash
# plants29.sh — ev29 BLOCK (2) plant + control on the anchor change (tb): ONE line added to TiffinBoxSecurity's rule list, nothing else.
#   plant   : requestMatchers("/**").authenticated() ABOVE the owner line  -> OwnerRoutesTest expected red on Ravi's three assertion lines
#   control : the SAME line BELOW the owner line (one thing changed: its position)          -> green
# Only tiffinbox-web's OwnerRoutesTest runs (core built first, its tests filtered out). usage: P=... plants29.sh
set -u; : "${P:?}"; S=$(cd "$(dirname "$0")" && pwd)
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
SEC=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
OWNER='                .requestMatchers("/revenue", "/kitchen", "/dashboard").hasAuthority("OWNER")'
BROAD='                .requestMatchers("/**").authenticated()'
for v in plant control; do
  w=$P/p-$v; rm -rf $w; cp -c -R $P/tb $w; rm -rf $w/*/target
  python3 -I - "$w/$SEC" "$v" "$OWNER" "$BROAD" <<'EOF'
import sys
f, v, owner, broad = sys.argv[1:5]
s = open(f).read(); assert s.count(owner + "\n") == 1
s = s.replace(owner + "\n", (broad + "\n" + owner + "\n") if v == "plant" else (owner + "\n" + broad + "\n"))
open(f, "w").write(s)
EOF
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (diff vs tb, lines starting + or -):"
  diff $P/tb/$SEC $w/$SEC | grep -E '^[<>]' | sed 's/^/   /'
  log=$P/log/plant-$v.log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest=OwnerRoutesTest -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E '^\[ERROR\]   OwnerRoutesTest\.[A-Za-z]+:[0-9]+' $log | sed -E 's/^\[ERROR\]   /   red: /' | sort
  rm -rf $w
done
