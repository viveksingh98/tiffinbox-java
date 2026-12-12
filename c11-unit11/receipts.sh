#!/bin/bash
# c11-unit11/receipts.sh — Course 11 unit 11 "Testcontainers vs H2, Honestly": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c11-unit11/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s1 (SEED=… to move it),
#   python3, git (the repo: the migrations are taken by git show), openssl, lsof; Docker on OrbStack with the anchor's PostgreSQL image present
#   BY DIGEST; no network, no image pull; port 22200 free; ~/.testcontainers.properties ABSENT; TESTCONTAINERS_REUSE_ENABLE unset.)
# A HARNESS unit: no anchor change. before = after = ../c11-unit08/after (unit 10 keeps no after/; there is no unit 09 folder and nothing here
# names one); c11-tiffinbox is not edited. The harness classes (harness/ev11h, package ev11h, outside com.tiffinbox) and the exercise answers
# (exercise/, copied as package ev11x.<answer>) go into a scratch copy only. One label per JDBC URL: h2 (plain), h2pg (MODE=PostgreSQL alone),
# h2pgfull (MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH), pg (PostgreSQL by the anchor's digest). Every database-dependent
# run PRINTS and ASSERTS the database that answered.
# Captures (.r-<name>.out, md5 in receipts.md5): tree · pin (P1-P2: the pinned sentence, the migrations by git show, both halves on the four
# labels) · tie (×3 on every label: T1 on pg and h2, H / the reverse / N1 on all four) · sql (the printed SQL of the nulls-last query on h2pgfull and pg)
# · s1 (the S11.18 census on PostgreSQL) · exercise (exercise/check.sh: broken, solution, four near misses) · stale · scan · chk.
# Timing, load, volume totals and anything that varies run to run go to .r-<name>.run, never a capture. No duration in any capture.
# Interrupt-safe: on EVERY exit the trap stops this run's JVMs (by the scratch path), removes this run's census container by its OWN label
# (c11.ev11=<RID>-census) and Testcontainers' containers by the session ids created in this run's windows ($P/sessions.txt), never another
# container, and deletes the scratch folder.
set -u
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST=unix:///nonexistent/docker.sock TESTCONTAINERS_RYUK_DISABLED=true
unset TESTCONTAINERS_REUSE_ENABLE
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; export U
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1}"; export SEED
P=$(mktemp -d /tmp/c11u11.XXXXXX); export P; H="$U/harness"; export H
RID="u11r$(basename "$P" | cut -d. -f2 | tr 'A-Z' 'a-z')"; export RID
. "$H/lib11.sh"
cleanup() { for p in $(lsof -nP -t -iTCP:22200-22209 -sTCP:LISTEN 2>/dev/null); do ps -o args= -p $p | /usr/bin/grep -q "$P/" && kill -9 $p 2>/dev/null; done
  pkill -f "$P/" 2>/dev/null; sleep 1; pkill -9 -f "$P/" 2>/dev/null
  for c in $($DK ps -aq --filter "label=c11.ev11=$RID-census"); do $DK rm -fv "$c" > /dev/null 2>&1; done
  for id in $(sort -u "$P/sessions.txt" 2>/dev/null | /usr/bin/grep -E '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'); do
    c=$($DK ps -aq --filter "label=org.testcontainers.sessionId=$id"); [ -n "$c" ] && $DK rm -fv $c > /dev/null 2>&1; done
  rm -rf "$P"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
pub() { /usr/bin/grep -v '^GUARD ' "$1" | sed -E "s#(/private)?/tmp/c11u11\.[A-Za-z0-9]+#<P>#g; s#$HOME#<HOME>#g; s#$RID#<rid>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
[ "${CONTAINERS:-1}" = 1 ] && rm -f "$U"/.r-*.run
bash "$H/guard11.sh" > /dev/null || { bash "$H/guard11.sh"; echo "GUARD HIT - not run"; exit 3; }
mkdir -p "$P/logs" "$P/home" "$P/run/secrets"; chmod 700 "$P/run"; : > "$P/sessions.txt"
cp -c -R "$SEED" "$P/m2" 2>/dev/null || cp -R "$SEED" "$P/m2"
cp -c -R ../c11-unit08/after "$P/h" 2>/dev/null || cp -R ../c11-unit08/after "$P/h"; find "$P/h" -maxdepth 2 -type d -name target -exec rm -rf {} +
TJ="$P/h/tiffinbox-web/src/test/java"; TR="$P/h/tiffinbox-web/src/test/resources"
mkdir -p "$TJ/ev11h" "$TR/ev11h/mig"; cp "$H"/ev11h/*.java "$TJ/ev11h/"; cp "$H/spring.factories" "$TR/META-INF/spring.factories"
bash "$H/mig11.sh" "$TR/ev11h/mig" > "$P/mig.txt" 2>&1
for a in broken:NewestCustomerExerciseIT.java solution:solution/NewestCustomerExerciseIT.java nullsfirst:near-miss-nullsfirst/NewestCustomerExerciseIT.java weakened:near-miss-weakened/NewestCustomerExerciseIT.java; do
  k=${a%%:*}; f=${a#*:}; mkdir -p "$TJ/ev11x/$k"; sed "s/^package ev11x;$/package ev11x.$k;/" "exercise/$f" > "$TJ/ev11x/$k/NewestCustomerExerciseIT.java"; done
PARTS="tree pin tie sql s1 exercise stale scan chk"
cmd5() { m=$(md5 -q "$1"); echo "${m:0:8}…"; }
classes() { local l="CLASS md5 (first 8)" f; for f in NewestCustomerIT PinnedHalvesIT DbAnswered; do l="$l $f.java $(cmd5 "$H/ev11h/$f.java") ·"; done
  echo "$l the same files as EV11a's runs: $([ "$(cat "$H"/ev11h/{NewestCustomerIT,PinnedHalvesIT,DbAnswered}.java | md5 -q | cut -c1-16)" = "$EV11A" ] && echo yes || echo no)"; }
EV11A=c2afb47593c014ba   # first 16 hex of md5(NewestCustomerIT + PinnedHalvesIT + DbAnswered as EV11a ran them: dc18a555…, 290f1b73…, 09d7f2cb…)
# ---- tree
log tree start
tree_md5() { (cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f")  $f"; done | md5 -q); }
{ echo "unit 11 changes no anchor line: before = after = ../c11-unit08/after (no copy kept in this folder: $(ls -d before after 2>/dev/null | wc -l | tr -d ' ') of before/ after/ present)"
  echo "content hashes (md5 of the sorted per-file md5 list, target/ excluded): ../c11-unit08/after $(tree_md5 ../c11-unit08/after) · ../c11-tiffinbox $(tree_md5 ../c11-tiffinbox)"
  echo "../c11-tiffinbox = ../c11-unit08/after byte for byte (target/ excluded): $(diff -r --exclude=target ../c11-unit08/after ../c11-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "git tree ids at HEAD: HEAD:c11-tiffinbox $(git rev-parse HEAD:c11-tiffinbox 2>/dev/null) · HEAD:c11-unit08/after $(git rev-parse HEAD:c11-unit08/after 2>/dev/null) · equal: $([ "$(git rev-parse HEAD:c11-tiffinbox 2>/dev/null)" = "$(git rev-parse HEAD:c11-unit08/after 2>/dev/null)" ] && echo yes || echo no)"
  echo "harness files under ../c11-tiffinbox and ../c11-unit08/after (ev11h/, ev11x/, NewestCustomerIT, PinnedHalvesIT, DbAnswered): $(find ../c11-tiffinbox ../c11-unit08/after -path '*/ev11h*' -o -path '*/ev11x*' -o -name 'NewestCustomer*' -o -name 'PinnedHalvesIT*' -o -name 'DbAnswered*' | wc -l | tr -d ' ')"
  echo "the scratch copy vs ../c11-unit08/after: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | wc -l | tr -d ' ') entries differ: $(diff -rq --exclude=target ../c11-unit08/after "$P/h" | sed -E "s#$P/h/##; s#\.\./c11-unit08/after/##" | sed -E 's/^Only in ([^:]+): (.*)$/+ \1\/\2/; s/^Files ([^ ]+) and .* differ$/~ \1/' | LC_ALL=C sort | paste -sd' ' -)"
  echo "harness package lines 'package ev11h;': $(cat "$H"/ev11h/*.java | /usr/bin/grep -cx 'package ev11h;') of $(ls "$H"/ev11h/*.java | wc -l | tr -d ' ') files · exercise files 'package ev11x;': $(cat exercise/NewestCustomerExerciseIT.java exercise/*/NewestCustomerExerciseIT.java | /usr/bin/grep -cx 'package ev11x;') of $(ls exercise/NewestCustomerExerciseIT.java exercise/*/NewestCustomerExerciseIT.java | wc -l | tr -d ' ')"
  echo "a unit 09 folder named by this unit's files: $(cat receipts.sh harness/*.sh harness/*.py harness/README.tmpl exercise/*.txt 2>/dev/null | /usr/bin/grep -c 'c11-unit0[9]')"
} > "$P/tree.txt" 2>&1; pub "$P/tree.txt" tree; log tree end
if [ "${CONTAINERS:-1}" = 1 ]; then
# ---- pin: P1-P2
log pin start
{ bash "$H/guard11.sh"; classes
  pin=$(git show HEAD:c7-unit39/pinned.txt 2>/dev/null | sed -n 1p)
  live="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/data-jpa-hibernate/scripts-and-decks/39-capstone-tiffinbox-on-postgres.md"
  echo "PINNED git show HEAD:c7-unit39/pinned.txt line 1: $pin"
  echo "PINNED the LIVE Course 7 unit 39 script holds it byte-exact at lines: $(/usr/bin/grep -nF "$pin" "$live" 2>/dev/null | cut -d: -f1 | paste -sd, -)"
  cat "$P/mig.txt"
  echo "EXPECT (EV11a ×3, printed before the run): autoinc h2 ACCEPTED · h2pg, h2pgfull REFUSED 42001 [*]AUTO_INCREMENT, history schema row + 1:false · pg REFUSED 42601 near \"AUTO_INCREMENT\", history 0 · fail h2, h2pg, h2pgfull REFUSED HY004 Unknown data type: \"EMAIL\", history 4 (schema row, 1:true, 2:true, 3:false) + phone · pg 42601 near \"VARCHAR\", history 2 (1:true, 2:true), no phone"
  m11 P container-tests PinnedHalvesIT; body P | sed 's/^/  /'; } > "$P/pin.txt" 2>&1; pub "$P/pin.txt" pin; log pin end
# ---- tie: three runs on every label (N_TIE for pg / h2, N_HX for h2pg / h2pgfull: the orchestrator's ruling N_HX=3); T1, H, the reverse, N1
log tie start
{ bash "$H/guard11.sh"; classes
  echo "EXPECT [pg] (BLUE N=1, EV11a 3/3): T1 [Ravi, Meera, Sunil, Priya, Kavya] red expected \"Kavya\" but was \"Ravi\" · rows with no created_at 4 [Ravi, Meera, Sunil, Priya]"
  echo "EXPECT [h2] (BLUE N=1, EV11a 3/3): T1 [Kavya, Ravi, Meera, Sunil, Priya] green · rows with no created_at 4 [Ravi, Meera, Sunil, Priya]"
  echo "EXPECT [h2pg] (EV11a 3/3): H green, reverse red · [h2pgfull] (EV11a 3/3): H red, nulls last red, reverse red on the count (10)"
  for lab in pg h2 h2pg h2pgfull; do case $lab in pg|h2) N=${N_TIE:-3};; *) N=${N_HX:-3};; esac
    k=1; while [ $k -le $N ]; do m11 "tie-$lab-$k" container-tests NewestCustomerIT "-Dev11.db=$lab"; body "tie-$lab-$k" > "$P/tie-$lab-$k.body"; k=$((k + 1)); done
    same=yes; k=2; while [ $k -le $N ]; do cmp -s "$P/tie-$lab-1.body" "$P/tie-$lab-$k.body" || same=no; k=$((k + 1)); done
    echo "TIE [$lab] runs $N · the masked bodies identical in all $N: $same"
    if [ $same = yes ]; then sed 's/^/  /' "$P/tie-$lab-1.body"; else echo "  VARIES (each run's body in .r-tie.run)"; for k in $(seq 1 $N); do sed "s/^/run-varying tie-$lab-$k: /" "$P/tie-$lab-$k.body" >> "$U/.r-tie.run"; done; fi
  done; } > "$P/tie.txt" 2>&1; pub "$P/tie.txt" tie; log tie end
