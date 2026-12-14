#!/bin/bash
# check.sh ANSWERDIR — Course 11 unit 18's exercise check. Reads, for ONE answer, its TWO capture lines from the receipt's run: the per-method
# result from Surefire's XML (EXX/answers.rows: 'ROW ev18x.<k>.OwnerListTest.theOwnerReadsTheCustomerList GREEN | RED (failure|error) …') and
# the answer's own printed line (EXX/answers.log: 'EV18X ev18x.<k>: GET /customers <status> · signed in as <name> [<authorities>] · the users
# table holds that name: <true|false>'). Never one exit. SOLVED only if: GREEN, GET /customers 200, signed in with [OWNER], the users table
# holds the name, and the answer still signs in with @WithUserDetails (the user comes FROM the table, not typed on the annotation).
set -u; a=${1%/}; : "${EXX:?}"; k=$(basename "$a"); case "$a" in exercise|exercise/.) k=broken;; esac; k=$(echo "$k" | tr -d '.-')
f="$a/OwnerListTest.java"
r=$(/usr/bin/grep -E "^ROW ev18x\.$k\.OwnerListTest\.theOwnerReadsTheCustomerList " "$EXX/answers.rows" | head -1 | sed -E 's/^ROW [^ ]+ //')
l=$(/usr/bin/grep -E "^EV18X ev18x\.$k: " "$EXX/answers.log" | head -1 | sed -E 's/^EV18X ev18x\.[a-z]+: //')
st=$(echo "$l" | sed -nE 's/^GET \/customers ([0-9]+) .*/\1/p'); au=$(echo "$l" | sed -nE 's/.* signed in as [^ ]+ (\[[A-Z_, ]*\]) .*/\1/p'); ho=$(echo "$l" | sed -nE 's/.*the users table holds that name: (true|false)$/\1/p')
wud=$(/usr/bin/grep -cE '^\s*@WithUserDetails\("[^"]+"\)' "$f")
red() { echo "$r" | sed -E 's/^RED \(([a-z]+)\) ([A-Za-z0-9_.]+): (.{0,60}).*/\1 \2: \3/'; }
case "$r" in
  GREEN*) if [ "$st" = 200 ] && [ "$au" = "[OWNER]" ] && [ "$ho" = true ] && [ "$wud" -ge 1 ]; then v="SOLVED"
          elif [ "$ho" = false ]; then v="NOT SOLVED: green, but the users table does not hold that name - nothing came from the table"
          else v="NOT SOLVED: green, but not signed in with @WithUserDetails from the users table"; fi;;
  RED*) if [ -z "$l" ]; then v="NOT SOLVED: the test never starts ($(red))"; else v="NOT SOLVED: red ($(red))"; fi;;
  *) v="NO RESULT (void)";;
esac
[ "$k" = broken ] && [ "${r%% *}" = RED ] && [ -z "$l" ] && v="BROKEN AS SHIPPED: the test never starts ($(red))"
echo "$( [ $k = broken ] && echo shipped || basename "$a") [result] ${r%% *} · [its line] ${l:-no line: the test never started} -> $v"
