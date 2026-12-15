#!/bin/bash
# rerunreport.sh LOGDIR — Surefire's own report lines of the rerun batch's three red-first runs (3, 5, 8), read off each run's Maven log
# (filed command, run once, RED-C11-U23 #300). Writes record/rerun-report.txt (hashed in receipts.md5); the logs are not shipped.
L="$1"; for i in 3 5 8; do echo "== RERUN-$i"; grep -E '^\[(WARNING|ERROR|INFO)\] (Flakes: *$|  Run [123]: |Tests run: 1, Failures: [01], Errors: 0, Skipped: 0, Flakes: 1$|BUILD (SUCCESS|FAILURE)$)' "$L/RERUN-$i.log" | sed 's/ *$//'; done