# ---- sql: ONE thing added (-Dspring.jpa.show-sql=true), the nulls-last test only
log sql start
{ bash "$H/guard11.sh"; classes
  for lab in h2pgfull pg; do m11 "sql-$lab" container-tests 'NewestCustomerIT#theNewestCustomerWithNullsLast' "-Dev11.db=$lab -Dspring.jpa.show-sql=true"
    echo "SQL [$lab] the query Hibernate printed for 'order by c.createdAt desc nulls last': $(/usr/bin/grep -E '^Hibernate: select ce1_0\.name from customer ce1_0 order by ' "$P/logs/sql-$lab.log" | sed 's/^Hibernate: //' | sort -u | paste -sd'|' -)"
    body "sql-$lab" | sed 's/^/  /'; done; } > "$P/sql.txt" 2>&1; pub "$P/sql.txt" sql; log sql end
# ---- s1: the S11.18 census on PostgreSQL (a container by the anchor's digest, --pull never, 127.0.0.1:22200, removed after)
log s1 start
{ bash "$H/guard11.sh"; classes
  v0=$($DK volume ls -q | wc -l | tr -d ' '); echo "volumes at the part's start $v0" >> "$P/s1.vol"
  PW=$(openssl rand -hex 12); (umask 077; printf '%s' "$PW" > "$P/run/secrets/pgpw"; printf '%s=%s\n' POSTGRES_PASSWORD "$PW" > "$P/run/secrets/pgenv")
  $DK run -d --pull never --name "$RID-census" --label "c11.ev11=$RID-census" -p 127.0.0.1:22200:5432 -e POSTGRES_DB=tiffinbox -e POSTGRES_USER=u11 --env-file "$P/run/secrets/pgenv" \
     postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873 > "$P/census.cid" 2>&1; echo "census container (POSTGRES_PASSWORD=<pw>, openssl rand per run): docker run exit $? · id shape $(/usr/bin/grep -Eq '^[0-9a-f]{64}$' "$P/census.cid" && echo ok || echo SHAPE-FAIL)"
  i=0; while [ $i -lt 90 ]; do $DK exec "$RID-census" pg_isready -U u11 -d tiffinbox -h 127.0.0.1 > /dev/null 2>&1 && break; sleep 1; i=$((i + 1)); done
  echo "census container ready: $([ $i -lt 90 ] && echo yes || echo no)"
  echo "EXPECT (BLUE N=1, EV11a 3/3): 41 tests, 2 red - UsersTableTest.aRowWithNoHashCannotSignIn, OneTimeCodeTest.aDisabledUsersCodeIsRefused, BadSqlGrammar on H2's merge into app_user ... key (username); every class prints the database PostgreSQL"
  k=SPRING_DATASOURCE_PASSWORD   # the census password reaches the test JVM as an environment variable (relaxed binding), never on a command line
  ( export "$k=$PW"; m11 S1 default-test "UsersTableTest,AuthorizationBugsTest,CustomerPatchesTest,IdempotencyKeyTest,CsrfSameSiteTest,CustomerAuditByTest,OneTimeCodeTest" \
     "-Dspring.datasource.url=jdbc:postgresql://127.0.0.1:22200/tiffinbox -Dspring.datasource.username=u11" )
  body S1
  echo "S1 the PostgreSQL cause line(s): $(/usr/bin/grep -oE 'PSQLException: ERROR: syntax error at or near "[^"]*"' "$P/logs/S1.log" | sort -u | paste -sd'|' -)"
  $DK rm -fv "$RID-census" > /dev/null 2>&1; echo "census container removed by its own label: left $($DK ps -aq --filter "label=c11.ev11=$RID-census" | wc -l | tr -d ' ')"
  v1=$($DK volume ls -q | wc -l | tr -d ' '); echo "volumes after the part (docker volume ls -q | wc -l) over the part's start: +$((v1 - v0))"
} > "$P/s1.txt" 2>&1; pub "$P/s1.txt" s1; log s1 end; cat "$P/s1.vol" >> "$U/.r-s1.run"
# ---- exercise
log exercise start
{ bash "$H/guard11.sh"
  echo "EXERCISE — exercise/check.sh: \"$(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt)\" ($(sed -n 's/^QUESTION: //p' exercise/QUESTION.txt | wc -w | tr -d ' ') words by wc -w) · both databases = $(sed -n 's/^BOTH DATABASES: //p' exercise/QUESTION.txt)"
  echo "the solution, in one sentence: \"$(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt)\" ($(sed -n 's/^SOLUTION: //p' exercise/SOLUTION.txt | wc -w | tr -d ' ') words)"
  echo "answer files (md5 first 8): shipped $(cmd5 exercise/NewestCustomerExerciseIT.java) · solution $(cmd5 exercise/solution/NewestCustomerExerciseIT.java) · near-miss-nullsfirst $(cmd5 exercise/near-miss-nullsfirst/NewestCustomerExerciseIT.java) · near-miss-weakened $(cmd5 exercise/near-miss-weakened/NewestCustomerExerciseIT.java) · lines differing from the shipped file: $(for d in solution near-miss-nullsfirst near-miss-weakened; do printf '%s %s ' $d "$(diff exercise/NewestCustomerExerciseIT.java exercise/$d/NewestCustomerExerciseIT.java | /usr/bin/grep -c '^>')"; done)"
  for lab in h2 pg h2pg; do m11 "ex-$lab" container-tests 'ev11x/**/NewestCustomerExerciseIT' "-Dev11.db=$lab"; echo "exercise run [$lab]: maven ran, Downloading from $(/usr/bin/grep -c 'Downloading from' "$P/logs/ex-$lab.log") · image pulls $(sed -n 's/^PULLS //p' "$P/logs/ex-$lab.log")"; done
  for a in . solution near-miss-nullsfirst near-miss-weakened near-miss-h2only near-miss-modealone; do EXLOGS="$P/logs" bash exercise/check.sh "exercise/$a"; done
} > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
echo "this run's containers left (census label + Testcontainers sessions of this run): $($DK ps -aq --filter "label=c11.ev11=$RID-census" | wc -l | tr -d ' ') + $(n=0; for id in $(sort -u "$P/sessions.txt" | /usr/bin/grep -E '^[0-9a-f-]{36}$'); do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$id" | wc -l))); done; echo $n) · sessions seen $(sort -u "$P/sessions.txt" | awk 'NF' | wc -l | tr -d ' ')" >> "$U/.r-exercise.run"
fi
# ---- stale readers
{ bash "$H/stale11.sh"; } > "$P/stale.txt" 2>&1; pub "$P/stale.txt" stale
# ---- README
python3 -I -B "$H/readme11.py" "$U" > "$P/readme.txt" 2>&1 || cat "$P/readme.txt"
# ---- scan
[ -s "$P/run/secrets/pgpw" ] || (umask 077; openssl rand -hex 12 | tr -d '\n' > "$P/run/secrets/pgpw")   # CONTAINERS=0: no census ran - a fresh value of the same shape, so the scan and its plant read the same either way
{ echo "SCAN (harness/scan.sh: the census password, the scratch path, JWT and auth-header shapes, 32+ hex / 24+ base64-shaped runs outside a NAMED allow-line)"
  caps=""; for n in $PARTS; do [ "$n" = scan ] || [ "$n" = chk ] || caps="$caps .r-$n.out"; done
  fl=$(cd "$U" && { echo $caps; ls README.md receipts.sh; find harness exercise -type f | LC_ALL=C sort; } | tr '\n' ' ')
  bash "$H/scan.sh" $fl 2>&1
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1
  echo "-- the census password (this run's; a fresh one of its shape under CONTAINERS=0) planted into a copy of .r-s1.out (must HIT, exit 1): $(cp .r-s1.out "$P/run/pwplant.txt"; cat "$P/run/secrets/pgpw" >> "$P/run/pwplant.txt"; bash "$H/scan.sh" "$P/run/pwplant.txt" > /dev/null 2>&1; echo "exit $?")"
  echo "-- Course 11's secrets gates v3 / v4 + the PostgreSQL-password gate + the password-field gate (harness/secrets11u.py) over the same files"; python3 -I -B "$H/secrets11u.py" $fl 2>&1; echo "  secrets11u exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk11.py" "$U" > "$P/chk.txt" 2>&1; echo "chk11 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in $PARTS; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
