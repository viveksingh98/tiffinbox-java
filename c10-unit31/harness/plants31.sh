#!/bin/bash
# plants31.sh — ev31 BLOCK (1) plants + control on the anchor change (tb = after/): each plant ONE edit, nothing else; only tiffinbox-web's
# MethodSecurityTest runs (core built first, its tests filtered out). usage: P=... plants31.sh
#   annotation : the @PostFilter line removed from CustomerDirectory.visibleCustomers()        -> expected red: raviSeesOnlyHimself
#   enable     : the @EnableMethodSecurity line removed from TiffinBoxSecurity                   -> expected red: raviSeesOnlyHimself
#   cached     : visibleCustomers() returns customers.findAll() itself (the hook's plant)        -> expected red: theCachedListKeepsEveryCustomerAfterRavisCall
#   control    : the tree as shipped                                                            -> green
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
DIR=tiffinbox-web/src/main/java/com/tiffinbox/web
for v in annotation enable cached control; do
  w=$P/p-$v; rm -rf $w; cp -c -R $P/tb $w; rm -rf $w/*/target
  python3 -I - "$w/$DIR" "$v" <<'PY'
import sys
d, v = sys.argv[1:3]
def edit(name, old, new):
    f = f"{d}/{name}"; s = open(f).read(); assert s.count(old) == 1, (name, old); open(f, "w").write(s.replace(old, new))
if v == "annotation": edit("CustomerDirectory.java", "    @PostFilter(\"filterObject.name() == authentication.name or hasAuthority('OWNER')\")\n", "")
if v == "enable": edit("TiffinBoxSecurity.java", "@org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity\n", "")
if v == "cached": edit("CustomerDirectory.java", "return new ArrayList<>(customers.findAll());", "return customers.findAll();")
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (diff vs tb, lines starting < or >):"
  for f in CustomerDirectory.java TiffinBoxSecurity.java; do diff $P/tb/$DIR/$f $w/$DIR/$f | grep -E '^[<>]' | sed "s/^/   $f /"; done
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest=MethodSecurityTest -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E '^\[ERROR\]   MethodSecurityTest\.[A-Za-z]+:[0-9]+' $log | sed -E 's/^\[ERROR\]   /   red: /' | cut -c1-260 | sort
  rm -rf $w
done
