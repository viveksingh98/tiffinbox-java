#!/bin/bash
# plants41.sh — ev41 BLOCK (4): each test's plant as the brief's ⚑S7-1 names it (the pair's own measured control), ONE edit to the new class
# SecurityTestToolkitTest on a copy of TREE (default tn = after/), then that class run alone; the report read per test case (tc41.py).
# Expected: the planted test RED (expected vs got on its own line), every other test pass. A plant that reddens a neighbour is SAID by the
# per-case lines. PLANTS=... picks some; default all eleven + control (the class as shipped).
#   H2 drop .apply(springSecurity()) on its own MockMvc   C1 ADD .with(csrf())   C2 drop .with(csrf())
#   U1 / J1 / O1 ADD .authorities(owner())   U2 / J2 / O2 drop .authorities(owner())   W1 @WithMockUser -> (authorities = "OWNER")   W2 the reverse
# usage: P=... bash plants41.sh
set -u; : "${P:?}"; TREE=${TREE:-tn}; here="$(cd "$(dirname "$0")" && pwd)"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
K=tiffinbox-web/src/test/java/com/tiffinbox/web/SecurityTestToolkitTest.java
for v in ${PLANTS:-H2 C1 C2 U1 U2 J1 J2 O1 O2 W1 W2 control}; do
  w=$P/p-$v; rm -rf "${w:?}"; cp -c -R "$P/$TREE" "$w"; rm -f "$w"/tiffinbox-web/target/surefire-reports/TEST-*.xml
  python3 -I - "$w/$K" "$v" > "$P/edit-$v.txt" <<'PY'
import sys
f, v = sys.argv[1:3]
E = {
 "H2": ("MockMvc chained = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();", "MockMvc chained = MockMvcBuilders.webAppContextSetup(ctx).build();"),
 "C1": ('logout().with(user("asha")));', 'logout().with(user("asha")).with(csrf()));'),
 "C2": ('logout().with(user("asha")).with(csrf()));', 'logout().with(user("asha")));'),
 "U1": ('customers().with(user("asha")));', 'customers().with(user("asha").authorities(owner())));'),
 "U2": ('customers().with(user("asha").authorities(owner())));', 'customers().with(user("asha")));'),
 "J1": ('customers().with(jwt()));', 'customers().with(jwt().authorities(owner())));'),
 "J2": ('customers().with(jwt().authorities(owner())));', 'customers().with(jwt()));'),
 "O1": ('customers().with(oidcLogin()));', 'customers().with(oidcLogin().authorities(owner())));'),
 "O2": ('customers().with(oidcLogin().authorities(owner())));', 'customers().with(oidcLogin()));'),
 "W1": ("@Test @WithMockUser\n", '@Test @WithMockUser(authorities = "OWNER")\n'),
 "W2": ('@Test @WithMockUser(authorities = "OWNER")\n', "@Test @WithMockUser\n"),
}
if v == "control": print("   (no edit: the class as shipped)"); sys.exit(0)
old, new = E[v]; s = open(f).read(); assert s.count(old) == 1, (v, s.count(old)); open(f, "w").write(s.replace(old, new))
print("   SecurityTestToolkitTest.java: < " + old.strip() + "  > " + new.strip())
PY
  [ $? = 0 ] || { echo "== $v: EDIT FAILED (the substitution did not find its one line)"; continue; }
  echo "== plant $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · files differing from $TREE (target/ aside): $(diff -rq "$P/$TREE" "$w" -x target | wc -l | tr -d ' ') · the edit:"
  cat "$P/edit-$v.txt"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" -pl tiffinbox-web -am test -Dtest=SecurityTestToolkitTest -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  f=$w/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.SecurityTestToolkitTest.xml
  [ -f $f ] && python3 -I "$here/tc41.py" $f | sed 's/^/ /' || { echo "   no report"; grep -E '^\[ERROR\]' $log | head -5 | cut -c1-200; }
  rm -rf "${w:?}"
done
