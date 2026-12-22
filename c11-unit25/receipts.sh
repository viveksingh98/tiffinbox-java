#!/bin/bash
# receipts.sh - Course 11 unit 25 "Capstone: The TiffinBox Test Suite" (no file of the application changes; EV25b+c 2026-12-22, RULING 102).
#   bash c11-unit25/receipts.sh   (needs: JDK 25, mvn, the Course 11 seed m2-seed-c11-s4 beside the repository or in SEED=..., Docker (OrbStack) with the four
#   images present by digest, python3, /usr/bin/ruby, /usr/bin/sandbox-exec, git history of this repository, the Course 11 builders folder for the secrets
#   gates (C11_BUILDERS=...); no network, no pull.)
# before and after both point at ../c11-unit21/after, one frozen tree, pinned in tree.pin; it never reads the live ../c11-tiffinbox. Every build runs on a
# copy, inside harness/loopback-only.sb. THIS IS NOT A GITHUB RUN: the workflow's run: lines are executed here, on one Mac.
# Parts: tree · workflow (its lines on a sealed copy, ALONE) · drift (the same workflow with one test removed, then with one removed and one added) · plants
# (three lanes, no container) · the workflow reader's own plants · census · the recorded batches, re-read · exercise · chk25 · scan + secrets.
set -u
U="$(cd "$(dirname "$0")" && pwd)"; H="$U/harness"
P="$(mktemp -d /tmp/c11u25.XXXXXX)"; export P; . "$H/lib25.sh"
cd "$U"
echo "== tree"
{ bash harness/pin.sh check; bash harness/pin.sh plants
  echo "before and after: $(readlink before) and $(readlink after), one tree: this lesson changes no file of the application"
  echo "workflow files of this unit: $(find workflows -type f | tr '\n' ' ')· .github folders in the repository, this unit's and the root's: $(ls -d .github ../.github 2>/dev/null | wc -l | tr -d ' ')"; } > .r-tree.out 2>&1
cat .r-tree.out
echo "== workflow (alone: Docker for the container tests, images present by digest, no pull)"
Q=$(wfroot full); repo wf; S0=$(date +%s)
{ wfrun full wf "$U/workflows/suite.yml"
  echo "containers created: $(creates "$S0")"
  M="$P/wf full/logs/suite-2.log"; echo "application contexts (ContextCacheReport, the last line per fork): $(contexts "$M")"
  echo "in the Maven log: fork-limit lines $(grep -c 'There was a timeout in the fork' "$M") · pull lines $(grep -ciE 'Pulling image|pull complete' "$M")"
  echo "what the environment adds, no run: line edited: offline Maven and a repository copy (MAVEN_ARGS), RUNNER_TEMP, a scratch user home, the Docker socket, the loopback sandbox; the uses: steps are not run"; } > .r-workflow.out 2>&1
cat .r-workflow.out; cnt "$Q/c11-unit25/before" --write "$P/full.counts" > /dev/null
echo "== drift (the same workflow, a planted tree each time, alone)"
{ for v in removed swapped; do QD=$(wfroot $v $v); echo "--- $(cat "$P/plant-wf-$v.txt")"; wfrun $v wf "$U/workflows/suite.yml"; cnt "$QD/c11-unit25/before" --write "$P/$v.counts" > /dev/null
    echo "the Maven log: BUILD SUCCESS lines $(grep -c '^\[INFO\] BUILD SUCCESS' "$P/wf $v/logs/suite-2.log")"; done
  echo "--- what three comparisons see"; python3 -I harness/compare25.py harness/suite.counts "the tree as it is=$P/full.counts" "one test removed=$P/removed.counts" "one removed, one added=$P/swapped.counts"; } > .r-drift.out 2>&1
