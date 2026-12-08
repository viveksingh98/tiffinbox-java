#!/bin/bash
# plants35.sh — ev35 BLOCK (1) plants + control on the anchor change (tb = after/): each plant ONE edit, nothing else (twin of
# c10-unit34/harness/plants34.sh). Each runs tiffinbox-web's AuthorizationBugsTest + CustomerAuditByTest (core built first, its tests
# filtered out). usage: P=... plants35.sh
#   read    : the GET line (record + pause read -> billOwner()) removed     -> expected red: raviIsRefusedMeerasRecord, raviIsRefusedAPauseOnMeera
#   pause   : the POST pauses line removed                                  -> expected red: raviIsRefusedAPauseOnMeera
#   patch   : the PATCH line removed                                        -> expected red: raviCannotSetHisOwnPrice (another's row), ashaAddsRaviChanges
#   owners  : the POST owner line removed                                   -> expected red: raviIsRefusedTheOwnersWrites
#   ownget  : the GET owner line (old list + a run) removed                 -> expected red: raviIsRefusedMeerasRecord (old list), raviIsRefusedARun
#   price   : priceIsTheOwners(...) taken out of repo.update                -> expected red: raviCannotSetHisOwnPrice
#   key     : the signed-in name taken out of the key's fingerprint         -> expected red: ashaReplayingRavisKeyIs422
#   control : the tree as shipped                                           -> green
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
for v in ${PLANTS:-read pause patch owners ownget price key control}; do
  w=$P/p-$v; rm -rf "${w:?}"; cp -c -R "$P/tb" "$w"; rm -rf "${w:?}"/*/target
  python3 -I - "$w" "$v" > "$P/edit-$v.txt" <<'PY'
import sys
w, v = sys.argv[1:3]
J = f"{w}/tiffinbox-web/src/main/java/com/tiffinbox/web/"
def edit(f, old, new):
    s = open(J + f).read(); assert s.count(old) == 1, (f, old); open(J + f, "w").write(s.replace(old, new))
    print("   " + f + ": < " + old.strip() + ("  > " + new.strip() if new else "  (removed)"))
L = {"read": '                .requestMatchers(HttpMethod.GET, "/api/v1/customers/{name}", "/api/v1/customers/{name}/pauses/{id}").access(billOwner())\n',
     "pause": '                .requestMatchers(HttpMethod.POST, "/api/v1/customers/{name}/pauses").access(billOwner())\n',
     "patch": '                .requestMatchers(HttpMethod.PATCH, "/api/v1/customers/{name}").access(billOwner())\n',
     "owners": '                .requestMatchers(HttpMethod.POST, "/customers", "/customers/import", "/api/v1/billing-runs").hasAuthority("OWNER")\n',
     "ownget": '                .requestMatchers(HttpMethod.GET, "/customers", "/api/v1/billing-runs/{id}").hasAuthority("OWNER")\n'}
if v in L: edit("TiffinBoxSecurity.java", L[v], "")
if v == "price": edit("CustomerPatches.java", "current -> priceIsTheOwners(current, readBack(patched(patch, current, tests))))", "current -> readBack(patched(patch, current, tests)))")
if v == "key": edit("IdempotencyKeyFilter.java", '            sha.update(("principal " + (who == null ? "-" : who.getName()) + "\\n").getBytes(StandardCharsets.UTF_8));\n', "")
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (printed by the substitution itself; files differing from tb: $(diff -rq "${P:?}/tb" "${w:?}" | wc -l | tr -d ' ')):"
  cat "$P/edit-$v.txt"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest='AuthorizationBugsTest,CustomerAuditByTest' -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E "^\[ERROR\]   (AuthorizationBugsTest|CustomerAuditByTest)\.[A-Za-z0-9]+:[0-9]+" $log | sed -E 's/^\[ERROR\]   /   red: /' | cut -c1-200 | sort
  rm -rf "${w:?}"
done
