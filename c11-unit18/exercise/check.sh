#!/bin/bash
# check.sh ANSWERDIR — Course 11 unit 18's exercise check. Reads, for ONE answer, its TWO capture lines from the receipt's run: the per-method
# result from Surefire's XML (EXX/answers.rows: 'ROW ev18x.<k>.OwnerListTest.theOwnerReadsTheCustomerList GREEN | RED (failure|error) …') and
# the answer's own printed line (EXX/answers.log: 'EV18X ev18x.<k>: GET /customers <status> · signed in as <name> [<authorities>] · the users
# table holds that name: <true|false> · the principal is the users table's user: <true|false>'). Never one exit; never the source text (RED
# #264: a source grep refused @WithUserDetails(value = "Asha") and passed an unused annotation). SOLVED only if: GREEN, GET /customers 200,
# signed in with [OWNER], and the principal IS the users table's user (same name, stored hash and authorities - read at run time).
set -u; a=${1%/}; : "${EXX:?}"; k=$(basename "$a"); case "$a" in exercise|exercise/.) k=broken;; esac; k=$(echo "$k" | tr -d '.-')
f="$a/OwnerListTest.java"
r=$(/usr/bin/grep -E "^ROW ev18x\.$k\.OwnerListTest\.theOwnerReadsTheCustomerList " "$EXX/answers.rows" | head -1 | sed -E 's/^ROW [^ ]+ //')
l=$(/usr/bin/grep -E "^EV18X ev18x\.$k: " "$EXX/answers.log" | head -1 | sed -E 's/^EV18X ev18x\.[a-z]+: //')
st=$(echo "$l" | sed -nE 's/^GET \/customers ([0-9]+) .*/\1/p'); au=$(echo "$l" | sed -nE 's/.* signed in as [^ ]+ (\[[A-Z_, ]*\]) .*/\1/p'); ho=$(echo "$l" | sed -nE 's/.*the users table holds that name: (true|false) · .*/\1/p')
tu=$(echo "$l" | sed -nE "s/.*the principal is the users table's user: (true|false)$/\1/p")
red() { echo "$r" | sed -E 's/^RED \(([a-z]+)\) ([A-Za-z0-9_.]+): (.{0,60}).*/\1 \2: \3/'; }
case "$r" in
  GREEN*) if [ "$st" = 200 ] && [ "$au" = "[OWNER]" ] && [ "$tu" = true ]; then v="SOLVED"
          elif [ "$ho" = false ]; then v="NOT SOLVED: green, but the users table does not hold that name - nothing came from the table"
          else v="NOT SOLVED: green, but the principal is not the users table's user - nothing came from the table"; fi;;
  RED*) if [ -z "$l" ]; then v="NOT SOLVED: the test never starts ($(red))"; else v="NOT SOLVED: red ($(red))"; fi;;
  *) v="NO RESULT (void)";;
esac
[ "$k" = broken ] && [ "${r%% *}" = RED ] && [ -z "$l" ] && v="BROKEN AS SHIPPED: the test never starts ($(red))"
echo "$( [ $k = broken ] && echo shipped || basename "$a") [result] ${r%% *} · [its line] ${l:-no line: the test never started} -> $v"
