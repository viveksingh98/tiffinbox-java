#!/bin/bash
# plants27.sh — ev27 BLOCK (b): plant A (tiffinbox-issuer's application.yaml without its client registration: the whole `client:` block
# removed), plant B (the registration kept, its scope orders.read -> orders.write: the registration no longer grants what the test asks for)
# and the unplanted control, each on its own cp -c copy of the edited anchor, `mvn -o -B clean test` over the whole reactor (the web
# module's tests run in both). Per-test results read off surefire's XML, the failing test's own assertion line printed.
# usage: plants27.sh TREE ROUND
set -u
S=$(cd "$(dirname "$0")" && pwd)
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
src=$1; round=$2
YAML=tiffinbox-issuer/src/main/resources/application.yaml
mk() { local v=$1 w=$S/p-$1-$round; rm -rf "$w"; cp -c -R "$src" "$w"; rm -rf "$w"/*/target
  case $v in
    plant) python3 -I - "$w/$YAML" <<'PY2'
import sys
f=sys.argv[1]; t=open(f).read(); i=t.index("        client:\n"); j=t.index("              scopes: orders.read\n")+len("              scopes: orders.read\n")
n=t[i:j].count("\n"); open(f,"w").write(t[:i]+"        # PLANT: the client registration removed\n"+t[j:]); print("plant: the client registration removed (%d lines)" % n)
PY2
    ;;
    scope) python3 -I - "$w/$YAML" <<'PY2'
import sys
f=sys.argv[1]; t=open(f).read(); old="              scopes: orders.read\n"; n=t.count(old); assert n==1, n
open(f,"w").write(t.replace(old,"              scopes: orders.write\n")); print("plant B (scope): the registered scope orders.read -> orders.write (%d line)" % n)
PY2
    ;;
    control) echo "control: no change";;
  esac; }
run() { local v=$1 w=$S/p-$1-$round log=$S/log/plant-$1-$round.log
  (cd "$w" && mvn -o -B -Dmaven.repo.local="$S/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" -Dmaven.test.failure.ignore=true clean test > "$log" 2>&1); local rc=$?
  local web; web=$(python3 -I - "$w/tiffinbox-web/target/surefire-reports" <<'PY'
import sys,os,re,glob
t=f=e=0
for p in glob.glob(sys.argv[1]+"/TEST-*.xml"):
    m=re.search(r"<testsuite [^>]*>",open(p).read()).group(0); g=lambda k: int(re.search(k+r"=\"([^\"]+)\"",m).group(1)); t+=g("tests"); f+=g("failures"); e+=g("errors")
print("web module (surefire XML): %d tests %dF %dE" % (t,f,e))
PY
)
  echo "$v round $round: mvn exit $rc · Downloading $(grep -c 'Downloading from' "$log") · $web"
  local f=$w/tiffinbox-issuer/target/surefire-reports/TEST-com.tiffinbox.issuer.IssuerTokenTest.xml
  [ -f "$f" ] || { echo "    IssuerTokenTest: no report"; return; }
  python3 -I - "$f" <<'PY'
import sys,re,html
t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1)
print("    IssuerTokenTest: %s tests %sF %sE" % (g("tests"),g("failures"),g("errors")))
for tc in re.finditer(r'<testcase name="(\w+)"[^>]*?(/>|>(.*?)</testcase>)', t, re.S):
    body=tc.group(3) or ""; fm=re.search(r'<(failure|error) message="([^"]*)"[^>]*type="([^"]+)"', body)
    if not fm: print("      %s: green" % tc.group(1)); continue
    msg=re.sub(r"\s+"," ",html.unescape(fm.group(2))); at=re.findall(r"at com\.tiffinbox\.issuer\.(\w+)\.(\w+)\((\w+\.java):(\d+)\)", body)
    print("      %s: %s %s: %s%s" % (tc.group(1), fm.group(1), fm.group(3).rsplit(".",1)[-1], re.sub(r"@[0-9a-f]{6,8}","@<hash>",msg)[:160], (" · at %s:%s" % (at[0][2],at[0][3])) if at else ""))
    causes=re.findall(r"Caused by: ([\w.$]+): ([^\n&]*)", html.unescape(body))
    if causes: print("        deepest cause: %s: %s" % (causes[-1][0].rsplit(".",1)[-1], causes[-1][1][:140]))
PY
}
echo "== plants round $round $(date -u +%FT%TZ) · uptime: $(uptime | sed 's/.*load averages*: //')"
for v in plant scope control; do mk $v; done
for v in plant scope control; do run $v > "$S/log/plant-$v-$round.txt" 2>&1 & done; wait
for v in plant scope control; do cat "$S/log/plant-$v-$round.txt"; done
