#!/bin/bash
# c11-unit18/receipts.sh — Course 11 unit 18 "Security Tests in Depth": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit18/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, patch, openssl, lsof; Docker is only READ (P0 runs with it reachable: 0 Testcontainers events); no container, no network, no pull.)
# An ANCHOR-CHANGE unit, test code only: before = ../c11-unit17/after (no copy kept here); after/ = before + harness/edit/apply18.sh =
# ../c11-tiffinbox byte for byte: ONE new file, tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java (the GET-path sweep: every
# GET path derived from the handler mappings, asked as an API client with nobody signed in, 401 asserted unless the allow-list - shipped empty -
# names it). Everything else is a LABELLED harness in a scratch copy: harness/ev18h (package ev18h, outside com.tiffinbox: the sweep's scope -
# the Accept header READ from its request, the same paths as a browser asks them -, the templates signed in, @WithUserDetails, a custom
# @WithSecurityContext annotation, addFilters = false top-level and on the nested test class, method security, S11.39's scan check) and the
# exercise answers as package ev18x.<answer>.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · p0 (P0 before / after, J1) · sweep (the shipped test + the harness, 3 runs, equal) ·
# plants · census (the annotations on the anchor) · exercise (3 runs, equal) · stale · b1 (S11.5's full-scope batch: a separate recorded part,
# harness/b1full-record.txt, hashed here, NOT re-run) · scan · chk.
# Timing, load and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path) and deletes the scratch folder. No container is started.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u18.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"; export DK
. "$H/lib18.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22270-22279 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null; sleep 1; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u18\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard18.sh" > /dev/null || { bash "$H/guard18.sh"; echo "GUARD HIT - not run"; exit 3; }
log all "start · $(bash "$H/guard18.sh" | /usr/bin/grep -o 'volumes [0-9]*')"
mkdir -p "$P/logs" "$P/home" "$P/run"; chmod 700 "$P/run"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cpt() { cp -c -R "$1" "$P/$2" 2>/dev/null || cp -R "$1" "$P/$2"; find "$P/$2" -maxdepth 2 -type d -name target -exec rm -rf {} +; }
cpt ../c11-unit17/after before; cpt after after
SW=tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java; SEC=tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java
# the LABELLED copy h: after/ + harness/ev18h
cpt after h; mkdir -p "$P/h/tiffinbox-web/src/test/java/ev18h"; cp "$H"/ev18h/*.java "$P/h/tiffinbox-web/src/test/java/ev18h/"
# the PLANTS (each a copy of after/ or h, ONE kind of change; a check that CAN fail). s1-s6 + sa: the shipped GET-path sweep; sm, ss: the harness.
cpt after s1; perl -0pi -e 's/(\n(\s*)\.requestMatchers\("\/revenue", "\/dashboard"\)\.hasAuthority\("OWNER"\))/\n$2.requestMatchers("\/revenue").permitAll()   \/\/ ev18 PLANT s1: one GET path opened$1/' "$P/s1/$SEC"
ALW() { perl -pi -e 's/^(            )("\/actuator\/health", "open on purpose)/$1"'"$2"'", "'"$3"'",\n$1$2/' "$1"; }
cpt after s2; ALW "$P/s2/$SW" "\/revenue" "ev18 PLANT s2: an entry for a path that answers 401"
cpt after s3; perl -pi -e 's/for \(String pattern : info\.getPatternValues\(\)\) \{/for (String pattern : java.util.Set.<String>of()) {   \/\/ ev18 PLANT s3: nothing derived/' "$P/s3/$SW"
cpt after s4; perl -pi -e 's/if \(status != 401\) other\.put/if (status != 403) other.put/' "$P/s4/$SW"
cpt after s5; cp "$P/s1/$SEC" "$P/s5/$SEC"; ALW "$P/s5/$SW" "\/revenue" "ev18 CONTROL s5: opened on purpose"
cpt after s6; ALW "$P/s6/$SW" "\/revenu" "ev18 PLANT s6: a path no mapping has"
INS() { LINE="$2" perl -0pi -e 's/(\n\s*\.dispatcherTypeMatchers\(DispatcherType\.ERROR\)\.permitAll\(\))/$1\n                $ENV{LINE}   \/\/ ev18 PLANT/' "$1"; }
cpt after s7; INS "$P/s7/$SEC" '.requestMatchers("/actuator/**").permitAll()'
cpt after s8; perl -0pi -e 's/,\n\s*"\/actuator\/health\/\*\*", "open on purpose: [^"]*"\);/);   \/\/ ev18 PLANT s8: an open path left off the allow-list/' "$P/s8/$SW"
cpt after sa; perl -pi -e 's/\.accept\(MediaType\.APPLICATION_JSON\)\)\.andReturn\(\)/.accept(MediaType.TEXT_HTML)).andReturn()/ && s/$/   \/\/ ev18 PLANT sa: a browser'"'"'s Accept header/' "$P/sa/$SW"
# the LIMITS (ruling 11): RED's surviving plants, re-run here - each opens a GET path the GET-path sweep does not ask; the sweep stays GREEN
cpt "$P/h" l1; INS "$P/l1/$SEC" '.requestMatchers("/api/v1/customers/Asha").permitAll()'
cpt "$P/h" l2; INS "$P/l2/$SEC" '.requestMatchers("/api/v1/orders/{id:[0-9]+}").permitAll()'
cpt "$P/h" l3; INS "$P/l3/$SEC" '.requestMatchers("/swagger-ui/**").permitAll()'
cpt "$P/h" l4; INS "$P/l4/$SEC" '.requestMatchers("/ev18-open").permitAll()'; cat > "$P/l4/tiffinbox-web/src/main/java/com/tiffinbox/web/LimitOpenRoute.java" <<'JAVA'
package com.tiffinbox.web;

/** ev18 LIMIT l4, scratch only: a GET route added as a functional route (no handler-method mapping), and opened. */
@org.springframework.context.annotation.Configuration(proxyBeanMethods = false)
class LimitOpenRoute {
    @org.springframework.context.annotation.Bean
    org.springframework.web.servlet.function.RouterFunction<org.springframework.web.servlet.function.ServerResponse> limitOpen() {
        return org.springframework.web.servlet.function.RouterFunctions.route()
                .GET("/ev18-open", r -> org.springframework.web.servlet.function.ServerResponse.ok().body("open")).build();
    }
}
JAVA
cpt "$P/h" l5; INS "$P/l5/$SEC" '.requestMatchers(HttpMethod.POST, "/customers").permitAll()' 
cpt "$P/h" sm; perl -ni -e 'print unless /^\@org\.springframework\.security\.config\.annotation\.method\.configuration\.EnableMethodSecurity$/' "$P/sm/$SEC"
cpt "$P/h" ss; cat > "$P/ss/tiffinbox-web/src/test/java/com/tiffinbox/web/ScannedTiffinBoxUserFactory.java" <<'JAVA'
package com.tiffinbox.web;

