#!/bin/bash
# batch22.sh — EV22b's RECORDED order batch AS RUN (ruling 3), the scratch folder read from $S instead of typed (the same commands): queue q
# runs pairs k = q, q+3, ..., q+27: before ob-k on "bq q", then after oa-k on "aq q" (alternated pairwise), Surefire runOrder=random. Never run by receipts.sh.
M="${S:?the scratch folder}"; q=$1; cd "$M"
for i in 1 2 3 4 5 6 7 8 9 10; do k=$(( (i-1)*3 + q ))
  [ "$(date +%s)" -gt "${CUT:?}" ] && { echo "QUEUE $q CUT before pair $k $(date +%T)" >> logs/queues.txt; break; }
  "$(dirname "$0")"/run22.sh "bq $q" ob-$k -Dsurefire.runOrder=random
  "$(dirname "$0")"/run22.sh "aq $q" oa-$k -Dsurefire.runOrder=random
done
echo "QUEUE $q DONE $(date +%T)" >> logs/queues.txt
