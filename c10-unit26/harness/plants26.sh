#!/bin/bash
# plants26.sh — ev26 BLOCK: plants A, B, C and the unplanted control, each on its own cp -c copy of the edited anchor, units 25's and 26's
# five resource-server tests run offline (mvn -o -B test -Dtest=...). A = the opaque branch removed (the else-if block gone); B = opaqueToken()
# called unconditionally (a bare else); C = the yaml key renamed (introspection-uri -> introspection-url). Each variant prints per-test results
# (read off surefire's XML) and the failing test's own assertion line.
# usage: plants26.sh TREE ROUND
set -u
S=$(cd "$(dirname "$0")" && pwd)
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
src=$1; round=$2
TESTS=ResourceServerOpaqueTest,OpaqueProfileYamlTest,ResourceServerJwtTest,NoResourceServerByDefaultTest,ResourceServerProfileYamlTest
YAML=tiffinbox-web/src/main/resources/application-opaque.yaml
SEC=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
mk() { local v=$1 w=$S/p-$1-$round; rm -rf "$w"; cp -c -R "$src" "$w"; rm -rf "$w"/*/target
  case $v in
    A) python3 -I - "$w/$SEC" <<'PY2'
import sys
f=sys.argv[1]; t=open(f).read(); old="        else if (introspectors.getIfAvailable() != null) {\n            http.oauth2ResourceServer(o -> o.opaqueToken(Customizer.withDefaults()));\n        }\n"; n=t.count(old); assert n==1, n
open(f,"w").write(t.replace(old,"        // PLANT A: the opaque branch removed\n")); print("plant A: the opaque branch removed (%d block)" % n)
PY2
    ;;
    B) python3 -I - "$w/$SEC" <<'PY2'
import sys
f=sys.argv[1]; t=open(f).read(); old="        else if (introspectors.getIfAvailable() != null) {\n"; n=t.count(old); assert n==1, n
open(f,"w").write(t.replace(old,"        else {   // PLANT B: opaqueToken() whenever no JwtDecoder exists\n")); print("plant B: opaqueToken unconditional (%d line)" % n)
PY2
    ;;
    C) python3 -I - "$w/$YAML" <<'PY2'
import sys
f=sys.argv[1]; t=open(f).read(); old="          introspection-uri: "; n=t.count(old); assert n==1, n
open(f,"w").write(t.replace(old,"          introspection-url: ")); print("plant C: the yaml key renamed introspection-uri -> introspection-url (%d line)" % n)
PY2
    ;;
    control) echo "control: no change";;
  esac; }
run() { local v=$1 w=$S/p-$1-$round log=$S/log/plant-$1-$round.log t0; t0=$(date +%s)
  (cd "$w" && mvn -o -B -Dmaven.repo.local="$S/m2-run" "-DargLine=-Duser.language=en -Duser.country=US" clean test -Dtest=$TESTS -Dsurefire.failIfNoSpecifiedTests=false > "$log" 2>&1); local rc=$?
  local per; per=$(for c in ${TESTS//,/ }; do f=$w/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$c.xml; [ -f "$f" ] && python3 -I -c 'import sys,re; t=open(sys.argv[1]).read(); m=re.search(r"<testsuite [^>]*>",t).group(0); g=lambda k: re.search(k+r"=\"([^\"]+)\"",m).group(1); f,e=int(g("failures")),int(g("errors")); print(sys.argv[2]+":"+("green" if f+e==0 else ("FAIL" if f else "ERROR")))' "$f" $c || echo "$c:absent"; done | paste -sd' ' -)
  local red; red=$(grep -E '^\[ERROR\]   [A-Za-z0-9]+(Test|IT)\.[A-Za-z0-9]+' "$log" | sed 's/^\[ERROR\]   //' | sed -E 's/127\.0\.0\.1:[0-9]{4,5}/127.0.0.1:<port>/g' | cut -c1-300)
  echo "$v round $round: exit $rc · Downloading $(grep -c 'Downloading from' "$log") · $per · red: $(printf '%s\n' "$red" | grep -c .)"
  [ -n "$red" ] && printf '%s\n' "$red" | sed -E 's/@[0-9a-f]{6,8}/@<hash>/g' | cut -c1-120 | sed 's/^/    summary line: /'
  for c in ${TESTS//,/ }; do f=$w/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.$c.xml; [ -f "$f" ] && python3 -I - "$f" "$w/tiffinbox-web/target/surefire-reports/com.tiffinbox.web.$c.txt" <<'PY'
import sys,re,html
t=open(sys.argv[1]).read(); m=re.search(r'<(failure|error) message="([^"]*)"[^>]*type="([^"]+)"',t)
if m:
    msg=re.sub(r"\s+"," ",html.unescape(m.group(2))); msg=re.sub(r"127\.0\.0\.1:\d{4,5}","127.0.0.1:<port>",msg); msg=re.sub(r"@[0-9a-f]{6,8}","@<hash>",msg)
    at=re.findall(r"at com\.tiffinbox\.web\.(\w+)\.(\w+)\((\w+\.java):(\d+)\)",t)
    cause=[re.sub(r"\s+"," ",l)[:200] for l in open(sys.argv[2]).read().splitlines() if l.startswith("Caused by:")]
    print("    %s %s: %s%s" % (m.group(1), m.group(3).rsplit(".",1)[-1], msg[:230], (" · at %s:%s" % (at[0][2],at[0][3])) if at else ""))
    if cause: print("    deepest cause: " + cause[-1])
PY
  done
  echo "    ($(( $(date +%s)-t0 )) s)" >&2; }
echo "== plants round $round $(date -u +%FT%TZ) · uptime: $(uptime | sed 's/.*load averages*: //')"
for v in A B C control; do mk $v; done
for v in A B C control; do run $v > "$S/log/plant-$v-$round.txt" 2>"$S/log/plant-$v-$round.time" & done; wait
for v in A B C control; do cat "$S/log/plant-$v-$round.txt"; done
