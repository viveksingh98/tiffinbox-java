#!/bin/bash
# core01.sh — Course 11 unit 01's core receipt: BLOCK items 1-6. P holds after/ (a copy of ../c11-unit02/after = c11-tiffinbox), m2/ (the
# seed clone); H = this folder. Two LABELLED runs, each a fresh copy of after/ + the census (harness/census, package `census`, on the witness's
# spring.factories key) + harness classes in package `probe01` (OUTSIDE com.tiffinbox, S11.21), offline, `clean`, en-US:
#   CENSUS — FeedTest, FullStackTest (the tree's own) + the four probes (one annotation each: MOCK, RANDOM_PORT, NONE, useMainMethod ALWAYS),
#            with the virtual-thread dump at rest after each class and the outbound sampler on;
#   PLANTS — the two plants the C4 / C5 checks must catch: one virtual thread left parked; one UDP socket connected to 192.0.2.1.
set -u; : "${P:?}" "${H:?}"
twin() {  # twin DIR FILE... — a fresh copy of after/ + the census + the named harness files in src/test/java/probe01
  d=$1; shift; rm -rf "$d"; cp -c -R "$P/after" "$d" 2>/dev/null || cp -R "$P/after" "$d"; rm -rf "$d"/*/target
  t=$d/tiffinbox-web/src/test; mkdir -p "$t/java/census" "$t/java/probe01"; cp "$H/census/Census.java" "$t/java/census/"
  for f in "$@"; do cp "$f" "$t/java/probe01/"; done
  sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$t/resources/META-INF/spring.factories"; rm -f "$t/resources/META-INF/spring.factories.bak"; }
ARGS="-Duser.language=en -Duser.country=US -Dcensus.threads=true -Dcensus.outbound=true"
twin "$P/tc" "$H"/probe01/*.java
twin "$P/tp" "$H"/plants/*.java
echo "== the two LABELLED trees vs after/ (target/ excluded), files added:"
for t in tc tp; do echo "  $t: $(diff -rq --exclude=target "$P/after" "$P/$t" | sed -E "s#$P/##g; s#^Only in ([^:]*): #\1/#; s#^Files .*/(spring.factories) and .*#\1 (changed)#" | sed 's#.*/src/test/##' | LC_ALL=C sort | paste -sd' ' -)"; done
echo "  spring.factories, the census's line: $(/usr/bin/grep -c '^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport,census.Census$' "$P/tc/tiffinbox-web/src/test/resources/META-INF/spring.factories")"
( bash "$H/build01.sh" "$P/tc" "$P/logs/census.log" -pl tiffinbox-web -am clean test -Dsurefire.runOrder=alphabetical \
    "-Dtest=FeedTest,FullStackTest,ProbeEnvMockTest,ProbeEnvRandomportTest,ProbeEnvNoneTest,ProbeMainMethodTest" -Dsurefire.failIfNoSpecifiedTests=false \
    -Dmaven.test.failure.ignore=true "-DargLine=$ARGS" > /dev/null 2>&1; echo $? > "$P/logs/census.rc" ) &
( bash "$H/build01.sh" "$P/tp" "$P/logs/plants.log" -pl tiffinbox-web -am clean test -Dsurefire.runOrder=alphabetical \
    "-Dtest=PlantOutboundTest,PlantVirtualTest" -Dsurefire.failIfNoSpecifiedTests=false "-DargLine=$ARGS" > /dev/null 2>&1; echo $? > "$P/logs/plants.rc" ) &
wait
echo "== CENSUS run (clean test, the -DargLine repeats the POM's two tokens and adds the census's two switches): maven exit $(cat "$P/logs/census.rc") (test failures ignored: NONE and useMainMethod ALWAYS are expected to fail to load)"
python3 -I "$H/sum01.py" "$P/logs/census.log" "$P/tc/tiffinbox-web/target/surefire-reports" "$P/tc/tiffinbox-web/pom.xml" | sed 's/^/  /'
echo "== PLANTS run: maven exit $(cat "$P/logs/plants.rc")"
python3 -I "$H/sum01.py" "$P/logs/plants.log" "$P/tp/tiffinbox-web/target/surefire-reports" "$P/tp/tiffinbox-web/pom.xml" | sed 's/^/  /'
echo "== SOURCE READS on after/ (= c11-tiffinbox; line numbers by grep -n)"
A=$P/after; W=$A/tiffinbox-web/src/main/java/com/tiffinbox/web
echo "  FullStackTest's class annotations: $(awk '/^class FullStackTest/{exit} /^@/{print}' "$A/tiffinbox-web/src/test/java/com/tiffinbox/web/FullStackTest.java" | sed -E 's/\(.*//' | paste -sd' ' -) · field annotations: $(/usr/bin/grep -oE '^    @(MockitoBean|Autowired|MockitoSpyBean|TestBean)' "$A/tiffinbox-web/src/test/java/com/tiffinbox/web/FullStackTest.java" | tr -d ' ' | paste -sd' ' -)"
echo "  FullStackTest: $(/usr/bin/grep -nE 'webEnvironment = WebEnvironment\.[A-Z_]+' "$A/tiffinbox-web/src/test/java/com/tiffinbox/web/FullStackTest.java" | sed -E 's/^([0-9]+):.*(WebEnvironment\.[A-Z_]+).*/:\1 \2/') · $(/usr/bin/grep -nE '@MockitoBean' "$A/tiffinbox-web/src/test/java/com/tiffinbox/web/FullStackTest.java" | sed -E 's/^([0-9]+): +/:\1 /')"
echo "  TiffinBoxApp.java: @SpringBootApplication $(/usr/bin/grep -c '^@SpringBootApplication' "$W/TiffinBoxApp.java") · @SpringBootConfiguration $(/usr/bin/grep -c '^@SpringBootConfiguration' "$W/TiffinBoxApp.java") · class annotations :$(/usr/bin/grep -n '^@Configuration$' "$W/TiffinBoxApp.java" | cut -d: -f1)-$(/usr/bin/grep -n '^public class TiffinBoxApp' "$W/TiffinBoxApp.java" | cut -d: -f1) $(awk '/^public class TiffinBoxApp/{exit} /^@/{print}' "$W/TiffinBoxApp.java" | sed -E 's/\(.*//' | paste -sd' ' -) · a main method $(/usr/bin/grep -c 'static void main' "$W/TiffinBoxApp.java")"
echo "  TiffinBoxServer.java: $(/usr/bin/grep -n 'kitchen.close();' "$W/TiffinBoxServer.java" | sed -E 's/^([0-9]+): +/:\1 /') · $(/usr/bin/grep -n 'public static void main' "$W/TiffinBoxServer.java" | sed -E 's/^([0-9]+): +/:\1 /' | sed 's/ {$//') · $(/usr/bin/grep -n 'SpringApplication.run' "$W/TiffinBoxServer.java" | sed -E 's/^([0-9]+): +/:\1 /')"
echo "  TiffinBoxSecurity.java: $(/usr/bin/grep -n 'SecurityFilterChain tiffinBoxChain(HttpSecurity' "$W/TiffinBoxSecurity.java" | sed -E 's/^([0-9]+): +/:\1 /; s/,$//')"
echo "  application.yaml: $(/usr/bin/grep -n -A2 '^  threads:$' "$A/tiffinbox-web/src/main/resources/application.yaml" | sed -E 's/^([0-9]+)[:-] */:\1 /' | paste -sd' ' -)"
echo "  BillingRuns.java: $(/usr/bin/grep -n 'Thread.ofVirtual()' "$W/BillingRuns.java" | sed -E 's/^([0-9]+): +/:\1 /') · Dashboard.java (tiffinbox-core): $(/usr/bin/grep -n 'newVirtualThreadPerTaskExecutor' "$A/tiffinbox-core/src/main/java/com/tiffinbox/Dashboard.java" | sed -E 's/^([0-9]+): +/:\1 /')"
echo "  pom.xml: $(/usr/bin/grep -n '<tomcat.version>' "$A/pom.xml" | sed -E 's/^([0-9]+): +/:\1 /') · the parent spring-boot-starter-parent $(awk '/<parent>/{f=1} f&&/<version>/{print; exit}' "$A/pom.xml" | /usr/bin/grep -o '<version>[^<]*</version>')"
rm -rf "$P/tc" "$P/tp"
echo "== COURSE 6 unit 28's LIVE lines, read (quoted as Course 6's, Boot 4.1.1, no security; C11-13 called back)"
C6="${C6_SCRIPT:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-web-mvc/scripts-and-decks/28-testing-the-web-layer.md}"
echo "  :94 \"$(sed -n 94p "$C6" | /usr/bin/grep -o 'the slice holds a hundred and thirty beans, seven of them TiffinBox'"'"'s, on Boot four point one, here')\""
echo "  :127 \"$(sed -n 127p "$C6" | /usr/bin/grep -o "The slice's MockMvc ran four filters, Tomcat six")\" (a per-request chain on a slice vs Tomcat: not this unit's filter-bean count)"
echo "  :138 \"$(sed -n 138p "$C6" | /usr/bin/grep -o "The course's harness runs lsof, the Mac's tool that lists a process's open sockets, inside the test's own JVM")\""
