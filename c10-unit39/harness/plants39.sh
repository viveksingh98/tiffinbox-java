#!/bin/bash
# plants39.sh — ev39 BLOCK (1) plants + control on the anchor change (tb = after/): each plant ONE edit, nothing else (copy of
# c10-unit36/harness/plants36.sh, edits and test changed). Each runs tiffinbox-web's SecurityHeadersTest (core built first). usage: P=... plants39.sh
#   csp      : the contentSecurityPolicy(...) line removed from TiffinBoxSecurity's headers(...) call  -> expected red: the CSP assertion lines
#   referrer : the referrerPolicy(...) line removed (its closing parenthesis kept)                    -> expected red: the Referrer-Policy assertion lines
#   control  : the tree as shipped                                                                      -> green
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
for v in ${PLANTS:-csp referrer control}; do
  w=$P/p-$v; rm -rf "${w:?}"; cp -c -R "$P/tb" "$w"; rm -rf "${w:?}"/*/target
  python3 -I - "$w" "$v" > "$P/edit-$v.txt" <<'PY'
import sys
w, v = sys.argv[1:3]
W = f"{w}/tiffinbox-web/src/main/"
def edit(f, old, new):
    s = open(W + f).read(); assert s.count(old) == 1, (f, old); open(W + f, "w").write(s.replace(old, new))
    print("   " + f.split("/")[-1] + ": < " + old.strip().replace("\n", " ") + ("  > " + new.strip() if new else "  (removed)"))
T = "java/com/tiffinbox/web/TiffinBoxSecurity.java"
if v == "csp": edit(T, "                    .contentSecurityPolicy(c -> c.policyDirectives(\"frame-ancestors 'none'\"))\n", "")
if v == "referrer": edit(T, "\n                    .referrerPolicy(r -> r.policy(org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy.SAME_ORIGIN)))\n", ")\n")
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (printed by the substitution itself; files differing from tb: $(diff -rq "${P:?}/tb" "${w:?}" | wc -l | tr -d ' ')):"
  cat "$P/edit-$v.txt"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest='SecurityHeadersTest' -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  grep -E "^\[ERROR\]   SecurityHeadersTest\.[A-Za-z0-9]+:[0-9]+" $log | sed -E 's/^\[ERROR\]   /   red: /' | cut -c1-220 | sort
  rm -rf "${w:?}"
done
