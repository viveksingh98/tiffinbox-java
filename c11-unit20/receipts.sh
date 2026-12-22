#!/bin/bash
# receipts.sh — Course 11 unit 20 "Consumer-Driven Contracts with Pact" (a HARNESS unit: no anchor file changes; EV20b+c 2026-12-22, RULING 93).
#   bash c11-unit20/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed m2-seed-c11-s4 (SEED=… to move it; it
#   holds Pact JVM 4.7.7's closure but guava 33.7.2-jre's jar), Docker (OrbStack) for the one verify, python3, /usr/bin/sandbox-exec, the
#   Course 11 builders folder for the secrets gates (C11_BUILDERS=…); no network, no pull.)
# before/ and after/ are ONE frozen tree (../c11-unit19/before, pinned in tree.pin). Every build runs on a copy of it that harness/mktree20.py has
# turned into the labelled harness tree, inside harness/loopback-only.sb (this Mac only, no name lookup).
# Parts: tree (pin + plants; the harness tree's diff of record) · live A (verify, ALONE) · live B (three lanes: the two breaks on the whole suite;
# the dependency trees, the telemetry capture, guava) · live C (three lanes: the plants, the hand edits, the module order) · exercise · unit 19's
# counts · chk20 · scan + secrets. It never reads the live ../c11-tiffinbox.
set -u
U="$(cd "$(dirname "$0")" && pwd)"; H="$U/harness"
P="$(mktemp -d /tmp/c11u20.XXXXXX)"; export P; . "$H/lib20.sh"; mkdir -p "$P/home" "$P/logs"
cd "$U"
S0="$U/before/../step0/bootinf-lib.txt"; [ -f "$S0" ] || S0="$U/../c11-unit19/step0/bootinf-lib.txt"
libcmp() { unzip -Z1 "$1" | grep '^BOOT-INF/lib/.' | sed 's#BOOT-INF/lib/##' | LC_ALL=C sort > "$P/lib.$2"; if cmp -s "$P/lib.$2" "$S0"; then echo "BOOT-INF/lib jars $(grep -c . "$P/lib.$2") · against step 0's list (c11-unit19/step0/bootinf-lib.txt): EQUAL"; else echo "BOOT-INF/lib jars $(grep -c . "$P/lib.$2") · against step 0's list: NOT EQUAL"; fi; }
census() { echo "application contexts (ContextCacheReport, the last line per fork): $(grep -oE 'context cache: [0-9]+ contexts loaded' "$P/logs/$1.log" | awk '{print $3}' | awk 'NR>1 && $1<p {printf "%s ", p} {p=$1} END {print p}')"; }
jj() { python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); i=d["interactions"][0]; print("interactions %d · state \"%s\" · request %s %s · response %d, body fields %d (%s) · matched by type: %s · metadata: %s" % (len(d["interactions"]), i["providerStates"][0]["name"], i["request"]["method"], i["request"]["path"], i["response"]["status"], len(i["response"]["body"]["content"]), " ".join(sorted(i["response"]["body"]["content"])), " ".join(sorted(k[2:] for k in i["response"]["matchingRules"]["body"])), json.dumps(d["metadata"], sort_keys=True)))' "$1"; }
RUNQ=(-Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true)
echo "== tree"
{ bash harness/pin.sh check; bash harness/pin.sh plants
  T0=$(btree d0); T1=$(wtree d1); [ -s "$P/vary-d1.txt" ] && cat "$P/vary-d1.txt"
  d=$(cd "$P" && diff -ruN "work d0/c11-tiffinbox" "work d1/c11-tiffinbox" | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/; s#work d0/c11-tiffinbox#before#g; s#work d1/c11-tiffinbox#harness-tree#g')
  [ "${WRITE_DIFF:-0}" = 1 ] && printf '%s\n' "$d" > harness/edit/u20-edit-set.diff
  echo "the diff of record before/ -> the harness tree: the same bytes as harness/edit/u20-edit-set.diff: $(printf '%s\n' "$d" | cmp -s - harness/edit/u20-edit-set.diff && echo yes || echo no)"
  echo "  files: $(echo "$d" | grep -c '^diff ') · added lines: $(echo "$d" | grep -E '^\+' | grep -cvE '^\+\+\+ ') · removed lines: $(echo "$d" | grep -E '^-' | grep -cvE '^--- ') · src/main files in the diff: $(echo "$d" | grep '^diff ' | grep -c 'src/main')"
  echo "  the client's test: $(grep -c '' harness/src/client/CustomerPactTest.java) lines · the API's test: $(grep -c '' harness/src/web/CustomerPactVerificationTest.java) lines · package of both: $(cat harness/src/*/*.java | grep '^package ' | sort -u | tr '\n' ' ')"
  rm -rf "$P/work d0" "$P/work d1"; } > .r-tree.out 2>&1
cat .r-tree.out
echo "== live A (verify on the harness tree, alone: Docker for the container-tests execution, images present by digest, no pull)"
TA=$(wtree verify)
{ m20 "$TA" verify clean verify; sf "$TA" --watch; census verify
  echo "reactor order: $(grep -A7 'Reactor Build Order' "$P/logs/verify.log" | grep -oE 'TiffinBox[A-Za-z ]*' | sed 's/ *$//' | tr '\n' '>')"
  J="$TA/tiffinbox-web/target/tiffinbox-web-1.0.0.jar"
  echo "jar md5 (the harness tree's verify): $(md5 -q "$J") · jar md5 (step 0, c11-unit19/step0/step0.txt): aa0ca1779db614b013566bb8b779bf61"
  libcmp "$J" verify; echo "entries of the jar naming Pact or harness20: $(unzip -Z1 "$J" | grep -ciE 'dius|/pact|harness20')"
  F="$TA/$PACT"; cp "$F" "$P/pact.json"
  echo "the pact file the client's test wrote: $PACT · $(wc -c < "$F" | tr -d ' ') bytes · $(grep -c '' "$F") lines · pact file md5 $(md5 -q "$F") · = harness/record's copy: $(cmp -s "$F" harness/record/tiffinbox-client-tiffinbox.json && echo yes || echo no)"
  echo "  $(jj "$F")"
  echo "the replay, the verifier's own lines:"; grep -A40 '^Verifying a pact between' "$P/logs/verify.log" | grep -E '^Verifying a pact|^  (Given|a read)|^    (returns|  )|^      has' | sed 's/^/  | /'
  echo "lines naming a missing class (NoClassDefFoundError, ClassNotFoundException): $(grep -cE 'NoClassDefFoundError|ClassNotFoundException' "$P/logs/verify.log") · lines naming com.google.common: $(grep -cE 'com[./]google[./]common' "$P/logs/verify.log") · lines of Pact's tracking notice: $(grep -c 'tracking events anonymously' "$P/logs/verify.log")"
  echo "pull lines in the log: $(grep -ciE 'Pulling image|pull complete' "$P/logs/verify.log")"; } > .r-liveA.out 2>&1
cat .r-liveA.out; rm -rf "$P/work verify"
echo "== live B (three lanes)"
TS=$(wtree snake snake); TR=$(wtree rename rename); TK=$(wtree track track); TG=$(wtree guava guava); TX=$(wtree noexcl noexcl); TH=$(wtree dt); TB=$(btree dt0)
( ARGLINE="$ARGLINE -Dspring.jackson.property-naming-strategy=SNAKE_CASE"; m20 "$TS" snake clean package -Dmaven.test.failure.ignore=true > "$P/snake.rc" ) &
( m20 "$TR" rename clean package -Dmaven.test.failure.ignore=true > "$P/rename.rc" ) &
( repo dt; for n in "dt0:$TB" "dt:$TH" "noexcl:$TX"; do t="${n#*:}"; k="${n%%:*}"; for sc in runtime compile; do m20k "$t" dt "$k-$sc" -pl tiffinbox-client,tiffinbox-web -am dependency:tree -DoutputFile=deptree-$sc.txt -Dscope=$sc > /dev/null; done; done
  m20k "$TG" dt guava -pl tiffinbox-web -am test-compile > "$P/guava.rc"
  cp "$H/logback-metrics.xml" "$P/lb.xml"; ARGLINE="$ARGLINE -Dlogback.configurationFile=$P/lb.xml"
  m20k "$TK" dt track -pl tiffinbox-client clean test > "$P/track.rc"; m20k "$TH" dt switch -pl tiffinbox-client clean test > "$P/switch.rc"; rm -rf "$P/m2-dt" ) &
wait
{ echo "break 1, one JVM property (-Dspring.jackson.property-naming-strategy=SNAKE_CASE) in every fork; the whole suite, failures counted, not stopping the build: $(cat "$P/snake.rc")"
  sf "$TS" --watch; echo "  the pact file: = harness/record's copy: $(cmp -s "$TS/$PACT" harness/record/tiffinbox-client-tiffinbox.json && echo yes || echo no)"
  echo "break 2, $(sed 's/^rename: //' "$P/vary-rename.txt"): $(cat "$P/rename.rc")"
  sf "$TR" --watch; echo "  the pact file: = harness/record's copy: $(cmp -s "$TR/$PACT" harness/record/tiffinbox-client-tiffinbox.json && echo yes || echo no)"
  echo "the dependency trees against before/ (dependency:tree):"
  for k in dt noexcl; do t="$TH"; w="the harness tree"; [ $k = noexcl ] && { t="$TX"; w="without the commons-lang3 and reactor-core exclusions"; }
    for m in web client; do for sc in runtime compile; do cmp -s "$TB/tiffinbox-$m/deptree-$sc.txt" "$t/tiffinbox-$m/deptree-$sc.txt" && e=EQUAL || e="NOT EQUAL"; echo "  $w, $m $sc tree: $e"; done; done; done
  echo "guava, the provider line without its guava exclusion (offline): $(cat "$P/guava.rc")"
  grep -E '^\[ERROR\] dependency:|has not been downloaded from it before' "$P/logs/guava.log" | head -2 | sed -E 's/^\[ERROR\][[:space:]]*/  /'
  echo "Pact's telemetry, the client's tests WITHOUT pact_do_not_track, inside the sandbox: $(cat "$P/track.rc")"
  grep -A2 'WARN au.com.dius.pact.core.support.Metrics' "$P/logs/track.log" | tr -s ' ' | tr '\n' ' ' | sed 's/^/  /; s/ *$//'; echo
  grep -A1 'DEBUG au.com.dius.pact.core.support.Metrics' "$P/logs/track.log" | sed 's/^/  /'
  echo "  with pact_do_not_track=true (the harness tree): $(cat "$P/switch.rc") · lines of Pact's Metrics class: $(grep -c 'core.support.Metrics' "$P/logs/switch.log")"; } > .r-liveB.out 2>&1
cat .r-liveB.out
for w in snake rename track guava noexcl dt dt0; do rm -rf "$P/work $w"; done
echo "== live C (three lanes)"
q() { local n="$1"; shift; local t; t=$(wtree "$n" "$@"); m20 "$t" "$n" -pl tiffinbox-client,tiffinbox-web -am test '-Dtest=CustomerPact*' "${RUNQ[@]}" > "$P/$n.rc"; { echo "$(sed 's/^[a-z]*: //' "$P/vary-$n.txt"): $(cat "$P/$n.rc")"; sf "$t" --watch | grep -A9 'CustomerPactVerificationTest:'; } > "$P/$n.txt"; rm -rf "$P/work $n"; }
TE=$(wtree hand); TD=$(wtree declared declared)
( q unseeded unseeded; q noauth noauth ) &
( q nostate nostate; q noop noop ) &
( repo hand; F="$TE/$PACT"
  for w in field name value deleted; do mkdir -p "$(dirname "$F")"; cp "$P/pact.json" "$F"
    if [ $w = deleted ]; then rm "$F"; s="the pact file deleted"; else s=$(python3 -I harness/editpact20.py "$F" $w); fi
    rm -rf "$TE/tiffinbox-web/target/surefire-reports"
    r=$(m20k "$TE" hand "hand-$w" -pl tiffinbox-web -am test -Dtest=CustomerPactVerificationTest "${RUNQ[@]}")
    { echo "$s: $r"; sf "$TE" --watch | grep -A9 'CustomerPactVerificationTest:'; } > "$P/hand-$w.txt"; done
  r=$(m20k "$TD" hand declared clean test '-Dtest=CustomerPact*' -Dsurefire.failIfNoSpecifiedTests=false)
  { echo "the module order of before/ (web, then client) on a clean copy: $r"; sf "$TD" --watch | grep -A9 'CustomerPactVerificationTest:'; grep -E '^\[INFO\] TiffinBox (Web|Client) .*(SUCCESS|FAILURE|SKIPPED)' "$P/logs/declared.log" | sed -E 's/^\[INFO\] /  /; s/ \.+ / /; s/ \[.*//'; } > "$P/declared.txt"
  # the same order, one build later: a pact file from an earlier build is there, and the client's test has since renamed its interaction
  mkdir -p "$TD/tiffinbox-client/target/pacts"; cp "$P/pact.json" "$TD/$PACT"
  sed -i '' "s/a read of Ravi's record/a read of one customer/" "$TD/tiffinbox-client/src/test/java/harness20/CustomerPactTest.java"
  r=$(m20k "$TD" hand behind clean test '-Dtest=CustomerPact*' -Dsurefire.failIfNoSpecifiedTests=false)
  { echo "the same order, a pact file left from an earlier build, the client's interaction renamed since: $r"; sf "$TD" --watch | grep -A9 'CustomerPactVerificationTest:'
    echo "  replayed:$(grep -A4 '^Verifying a pact between' "$P/logs/behind.log" | sed -n 4p | tr -s ' ') · in the client's file after the build: $(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["interactions"][0]["description"])' "$TD/$PACT")"; } >> "$P/declared.txt"; rm -rf "$P/m2-hand" ) &
wait
{ echo "PLANTS on the API's side (the client's test and the verification, on a copy):"; for n in unseeded nostate noauth noop; do cat "$P/$n.txt"; done
  echo "THE PACT FILE CHANGED BY HAND (the client's test is not run again):"; for n in field name value deleted; do cat "$P/hand-$n.txt"; done
  echo "THE MODULE ORDER:"; cat "$P/declared.txt"; } > .r-liveC.out 2>&1
cat .r-liveC.out; rm -rf "$P/work hand" "$P/work declared"
echo "== exercise (four answers, three lanes)"
A="$U/exercise/answers"
( CHK_LABEL=QUESTION bash exercise/check.sh "$U/exercise/application.yaml" > "$P/ex1" 2>&1; CHK_LABEL=NEAR-nopacts bash exercise/check.sh "$U/exercise/application.yaml" "$H/src/client/CustomerPactTest.java" "$A/NEAR-nopacts.CustomerPactVerificationTest.java" > "$P/ex4" 2>&1 ) &
( CHK_LABEL=SOLUTION bash exercise/check.sh "$A/SOLUTION.application.yaml" > "$P/ex2" 2>&1 ) &
( CHK_LABEL=NEAR-cutdown bash exercise/check.sh "$U/exercise/application.yaml" "$A/NEAR-cutdown.CustomerPactTest.java" > "$P/ex3" 2>&1 ) &
wait
{ cat "$P/ex1" "$P/ex2" "$P/ex3" "$P/ex4"
  echo "the shipped exercise/application.yaml = the QUESTION answer, byte for byte: $(cmp -s exercise/application.yaml "$A/QUESTION.application.yaml" && echo yes || echo no) · the SOLUTION answer = before/'s application.yaml: $(cmp -s "$A/SOLUTION.application.yaml" before/tiffinbox-web/src/main/resources/application.yaml && echo yes || echo no)"; } > .r-exercise.out
cat .r-exercise.out
echo "== beside unit 19 (its own receipt's captures, filed here; nothing of unit 19 is run)"
{ for f in liveA liveB; do echo "harness/record/unit19.r-$f.out = the .r-$f.out named in ../c11-unit19/receipts.md5: $( [ "$(md5 -q harness/record/unit19.r-$f.out)" = "$(awk -v k=".r-$f.out" '$1==k {print $2}' ../c11-unit19/receipts.md5)" ] && echo yes || echo no)"; done
  Y=../c11-unit19/after/tiffinbox-web/src/test
  echo "unit 19 (the API writes the contract): by hand a YAML contract $(grep -c . $Y/resources/contracts/ravi_reads_his_record.yml) lines + a base class $(grep -c '' $Y/java/com/tiffinbox/web/ContractBase.java) lines · $(grep '^generated by the build tool' harness/record/unit19.r-liveA.out | sed 's/^generated by the build tool: /written by the build: /')"
  echo "  $(grep '^stub files' harness/record/unit19.r-liveA.out | sed 's/ (its md5.*//') · read by a client there: no (unit 19's README: the stub was not consumed)"
  echo "unit 20 (the client writes the contract): by hand the client's test $(grep -c '' harness/src/client/CustomerPactTest.java) lines + the API's test $(grep -c '' harness/src/web/CustomerPactVerificationTest.java) lines · written by the build: 1 pact file, $(grep -c '' "$P/pact.json") lines"
  echo "under SNAKE_CASE, the test that goes red for the contract: unit 19 $(grep -E '^  ContractVerifierTest: RED' harness/record/unit19.r-liveB.out | head -1 | tr -s ' ') (module web) · unit 20 $(grep -E '^  CustomerPactVerificationTest: RED' .r-liveB.out | head -1 | tr -s ' ') (module web) · the client's module: unit 19 $(grep '^tiffinbox-client default-test' harness/record/unit19.r-liveB.out | grep -oE 'failures [0-9]+ errors [0-9]+' | head -1) · unit 20 $(grep '^tiffinbox-client default-test' .r-liveB.out | grep -oE 'failures [0-9]+ errors [0-9]+' | head -1)"; } > .r-beside.out 2>&1
cat .r-beside.out
echo "== chk20"
python3 -I harness/chk20.py "$U" "$P" > .r-chk.out 2>&1; tail -1 .r-chk.out
echo "== scan + secrets"
SH=$(find "$U" -type f ! -name '.DS_Store' ! -name 'receipts.md5' ! -name 'tree.pin' ! -name '.r-scan.out' | LC_ALL=C sort)
{ echo "$SH" | tr '\n' '\0' | xargs -0 env P="$P" bash harness/scan.sh | sed "s#$U/##g"
  echo "$SH" | tr '\n' '\0' | xargs -0 python3 -I harness/secrets20.py | sed "s#$U/##g"; } > .r-scan.out 2>&1
grep -E 'files scanned|HIT|secrets gate (v3|v4|pg|password)' .r-scan.out | head -12
dl=$(cat "$P"/logs/*.log | grep -c 'Downloading from'); echo "Downloading from: $dl"
echo "target/ folders inside before/: $(find "$U/before/" -type d -name target | wc -l | tr -d ' ')" >> .r-tree.out
( echo "tree.pin $(md5 -q tree.pin)"
  for f in .r-tree.out .r-liveA.out .r-liveB.out .r-liveC.out .r-exercise.out .r-beside.out .r-chk.out .r-scan.out README.md exercise/QUESTION.txt exercise/SOLUTION.txt exercise/application.yaml harness/edit/u20-edit-set.diff; do echo "$f $(md5 -q "$f")"; done
  for f in $(find harness/record harness/src exercise/answers -type f ! -name '.DS_Store' | LC_ALL=C sort); do echo "$f $(md5 -q "$f")"; done ) > receipts.md5
echo "receipts.md5 $(md5 -q receipts.md5)"
G=yes; grep -q 'CHK20 ALL GREEN' .r-chk.out || G=no; grep -q 'CLEAN (0 generated' .r-scan.out || G=no; grep -q 'NOT REFUSED' .r-scan.out && G=no; [ "$dl" = 0 ] || G=no
echo "RECEIPT $( [ $G = yes ] && echo GREEN || echo RED )"
rm -rf "${P:?}"
[ $G = yes ]
