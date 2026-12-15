#!/bin/bash
# plants22-queues.sh — EV22b's seed / plant / near-miss / witness runs AS RUN (three queues beside the order batch), the scratch folder read from $S
# instead of typed (the same commands). Each tree = a scratch copy + ONE harness/plants/plant22.sh KIND. Never run by receipts.sh.
M="${S:?the scratch folder}"; cd "$M"; R=-Dsurefire.runOrder=random; A=-Dsurefire.runOrder.random.seed=8093924464438083; B=-Dsurefire.runOrder.random.seed=8094024717354416
G=-Dsurefire.runOrder.random.seed=8106139758072708
x1() { for i in 1 2 3; do "$(dirname "$0")"/run22.sh "a s" seedA-a-$i $R $A; done; for i in 1 2 3; do "$(dirname "$0")"/run22.sh "a s" seedB-a-$i $R $B; done
  GOALS="clean package -DskipTests" "$(dirname "$0")"/run22.sh "a s" J1-after-2; GOALS="clean package -DskipTests" "$(dirname "$0")"/run22.sh "a s" J1-after-3
  for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x fixbplant" fixbplant-$i; done; for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x dirties" dirties-$i $R $A; done; }
x2() { for i in 1 2 3; do "$(dirname "$0")"/run22.sh "b s" green-b-$i $R $G; done; "$(dirname "$0")"/run22.sh "x wit" wit-b-s1 $R -Dsurefire.runOrder.random.seed=8107334545194291; "$(dirname "$0")"/run22.sh "x wit" wit-b-s2 $R -Dsurefire.runOrder.random.seed=8107344293076333
  "$(dirname "$0")"/run22.sh "x wit" wit-b-def; "$(dirname "$0")"/run22.sh "x wita" wit-a-def; for i in 1 2 3; do "$(dirname "$0")"/run22.sh "b s" rerun-$i $R $A -Dsurefire.rerunFailingTestsCount=2; done; for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x order" order-$i $R $A; done; }
x3() { for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x anil" anil-$i; done; for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x zara" zara-$i; done
  for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x filter" filter-$i $R $A; done; for i in 1 2 3; do "$(dirname "$0")"/run22.sh "x filterplant" filterplant-$i; done; }
x$1; echo "XQ $1 DONE $(date +%T)" >> logs/queues.txt
