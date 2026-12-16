#!/bin/bash
# c11-unit09/receipts.sh — Course 11 unit 09 "Containers for Redis, Mongo and Elasticsearch": the unit's runs of record (bash 3.2 and 5.x).
#   bash c11-unit09/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git, lsof; Docker on OrbStack with the anchor's Redis, MongoDB and Elasticsearch images present BY DIGEST; no network, no image
#   pull; TESTCONTAINERS_REUSE_ENABLE unset.)
# A HARNESS unit: no anchor change (FACTORY-NEXT "DECISION U09", 2026-12-16: retitled, built from the images and jars already on this Mac -
# no Kafka, no LocalStack, no Redis module, nothing fetched or pulled). before = after = ../c11-unit08/after; this unit pins THAT tree by its
# own generated record tree.pin (harness/pin.sh, unit 24's form) and never the live anchor ../c11-tiffinbox, which later units change.
# The harness classes (harness/ev09h, package ev09h, outside com.tiffinbox) and the exercise answers (exercise/, copied as package
# ev09x.<answer>) go into a scratch copy only; the census listener ev09h.Ev09Census is added to the scratch copy's spring.factories.
# The image name that does not say redis is a LOCAL TAG of the Redis image already present (docker tag by its digest: no pull), named for
# this unit, c11u09-cache:ev09, made at the start of the container parts and removed (untagged; the image itself stays) on every exit.
# Captures (.r-<name>.out; md5 in receipts.md5, unit 24's form): tree · census (M1 + what each container waits for) · names (N1 + the
# readiness plant, ×3) · exercise · stale · scan · chk. Load, times, D's HEAD and anything that varies run to run go to .r-<name>.run.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path), removes Testcontainers' containers by the session ids
# created in this run's windows ($P/sessions.txt), never another container, untags c11u09-cache:ev09 if this run made it, and deletes the
# scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
unset TESTCONTAINERS_REUSE_ENABLE
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u09.XXXXXX); export P; H="$U/harness"; export H
RID="u09r$(basename "$P" | cut -d. -f2 | tr 'A-Z' 'a-z')"; export RID
TAG=c11u09-cache:ev09; DIGEST=redis@sha256:7958cfbb9d152f87dadfbc89f1b0b15938f0b81ff8982feb327476f4911935c3
[ -e "$HOME/.testcontainers.properties" ] && G09_TCP_MD5=$(md5 -q "$HOME/.testcontainers.properties") && export G09_TCP_MD5
. "$H/lib09.sh"
MADE_TAG=0
cleanup() { pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null
  for id in $(sort -u "$P/sessions.txt" 2>/dev/null | /usr/bin/grep -E '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'); do
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  [ "$MADE_TAG" = 1 ] && $DK rmi "$TAG" > /dev/null 2>&1
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u09\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g; s#$RID#<rid>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
[ "${CONTAINERS:-1}" = 1 ] && rm -f "$U"/.r-*.run
bash "$H/guard09.sh" > /dev/null || { bash "$H/guard09.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs" "$P/home" "$P/run"; chmod 700 "$P/run"; : > "$P/sessions.txt"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit08/after "$P/h" 2>/dev/null || cp -R ../c11-unit08/after "$P/h"; find "$P/h" -maxdepth 2 -type d -name target -exec rm -rf {} +
TJ="$P/h/tiffinbox-web/src/test/java"; SF="$P/h/tiffinbox-web/src/test/resources/META-INF/spring.factories"
mkdir -p "$TJ/ev09h"; cp "$H"/ev09h/*.java "$TJ/ev09h/"
sed -i '' 's/^org\.springframework\.test\.context\.TestExecutionListener=com\.tiffinbox\.web\.ContextCacheReport$/&,ev09h.Ev09Census/' "$SF"
for a in broken:CacheNameExerciseIT.java solution:solution/CacheNameExerciseIT.java altcase:alt-case/CacheNameExerciseIT.java nmimage:near-miss-image/CacheNameExerciseIT.java nmremoved:near-miss-removed/CacheNameExerciseIT.java; do
  k=${a%%:*}; f=${a#*:}; mkdir -p "$TJ/ev09x/$k"; sed "s/^package ev09x;$/package ev09x.$k;/" "exercise/$f" > "$TJ/ev09x/$k/CacheNameExerciseIT.java"; done
PARTS="tree census names exercise stale scan chk"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
{ echo "D HEAD $(git rev-parse --short HEAD 2>/dev/null) · HEAD:c11-unit08/after $(git rev-parse HEAD:c11-unit08/after 2>/dev/null) · HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) (printed, never compared: the live anchor is not this unit's tree)"; } >> "$U/.r-tree.run"
# ---- tree
log tree start
if [ "${CONTAINERS:-1}" = 1 ]; then
  n0=$($DK images -q | wc -l | tr -d ' ')
  if $DK image inspect "$TAG" > /dev/null 2>&1; then echo "the tag $TAG was present before this run (another run's leftover): used as found" >> "$U/.r-tree.run"; else $DK tag "$DIGEST" "$TAG" && MADE_TAG=1; fi
fi
{ echo "unit 09 changes no anchor line: before = after = ../c11-unit08/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "tree.pin (generated by harness/pin.sh, unit 24's form): $(/usr/bin/grep -v '^#' tree.pin | awk 'NF' | awk '{print $1}' | paste -sd' ' -)"
  bash "$H/pin.sh" check
  bash "$H/pin.sh" plants
  echo "git tree id at HEAD:c11-unit08/after: $(git rev-parse HEAD:c11-unit08/after 2>/dev/null) (the live anchor's id goes to .r-tree.run only)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit08/after (ev09h/, ev09x/, Ev09*, CacheNameExerciseIT): $(find ../c11-tiffinbox ../c11-unit08/after -path '*/ev09h*' -o -path '*/ev09x*' -o -name 'Ev09*' -o -name 'CacheNameExerciseIT*' | wc -l | tr -d ' ')"
  echo "the scratch copy vs ../c11-unit08/after: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | sed -E "s#$P/h/##; s#\.\./c11-unit08/after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/; s/^Files ([^ ]+) and .* differ$/~ \1/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "the scratch spring.factories listener line: $(/usr/bin/grep '^org.springframework.test.context.TestExecutionListener=' "$SF")"
  echo "harness package lines 'package ev09h;': $(cat "$H"/ev09h/*.java | /usr/bin/grep -cx 'package ev09h;') of $(ls "$H"/ev09h/*.java | wc -l | tr -d ' ') files · exercise files 'package ev09x;': $(cat exercise/CacheNameExerciseIT.java exercise/*/CacheNameExerciseIT.java | /usr/bin/grep -cx 'package ev09x;') of $(ls exercise/CacheNameExerciseIT.java exercise/*/CacheNameExerciseIT.java | wc -l | tr -d ' ')"
  if [ "${CONTAINERS:-1}" = 1 ]; then
    echo "the local tag $TAG: image id $($DK image inspect -f '{{.Id}}' "$TAG" 2>/dev/null | cut -c8-19) · the digest's image id $($DK image inspect -f '{{.Id}}' "$DIGEST" 2>/dev/null | cut -c8-19) · the same image: $([ "$($DK image inspect -f '{{.Id}}' "$TAG" 2>/dev/null)" = "$($DK image inspect -f '{{.Id}}' "$DIGEST" 2>/dev/null)" ] && echo yes || echo no) · its repository names redis: $(echo "${TAG%%:*}" | /usr/bin/grep -ci redis)"
  else echo "the local tag: not made (CONTAINERS=0)"; fi
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
if [ "${CONTAINERS:-1}" = 1 ]; then
# ---- census: M1 (the shipped ITs of the three services, one run, the census listener on) + what each container waits for
log census start
{ bash "$H/guard09.sh"
  echo "EXPECT (EV09 exploration, N=1, 07:11): RedisDatastoreIT + SessionsEverywhereIT GenericContainer from testcontainers-2.0.5.jar (the core jar) HostPortWaitStrategy, RedisContainerConnectionDetails [DataRedisConnectionDetails] · MongoDatastoreIT MongoDBContainer from testcontainers-mongodb-2.0.5.jar HostPortWaitStrategy, MongoContainerConnectionDetails [MongoConnectionDetails] · ElasticsearchIT ElasticsearchContainer from testcontainers-elasticsearch-2.0.5.jar LogMessageWaitStrategy (\"started\"), ElasticsearchContainerConnectionDetails [ElasticsearchConnectionDetails] · tests 3 + 1 + 4 + 2, 0 red · create 4 (redis 2, mongo 1, elasticsearch 1)"
  m09 census "RedisDatastoreIT,SessionsEverywhereIT,MongoDatastoreIT,ElasticsearchIT"; body census | sed 's/^/  /'
} > "$P/census.txt" 2>&1; pub "$P/census.txt" census; log census end
# ---- names: N1 (the name plant and its near miss) + the readiness plant, three runs, one Maven run each holding the seven harness classes
log names start
{ bash "$H/guard09.sh"
  echo "EXPECT (EV09 exploration, N=1, 07:11): green N1Shipped, N1NoName, N1NoSubstitute, N1TagNamed, R1NoExposed · red N1TagNoName (ConnectionDetailsNotFoundException: No ConnectionDetails found for source '@ServiceConnection source for N1TagNoNameIT.redis') · red R2NoPort (IllegalArgumentException: Requested port (6379) is not mapped) · create 7 per run"
  N=${N_NAMES:-3}; k=1; while [ $k -le $N ]; do m09 "names-$k" 'ev09h/**/*IT'; body "names-$k" > "$P/names-$k.body"; k=$((k + 1)); done
  same=yes; k=2; while [ $k -le $N ]; do cmp -s "$P/names-1.body" "$P/names-$k.body" || same=no; k=$((k + 1)); done
  echo "NAMES runs $N · the masked bodies identical in all $N: $same"
  if [ $same = yes ]; then sed 's/^/  /' "$P/names-1.body"; else echo "  VARIES (each run's body in .r-names.run)"; for k in $(seq 1 $N); do sed "s/^/run-varying names-$k: /" "$P/names-$k.body" >> "$U/.r-names.run"; done; fi
} > "$P/names.txt" 2>&1; pub "$P/names.txt" names; log names end
# ---- exercise
log exercise start
{ bash "$H/guard09.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): shipped $(cmd5 exercise/CacheNameExerciseIT.java) · lines differing from the shipped file: $(for d in solution alt-case near-miss-image near-miss-removed; do printf '%s %s ' $d "$(diff exercise/CacheNameExerciseIT.java exercise/$d/CacheNameExerciseIT.java | /usr/bin/grep -c '^[<>]')"; done)"
  m09 ex 'ev09x/**/CacheNameExerciseIT'; echo "exercise run: maven exit $(sed -n 's/^MAVEN-EXIT //p' "$P/logs/ex.log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/ex.log") · image pulls $(sed -n 's/^PULLS //p' "$P/logs/ex.log") · $(/usr/bin/grep -E '^EVENTS ' "$P/logs/ex.log" || echo 'EVENTS line missing - VOID')"
  for a in . solution alt-case near-miss-image near-miss-removed; do EXLOGS="$P/logs" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
echo "this run's containers left (Testcontainers sessions of this run): $(n=0; for id in $(sort -u "$P/sessions.txt" | /usr/bin/grep -E '^[0-9a-f-]{36}$'); do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$id" | wc -l))); done; echo $n) · sessions seen $(sort -u "$P/sessions.txt" | awk 'NF' | wc -l | tr -d ' ') · image lines (docker images -q: one line per tag) before this run's tag $n0 · at the exercise's end $($DK images -q | wc -l | tr -d ' ') (the tag is one more line until the trap untags it)" >> "$U/.r-exercise.run"
fi
# ---- stale readers
{ bash "$H/stale09.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README
python3 -I -B "$H/readme09.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
{ echo "SCAN (harness/scan.sh: generated values, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets09.py) over the same files"; python3 -I -B "$H/secrets09.py" $fl 2>&1; echo "  secrets09 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk09.py" "$U" > "$P/chk.txt" 2>&1; echo "chk09 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && { echo "tree.pin $(md5 -q tree.pin)"; for n in $PARTS; do echo ".r-$n.out $(md5 -q .r-$n.out)"; done
  for f in README.md harness/say09.tsv exercise/QUESTION.txt exercise/SOLUTION.txt; do echo "$f $(md5 -q $f)"; done; }) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
