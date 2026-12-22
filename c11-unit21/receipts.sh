#!/bin/bash
# receipts.sh — Course 11 unit 21 "Architecture Tests with ArchUnit" (an ANCHOR CHANGE: one test class and its POM lines; EV21b+c 2026-12-22, RULING 98).
#   bash c11-unit21/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s4 (SEED=… to move it),
#   Docker (OrbStack) for the one verify, python3, /usr/bin/sandbox-exec, the Course 11 builders folder for the secrets gates (C11_BUILDERS=…);
#   no network, no pull.)
# before/ (-> ../c11-unit19/before) and after/ are this lesson's own frozen trees, pinned in tree.pin; it never reads the live ../c11-tiffinbox, which
# later lessons change. Every build runs on a copy, inside harness/loopback-only.sb (this Mac only, no name lookup).
# Parts: tree (pin + plants; the diff of record) · live A (verify on after/, ALONE; the write methods, derived; the jar beside before/'s) · live B
# (three lanes: the planted save in a full package; the other plants one at a time; the dependency trees) · live C (three lanes: the ways to
# write the rule; the old list over HTTP; the scan-reach rule) · the recorded batch, re-read · exercise · chk21 · scan + secrets.
set -u
U="$(cd "$(dirname "$0")" && pwd)"; H="$U/harness"
P="$(mktemp -d /tmp/c11u21.XXXXXX)"; export P; . "$H/lib21.sh"; mkdir -p "$P/home" "$P/logs"
cd "$U"
JAR=tiffinbox-web/target/tiffinbox-web-1.0.0.jar
census() { local c; c=$(grep -oE 'context cache: [0-9]+ contexts loaded' "$P/logs/$1.log" | awk '{print $3}' | awk 'NR>1 && $1<p {printf "%s ", p} {p=$1} END {print p}'); echo "${c:-none}"; }
libs() { unzip -Z1 "$1" | grep '^BOOT-INF/lib/.' | LC_ALL=C sort; }
echo "== tree"
{ bash harness/pin.sh check; bash harness/pin.sh plants
  T0=$(btree d0); T1=$(wtree d1)
  d=$(cd "$P" && diff -ruN "work d0/c11-tiffinbox" "work d1/c11-tiffinbox" | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/; s#work d0/c11-tiffinbox#before#g; s#work d1/c11-tiffinbox#after#g')
  [ "${WRITE_DIFF:-0}" = 1 ] && printf '%s\n' "$d" > harness/edit/u21-edit-set.diff
  echo "the diff of record before/ -> after/: the same bytes as harness/edit/u21-edit-set.diff: $(printf '%s\n' "$d" | cmp -s - harness/edit/u21-edit-set.diff && echo yes || echo no)"
  echo "  files: $(echo "$d" | grep -c '^diff ') ($(echo "$d" | grep '^diff ' | sed 's/.* after\///' | tr '\n' ' ')) · added lines: $(echo "$d" | grep -E '^\+' | grep -cvE '^\+\+\+ ') · removed lines: $(echo "$d" | grep -E '^-' | grep -cvE '^--- ') · src/main files in the diff: $(echo "$d" | grep '^diff ' | grep -c 'src/main')"
  rm -rf "$P/work d0" "$P/work d1"; } > .r-tree.out 2>&1
cat .r-tree.out
echo "== live A (verify on after/, alone: Docker for the container-tests execution, images present by digest, no pull)"
TA=$(wtree verify)
{ m21 "$TA" verify clean verify; sf "$TA" --watch --sum
  echo "application contexts (ContextCacheReport, the last line per fork): $(census verify)"
  TB=$(btree b); m21 "$TB" b -pl tiffinbox-web -am clean package -DskipTests > /dev/null
  echo "jar md5 (after/, this verify): $(md5 -q "$TA/$JAR") · jar md5 (before/, built here without its tests): $(md5 -q "$TB/$JAR") · equal to step 0's (c11-unit19/step0/step0.txt): $(grep -q "tiffinbox-web-1.0.0.jar $(md5 -q "$TB/$JAR")" "$U/before/../step0/step0.txt" 2>/dev/null || grep -q "tiffinbox-web-1.0.0.jar $(md5 -q "$TB/$JAR")" "$U/../c11-unit19/step0/step0.txt" && echo yes || echo no)"
  python3 -I -c 'import sys,zipfile
a,b=[{i.filename:(i.file_size,i.CRC) for i in zipfile.ZipFile(p).infolist()} for p in sys.argv[1:3]]
d=sorted(n for n in set(a)|set(b) if a.get(n)!=b.get(n)); print("  jar entries: %d and %d · different: %d (%s)" % (len(b),len(a),len(d)," ".join(d)))' "$TA/$JAR" "$TB/$JAR"
  libs "$TA/$JAR" > "$P/la"; libs "$TB/$JAR" > "$P/lb"; echo "  BOOT-INF/lib jars $(grep -c . "$P/la") · the same list as before/'s: $(cmp -s "$P/la" "$P/lb" && echo yes || echo no) · jars naming ArchUnit: $(grep -ci archunit "$P/la")"
  au="$SEED/com/tngtech/archunit"
  python3 -I harness/reads21.py "$TA" "$P/reads" "$au/archunit-junit6-engine/1.5.1/archunit-junit6-engine-1.5.1.jar" "$au/archunit/1.5.1/archunit-1.5.1.jar"
  echo "pull lines in the log: $(grep -ciE 'Pulling image|pull complete' "$P/logs/verify.log")"; } > .r-liveA.out 2>&1
cat .r-liveA.out; python3 -I harness/plantsite21.py "$TA" JdbcAdd > "$P/control.txt"; rm -rf "$P/work verify" "$P/work b" "$P/reads"
echo "== live B (three lanes)"
TF=$(wtree full QuickAdd); TD=$(wtree dt); TE=$(btree dt0)
pl() { local n="$1" r="$2" t; t=$(wtree "p-$n" "$n"); one "$t" "$r" "p-$n" ArchitectureTest > "$P/p-$n.rc"; { echo "$n: $(cat "$P/p-$n.rc" | sed 's/^p-[A-Za-z]* //') · $(tail -1 "$P/vary-p-$n.txt")"; python3 -I harness/plantsite21.py "$t" "$n"; sf "$t" --watch | sed -n '/ArchitectureTest: /,$p' | sed 's/^      Rule .* was violated/      the rule was violated/'; } > "$P/p-$n.txt"; rm -rf "$P/work p-$n"; }
( m21 "$TF" full clean package > "$P/full.rc" ) &
( repo pa; for n in ReferenceAdd WiderTypeAdd ClearOut FlushNow PausesSaves; do pl $n pa; done; rm -rf "$P/m2-pa" ) &
( repo pb; for n in QuickAddThrough JdbcAdd EntityManagerAdd DirtyChange DishReference; do pl $n pb; done
  for x in "dt0:$TE" "dt:$TD"; do for sc in runtime compile; do m21k "${x#*:}" pb "${x%%:*}-$sc" dependency:tree -DoutputFile=deptree-$sc.txt -Dscope=$sc > /dev/null; done; done; rm -rf "$P/m2-pb" ) &
wait
{ echo "THE PLANTED SAVE (QuickAdd: a web class calls customers.save), the whole application, mvn clean package: $(cat "$P/full.rc") · $(tail -1 "$P/vary-full.txt")"; python3 -I harness/plantsite21.py "$TF" QuickAdd
  sf "$TF" --watch; echo "  BUILD FAILURE lines $(grep -c 'BUILD FAILURE' "$P/logs/full.log") · the web module's jar built: $( [ -f "$TF/$JAR" ] && echo yes || echo no) · modules skipped after it: $(grep -cE '^\[INFO\] TiffinBox .* SKIPPED' "$P/logs/full.log")"
  echo "OTHER WRITES THROUGH THE REPOSITORY, one plant at a time (ArchitectureTest alone, mvn clean test):"; for n in ReferenceAdd WiderTypeAdd ClearOut FlushNow PausesSaves; do cat "$P/p-$n.txt"; done
  echo "THE ALLOWED WAY, through CustomerRepository.add:"; cat "$P/p-QuickAddThrough.txt"
  echo "WRITES THE RULE DOES NOT SEE (control, the unplanted tree of the verify above:$(sed 's/^  the plant:/ /; s/  */ /g' "$P/control.txt")):"; for n in JdbcAdd EntityManagerAdd DirtyChange; do cat "$P/p-$n.txt"; done
  echo "NOT A CUSTOMER, BLAMED ANYWAY (a web class saves dishes with dishes::save):"; cat "$P/p-DishReference.txt"
  echo "THE DEPENDENCY TREES, before/ against after/:"
  for m in core web client issuer; do echo "  tiffinbox-$m: runtime $(cmp -s "$TE/tiffinbox-$m/deptree-runtime.txt" "$TD/tiffinbox-$m/deptree-runtime.txt" && echo EQUAL || echo "NOT EQUAL") · compile $(cmp -s "$TE/tiffinbox-$m/deptree-compile.txt" "$TD/tiffinbox-$m/deptree-compile.txt" && echo EQUAL || echo "NOT EQUAL") · lines $(grep -c . "$TD/tiffinbox-$m/deptree-runtime.txt")"; done; } > .r-liveB.out 2>&1
cat .r-liveB.out; rm -rf "$P/work full" "$P/work dt" "$P/work dt0"
echo "== live C (three lanes)"
TM=$(wtree forms forms); TW=$(wtree formsw forms writes DishReference); TS=$(wtree stale stale); TO=$(wtree arch); TN=$(wtree scan scan); TQ=$(wtree scanplant scan scanplant)
( repo ca; one "$TM" ca forms RuleFormsTest > "$P/forms.rc"; one "$TW" ca formsw RuleFormsTest > "$P/formsw.rc"; rm -rf "$P/m2-ca" ) &
( X="$ARGLINE"; repo cb; ARGLINE="$X -Xlog:class+init=info:file=$P/init-stale.log"; one "$TS" cb stale StaleListTest > "$P/stale.rc"
  ARGLINE="$X -Xlog:class+init=info:file=$P/init-arch.log"; one "$TO" cb arch ArchitectureTest > "$P/arch.rc"; rm -rf "$P/m2-cb" ) &
( repo cc; one "$TN" cc scan ScanReachTest > "$P/scan.rc"; one "$TQ" cc scanplant ScanReachTest > "$P/scanplant.rc"; rm -rf "$P/m2-cc" ) &
wait
{ echo "HOW ELSE THE RULE COULD BE WRITTEN, on the code as it is: $(cat "$P/forms.rc")"
  grep -hoE 'ARCH21 .*' "$P/logs/forms.log" | sed 's/^ARCH21 /  /'
  echo "THE SAME FORMS on a copy with the six planted writes and the dish: $(cat "$P/formsw.rc")"
  grep -hoE 'ARCH21 form .*' "$P/logs/formsw.log" | sed 's/^ARCH21 /  /'
  ini() { grep -c "Initializing 'org/springframework/context/support/AbstractApplicationContext'" "$P/init-$1.log"; }
  echo "DOES A SPRING CONTEXT START (the test JVM's own log of initialised classes, -Xlog:class+init; the class every Spring application context extends, AbstractApplicationContext):"
  echo "  ArchitectureTest alone: $(cat "$P/arch.rc") · $(sf "$TO" | grep -oE 'tests [0-9]+ failures [0-9]+') · initialised $(ini arch) times · classes initialised in that JVM: $( [ "$(grep -c "Initializing '" "$P/init-arch.log")" -gt 500 ] && echo 'more than 500' || echo 'too few, the log is not usable')"
  echo "  control, StaleListTest, which starts one: $(cat "$P/stale.rc") · initialised $(ini stale) times"
  echo "THE OLD LIST, over a real socket and TiffinBox's own security chain (the cache is Caffeine's 'customers', one per context; no rule is run here): $(cat "$P/stale.rc")"
  sf "$TS" | grep '^tiffinbox-web'; grep -hoE 'STALE21 .*' "$P/logs/stale.log" | LC_ALL=C sort | sed 's/^STALE21 /  /'
  echo "THE SCAN-REACH RULE, a second ArchUnit class of the harness (it must import the TEST classes, the opposite option):"
  echo "on the code as it is: $(cat "$P/scan.rc")"; sf "$TN" --watch | grep -A4 '^  ScanReachTest'
  echo "$(grep '^scanplant:' "$P/vary-scanplant.txt") · $(tail -1 "$P/vary-scanplant.txt"): $(cat "$P/scanplant.rc")"; sf "$TQ" --watch | grep -A4 '^  ScanReachTest'; } > .r-liveC.out 2>&1
cat .r-liveC.out; for w in forms formsw stale arch scan scanplant; do rm -rf "$P/work $w"; done
echo "== the recorded batch (re-read, not run)"
python3 -I harness/chk21.py --batch "$U" > .r-batch.out 2>&1; cat .r-batch.out
echo "== exercise (six answers, three lanes)"
A="$U/exercise/answers"; ex() { CHK_LABEL="$1" bash exercise/check.sh "$2" > "$P/ex-$1" 2>&1; }
( ex QUESTION exercise/ArchitectureTest.java; ex NEAR-saveOnly "$A/NEAR-saveOnly.ArchitectureTest.java" ) &
( ex SOLUTION "$A/SOLUTION.ArchitectureTest.java"; ex NEAR-withTests "$A/NEAR-withTests.ArchitectureTest.java" ) &
( ex NEAR-withoutPauses "$A/NEAR-withoutPauses.ArchitectureTest.java"; ex NEAR-assignableTo "$A/NEAR-assignableTo.ArchitectureTest.java" ) &
wait
{ for n in QUESTION SOLUTION NEAR-withoutPauses NEAR-saveOnly NEAR-withTests NEAR-assignableTo; do cat "$P/ex-$n"; done
  echo "the shipped exercise/ArchitectureTest.java = the QUESTION answer, byte for byte: $(cmp -s exercise/ArchitectureTest.java "$A/QUESTION.ArchitectureTest.java" && echo yes || echo no) · the SOLUTION answer = after/'s ArchitectureTest.java: $(cmp -s "$A/SOLUTION.ArchitectureTest.java" "after/$WT" && echo yes || echo no)"; } > .r-exercise.out
cat .r-exercise.out
echo "== chk21"
echo "target/ folders inside before/ and after/: $(find "$U/before/" "$U/after" -type d -name target | wc -l | tr -d ' ')" >> .r-tree.out
python3 -I harness/chk21.py "$U" "$P" > .r-chk.out 2>&1; tail -1 .r-chk.out
echo "== scan + secrets"
SH=$(find "$U" -type f ! -path "$U/after/*" ! -name '.DS_Store' ! -name 'receipts.md5' ! -name 'tree.pin' ! -name '.r-scan.out' | LC_ALL=C sort; echo "$U/after/$WT"; echo "$U/after/pom.xml"; echo "$U/after/tiffinbox-web/pom.xml")
{ echo "$SH" | tr '\n' '\0' | xargs -0 env P="$P" bash harness/scan.sh | sed "s#$U/##g"
  echo "$SH" | tr '\n' '\0' | xargs -0 python3 -I harness/secrets21.py | sed "s#$U/##g"; } > .r-scan.out 2>&1
grep -E 'files scanned|HIT|secrets gate (v3|v4|pg|password)' .r-scan.out | head -14
dl=$(cat "$P"/logs/*.log | grep -c 'Downloading from'); echo "Downloading from: $dl"
( echo "tree.pin $(md5 -q tree.pin)"
  for f in .r-tree.out .r-liveA.out .r-liveB.out .r-liveC.out .r-batch.out .r-exercise.out .r-chk.out .r-scan.out README.md exercise/QUESTION.txt exercise/SOLUTION.txt exercise/ArchitectureTest.java harness/edit/u21-edit-set.diff "after/$WT"; do echo "$f $(md5 -q "$f")"; done
  for f in $(find harness/record harness/src exercise/answers -type f ! -name '.DS_Store' | LC_ALL=C sort); do echo "$f $(md5 -q "$f")"; done ) > receipts.md5
echo "receipts.md5 $(md5 -q receipts.md5)"
G=yes; grep -q 'CHK21 ALL GREEN' .r-chk.out || G=no; grep -q 'CLEAN (0 generated' .r-scan.out || G=no; grep -q 'NOT REFUSED' .r-scan.out && G=no; [ "$dl" = 0 ] || G=no
echo "RECEIPT $( [ $G = yes ] && echo GREEN || echo RED )"
rm -rf "${P:?}"
[ $G = yes ]