cat .r-drift.out; rm -rf "$P/m2-wf"
echo "== plants (three lanes, no container)"
A1=$(copytree nodock); HA=$(copytree hang1 hang); HB=$(copytree hang2 hang); HC=$(copytree hang3 hang); B1=$(copytree renamed renamed); C1=$(copytree unnamed unnamed); C2=$(copytree prof)
N19="$P/work empty"; mkdir -p "$N19"; cp -R ../c11-unit19/after "$N19/after"
hg() { m25 "$1" "hang$2" "$3" loopback-only -Pnightly -pl tiffinbox-web -am clean test -Dtest=PlantedHangTest -Dsurefire.failIfNoSpecifiedTests=false > "$P/hang$2.rc"; }
( repo la; m25 "$A1" nodock la no-docker clean package > "$P/nodock.rc"; hg "$HA" 1 la; rm -rf "$P/m2-la" ) &
( repo lb; m25 "$B1" renamed lb no-docker clean package > "$P/renamed.rc"
  for x in Tst Test; do m25 "$N19/after" strict$x lb loopback-only -pl tiffinbox-web -am clean test -Dtest=ContractVerifier$x > "$P/strict$x.rc"; done
  m25 "$N19/after" empty lb loopback-only -pl tiffinbox-web -am clean test -Dtest=ContractVerifierTst -Dsurefire.failIfNoSpecifiedTests=false > "$P/empty.rc"; hg "$HB" 2 lb; rm -rf "$P/m2-lb" ) &
( repo lc; m25 "$C1" unnamed lc loopback-only clean package > "$P/unnamed.rc"
  m25 "$C2" act0 lc loopback-only -pl tiffinbox-web help:active-profiles > /dev/null; m25 "$C2" actP lc loopback-only -pl tiffinbox-web -Pnightly help:active-profiles > /dev/null
  m25 "$C2" e0 lc loopback-only -pl tiffinbox-web help:effective-pom -Doutput="$P/eff0" > /dev/null; m25 "$C2" eP lc loopback-only -pl tiffinbox-web -Pnightly help:effective-pom -Doutput="$P/effP" > /dev/null; hg "$HC" 3 lc; rm -rf "$P/m2-lc" ) &
wait
{ echo "PACKAGE WITH DOCKER TAKEN AWAY (every Docker socket denied to the process): $(cat "$P/nodock.rc") · $(says nodock)"; cnt "$A1" --check harness/suite.counts --only default-test
  echo "the same tree against the whole filed list, --only left out: $(cnt "$A1" --check harness/suite.counts | tail -1) · $(cnt "$A1" --check harness/suite.counts | grep '^against') · all of them container tests: $(cnt "$A1" --check harness/suite.counts | grep -c '^  missing: tiffinbox-web container-tests')"
  echo "A CONTAINER TEST WITH ANOTHER NAME ($(cat "$P/plant-renamed.txt")), package with Docker taken away: $(cat "$P/renamed.rc") · $(says renamed)"; cnt "$B1" | grep 'tiffinbox-web'
  echo "A CLASS NO RUNNER TAKES ($(cat "$P/plant-unnamed.txt")), package: $(cat "$P/unnamed.rc") · $(says unnamed)"; cnt "$C1" --check harness/suite.counts --only default-test | tail -4
  echo "A -Dtest THAT MATCHES NOTHING (unit 19's tree, ContractVerifierTst), with the workflow's -Dsurefire.failIfNoSpecifiedTests=false: $(cat "$P/empty.rc") · $(says empty)"; cnt "$N19/after" --check harness/contract-api.counts
  st() { echo "$(cat "$P/strict$1.rc") · $(grep -oE 'on project [a-z-]+: No tests matching pattern "[A-Za-z]+" were executed!' "$P/logs/strict$1.log" | head -1)"; }
  echo "  without that setting, the wrong name: $(st Tst)"; echo "  without that setting, the RIGHT name: $(st Test)"
  echo "THE GUARD CAN FIRE HERE ($(cat "$P/plant-hang1.txt")), three runs:"; for i in 1 2 3; do echo "  run $i: $(cat "$P/hang$i.rc") · $(says hang$i)"; done
  echo "THE PROFILE IS NAMED OR NOT ACTIVE:"; python3 -I harness/prof25.py "$P/logs/act0.log" "$P/logs/actP.log" "$P/eff0" "$P/effP" "$C2" "$P/home" | sed 's/^/  /'
  echo "  activation elements in the four modules' and the root's build files: $(find "$C2" -name 'pom.xml' ! -path '*/target/*' -exec cat {} + | grep -c '<activation')"; } > .r-plants.out 2>&1
