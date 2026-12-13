#!/bin/bash
# exercise/check.sh ANSWER-DIR — Course 11 unit 13's exercise check: "This test passes though the API changed mealsPerDay to a string. Make
# it fail." receipts.sh runs every answer class (copied as package ev13x.<dir name without '-' and '.'>) twice: with the API as it is (the
# number 2: x-number.log) and with the API changed (x-string.log, QUESTION.txt's CHANGED line). SOLVED only if the answer is GREEN on the
# number AND RED on the string, and each run's own printed JSON shows which shape it served (EV13 K0, the same run). A check green in both runs
# cannot fail: NOT SOLVED. Read off the printed JSON and Surefire's per-class line, never the exit alone.
set -u; d="$1"; : "${EXLOGS:?}"
case "$d" in */.|*/exercise) pk=broken; name=shipped;; *) b=$(basename "$d"); pk=$(echo "$b" | tr -d '.-'); name=$b;; esac
out="$name (package ev13x.$pk)"; why=""
for run in number string; do
  log="$EXLOGS/x-$run.log"
  js=$(/usr/bin/grep -oE '^EV13 K0 the JSON: \[\{"name":"Ravi","mealsPerDay":("2"|2),' "$log" | head -1 | sed -E 's/.*"mealsPerDay":(.*),$/\1/')
  tr=$(/usr/bin/grep -E "Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+.* -- in ev13x\.$pk\.MealsPerDayTest" "$log" | head -1 | sed -E 's/^.*Tests run: ([0-9]+), Failures: ([0-9]+), Errors: ([0-9]+).*/\1 \2 \3/')
  set -- $tr; [ "${1:-0}" -ge 1 ] && [ "${2:-1}" = 0 ] && [ "${3:-1}" = 0 ] && v=green || v=red
  [ -z "$tr" ] && { why="$why [$run] the class did not run"; v=none; }
  out="$out · [$run] mealsPerDay ${js:-(none)} · test $v"
  case $run in
    number) [ "$js" = 2 ] || why="$why [number] the run did not serve the number"; [ $v = green ] || why="$why [number] red on the API as it is";;
    string) [ "$js" = '"2"' ] || why="$why [string] the run did not serve the string"; [ $v = red ] || why="$why [string] green: the check cannot fail";;
  esac
done
[ -z "$why" ] && echo "$out -> SOLVED" || echo "$out -> NOT SOLVED:$why"
