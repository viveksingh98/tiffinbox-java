#!/bin/bash
# plants34.sh — ev34 BLOCK (1) plants + controls on the anchor change (tb = after/): each plant ONE edit, nothing else.
# usage: P=... plants34.sh      (twin of c10-unit32/harness/plants32.sh)
#   bean    : the roleHierarchy() bean removed from TiffinBoxSecurity                          -> expected red: ashaReadsTheKitchen
#   prefix  : the bean written in the docs' prefix form withDefaultRolePrefix().role("OWNER").implies("KITCHEN") -> expected red: ashaReadsTheKitchen
#   rule    : /kitchen put back on the owner line (no kitchen line)                             -> expected red: kiranReadsTheKitchen
#   row     : V9__kitchen_user.sql left out                                                     -> expected red: the Kiran tests (no such user)
#   control : the tree as shipped                                                               -> green
#   (the four above run tiffinbox-web's KitchenHierarchyTest only, core built first, its tests filtered out)
#   itline  : CustomerEntityRepositoryIT's history line without "9 kitchen user true" (PostgreSQL in a container, offline) -> expected red
#   itcontrol: the IT as shipped                                                                -> green
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
DIR=tiffinbox-web/src/main/java/com/tiffinbox/web; IT=tiffinbox-web/src/test/java/com/tiffinbox/CustomerEntityRepositoryIT.java
MIG=tiffinbox-core/src/main/resources/db/migration
for v in bean prefix rule row control itline itcontrol; do
  w=$P/p-$v; rm -rf $w; cp -c -R $P/tb $w; rm -rf $w/*/target
  python3 -I - "$w" "$v" <<'PY'
import os, sys
w, v = sys.argv[1:3]
S = f"{w}/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java"
I = f"{w}/tiffinbox-web/src/test/java/com/tiffinbox/CustomerEntityRepositoryIT.java"
def edit(f, old, new):
    s = open(f).read(); assert s.count(old) == 1, (f, old); open(f, "w").write(s.replace(old, new))
BEAN = ('    @Bean\n    static org.springframework.security.access.hierarchicalroles.RoleHierarchy roleHierarchy() {\n'
        '        return org.springframework.security.access.hierarchicalroles.RoleHierarchyImpl.fromHierarchy("OWNER > KITCHEN");\n    }\n\n')
if v == "bean": edit(S, BEAN, "")
if v == "prefix": edit(S, 'RoleHierarchyImpl.fromHierarchy("OWNER > KITCHEN");', 'RoleHierarchyImpl.withDefaultRolePrefix().role("OWNER").implies("KITCHEN").build();')
if v == "rule": edit(S, '                .requestMatchers("/revenue", "/dashboard").hasAuthority("OWNER")\n                // Course 10, unit 34: the kitchen\'s own authority; the owner reaches it through roleHierarchy() (OWNER > KITCHEN)\n                .requestMatchers("/kitchen").hasAuthority("KITCHEN")\n',
                     '                .requestMatchers("/revenue", "/kitchen", "/dashboard").hasAuthority("OWNER")\n')
if v == "row": os.remove(f"{w}/tiffinbox-core/src/main/resources/db/migration/V9__kitchen_user.sql")
if v == "itline": edit(I, '"8 app user true", "9 kitchen user true");', '"8 app user true");')
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (diff -r vs tb, lines starting < or >, and files only in one):"
  diff -r $P/tb $w 2>/dev/null | grep -E '^([<>]|Only in)' | sed -E "s#$P/##g; s/^([<>]) +/\1 /" | cut -c1-200 | sed "s/^/   /"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  case $v in
    it*) (cd $w && env TESTCONTAINERS_RYUK_DISABLED=true mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am verify -Dtest=CustomerEntityRepositoryIT -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
         docker ps -aq --filter label=org.testcontainers=true | xargs docker rm -fv >/dev/null 2>&1; T=CustomerEntityRepositoryIT;;
    *)   (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest=KitchenHierarchyTest -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?; T=KitchenHierarchyTest;;
  esac
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E "^\[ERROR\]   $T\.[A-Za-z]+:[0-9]+" $log | sed -E 's/^\[ERROR\]   /   red: /' | cut -c1-200 | sort
  case $v in it*) grep -oE 'but some elements were not expected:.*' $log | head -1 | cut -c1-120 | sed 's/^/   AssertJ: /';; esac
  rm -rf $w
done
