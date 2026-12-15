#!/bin/bash
# record22.sh plants|order SCRATCH — how EV22b wrote harness/plants-record.txt and harness/order-record.txt from its own runs (kept for the
# reviewer; receipts.sh never runs it). SCRATCH holds logs/NAME.log (Maven's log, closed by MAVEN-EXIT) and xml/NAME/ (that run's Surefire XML).
set -u; K=$1; P="${2:?SCRATCH}"; H="$(cd "$(dirname "$0")" && pwd)"; . "$H/lib22.sh"
if [ "$K" = plants ]; then
  echo "# PLANTS and NEAR MISSES record (EV22b, 2026-12-15; ruling 5: each x3, a GREEN seed x3 control lives in .r-seeds.out). Trees: before = c11-tiffinbox at"
  echo "# D 6b613a7 (git tree 99ea549b), after = before + the re-frozen edit set; each plant = ONE harness/plants/plant22.sh KIND on a scratch copy."
  echo "# anil (V2: a fifth seed row that sorts first) · zara (V2 + V8: a fifth seed row that sorts last + her login) - default order, before."
  echo "# dirties (@DirtiesContext on FeedTest) · order (JUnit @Order(1) on CustomerFieldsTest) · rerun (-Dsurefire.rerunFailingTestsCount=2) · filter (the"
  echo "# shipped list tests filtered to the seed's four names) - each under the probe's red seed 8093924464438083 on before."
  echo "# orderconf (order + JUnit's class orderer switched on: junit.jupiter.testclass.order.default = ClassOrderer\$OrderAnnotation in the copy's test resources; BLUE-22 after RED #271) - under the probe's red seed on before."
  echo "# filterplant (filter + vegpriya: V2 Priya's meal type VEGAN -> VEG, nothing else) - default order, before · fixbplant (after/ + vegpriya) - default order."
  for k in anil zara dirties order orderconf rerun filter filterplant fixbplant; do for i in 1 2 3; do n=$k-$i; [ -f "$P/logs/$n.log" ] || { echo "$n: NOT RUN"; continue; }
    /usr/bin/grep -q '^MAVEN-EXIT' "$P/logs/$n.log" || { echo "$n: INCOMPLETE (no MAVEN-EXIT)"; continue; }
    runline $n | mask
    [ $k = rerun ] && echo "  [$n] RERUN 'Run 1:' / 'Run 2:' / 'Run 3:' lines naming the fields test: $(/usr/bin/grep -cE 'Run 1: CustomerFieldsTest' "$P/logs/$n.log") / $(/usr/bin/grep -cE 'Run 2: CustomerFieldsTest' "$P/logs/$n.log") / $(/usr/bin/grep -cE 'Run 3: CustomerFieldsTest' "$P/logs/$n.log") · $(/usr/bin/grep -oE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+(, Flakes: [0-9]+)?$' "$P/logs/$n.log" | tail -1)"
    [ $k = anil ] || [ $k = zara ] || [ $k = filterplant ] || [ $k = fixbplant ] && echo "  [$n] S11.54 red $(python3 -I -B "$H/rows22.py" "$P/xml/$n" red | /usr/bin/grep -c '^RED ') · green $(( $(python3 -I -B "$H/rows22.py" "$P/xml/$n" total | sed -E 's/.*tests ([0-9]+).*/\1/') - $(python3 -I -B "$H/rows22.py" "$P/xml/$n" red | /usr/bin/grep -c '^RED ') )) · the plant's row sorts $(case $k in anil) echo first;; zara) echo last;; *) echo 'in place (a value changed, no row added)';; esac)"
  done; done
else
  python3 -I -B "$H/order22.py" "$P" "$H"
fi
