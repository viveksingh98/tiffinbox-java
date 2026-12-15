#!/bin/bash
# holdgate.sh LOGDIR — the HOLD batches' gate lines, read off each run's own Maven log (filed command; run once on the lane's logs, 2026-12-15,
# RED-C11-U23 #287). Writes record/hold-gate.tsv: label TAB the gate's own line. The logs are not shipped; this TSV is (hashed in receipts.md5).
L="$1"; for b in HOLD-planted HOLD-fixed HOLD-swap; do for i in 1 2 3 4 5 6 7 8 9 10; do
  printf '%s-%s\t%s\n' "$b" "$i" "$(grep -m1 -oE 'HOLD23 [A-Za-z]+: the gate still held when the body ended: (yes|no)' "$L/$b-$i.log")"; done; done
