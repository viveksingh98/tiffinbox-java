#!/bin/bash
# c11-unit02/receipts.sh — Course 11 unit 02 "The Test Context Cache": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit02/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (exported on the lines below), mvn, the Course 11 seed
#   m2-seed-c11-s1 (SEED=… to move it), Docker on OrbStack with the six IT images and redis present BY DIGEST (no pull), python3, git, perl, curl, openssl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (before/ = the set-up tree = ../c10-unit43/after but for README.md, both content hashes;
# after/ = ../c11-tiffinbox byte for byte; the diff of record counted by command; fixed ports in src/test; no harness file in after/) · core
# (harness/core02.sh: packages of before/, after/, before+witness; per-class counts; the witness's lines; the jar md5s; the LABELLED twin rows
# with their expectations printed before each run; the suite's census, S11.19 / S11.20 / S11.22) · verify (harness/verify02.sh: `clean verify`
# WITH the six ITs on after/, Docker-picked loopback ports; the fixed-port loser on a LABELLED copy beside a holder container) · seven (harness/
# seven02.sh, the determinism check, labelled; 22110 / 22111) · stale (the readers of 21890-21895 and c11-tiffinbox) · exercise (exercise/check.sh:
# broken, solution, the near miss) · scan (harness/scan.sh + its plants) · chk (harness/chk02.py, each check red on its own plant).
# Timing and load go to .r-<name>.run, never into a capture. Interrupt-safe: the trap stops this run's JVMs and containers (by this run's own
# Testcontainers session ids and its own c11u02-* names) and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"
P=$(mktemp -d /tmp/c11u02.XXXXXX); export P; H="$U/harness"; export H
DK="docker -H $DOCKER_HOST"
cleanup() { for f in "$P"/run/*/pid; do [ -f "$f" ] && { kill -TERM $(cat "$f") 2>/dev/null; sleep 1; kill -9 $(cat "$f") 2>/dev/null; }; done
  $DK rm -fv c11u02-holder > /dev/null 2>&1
  for f in "$P"/v-*/ports.raw; do [ -f "$f" ] && for id in $(cut -d'|' -f3 "$f" | sort -u); do c=$($DK ps -aq --filter label=org.testcontainers.sessionId=$id); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done; done
  pkill -f "$P/" 2>/dev/null; rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u02\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard02.sh" > /dev/null || { bash "$H/guard02.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs" "$P/run"; cp -c -R "$SEED" "$P/m2"
for t in after before; do cp -c -R "$U/$t" "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
# the twin tree: after/ + the census (package census) + harness02/ (OUTSIDE com.tiffinbox, S11.21) + the census on the witness's spring.factories key
cp -c -R "$P/after" "$P/tw"; TT="$P/tw/tiffinbox-web/src/test"; mkdir -p "$TT/java/census" "$TT/java/harness02"
cp "$H/census/Census.java" "$TT/java/census/"; cp "$H"/harness02/*.java "$TT/java/harness02/"
sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$TT/resources/META-INF/spring.factories"; rm -f "$TT/resources/META-INF/spring.factories.bak"
python3 -I "$H/twins.py" "$P/twins" > /dev/null
# ---- build
log build start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
dd() { diff -ruN --exclude=target before after; }
{ echo "after/ = ../c11-tiffinbox byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-tiffinbox after > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = ../c10-unit43/after but for: $(diff -rq --exclude=target ../c10-unit43/after before | sed -E 's#^Files ../c10-unit43/after/([^ ]+) and .*#\1#' | paste -sd' ' -) · content hashes (md5 of the sorted per-file md5 list): before/ $(tree_md5 before) · ../c10-unit43/after $(tree_md5 ../c10-unit43/after) · after/ $(tree_md5 after)"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | /usr/bin/grep -c '^diff ') · added lines (^+[^+]): $(dd | /usr/bin/grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | /usr/bin/grep -cE '^-[^-]') · new files: $(dd | /usr/bin/grep -c '^--- before/.*1970-01-01\|^--- /dev/null')"
  for f in $(dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | LC_ALL=C sort); do
    echo "    $f: +$(diff -uN "before/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | /usr/bin/grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  main code files in the diff (src/main or a pom.xml): $(dd | /usr/bin/grep '^+++ ' | /usr/bin/grep -cE 'src/main|pom\.xml')"
  for t in before after; do echo "  $t/ src/test: bindIpAndPort $(/usr/bin/grep -rn 'bindIpAndPort' $t/*/src/test | wc -l | tr -d ' ') · 2189x on a non-comment line $(/usr/bin/grep -rnE '2189[0-9]' $t/*/src/test | /usr/bin/grep -vE '^[^:]+:[0-9]+: +\*' | wc -l | tr -d ' ') · the ES assertion: $(/usr/bin/grep -c 'assertThat(ports)' $t/tiffinbox-web/src/test/java/com/tiffinbox/web/ElasticsearchIT.java) line, $(/usr/bin/grep -o 'assertThat(ports)[^;]*' $t/tiffinbox-web/src/test/java/com/tiffinbox/web/ElasticsearchIT.java)"; done
  echo "  18885 in after/ src/test (a binder test's asserted issuer URI from a profile YAML, not a bind): $(/usr/bin/grep -rl '18885' after/*/src/test | sed 's#.*/##' | LC_ALL=C sort | paste -sd' ' -)"
  echo "  harness files under after/ and ../c11-tiffinbox (census/, harness02/, *Twin*, Probe*): $(find after ../c11-tiffinbox -path '*/census/*' -o -path '*/harness02/*' -o -name '*Twin*' -o -name 'Probe*' | wc -l | tr -d ' ')"
  echo "  the twin tree vs after/ (target/ excluded): $(diff -rq --exclude=target "$P/after" "$P/tw" | sed -E "s#$P/##g" | LC_ALL=C sort | paste -sd'|' -)"
  echo "  twins written by harness/twins.py: $(ls "$P/twins" | wc -l | tr -d ' ')"
  ES='assertThat(ports).singleElement().asString().matches("127\\.0\\.0\\.1:[0-9]+->9200/tcp")'
  echo "  the ES assertion, run alone (harness/EsPattern.java holds it verbatim: $(/usr/bin/grep -cF "$ES" harness/EsPattern.java) / ElasticsearchIT $(/usr/bin/grep -cF "$ES" after/tiffinbox-web/src/test/java/com/tiffinbox/web/ElasticsearchIT.java)) with the seed AssertJ jar:"
  java -cp "$(find "$P/m2" -name 'assertj-core-3.27.7.jar' | head -1)" harness/EsPattern.java
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core
log core start; bash "$H/core02.sh" > "$P/core.txt" 2>&1; echo "core02 exit $?" >> "$P/core.txt"; pub "$P/core.txt" core; log core end
# ---- verify (step B): after/ WITH the ITs; then the fixed-port loser on a LABELLED copy
log verify start
{ echo "== step B: clean verify on after/ (the six ITs on 127.0.0.1, host ports Docker picks)"
  bash "$H/verify02.sh" "$P/after" after; echo "  verify02 exit $?"
  echo "== the fixed-port loser, LABELLED copy: after/ with RedisDatastoreIT bound to 127.0.0.1:22118 (unit 02's band) while container c11u02-holder (redis, by digest, --pull never) holds that port"
  cp -c -R "$P/after" "$P/loser"; perl -pi -e 's/Ports\.Binding\.bindIp\("127\.0\.0\.1"\)/Ports.Binding.bindIpAndPort("127.0.0.1", 22118)/' "$P/loser/tiffinbox-web/src/test/java/com/tiffinbox/web/RedisDatastoreIT.java"
  echo "  the copy vs after/: $(diff -r --exclude=target "$P/after" "$P/loser" | /usr/bin/grep -c '^[<>]') changed lines"
  RI=$(/usr/bin/grep -o 'redis@sha256:[0-9a-f]*' "$P/after/tiffinbox-web/src/test/java/com/tiffinbox/web/RedisDatastoreIT.java" | head -1)
  $DK run -d --pull never --name c11u02-holder -p 127.0.0.1:22118:6379 "$RI" > /dev/null && echo "  holder up: $($DK port c11u02-holder | sed -E 's/:22118$/:22118 (unit 02 +8)/')"
  bash "$H/verify02.sh" "$P/loser" loser -Dtest=RedisDatastoreIT -Dsurefire.failIfNoSpecifiedTests=false; echo "  verify02 (loser) exit $? (non-zero expected)"
  $DK rm -fv c11u02-holder > /dev/null 2>&1; echo "  holder removed: $($DK ps -a --format '{{.Names}}' | /usr/bin/grep -c '^c11u02-')"
  rm -rf "$P/loser"; } > "$P/verify.txt" 2>&1; pub "$P/verify.txt" verify; log verify end
