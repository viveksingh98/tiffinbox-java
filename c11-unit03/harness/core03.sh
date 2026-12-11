#!/bin/bash
# core03.sh — Course 11 unit 03's core receipt: BLOCK 1 "the bare slice annotation on this class path" + the .imports reads (BLOCK item 3).
# P holds after/ (a copy of ../c11-unit02/after = c11-tiffinbox), m2/ (the seed clone); H = this folder. No container: Docker points nowhere.
# Two LABELLED runs, each a fresh copy of after/ + the census (harness/census, package `census`, added to the tests' spring.factories key)
# + harness classes in package `probe03` (OUTSIDE com.tiffinbox, S11.21), offline, `clean`, en-US:
#   WEB    — tiffinbox-web: the two reference rows (ProbeEnvMockTest = unit 01's MOCK probe; FeedTest = the tree's own RANDOM_PORT test),
#            one bare probe per slice (WebMvc, DataJpa, DataJdbc, Json, DataRedis, DataMongo, DataElasticsearch), and the tree's own
#            TiffinBoxWebTest as a row LABELLED "the tree's own";
#   CLIENT — tiffinbox-client: ProbeRestClientTest (@RestClientTest on the generated ApiApi).
set -u; : "${P:?}" "${H:?}"
twin() {  # twin DIR MODULE FILE... — a fresh copy of after/ + the census + the named harness files in MODULE's own src/test/java/probe03
  d=$1 mod=$2; shift 2; rm -rf "$d"; cp -c -R "$P/after" "$d" 2>/dev/null || cp -R "$P/after" "$d"; rm -rf "$d"/*/target
  t=$d/$mod/src/test; mkdir -p "$t/java/census" "$t/java/probe03" "$t/resources/META-INF"; cp "$H/census/Census.java" "$t/java/census/"
  for f in "$@"; do cp "$f" "$t/java/probe03/"; done
  if [ -f "$t/resources/META-INF/spring.factories" ]; then
    sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$t/resources/META-INF/spring.factories"; rm -f "$t/resources/META-INF/spring.factories.bak"
  else printf '%s\n' "# Course 11 unit 03 HARNESS (a labelled copy only): the census" "org.springframework.test.context.TestExecutionListener=census.Census" > "$t/resources/META-INF/spring.factories"; fi; }
ARGS="-Duser.language=en -Duser.country=US"
WEBT="FeedTest,TiffinBoxWebTest,ProbeEnvMockTest,ProbeWebMvcBareTest,ProbeDataJpaTest,ProbeDataJdbcTest,ProbeJsonTest,ProbeDataRedisTest,ProbeDataMongoTest,ProbeDataElasticsearchTest"
twin "$P/tw" tiffinbox-web "$H"/probe03/*.java
twin "$P/tcl" tiffinbox-client "$H"/client03/*.java
echo "== BLOCK 1 — \"the bare slice annotation on this class path\": the two LABELLED trees vs after/ (target/ excluded), files added or changed:"
for t in tw tcl; do echo "  $t: $(diff -rq --exclude=target "$P/after" "$P/$t" | sed -E "s#$P/##g; s#^Only in ([^:]*): #\1/#; s#^Files .*/(spring.factories) and .*#\1 (changed)#" | sed 's#.*/src/test/##' | LC_ALL=C sort | paste -sd' ' -)"; done
echo "  web copy, spring.factories, the census's line: $(/usr/bin/grep -c '^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport,census.Census$' "$P/tw/tiffinbox-web/src/test/resources/META-INF/spring.factories") · client copy: $(/usr/bin/grep -c '^org.springframework.test.context.TestExecutionListener=census.Census$' "$P/tcl/tiffinbox-client/src/test/resources/META-INF/spring.factories")"
echo "  each probe's class annotations (read off the shipped harness file):"
for f in "$H"/probe03/*.java "$H"/client03/*.java; do echo "    $(basename "$f" .java): $(awk '/^class /{exit} /^@/{print}' "$f" | paste -sd' ' -)"; done
echo "  the Redis stand-in port 22129: listeners before the run (lsof): $(lsof -nP -iTCP:22129 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' ') · Mongo's default 27017 / Elasticsearch's 9200 listeners on this machine before the run: $(lsof -nP -iTCP:27017 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' ') / $(lsof -nP -iTCP:9200 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' ')"
( bash "$H/build03.sh" "$P/tw" "$P/logs/web.log" -pl tiffinbox-web -am clean test -Dsurefire.runOrder=alphabetical \
    "-Dtest=$WEBT" -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true "-DargLine=$ARGS" > /dev/null 2>&1; echo $? > "$P/logs/web.rc" ) &
( bash "$H/build03.sh" "$P/tcl" "$P/logs/client.log" -pl tiffinbox-client -am clean test -Dtest=ProbeRestClientTest \
    -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true > /dev/null 2>&1; echo $? > "$P/logs/client.rc" ) &
wait
echo "== WEB run (tiffinbox-web, clean test; the -DargLine repeats the POM's two tokens): maven exit $(cat "$P/logs/web.rc") (test failures ignored: a bare slice that cannot load IS its row)"
python3 -I "$H/sum03.py" "$P/logs/web.log" "$P/tw/tiffinbox-web/target/surefire-reports" "$P/tw/tiffinbox-web/pom.xml" "$P/m2" | sed 's/^/  /'
echo "== CLIENT run (tiffinbox-client, clean test): maven exit $(cat "$P/logs/client.rc")"
python3 -I "$H/sum03.py" "$P/logs/client.log" "$P/tcl/tiffinbox-client/target/surefire-reports" - "$P/m2" | sed 's/^/  /'
echo "== S11.21 bean check (_builders/s1checks11.py bean_check, census U02_CENSUS = CENSUS_BY_TREE['u02-bf2f8d8']) over the WEB run's census lines"
python3 -I - "$P/logs/web.log" <<'PY' 2>&1 | sed 's/^/  /'
import sys, types
B = "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders/s1checks11.py"
src = open(B).read(); m = types.ModuleType("s1checks11"); exec(src.split('if __name__ == "__main__":')[0], m.__dict__)
for r in m.bean_check(open(sys.argv[1], errors="replace").read(), m.CENSUS_BY_TREE["u02-bf2f8d8"]):
    print(" · ".join(str(x) for x in r))
PY
echo "== SOURCE READS on after/ (= c11-tiffinbox; line numbers by grep -n)"
A=$P/after; TW=$A/tiffinbox-web/src/test/java/com/tiffinbox/web/TiffinBoxWebTest.java; Y=$A/tiffinbox-web/src/main/resources/application.yaml
echo "  TiffinBoxWebTest.java: class annotations $(/usr/bin/grep -nE '^@(WebMvcTest|ContextConfiguration|WithMockUser)' "$TW" | sed -E 's/^([0-9]+):(@[A-Za-z]+).*/:\1 \2/' | paste -sd' ' -) · @MockitoBean fields $(/usr/bin/grep -c '^    @MockitoBean' "$TW") at $(/usr/bin/grep -n '^    @MockitoBean' "$TW" | cut -d: -f1 | sed 's/^/:/' | paste -sd' ' -)"
echo "  application.yaml (main, read by every slice above): spring.autoconfigure.exclude entries $(awk '/^    exclude:/{f=1;next} f&&/^      - /{n++} f&&!/^      /{f=0} END{print n+0}' "$Y") (from :$(/usr/bin/grep -n '^    exclude:' "$Y" | cut -d: -f1)) · of them MongoDB's: $(/usr/bin/grep -cE '^      - org\.springframework\.boot\.(data\.)?mongodb\.' "$Y") (DataMongoAutoConfiguration :$(/usr/bin/grep -n 'data.mongodb.autoconfigure.DataMongoAutoConfiguration$' "$Y" | cut -d: -f1)) · Elasticsearch's: $(/usr/bin/grep -cE '^      - org\.springframework\.boot\.(data\.)?elasticsearch\.' "$Y") (DataElasticsearchAutoConfiguration :$(/usr/bin/grep -n 'data.elasticsearch.autoconfigure.DataElasticsearchAutoConfiguration$' "$Y" | cut -d: -f1)) · Spring Session Redis's: $(/usr/bin/grep -c 'SessionDataRedisAutoConfiguration$' "$Y")"
echo "  application-dev.yaml (the profile the tree's own ITs carry): $(/usr/bin/grep -n '^    exclude:' "$A/tiffinbox-web/src/main/resources/application-dev.yaml" | sed -E 's/^([0-9]+): */:\1 /' | paste -sd' ' -)"
rm -rf "$P/tw" "$P/tcl"
