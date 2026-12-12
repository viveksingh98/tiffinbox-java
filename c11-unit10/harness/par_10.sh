#!/bin/bash
# par_10.sh — Course 11 unit 10, BLOCK ev10 item 4: P1-P4, parallelism by COUNTS, never a duration (brief ⚑S2-5). Run by receipts.sh (needs P H
# RID), each sub-part ALONE (one after the other, never beside another build - ruling 1). The hashed capture states only what holds in EVERY run
# of a sub-part; a run-varying value (an order, which fork got which image, a failure count, which build won) goes to $P/varying.txt, which
# receipts.sh writes into .r-par.run only.
set -u; . "$H/lib10.sh"; unset TESTCONTAINERS_REUSE_ENABLE
same() { [ "$(printf '%s\n' "$@" | sort -u | wc -l | tr -d ' ')" = 1 ] && echo "$1 in all $#" || echo "VARIES across the $# runs (each in .r-par.run)"; }
# ---- P1: spring.testcontainers.beans.startup=sequential vs parallel on ONE harness context holding two bean containers (PostgreSQL + Redis)
for m in sequential parallel; do ov=""; pat=""; ok=""; ce=""
  echo "P1 $m expect: one context, two bean containers -> create 2 start 2 per run; the overlap (containers created before the first start) counted ×3"
  for n in 1 2 3; do k=P1-$m-$n
    m10 h $k -pl tiffinbox-web -am test-compile surefire:test@container-tests -Dtest=P1StartupIT -Dsurefire.failIfNoSpecifiedTests=false -Dev10.label=$RID-$k -Dspring.testcontainers.beans.startup=$m; rc=$?; settle $k
    o=$($DK events --since "$(win0 $k)" --until "$(win1 $k)" --filter type=container --filter "label=c11.ev10=$RID-$k" --format '{{.TimeNano}}|{{.Action}}|{{.Actor.Attributes.image}}' | sort -n | awk -F'|' '$2=="create"||$2=="start"{split($3,a,"@"); n=split(a[1],b,"/"); print $2" "b[n]}')
    ov="$ov $(printf '%s\n' "$o" | awk '$1=="start"{exit} $1=="create"{c++} END{print c+0}')"; pat="$pat $(printf '%s\n' "$o" | awk '{print $1}' | paste -sd, -)"
    ok="$ok $rc/$(/usr/bin/grep -m1 -oE 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+' "$P/logs/$k.log" | tr -d ' ')/$(/usr/bin/grep -c "^EV10P1 spring.testcontainers.beans.startup=$m postgres running true redis running true$" "$P/logs/$k.log")/$(dls $k)/$(pulls $k)/$($DK ps -aq --filter "label=c11.ev10=$RID-$k" | wc -l | tr -d ' ')"
    ce="$ce $(evc $k "c11.ev10=$RID-$k" | awk '{print $1, $2}' | tr ' ' ,)"
    echo "P1 $m run $n order (by Docker's TimeNano): $(printf '%s\n' "$o" | paste -sd, -)" >> "$P/varying.txt"; done
  echo "P1 $m maven-exit/tests/the mode line/Downloading/pulls/left by label: $(same $ok)"
  echo "P1 $m EVENTS by label c11.ev10=<rid>-P1-$m-<n>: $(same $ce)"
  echo "P1 $m the create/start pattern: $(same $pat)"
  echo "P1 $m containers created before the first start: $(same $ov)"; done