# ---- seven (determinism check, labelled)
log seven start; { echo "== the seven, before/'s jar (22110) vs after/'s (22111) — a determinism check of the receipt's recipe, LABELLED (the jars are byte-equal)"; bash "$H/seven02.sh" "$P/before" "$P/after"; } > "$P/seven.txt" 2>&1; pub "$P/seven.txt" seven; log seven end
# ---- stale readers
{ echo "== readers of the anchor's ITs on 21890-21895, or of c11-tiffinbox live (repository files at HEAD + this work tree; the factory's tools by name)"
  bash "$H/stale02.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- exercise
log exercise start; { echo "EXERCISE — exercise/check.sh (runs the answer as FeedTwinTest beside FeedTest on a copy of after/, reads the witness's count AND the twin's test report)"
  for v in broken solution near-miss-no-test; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac; o=$(bash exercise/check.sh "$d" 2>&1); echo "$v: rc $? · $o"; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- README (from the captures above; scan and chk read it)
python3 -I -B "$H/readme02.py" "$U" > "$P/readme.txt" 2>&1 || { cat "$P/readme.txt"; }
# ---- scan
{ echo "SCAN (harness/scan.sh: this run's generated values, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  fl=$(cd "$U" && { ls .r-build.out .r-core.out .r-verify.out .r-seven.out .r-stale.out .r-exercise.out README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  ed=$(cd "$U" && dd | /usr/bin/grep '^+++ ' | awk '{print $2}' | sed 's#^after/#../c11-tiffinbox/#' | tr '\n' ' ')
  bash "$H/scan.sh" $fl $ed ../c11-tiffinbox/README.md 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 (harness/secrets02.py) over the same files"; python3 -I -B "$H/secrets02.py" $(cd "$U" && echo $fl) $ed ../c11-tiffinbox/README.md 2>&1; echo "  secrets02 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk02.py" "$U" > "$P/chk.txt" 2>&1; echo "chk02 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core verify seven stale exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
