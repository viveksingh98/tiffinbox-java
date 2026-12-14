#!/bin/bash
# check.sh ANSWERDIR — Course 11 unit 17's exercise check. Reads, for ONE answer, the per-method result of TWO runs from Surefire's XML (via the
# receipt's rows: EXX/as-written.rows, EXX/control.rows) and the answer's own printed lines (EXX/as-written.log, EXX/control.log): [as written]
# = the answer as shipped; [no test transaction] = the same answer with its @Transactional / @Commit lines taken out (the control). Never one
# exit. SOLVED only if, as written: the test is GREEN, its wait on the test's listener (HEARD ... == 1) is still there, and its customer is not
# left in the shared database.
set -u; a=${1%/}; : "${EXX:?}"; k=$(basename "$a"); [ "$a" = exercise ] || [ "$a" = exercise/. ] && k=broken; k=$(echo "$k" | tr -d '.-'); [ "$k" = exercise ] && k=broken
res() { /usr/bin/grep -E "^ROW ev17x\.$k\.ListenerWaitTest\." "$EXX/$1.rows" | head -1 | sed -E 's/^ROW [^ ]+ //'; }
hrd() { /usr/bin/grep -oE "^EV17X Ev17x $k: recorded [0-9]+ · heard since this test began [0-9]+" "$EXX/$1.log" | head -1 | sed -E 's/^EV17X Ev17x [a-z]+: //'; }
lft() { /usr/bin/grep -oE "^EV17Y $k: its customer left in the database after the test (true|false)" "$EXX/$1.log" | awk '{print $NF}'; }
r1=$(res as-written); r2=$(res control); h1=$(hrd as-written); h2=$(hrd control); l1=$(lft as-written); l2=$(lft control)
f="$a/ListenerWaitTest.java"; [ -f "$f" ] || f="$(dirname "$a")/ListenerWaitTest.java"
waits=$(/usr/bin/grep -c 'until(() -> HEARD.get() - start == 1)' "$f")
case "$r1" in
  GREEN*) if [ "$waits" -ge 1 ] && [ "$l1" = false ]; then v="SOLVED"
          elif [ "$waits" -ge 1 ]; then v="NOT SOLVED: green, but its customer stays in the shared database (left $l1)"
          else v="NOT SOLVED: green without waiting for the test's listener (its line: $h1); the control is $(echo "$r2" | awk '{print $1}') too - it cannot tell the two apart"; fi;;
  RED*) v="NOT SOLVED: red as written ($(echo "$r1" | sed -E 's/^RED \(([a-z]+)\) ([A-Za-z0-9_.]+).*/\1 \2/')); without the test transaction it is $(echo "$r2" | awk '{print $1}')";;
  *) v="NO RESULT (void)";;
esac
[ "$k" = broken ] && [ "${r1%% *}" = RED ] && v="BROKEN AS SHIPPED: red as written ($(echo "$r1" | sed -E 's/^RED \(([a-z]+)\) ([A-Za-z0-9_.]+).*/\2/')); without the test transaction it is $(echo "$r2" | awk '{print $1}')"
echo "$( [ $k = broken ] && echo shipped || basename "$a") [as written] ${r1%% *} · ${h1:-no line} · left ${l1:-?} | [no test transaction] ${r2%% *} · ${h2:-no line} · left ${l2:-?} -> $v"