# ---- P2: -DforkCount=2 on the six container ITs (copy b, no harness): sessions, starts per fork, tests green
echo "P2 expect: -DforkCount=2 -> 2 sessions, starts 4 + 1 (5 in all = S1's one-fork count), 15 tests green; which fork gets which class may vary"
s2=""; t2=""; x2=""; o2=""
for n in 1 2 3; do k=P2-$n; m10 b $k -pl tiffinbox-web -am test-compile surefire:test@container-tests -DforkCount=2; rc=$?; settle $k
  ss=$($DK events --since "$(win0 $k)" --until "$(win1 $k)" --filter type=container --filter event=create --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}' | awk 'NF' | sort -u)
  for s in $ss; do echo "$s" >> "$P/sessions.txt"; done
  per=""; for s in $ss; do st=$($DK events --since "$(win0 $k)" --until "$(win1 $k)" --filter type=container --filter "label=org.testcontainers.sessionId=$s" --filter event=start --format '{{.Actor.Attributes.image}}')
    per="$per $(printf '%s\n' "$st" | awk 'NF' | wc -l | tr -d ' ')"
    echo "P2 run $n a session: starts by image $(printf '%s\n' "$st" | awk 'NF' | sed -E 's/@.*//; s#.*/##' | LC_ALL=C sort | uniq -c | awk '{printf "%s=%s ", $2, $1}')" >> "$P/varying.txt"; done
  s2="$s2 $(echo "$ss" | awk 'NF' | wc -l | tr -d ' ')"; x2="$x2 $(echo $per | tr ' ' '\n' | sort -rn | paste -sd+ -)"
  t2="$t2 $rc/$(/usr/bin/grep -E '^\[(INFO|WARNING|ERROR)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$P/logs/$k.log" | tail -1 | sed 's/^\[[A-Z]*\] //; s/ //g')/$(/usr/bin/grep -cE 'Tests run: [0-9]+, .* -- in ' "$P/logs/$k.log")/$(dls $k)/$(pulls $k)"
  o2="$o2 $(n=0; for s in $ss; do n=$((n + $($DK ps -aq --filter "label=org.testcontainers.sessionId=$s" | wc -l))); done; echo $n)"; done
