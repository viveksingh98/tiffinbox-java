#!/bin/bash
# plants36.sh — ev36 BLOCK (1) plants + control on the anchor change (tb = after/): each plant ONE edit, nothing else (twin of
# c10-unit35/harness/plants35.sh). Each runs tiffinbox-web's CsrfSameSiteTest (core built first, its tests filtered out). usage: P=... plants36.sh
#   key     : the same-site line removed from application.yaml                    -> expected red: sessionCookieIsSameSiteLax (its SameSite assertion)
#   csrfoff : .csrf(c -> c.disable()) planted into TiffinBoxSecurity's chain      -> expected red: forgedFormPostIsRefused (its 403 assertion)
#   control : the tree as shipped                                                 -> green
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
for v in ${PLANTS:-key csrfoff control}; do
  w=$P/p-$v; rm -rf "${w:?}"; cp -c -R "$P/tb" "$w"; rm -rf "${w:?}"/*/target
  python3 -I - "$w" "$v" > "$P/edit-$v.txt" <<'PY'
import sys
w, v = sys.argv[1:3]
W = f"{w}/tiffinbox-web/src/main/"
def edit(f, old, new):
    s = open(W + f).read(); assert s.count(old) == 1, (f, old); open(W + f, "w").write(s.replace(old, new))
    print("   " + f.split("/")[-1] + ": < " + old.strip().replace("\n", " ") + ("  > " + new.strip() if new else "  (removed)"))
if v == "key": edit("resources/application.yaml", "      cookie:\n        same-site: lax\n", "")
if v == "csrfoff": edit("java/com/tiffinbox/web/TiffinBoxSecurity.java", "            .formLogin(Customizer.withDefaults())\n",
                        "            .csrf(c -> c.disable()).formLogin(Customizer.withDefaults())\n")
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (printed by the substitution itself; files differing from tb: $(diff -rq "${P:?}/tb" "${w:?}" | wc -l | tr -d ' ')):"
  cat "$P/edit-$v.txt"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest='CsrfSameSiteTest' -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E "^\[ERROR\]   CsrfSameSiteTest\.[A-Za-z0-9]+:[0-9]+" $log | sed -E 's/^\[ERROR\]   /   red: /' | cut -c1-220 | sort
  rm -rf "${w:?}"
done
