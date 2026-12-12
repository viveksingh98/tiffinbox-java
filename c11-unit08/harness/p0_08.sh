#!/bin/bash
# p0_08.sh — Course 11 unit 08, BLOCK ev08 items 1 and 5 (P0, its plant, J1, B1). Sourced setting: P, H (receipts.sh). Each expectation is
# printed BEFORE its run. P0: `clean package -pl tiffinbox-web -am`, offline, Ryuk off, Docker REACHABLE, on after/ + unit 02's census (copy pc1);
# the reference = the same on before (= ../c11-unit07/after) + the census (copy pc0); the PLANT = pc1 with the dev app moved into
# com.tiffinbox.web (copy pcx). Testcontainers' events in each run's window by the label org.testcontainers=true (any session: P0 is about
# whether ANY container starts), read >= 3 s after the run. J1: the jar's md5, build 1 = the P0 / reference run, builds 2-3 = `clean package
# -DskipTests` of the plain trees (test sources never enter the jar: J1 cannot tell this edit apart - P0's events can). B1: S11.5's batch is
# empty; shown by Surefire's report files naming TestTiffinBoxApp and the class count.
set -u; . "$H/lib08.sh"
W="tiffinbox-web/target"
for t in 0 1 x; do src=$P/after; [ $t = 0 ] && src=$P/before; cp -c -R "$src" "$P/pc$t" 2>/dev/null || cp -R "$src" "$P/pc$t"
  mkdir -p "$P/pc$t/tiffinbox-web/src/test/java/census"; cp "$U/../c11-unit02/harness/census/Census.java" "$P/pc$t/tiffinbox-web/src/test/java/census/"
  sed -i '' 's/^org\.springframework\.test\.context\.TestExecutionListener=com\.tiffinbox\.web\.ContextCacheReport$/&,census.Census/' "$P/pc$t/tiffinbox-web/src/test/resources/META-INF/spring.factories"; done
# the plant: the same file, its package line moved into com.tiffinbox.web (inside the bare component scan)
mkdir -p "$P/pcx/tiffinbox-web/src/test/java/com/tiffinbox/web"; sed 's/^package devtime;$/package com.tiffinbox.web;/' "$P/pcx/tiffinbox-web/src/test/java/devtime/TestTiffinBoxApp.java" > "$P/pcx/tiffinbox-web/src/test/java/com/tiffinbox/web/TestTiffinBoxApp.java"; rm -r "$P/pcx/tiffinbox-web/src/test/java/devtime"
echo "copies: pc0 = before + census · pc1 = after/ + census · pcx = pc1 with TestTiffinBoxApp in package com.tiffinbox.web: files differing pc1/pcx $(diff -rq "$P/pc1" "$P/pcx" | wc -l | tr -d ' ') (devtime/ gone, com/tiffinbox/web/TestTiffinBoxApp.java new) · the census = ../c11-unit02/harness/census/Census.java"
p0() { local lab=$1 tree=$2 exp=$3; echo "EXPECT $lab: $exp"
  echo "$lab: Docker reachable for the run: $($DK version --format 'server {{.Server.Version}}' 2>&1 | /usr/bin/grep -c '^server ') (1 = yes)"
  u08_load "$lab" || return; local s=$(( $(date +%s) - 1 ))
  DH=$SOCK u08_build "$tree" "$P/logs/$lab.log" -pl tiffinbox-web -am clean package -DargLine="-Duser.language=en -Duser.country=US" > /dev/null 2>&1; local rc=$?
  local u=$(date +%s); echo "$lab: clean package -pl tiffinbox-web -am · maven exit $rc"
  python3 -I -B "$H/sum08.py" "$tree/$W" "$lab" "$P/logs/$lab.log"
  u08_window "$lab" "$s" "$u"
  [ -f "$tree/$W/tiffinbox-web-1.0.0.jar" ] && md5 -q "$tree/$W/tiffinbox-web-1.0.0.jar" > "$P/jar-$lab" || echo none > "$P/jar-$lab"
  echo "$lab: the jar after this run: $([ -f "$tree/$W/tiffinbox-web-1.0.0.jar" ] && echo present || echo 'NONE (the build stopped before the jar)')"; }
p0 p0-ref "$P/pc0" "before + census: maven 0 · 192 tests / 51 classes · 0 F / 0 E · Testcontainers events in the window: none · the jar"
p0 p0 "$P/pc1" "after/ + census: maven 0 · 192 / 51 · 0 F / 0 E · Testcontainers events in the window: none · census bean counts = p0-ref's · census lines naming devtime 0 · the jar"
p0 p0-plant "$P/pcx" "the dev app inside com.tiffinbox.web: Testcontainers events in the window > 0 (the check FAILS) · tests red · maven exit 1 · NO jar"
# J1
for t in before after; do for b in 2 3; do cp -c -R "$P/$t" "$P/j$t$b" 2>/dev/null || cp -R "$P/$t" "$P/j$t$b"
  DH=unix:///nonexistent/docker.sock u08_build "$P/j$t$b" "$P/logs/j1-$t-$b.log" -pl tiffinbox-web -am clean package -DskipTests > /dev/null 2>&1
  echo "J1 $t build $b: clean package -DskipTests · maven exit $? · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$P/logs/j1-$t-$b.log")"
  md5 -q "$P/j$t$b/$W/tiffinbox-web-1.0.0.jar" > "$P/jar-j$t$b" 2>/dev/null || echo none > "$P/jar-j$t$b"; done; done
echo "J1 before: $(cat "$P/jar-p0-ref") $(cat "$P/jar-jbefore2") $(cat "$P/jar-jbefore3")"
echo "J1 after: $(cat "$P/jar-p0") $(cat "$P/jar-jafter2") $(cat "$P/jar-jafter3")"
echo "J1 the six md5s equal: $([ "$(cat "$P"/jar-p0-ref "$P"/jar-p0 "$P"/jar-jbefore[23] "$P"/jar-jafter[23] | sort -u | wc -l | tr -d ' ')" = 1 ] && echo yes || echo no) · the plant's jar: $(cat "$P/jar-p0-plant") (no jar: J1 has nothing to compare for the plant)"
j=$P/jafter2/$W/tiffinbox-web-1.0.0.jar
echo "J1 BOOT-INF/lib: jars $(unzip -l "$j" 'BOOT-INF/lib/*.jar' | /usr/bin/grep -c '\.jar$') · lines naming devtools $(unzip -l "$j" 'BOOT-INF/lib/*' | /usr/bin/grep -c devtools) · naming testcontainers $(unzip -l "$j" 'BOOT-INF/lib/*' | /usr/bin/grep -c testcontainers) · jar entries naming devtime $(unzip -l "$j" | /usr/bin/grep -c devtime)"
echo "J1 what it can tell: test sources never enter the jar, so the six md5s are equal by construction - J1 cannot tell this edit apart; P0's events can"
# B1
echo "B1 (S11.5's pre-registered batch): EMPTY - unit 08 changes no test class and TestTiffinBoxApp holds no test · compiled in p0: $(find "$P/pc1/tiffinbox-web/target/test-classes/devtime" -name '*.class' 2>/dev/null | sed 's#.*/##' | LC_ALL=C sort | tr '\n' ' ')· Surefire report files naming it: $(find "$P/pc1/$W" -path '*surefire-reports*' -name '*TestTiffinBoxApp*' | wc -l | tr -d ' ') · default-test classes $(ls "$P/pc1/$W/surefire-reports"/TEST-*.xml | wc -l | tr -d ' ') · no N = 30 run"
