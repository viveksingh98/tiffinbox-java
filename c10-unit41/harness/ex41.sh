#!/bin/bash
# ex41.sh — ev41: runs ONE exercise answer: DIR/CustomersChainTest.java placed into a cp -c copy of TREE (default tn = after/) under
# tiffinbox-web/src/test/java/com/tiffinbox/web/, then that class alone, offline over the run's m2 (build.sh's clone). Prints one line
# "run: tests N · failures F · errors E · <first failure message>" read off the class's surefire report. A class with the same bytes run
# earlier in the same scratch folder is not run twice: its filed line is printed with "(the same bytes, run earlier in this folder)".
# usage: P=... TREE=tn bash ex41.sh DIR
set -u; : "${P:?}"; TREE=${TREE:-tn}; d=$1; f="$d/CustomersChainTest.java"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
[ -f "$f" ] || { echo "run: no CustomersChainTest.java in the answer"; exit 0; }
k=$(md5 -q "$f"); mkdir -p "$P/exrun"
if [ -f "$P/exrun/$k.txt" ]; then echo "$(cat "$P/exrun/$k.txt") (the same bytes, run earlier in this folder)"; exit 0; fi
w="$P/ex-$k"; rm -rf "$w"; cp -c -R "$P/$TREE" "$w"; rm -f "$w"/tiffinbox-web/target/surefire-reports/TEST-*.xml
cp "$f" "$w/tiffinbox-web/src/test/java/com/tiffinbox/web/CustomersChainTest.java"
(cd "$w" && mvn -o -B -Dmaven.repo.local="$P/m2-run" -pl tiffinbox-web -am test -Dtest=CustomersChainTest -Dsurefire.failIfNoSpecifiedTests=false > "$P/exrun/$k.log" 2>&1)
x="$w/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.CustomersChainTest.xml"
if [ -f "$x" ]; then python3 -I -c '
import re, sys, xml.etree.ElementTree as ET
s = ET.parse(sys.argv[1]).getroot(); m = ""
for c in s.findall("testcase"):
    b = c.find("failure") if c.find("failure") is not None else c.find("error")
    if b is not None and not m: m = re.sub(r"\s+", " ", b.get("message") or b.get("type") or "").strip()[:160]
print("run: tests %s · failures %s · errors %s" % (s.get("tests"), s.get("failures"), s.get("errors")) + (" · " + m if m else ""))' "$x" > "$P/exrun/$k.txt"
else echo "run: no report (compile or build failure: $(grep -m1 -E 'COMPILATION ERROR|BUILD FAILURE' "$P/exrun/$k.log" || echo 'see log'))" > "$P/exrun/$k.txt"; fi
cat "$P/exrun/$k.txt"; rm -rf "$w"
