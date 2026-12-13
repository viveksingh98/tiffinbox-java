#!/bin/bash
# exercise/check.sh ANSWER-DIR — Course 11 unit 15's exercise check: "The swap ships green. Make the mock test catch it." receipts.sh runs
# every answer class (copied as package ev15x.<dir name without '-' and '.'>) in two runs: the clean code (the table's clean run 1) and the
# swap planted (P1, harness/plants/p1-swap.diff: price and meals swapped in CustomerRepository.add's save). SOLVED only if the answer is
# GREEN on the clean code AND RED on the swap. Read per METHOD from Surefire's XML (ROW lines, rows15.py), never the exit alone; each verdict
# names BOTH results (RED-U14 #194: a verdict true to both of its lines).
set -u; d="$1"; : "${EXROWS:?}"
case "$d" in */.|*/exercise) pk=broken; name=shipped;; *) b=$(basename "$d"); pk=$(echo "$b" | tr -d '.-'); name=$b;; esac
out="$name (package ev15x.$pk)"; why=""; res=""
for run in clean p1-swap; do
  r=$(/usr/bin/grep -E "^ROW $run-1 ev15x\.$pk\.SwapTest#ashaIsStoredAsGiven " "$EXROWS/$run.rows" | head -1)
  case "$r" in *"] GREEN") v=green;; *"] RED "*) v=red;; *) v=none;; esac
  line=$(echo "$r" | awk 'index($0, "] RED ") { t = substr($0, index($0, "] RED ") + 6); i = index(t, " :: "); if (i) print substr(t, i + 4, 120) }')
  out="$out · [$run] $v${line:+ ($line)}"; res="$res$v "
done
set -- $res
if [ "$1" = green ] && [ "$2" = red ]; then echo "$out -> SOLVED: green on the clean code, red on the swap"
elif [ "$1" = green ] && [ "$2" = green ]; then echo "$out -> NOT SOLVED: green on the clean code and green on the swap - this check does not tell the two apart"
elif [ "$1" = red ] && [ "$2" = red ]; then echo "$out -> NOT SOLVED: red on the swap, but red on the clean code too - it fails on correct code"
elif [ "$1" = red ] && [ "$2" = green ]; then echo "$out -> NOT SOLVED: red on the clean code, green on the swap"
else echo "$out -> NOT SOLVED: the class did not run in both runs"; fi
