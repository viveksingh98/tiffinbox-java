#!/bin/bash
# run41.sh — ev41 BLOCK (1) (twin of the S7 probe's scripts/run41.sh, which ran its LABELLED probe class): ONE surefire run of the anchor's
# NEW class SecurityTestToolkitTest alone on TREE (default tn = after/, the edited anchor), offline (build.sh); its report read per test
# case (tc41.py: pass / RED + expected vs got). MockMvc binds no port. usage: P=... TREE=tn bash run41.sh RUN   (RUN = r0 / r1 / r2 / r3)
# CLASS=... runs another class of the same tree the same way (the harness run uses it); ARGLINE=... replaces the test JVM's argLine (the
# pom's own is "-Duser.language=en -Duser.country=US"; the harness's chain=on run adds -Dunit41.chain=on to it).
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"; run=$1; TREE=${TREE:-tn}; CLASS=${CLASS:-SecurityTestToolkitTest}
echo "run41 $run head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$here/guard.sh" | tail -1
rm -f "$P/$TREE"/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$CLASS.xml
TAG=$TREE-$CLASS-$run bash "$here/build.sh" $TREE test -pl tiffinbox-web -am -Dtest=$CLASS -Dsurefire.failIfNoSpecifiedTests=false ${ARGLINE:+"-DargLine=$ARGLINE"} | grep -vE '^  reactor'
log=$P/log/build-$TREE-$CLASS-$run.log
f=$P/$TREE/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$CLASS.xml
[ -f "$f" ] && python3 -I "$here/tc41.py" "$f" || echo "  report: none for $CLASS"
grep -oE 'U41ROW .*' "$log" | sort | sed 's/^/  /'
echo "run41 $run tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