/** ev18 PLANT ss, scratch only: a component INSIDE TiffinBoxApp's scan (S11.39 broken on purpose). */
@org.springframework.stereotype.Component
class ScannedTiffinBoxUserFactory {
}
JAVA
# the exercise copy x: after/ + the answers as ev18x.<k>
EXA=". solution also-value-attribute also-bean-name near-miss-mock-user near-miss-roles-by-hand near-miss-custom-annotation near-miss-mock-user-plus-unused near-miss-weakened-expectation"
cpt after x; TJ="$P/x/tiffinbox-web/src/test/java"
for a in $EXA; do [ $a = . ] && k=broken || k=$(echo $a | tr -d '.-'); mkdir -p "$TJ/ev18x/$k"
  sed "s/^package ev18x;$/package ev18x.$k;/" "exercise/$a/OwnerListTest.java" > "$TJ/ev18x/$k/OwnerListTest.java"; done
PARTS="tree p0 sweep plants limits census exercise stale b1 scan chk"
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
mkdir -p "$P/dd"; ln -s "$U/../c11-unit17/after" "$P/dd/before"; ln -s "$U/after" "$P/dd/after"
dd() { (cd "$P/dd" && diff -ruN --exclude=target before after | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/'); }
HSRC() { cat "$H"/ev18h/*.java exercise/OwnerListTest.java exercise/*/OwnerListTest.java; }
blob() { git hash-object "$1" 2>/dev/null | cut -c1-12; }
B4=../c11-unit17/after
{ echo "before = ../c11-unit17/after (no copy kept here: $(ls -d before 2>/dev/null | wc -l | tr -d ' ') before/ folder)"
  echo "git tree ids at HEAD: HEAD:c11-unit17/after $(git rev-parse HEAD:c11-unit17/after 2>/dev/null)"
  echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit17/after $(tree_md5 $B4) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before -> after/ (diff -ruN, header dates cut, counted here):"
  echo "  the same bytes as harness/edit/u18-edit-set.diff: $(dd | cmp -s - "$H/edit/u18-edit-set.diff" && echo yes || echo no)"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · non-blank added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · every added line (git numstat's count): $(dd | /usr/bin/grep -E '^\+' | /usr/bin/grep -cvE '^\+\+\+ ') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^@@ -0,0 ')"
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml') · the new files: $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  printf "  untouched (git blob id, first 12, before = after):"
  for f in tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxApp.java tiffinbox-web/src/test/java/com/tiffinbox/web/FeedTest.java tiffinbox-web/src/test/java/slice/DataSlice.java tiffinbox-web/src/test/java/slice/FixedClockDataSlice.java tiffinbox-web/src/test/java/com/tiffinbox/FixedClockStampsTest.java tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerAddedEventsTest.java; do
    n=$(basename $f .java); printf " %s %s = %s ·" "$n" "$(blob $B4/$f)" "$(blob after/$f)"; done; echo
  echo "  $(basename $SW) (after/): annotation lines before its class: $(awk '/^(public )?(final )?class /{exit} /^@/{printf "%s ", $1}' "after/$SW")· @Configuration / @TestConfiguration / @Component / @Bean lines: $(/usr/bin/grep -cE '^[[:space:]]*@((Test)?Configuration|Component|Bean)\b' "after/$SW") · package $(sed -n 's/^package \(.*\);$/\1/p' "after/$SW") · the dated Javadoc 'Course 11, unit 18 (2026-12-14)' $(/usr/bin/grep -c 'Course 11, unit 18 (2026-12-14)' "after/$SW")"
  echo "  the GET-path sweep's allow-list as shipped: entries $(/usr/bin/grep -cE '^ *"/[^"]*", "open on purpose: ' "after/$SW") ($(/usr/bin/grep -oE '^ *"/[^"]*", "open on purpose: ' "after/$SW" | sed -E 's/^ *"([^"]*)".*/\1/' | paste -sd' ' -)), each with its reason · the Javadoc's 'What the GET-path sweep does not ask' list: $(/usr/bin/grep -c 'What the GET-path sweep does not ask' "after/$SW") · the request it sends: $(/usr/bin/grep -oE '\.accept\(MediaType\.[A-Z_]+\)' "after/$SW" | paste -sd' ' -) · typed path literals asserted: $(/usr/bin/grep -cE 'containsExactly|hasSize\([0-9]|isEqualTo\([0-9]' "after/$SW")"
  wts() { echo "await calls $(cat "$@" | /usr/bin/grep -c 'await(') · atMost calls $(cat "$@" | /usr/bin/grep -c 'atMost(') · Thread.sleep calls $(cat "$@" | /usr/bin/grep -c 'Thread\.sleep(') · ConditionTimeoutException $(cat "$@" | /usr/bin/grep -c 'ConditionTimeoutException')"; }
  echo "WAITS in this unit's shipped anchor file (after/, every line): $(wts after/$SW) - no shipped anchor test waits"
  mkdir -p "$P/pw"; sed 's/^\(        \)MockMvc mvc = /\1Thread.sleep(1); MockMvc mvc = /' "after/$SW" > "$P/pw/$(basename $SW)"
  echo "WAITS the same count with a sleep put in (plant w, a scratch copy): $(wts "$P/pw/$(basename $SW)") · lines changed $(diff "after/$SW" "$P/pw/$(basename $SW)" | /usr/bin/grep -c '^>')"
  cpt $B4 apply
  echo "  harness/edit/apply18.sh on a fresh copy of ../c11-unit17/after: $(bash "$H/edit/apply18.sh" "$P/apply" 2>&1) · the result = after/ byte for byte: $(diff -r --exclude=target "$P/apply" after > /dev/null 2>&1 && echo yes || echo no) · applied a second time: $(bash "$H/edit/apply18.sh" "$P/apply" > /dev/null 2>&1 && echo applied || echo refused)"
  echo "S11.39 harness / exercise sources declaring package com.tiffinbox or below: $(HSRC | /usr/bin/grep -cE '^package com\.tiffinbox') · configuration or component annotation lines in them: $(HSRC | /usr/bin/grep -cE '^[[:space:]]*@(Test)?Configuration|^[[:space:]]*@Component')"
  echo "harness packages: ev18h $(cat "$H"/ev18h/*.java | /usr/bin/grep -cx 'package ev18h;') of $(ls "$H"/ev18h/*.java | wc -l | tr -d ' ') files · exercise 'package ev18x;' $(cat exercise/OwnerListTest.java exercise/*/OwnerListTest.java | /usr/bin/grep -cx 'package ev18x;') of $(ls exercise/OwnerListTest.java exercise/*/OwnerListTest.java | wc -l | tr -d ' ')"
  echo "harness files under after/ and ../c11-tiffinbox (ev18h/, ev18x/): $(find after ../c11-tiffinbox -path '*/ev18[hx]*' | wc -l | tr -d ' ')"
  echo "the LABELLED copy h vs after/: $(diff -rq --exclude=target after "$P/h" | sed -E "s#$P/h/##; s#after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/' | LC_ALL=C sort | paste -sd' ' -)"
  for p in s1 s2 s3 s4 s5 s6 s7 s8 sa; do echo "plant copy $p vs after/: $(diff -r --exclude=target after "$P/$p" | /usr/bin/grep -E '^[<>]|^Only in' | sed -E "s#$P/##g" | paste -sd'|' -)"; done
  for p in sm ss l1 l2 l3 l4 l5; do echo "plant copy $p vs h: $(diff -r --exclude=target "$P/h" "$P/$p" | /usr/bin/grep -E '^[<>]|^Only in' | sed -E "s#$P/##g" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/' | paste -sd'|' -)"; done
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
  echo "dur11 (testing-spring-apps/_builders/dur11.py, read-only) over the edit set and the exercise sources: comment lines with a duration word $(python3 -I -B "$H/dur18.py" comments after/$SW exercise/OwnerListTest.java exercise/*/OwnerListTest.java) · code lines $(python3 -I -B "$H/dur18.py" code after/$SW exercise/OwnerListTest.java exercise/*/OwnerListTest.java)"
} > "$P/tree.txt" 2>&1; mask < "$P/tree.txt" > "$P/tree.m"; shape < "$P/tree.m" >> "$P/tree.m"; pub "$P/tree.m" tree; log tree end
# ---- p0: the DEFAULT execution before / after (clean package, Docker REACHABLE), J1
log p0 start
win() { local lab=$1 s=$2 u=$(( $3 + 3 )); while [ "$(date +%s)" -le "$u" ]; do sleep 1; done
  local n=$($DK events --since "$s" --until "$u" --filter type=container --filter label=org.testcontainers=true --format x | wc -l | tr -d ' ')
  echo "EVENTS $lab (Testcontainers-labelled container events in the run's window, any session): lines $n · image pull events $($DK events --since "$s" --until "$u" --filter type=image --filter event=pull --format x | wc -l | tr -d ' ')"; }
pkg() { local lab=$1 t=$2; local s=$(( $(date +%s) - 1 )); m18 $t $lab on clean package -DargLine="-Duser.language=en -Duser.country=US"; local u=$(date +%s)
  xmlsave $lab $t; python3 -I -B "$H/sum18.py" "$P/xml/$lab" $lab "$P/logs/$lab.log" | mask; win $lab $s $u
  [ -f "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo "$lab: jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" || echo "$lab: NO jar"; }
{ echo "Docker reachable for P0: $($DK version --format 'server {{.Server.Version}}' 2>&1 | /usr/bin/grep -c '^server ') (1 = yes)"
  echo "EXPECT p0-before (printed before the run): maven 0 · 54 classes · 196 tests (unit 17's after) · 0 F / 0 E · census 16 · events 0 · jar"; pkg p0-before before
  echo "EXPECT p0-after: maven 0 · 55 classes · 197 tests · 0 F / 0 E · census 16 = 16 + 0 (the GET-path sweep takes the shared @TiffinBoxSpringTest key: 17 would mean it took its own) · events 0 · jar md5 = p0-before's"; pkg p0-after after
  echo "J1 — the jar (test sources never enter it): before / after built twice more each (clean package -DskipTests, Docker off)"
  for t in before after; do for b in 2 3; do m18 $t j1-$t-$b off clean package -DskipTests > /dev/null; echo "J1 $t build $b: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/j1-$t-$b.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/j1-$t-$b.log") · jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 2>/dev/null || echo none)"; done; done
} > "$P/p0.txt" 2>&1
b=$(/usr/bin/grep -oE "^p0-before: census .*'context cache: [0-9]+" "$P/p0.txt" | /usr/bin/grep -oE '[0-9]+$'); a=$(/usr/bin/grep -oE "^p0-after: census .*'context cache: [0-9]+" "$P/p0.txt" | /usr/bin/grep -oE '[0-9]+$')
echo "CENSUS contexts before $b -> after $a (+$(( ${a:-0} - ${b:-0} ))): the GET-path sweep on the shared key" >> "$P/p0.txt"
shape < "$P/p0.txt" > "$P/p0.shape"; cat "$P/p0.shape" >> "$P/p0.txt"; pub "$P/p0.txt" p0; log p0 end
# ---- sweep: the shipped GET-path sweep + the labelled harness, three runs, each line equal
log sweep start
for r in 1 2 3; do m18 h sw-$r off test -Dtest='GetPathSweepTest,ev18h.Ev18hSweepScopeTest,ev18h.Ev18hFiltersTest*,ev18h.Ev18hNoFiltersTest' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave sw-$r h; done
{ echo "EXPECT (EV18a, rulings 1-7): pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x21 · other {} · allow-list {} · the sweep's request Accept [application/json] 401 x21 · the same paths text/html 302 x21 to /login · templates 8, signed in 0 answer 401 · @WithUserDetails Asha 200 [OWNER], Ravi 403 [CUSTOMER], the bean tiffinBoxUsers · the custom annotation OWNER 200, CUSTOMER 403, Nobody (no row) 200 · addFilters = false top-level 200, the default 401, the nested test class 401 in the enclosing class's context · the @PostFilter still evaluated · scan 0"
  for r in 1 2 3; do echo "[sw-$r] maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/sw-$r.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/sw-$r.log") · $(/usr/bin/grep -oE 'context cache: [0-9]+ contexts loaded' "$P/logs/sw-$r.log" | tail -1)"
    /usr/bin/grep -E '^U18 ' "$P/logs/sw-$r.log" | mask | LC_ALL=C sort > "$P/sw-$r.u18"; sed "s/^/[sw-$r] /" "$P/sw-$r.u18"
    python3 -I -B "$H/rows18.py" "$P/xml/sw-$r" com.tiffinbox.web.GetPathSweepTest ev18h. | mask | LC_ALL=C sort | sed "s/^/[sw-$r] /"; done
  echo "the three runs' U18 lines (sorted) equal: $(cmp -s "$P/sw-1.u18" "$P/sw-2.u18" && cmp -s "$P/sw-1.u18" "$P/sw-3.u18" && echo yes || echo no) · lines $(wc -l < "$P/sw-1.u18" | tr -d ' ')"
  echo "the nested test class's line, 401, in the three runs: $(cat "$P"/sw-[123].u18 | /usr/bin/grep -c '^U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 401 · the same application context as the enclosing class: true$') of 3"
} > "$P/sweep.txt" 2>&1; shape < "$P/sweep.txt" > "$P/sweep.shape"; cat "$P/sweep.shape" >> "$P/sweep.txt"; pub "$P/sweep.txt" sweep; log sweep end
# ---- plants
log plants start
for p in s1 s2 s3 s4 s5 s6 s7 s8 sa; do m18 $p plant-$p off test -Dtest='GetPathSweepTest' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave plant-$p $p; done
m18 sm plant-sm off test -Dtest='Ev18hNoFiltersTest' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave plant-sm sm
m18 ss plant-ss off test -Dtest='Ev18hSweepScopeTest' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave plant-ss ss
{ echo "EXPECT: s1 permitAll on /revenue -> the sweep RED on 'GET paths that answer a stranger with something other than 401' {\"/revenue\"=200} · s2 a stale allow-list entry -> RED on 'allow-list entries …' · s3 nothing derived -> RED on 'GET paths derived from the handler mappings' · s4 the status compared with 403 -> RED, all 21 listed =401 · s5 CONTROL s1 + the allow-list naming /revenue -> GREEN · s6 an allow-list entry no mapping has -> RED on 'allow-list entries …' · s7 permitAll on /actuator/** (RED a1: GREEN before EV18d) -> RED, /actuator and /actuator/prometheus named · s8 an open path left off the allow-list (/actuator/health/**) -> RED on 'GET paths that answer …' · sa the sweep's request with a browser's Accept -> RED, 21 x 302 · sm @EnableMethodSecurity removed -> the method-security check RED, the call returns rows · ss a component inside TiffinBoxApp's scan -> the scan check RED"
  for p in s1 s2 s3 s4 s5 s6 s7 s8 sa sm ss; do echo "plant-$p: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/plant-$p.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/plant-$p.log")"
    /usr/bin/grep -E '^U18 (SWEEP GET|FILTERS addFilters = false: |SCAN )' "$P/logs/plant-$p.log" | mask | sed "s/^/[plant-$p] /"
    python3 -I -B "$H/rows18.py" "$P/xml/plant-$p" com.tiffinbox.web.GetPathSweepTest ev18h.Ev18hNoFiltersTest ev18h.Ev18hSweepScopeTest | mask | sed "s/^/[plant-$p] /"
    /usr/bin/grep -A2 -E '^java\.lang\.AssertionError: ?$' "$P/logs/plant-$p.log" | head -3 | tr '\n' ' ' | sed -E 's/  +/ /g' | cut -c1-300 | mask | sed -E "s/^(.+)$/[plant-$p] ASSERTION \1/"; echo; done | awk 'NF'
} > "$P/plants.txt" 2>&1; shape < "$P/plants.txt" > "$P/plants.shape"; cat "$P/plants.shape" >> "$P/plants.txt"; pub "$P/plants.txt" plants; log plants end
# ---- limits (ruling 11): what the GET-path sweep does not ask - RED's surviving plants, re-run; each opens a path, the sweep stays GREEN
log limits start
lim() { local p=$1 probe=$2; m18 $p limit-$p off test -Dtest='GetPathSweepTest,Ev18hStrangerProbeTest' -Dsurefire.failIfNoSpecifiedTests=false "-DargLine=-Duser.language=en -Duser.country=US -Dev18.probe=$probe"; xmlsave limit-$p $p; }
lim l1 /api/v1/customers/Asha; lim l2 /api/v1/orders/1; lim l3 /swagger-ui/index.html; lim l4 /ev18-open; lim l5 POST:/customers
{ echo "EXPECT (RED #253 a3 a9 a5 a12 a2, re-run): each plant opens a path to a stranger and the GET-path sweep stays GREEN - a measured limit, not a defect"
  for p in l1 l2 l3 l4 l5; do
    pl=$(diff -r --exclude=target "$P/h" "$P/$p" | /usr/bin/grep -E '^>' | head -1 | sed -E 's/^> *//; s/ *\/\/ ev18 PLANT$//')
    pr=$(/usr/bin/grep -E '^U18 PROBE ' "$P/logs/limit-$p.log" | sed -E 's/^U18 PROBE //')
    sw=$(python3 -I -B "$H/rows18.py" "$P/xml/limit-$p" com.tiffinbox.web.GetPathSweepTest | awk '{print $3}')
    echo "LIMIT $p: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/limit-$p.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/limit-$p.log") · the plant: $pl$([ $p = l4 ] && echo ' + a functional route (RouterFunction) GET /ev18-open') · $pr · the GET-path sweep: ${sw:-NO RESULT}"; done
  echo "LIMIT pages Spring Security's filters serve (.r-sweep.out, harness): $(/usr/bin/grep -h '^\[sw-1\] U18 LIMIT ' .r-sweep.out | sed -E 's/^\[sw-1\] U18 LIMIT pages Spring Security.s filters serve, asked as the GET-path sweep asks: //')"
  echo "LIMIT a browser's Accept (.r-sweep.out, harness): $(/usr/bin/grep -h "^\[sw-1\] U18 SCOPE the same paths with Accept: text/html" .r-sweep.out | sed -E 's/^\[sw-1\] U18 SCOPE the same paths with Accept: text\/html \(a browser.s request\) - //')"
  echo "LIMIT profiles other than the default: the GET-path sweep runs on the default profile only (@TiffinBoxSpringTest); src/main classes with @Profile(\"dev\"): $(/usr/bin/grep -rlE '^@Profile\("dev"\)' --include=*.java after/*/src/main | wc -l | tr -d ' ') ($(/usr/bin/grep -rlE '^@Profile\("dev"\)' --include=*.java after/*/src/main | sed -E 's#.*/##' | LC_ALL=C sort | paste -sd' ' -)) - not asked"
} > "$P/limits.txt" 2>&1; shape < "$P/limits.txt" > "$P/limits.shape"; cat "$P/limits.shape" >> "$P/limits.txt"; pub "$P/limits.txt" limits; log limits end
# ---- census: the security-test annotations on the anchor (lesson 28: grep -F, no \b before @; the harness counts as the plant - it has them)
{ echo "the command: grep -rlF -e <A> after/ (every mention, an annotation line or not; lesson 28) - the plant: the same over harness/ev18h + exercise/ (they hold them)"
  for A in '@WithUserDetails' '@WithSecurityContext' 'addFilters' '@AutoConfigureMockMvc' '@WithMockUser' 'springSecurity()'; do
    echo "$A: after/ files $(/usr/bin/grep -rlF -e "$A" after | wc -l | tr -d ' ') lines $(/usr/bin/grep -rF -e "$A" after | wc -l | tr -d ' ') · the plant (harness/ev18h + exercise/) files $(/usr/bin/grep -rlF -e "$A" harness/ev18h exercise | wc -l | tr -d ' ')"; done
  echo "after/ files naming @WithMockUser: $(/usr/bin/grep -rlF -e '@WithMockUser' after | sed 's#^after/##' | LC_ALL=C sort | paste -sd' ' -)"
  echo "UserDetailsService beans in the anchor's main code: $(/usr/bin/grep -nE '^\s*TiffinBoxUsers tiffinBoxUsers\(' after/$SEC | sed -E 's/^([0-9]+):.*/TiffinBoxSecurity.java:\1 tiffinBoxUsers/') · its not-found text: $(/usr/bin/grep -noE 'UsernameNotFoundException\("[^"]+"\)' after/$SEC | sed -E 's/^([0-9]+):/TiffinBoxSecurity.java:\1 /')"
} > "$P/census.txt" 2>&1; pub "$P/census.txt" census
# ---- exercise: every answer, three runs; exercise/check.sh reads each answer's two lines
log exercise start
for r in 1 2 3; do m18 x ex-$r off test -Dtest='ev18x/**' -Dsurefire.failIfNoSpecifiedTests=false '-DargLine=-Duser.language=en -Duser.country=US'; xmlsave ex-$r x; done
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
{ echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(cmd5 exercise/$a/OwnerListTest.java)"; done)"
  echo "the annotation line of each answer: $(for a in $EXA; do printf '%s %s · ' "$([ $a = . ] && echo shipped || echo $a)" "$(/usr/bin/grep -E '^\s*@With[A-Za-z]+\(' exercise/$a/OwnerListTest.java | /usr/bin/grep -v '@WithSecurityContext(factory' | sed 's/^ *//')"; done)"
  for r in 1 2 3; do mkdir -p "$P/exx$r"; python3 -I -B "$H/rows18.py" "$P/xml/ex-$r" ev18x. > "$P/exx$r/answers.rows"; cp "$P/logs/ex-$r.log" "$P/exx$r/answers.log"
    echo "exercise run $r: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/ex-$r.log") (red answers on purpose) · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/ex-$r.log") · answer classes in the XML $(ls "$P/xml/ex-$r"/TEST-ev18x.*.xml 2>/dev/null | wc -l | tr -d ' ')"
    for a in $EXA; do EXX="$P/exx$r" bash exercise/check.sh "exercise/$a" | mask; done > "$P/exx$r/verdicts"; done
  sed 's/^ROW /[run 1] /' "$P/exx1/answers.rows" | mask; /usr/bin/grep -E '^EV18X ' "$P/exx1/answers.log" | mask | LC_ALL=C sort | sed 's/^/[run 1] /'
  cat "$P/exx1/verdicts"
  echo "the three runs' verdict lines equal: $(cmp -s "$P/exx1/verdicts" "$P/exx2/verdicts" && cmp -s "$P/exx1/verdicts" "$P/exx3/verdicts" && echo yes || echo no) · lines $(wc -l < "$P/exx1/verdicts" | tr -d ' ')"
} > "$P/exercise.txt" 2>&1; shape < "$P/exercise.txt" > "$P/exercise.shape"; cat "$P/exercise.shape" >> "$P/exercise.txt"; pub "$P/exercise.txt" exercise; log exercise end
# ---- stale readers
{ bash "$H/stale18.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- b1: S11.5's batch, full scope: recorded once as harness/b1full-record.txt, hashed here, not re-run
{ echo "B1 (S11.5, full scope: the GET-path sweep + every class on the shared key, N = 30, package runner, pre-registered) - a separate recorded part (unit 14's form), NOT re-run by this script"
  echo "record harness/b1full-record.txt md5 $(md5 -q "$H/b1full-record.txt" 2>/dev/null || echo MISSING) · runs listed $(/usr/bin/grep -c '^b1full run ' "$H/b1full-record.txt" 2>/dev/null)"
  /usr/bin/grep -E '^(# |EXPECT|B1FULL tally)' "$H/b1full-record.txt" 2>/dev/null | sed -E 's/ · machine time.*$//'
  echo "runs green with the GET-path sweep's line and 1 context: $(/usr/bin/grep -cE '^b1full run [0-9]+: green · maven 0 · classes 22 · tests [0-9]+ · F 0 · E 0 · U18 sweep line 1 · U17 lines committed/transactional/rollback 1/1/1 · context cache: 1 contexts loaded · Downloading from 0$' "$H/b1full-record.txt" 2>/dev/null)"
} > "$P/b1.txt" 2>&1; pub "$P/b1.txt" b1
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme18.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl after/$SW 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets18.py) over the same files"; python3 -I -B "$H/secrets18.py" $fl after/$SW 2>&1; echo "  secrets18 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk18.py" "$U" > "$P/chk.txt" 2>&1; echo "chk18 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all "end · $(bash "$H/guard18.sh" | /usr/bin/grep -o 'volumes [0-9]*')"; cat "$U/receipts.md5"