echo "P2 maven-exit/summary/classes/Downloading/pulls: $(same $t2)"
echo "P2 sessions per run: $(same $s2)"
echo "P2 starts per fork (sorted, largest first): $(same $x2)"
echo "P2 left by the runs' session labels: $(same $o2)"
# ---- P3: JUnit in-JVM parallel on a labelled COPY of the default test execution (copy c; no file changed, the keys given as -D); ALONE, ×3
echo "P3 expect (orchestrator's P3 ruling): junit.jupiter.execution.parallel.enabled=true, mode.default=concurrent on the default test execution (the shared H2) ×3 -> the tests run and whether each run is red (failures + errors > 0); the failing names and per-run counts vary and go to .r-par.run only"
t3=""; r3=""; : > "$P/p3all.txt"
for n in 1 2 3; do k=P3-$n; m10 c $k -pl tiffinbox-web -am test -Djunit.jupiter.execution.parallel.enabled=true -Djunit.jupiter.execution.parallel.mode.default=concurrent; rc=$?
  sm=$(/usr/bin/grep -E '^\[(INFO|WARNING|ERROR)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$P/logs/$k.log" | tail -1 | sed 's/^\[[A-Z]*\] //')
  fe=$(echo "$sm" | sed -nE 's/^Tests run: [0-9]+, Failures: ([0-9]+), Errors: ([0-9]+),.*/\1 \2/p' | awk '{print $1 + $2}')
  nm=$(/usr/bin/grep -oE '^\[ERROR\] [A-Za-z0-9_.]+ -- Time elapsed: [0-9.]+ s <<< (FAILURE|ERROR)!' "$P/logs/$k.log" | awk '{print $2}' | sed 's/^com\.tiffinbox\.[a-z.]*\.\([A-Z]\)/\1/' | LC_ALL=C sort -u)
  printf '%s\n' "$nm" | awk 'NF' | sed "s/^/$n /" >> "$P/p3all.txt"
  echo "P3 run $n: $sm · maven exit $rc · red by name: $(printf '%s\n' "$nm" | awk 'NF' | paste -sd' ' -)" >> "$P/varying.txt"
  t3="$t3 $(echo "$sm" | sed -E 's/^Tests run: ([0-9]+),.*/\1/')/$(dls $k)"; r3="$r3 $([ -n "$fe" ] && [ "$fe" -gt 0 ] && echo yes || echo no)"; done
all=$(awk '{print $2}' "$P/p3all.txt" | LC_ALL=C sort | uniq -c | awk '$1==3{print $2}')
echo "P3 red by name in all three runs (run-varying, never stated in the capture): $(printf '%s\n' "$all" | awk 'NF' | paste -sd' ' -)" >> "$P/varying.txt"
echo "P3 tests run/Downloading: $(same $t3)"
echo "P3 each run red (failures + errors > 0): $(same $r3)"
s1l=$(/usr/bin/grep -m1 -E '^S1 summary 1: Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+' "$U/.r-s1.out" 2>/dev/null | sed -E 's/^S1 summary 1: (Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+).*/\1/')
s1r=$(echo "$s1l" | sed -nE 's/^Tests run: [0-9]+, Failures: ([0-9]+), Errors: ([0-9]+),.*/\1 \2/p' | awk '{print $1 + $2}')
echo "P3 the same execution run sequentially on the same tree (S1's default-test summary, .r-s1.out, this receipt): ${s1l:-absent} -> red (failures + errors) ${s1r:-absent}"
echo "P3 the failing names and the per-run failure counts: run-varying, filed in .r-par.run only. The anchor never adopts the keys (S11.5); no anchor line changes"
# ---- P4: two builds at once asking Docker for the same FIXED host port 127.0.0.1:22190, then the same pair with Docker-picked ports
for kind in fixed picked; do pp=""; [ $kind = fixed ] && pp=-Dev10.port=22190
  echo "P4 $kind expect: two builds at once (copies h and h2), each a PostgreSQL $([ $kind = fixed ] && echo 'on 127.0.0.1:22190 -> one starts, the other gets Docker'"'"'s port is already allocated' || echo 'on a Docker-picked port -> both start, 0 such lines')"
  for b in A B; do t=h; [ $b = B ] && t=h2
    m10 $t P4-$kind-$b -pl tiffinbox-web -am test-compile surefire:test@container-tests -Dtest=P4PortIT -Dsurefire.failIfNoSpecifiedTests=false -Dev10.label=$RID-P4-$kind-$b -Dev10.run=$b $pp > /dev/null 2>&1 &
    eval "pid$b=\$!"; done
  wait $pidA; rcA=$?; wait $pidB; rcB=$?; settle P4-$kind-A; settle P4-$kind-B
  w=0; l=0; for b in A B; do lg=$P/logs/P4-$kind-$b.log
    if /usr/bin/grep -q "^EV10P4 $b STARTED" "$lg"; then w=$((w+1)); W=$b; else l=$((l+1)); Lo=$b; fi; done
  echo "P4 $kind which build won: $([ $l = 0 ] && echo both || echo $W) (rc A $rcA, B $rcB)" >> "$P/varying.txt"
  echo "P4 $kind builds that started their container: $w · that lost: $l · Downloading $(( $(dls P4-$kind-A) + $(dls P4-$kind-B) )) · pulls $(( $(pulls P4-$kind-A) + $(pulls P4-$kind-B) ))"
  ord="A B"; [ $l = 1 ] && ord="$W $Lo"; i=0
  for b in $ord; do lg=$P/logs/P4-$kind-$b.log; i=$((i+1)); role="build $i of 2"; [ $l = 1 ] && role=winner; [ $l = 1 ] && [ $b = "$Lo" ] && role=loser
    echo "P4 $kind the $role: maven exit $([ $b = A ] && echo $rcA || echo $rcB) · lines holding 'port is already allocated' $(/usr/bin/grep -c 'port is already allocated' "$lg") · EVENTS by label: $(evc P4-$kind-$b "c11.ev10=$RID-P4-$kind-$b") · left by label $($DK ps -aq --filter "label=c11.ev10=$RID-P4-$kind-$b" | wc -l | tr -d ' ')"
    [ "$role" = loser ] && { echo "P4 $kind the loser's exception chain (EV10P4 lines): $(/usr/bin/grep -E '^EV10P4 (B|A) LOST |^EV10P4 cause ' "$lg" | awk '{print $NF}' | paste -sd' ' - | sed 's/ / <- /g')"
      echo "P4 $kind Docker's text, the part after 'Bind for': $(/usr/bin/grep -m1 -oE 'Bind for [0-9.:]+ failed: port is already allocated' "$lg")"; }; done; done
exit 0
