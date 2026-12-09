#!/bin/bash
# plants40.sh — ev40 BLOCK (1) plants + control on the anchor change (TREE, default tn = after/): each plant ONE edit, nothing else (copy of
# c10-unit39/harness/plants39.sh, edits and tests changed). Each runs tiffinbox-web's TlsProfileTest and DefaultRunPlainTest (core built first).
#   pwfile     : TlsProfileTest's line that writes the config-tree password file removed (the keystore is still made) -> expected red: TlsProfileTest
#   yamlsecure : server.servlet.session.cookie.secure: true added to application.yaml under same-site: lax          -> expected red: DefaultRunPlainTest's Secure line
#   noprofile  : TlsProfileTest's @ActiveProfiles("tls") line removed (the request then meets a plain server)            -> expected red: TlsProfileTest
#   control    : the tree as shipped                                                                                         -> green
# NOT a plant (the brief, #961): "the profile's secure key removed" - the shipped profile carries no such key; over https Tomcat sets Secure.
# usage: P=... plants40.sh
set -u; : "${P:?}"; TREE=${TREE:-tn}
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
for v in ${PLANTS:-pwfile yamlsecure noprofile control}; do
  w=$P/p-$v; rm -rf "${w:?}"; cp -c -R "$P/$TREE" "$w"; rm -rf "${w:?}"/*/target
  python3 -I - "$w" "$v" > "$P/edit-$v.txt" <<'PY'
import sys
w, v = sys.argv[1:3]
W = f"{w}/tiffinbox-web/src/"
def edit(f, old, new):
    s = open(W + f).read(); assert s.count(old) == 1, (f, old); open(W + f, "w").write(s.replace(old, new))
    print("   " + f.split("/")[-1] + ": < " + old.strip().replace("\n", " ") + ("  > " + new.strip().replace("\n", " ") if new else "  (removed)"))
T = "test/java/com/tiffinbox/web/TlsProfileTest.java"
if v == "pwfile": edit(T, "            Files.writeString(secret, STORE_PASSWORD);\n", "")
if v == "noprofile": edit(T, "@ActiveProfiles(\"tls\")\n", "")
if v == "yamlsecure": edit("main/resources/application.yaml", "        same-site: lax\n", "        same-site: lax\n        secure: true\n")
PY
  echo "== $v $(date +%T) · uptime: $(uptime | sed 's/.*load averages*: //') · the edit (printed by the substitution itself; files differing from $TREE: $(diff -rq "${P:?}/$TREE" "${w:?}" -x target | wc -l | tr -d ' ')):"
  cat "$P/edit-$v.txt"
  log=$P/log/plant-$v.log; mkdir -p $P/log
  (cd $w && mvn -o -B -Dmaven.repo.local="$P/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -pl tiffinbox-web -am test -Dtest='TlsProfileTest,DefaultRunPlainTest' -Dsurefire.failIfNoSpecifiedTests=false > $log 2>&1); rc=$?
  echo "   $v: exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' $log | tail -1) · Downloading $(grep -c 'Downloading from' $log) · $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' $log | tail -1 | sed 's/^\[[A-Z]*\] //')"
  for t in TlsProfileTest DefaultRunPlainTest; do f=$w/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$t.xml
    [ -f $f ] && echo "   $t: $(python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); print(g("tests")+" tests, "+g("failures")+" failures, "+g("errors")+" errors")' $f)" || echo "   $t: no report"; done
  echo "   the plant's test log names 'Error creating SSLContext': $(cat $log $w/tiffinbox-web/target/surefire-reports/*.txt 2>/dev/null | grep -c 'Error creating SSLContext') lines (the mvn log + surefire's report files)"
  grep -E "^\[ERROR\]   (TlsProfileTest|DefaultRunPlainTest)\.[A-Za-z0-9]+(:[0-9]+)?" $log | sed -E 's/^\[ERROR\]   /   red: /' | sed -E 's/(https?:\/\/[a-z0-9.]+:)[0-9]+/\1<port>/g; s/@[0-9a-f]{6,}/@<hash>/g' | cut -c1-200 | sort
  rm -rf "${w:?}"
done
