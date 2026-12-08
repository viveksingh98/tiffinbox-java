#!/bin/bash
# plants32.sh — ev32 BLOCK (1) plants + control on the anchor change (tb = after/): each plant ONE edit, nothing else; only tiffinbox-web's
# OwnershipTest runs (core built first, its tests filtered out). usage: P=... plants32.sh   (twin of c10-unit31/harness/plants31.sh)
#   rule    : the ownership rule line removed from TiffinBoxSecurity                         -> expected red: raviIsRefusedMeerasBill, ...BillLink
#   owner   : billOwner()'s owner branch removed (owner = false)                             -> expected red: ashaGetsMeerasBill
#   link    : bill-link left out of the rule's matcher                                       -> expected red: raviIsRefusedMeerasBillLink
#   anon    : billOwner()'s signed-in check removed                                          -> expected red: anonymousIsAskedToSignIn
#   signed  : the signed download ruled per name too (added to the rule's matcher)           -> expected red: aSignedLinkIsItsOwnProof
#   control : the tree as shipped                                                            -> green
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
DIR=tiffinbox-web/src/main/java/com/tiffinbox/web
for v in rule owner link anon signed control; do
  w=$P/p-$v; rm -rf $w; cp -c -R $P/tb $w; rm -rf $w/*/target
  python3 -I - "$w/$DIR" "$v" <<'PY'
import sys
d, v = sys.argv[1:3]
def edit(name, old, new):
    f = f"{d}/{name}"; s = open(f).read(); assert s.count(old) == 1, (name, old); open(f, "w").write(s.replace(old, new))
R = '                .requestMatchers("/api/v1/customers/{name}/bill", "/api/v1/customers/{name}/bill-link").access(billOwner())\n'
if v == "rule": edit("TiffinBoxSecurity.java", R, "")
if v == "owner": edit("TiffinBoxSecurity.java", 'boolean owner = user.getAuthorities().stream().anyMatch(a -> "OWNER".equals(a.getAuthority()));', "boolean owner = false;")
if v == "link": edit("TiffinBoxSecurity.java", R, R.replace(', "/api/v1/customers/{name}/bill-link"', ""))
if v == "anon": edit("TiffinBoxSecurity.java", "            if (!signedIn.isAuthenticated(user)) {\n                return new org.springframework.security.authorization.AuthorizationDecision(false);\n            }\n", "")
if v == "signed": edit("TiffinBoxSecurity.java", R, R.replace('"/api/v1/customers/{name}/bill-link")', '"/api/v1/customers/{name}/bill-link", "/api/v1/customers/{name}/bill/signed")'))
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (diff vs tb, lines starting < or >):"
  diff $P/tb/$DIR/TiffinBoxSecurity.java $w/$DIR/TiffinBoxSecurity.java | grep -E '^[<>]' | sed -E 's/^([<>]) +/\1 /' | cut -c1-200 | sed "s/^/   TiffinBoxSecurity.java /"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest=OwnershipTest -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E '^\[ERROR\]   OwnershipTest\.[A-Za-z]+:[0-9]+' $log | sed -E 's/^\[ERROR\]   /   red: /' | cut -c1-200 | sort
  rm -rf $w
done