cat .r-plants.out; for x in nodock hang1 hang2 hang3 renamed unnamed prof empty; do rm -rf "$P/work $x"; done
echo "== the workflow reader's own plants (no Maven, no Docker)"
python3 -I harness/readerplants25.py "$H/workflow25.py" "$P" > .r-reader.out 2>&1; cat .r-reader.out
echo "== census"
python3 -I harness/census25.py "$U" "$P/full.counts" > .r-census.out 2>&1; cat .r-census.out
echo "== the recorded batches (re-read, not run)"
python3 -I harness/chk25.py --batch "$U" > .r-batch.out 2>&1; cat .r-batch.out
echo "== exercise (four answers, on the three trees built above)"
A="$U/exercise/answers"
{ for n in QUESTION SOLUTION NEAR-classlist NEAR-total; do CHK_LABEL=$n CHK_BUILT=1 bash exercise/check.sh "$A/$n.suite.yml"; done
  echo "the shipped exercise/suite.yml = the QUESTION answer, byte for byte: $(cmp -s exercise/suite.yml "$A/QUESTION.suite.yml" && echo yes || echo no)"; } > .r-exercise.out 2>&1
cat .r-exercise.out
echo "== chk25"
echo "target folders inside before/: $(find "$U/before/" -type d -name target | wc -l | tr -d ' ')" >> .r-tree.out
python3 -I harness/chk25.py "$U" "$P" > .r-chk.out 2>&1; grep -v '^PASS' .r-chk.out
echo "== scan + secrets"
SH=$(find "$U" -type f ! -name '.DS_Store' ! -name 'receipts.md5' ! -name 'tree.pin' ! -name '.r-scan.out' | LC_ALL=C sort)
{ echo "$SH" | tr '\n' '\0' | xargs -0 env P="$P" bash harness/scan.sh | sed "s#$U/##g"
  echo "$SH" | tr '\n' '\0' | xargs -0 python3 -I harness/secrets25.py | sed "s#$U/##g"
  echo "shipped files that hold an absolute home path: $(echo "$SH" | tr '\n' '\0' | xargs -0 grep -lE '/User[s]/[a-z]' | wc -l | tr -d ' ')"; } > .r-scan.out 2>&1
grep -E 'files scanned|HIT|home path|secrets gate (v3|v4|pg|password)' .r-scan.out | head -14
dl=$(cat "$P"/logs/*.log "$P"/wf*/logs/*.log | grep -c 'Downloading from'); echo "Downloading from: $dl"
( echo "tree.pin $(md5 -q tree.pin)"
  for f in .r-tree.out .r-workflow.out .r-drift.out .r-plants.out .r-reader.out .r-census.out .r-batch.out .r-exercise.out .r-chk.out .r-scan.out README.md workflows/suite.yml exercise/QUESTION.txt exercise/SOLUTION.txt exercise/suite.yml harness/suite.counts harness/contract-api.counts harness/contract-client.counts harness/count25.py harness/workflow25.py; do echo "$f $(md5 -q "$f")"; done
  for f in $(find harness/record harness/src exercise/answers -type f ! -name '.DS_Store' | LC_ALL=C sort); do echo "$f $(md5 -q "$f")"; done ) > receipts.md5
echo "receipts.md5 $(md5 -q receipts.md5)"
G=yes; grep -q 'CHK25 ALL GREEN' .r-chk.out || G=no; grep -q 'CLEAN (0 generated' .r-scan.out || G=no; grep -q 'NOT REFUSED' .r-scan.out && G=no; grep -q 'home path: 0$' .r-scan.out || G=no; [ "$dl" = 0 ] || G=no
echo "RECEIPT $( [ $G = yes ] && echo GREEN || echo RED )"
rm -rf "${P:?}"
[ $G = yes ]
