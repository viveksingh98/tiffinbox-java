#!/bin/bash
# derive42.sh — ev42 2026-12-09: every number the unit voices, COUNTED off a u42 capture (never typed). usage: bash derive42.sh CAPTURE
# Prints: per row the statuses; the keys of each JSON answer counted; J7's trace line count; property sources listed; the copy's chain sizes;
# the token's length as the CLASS line reads it. A PLANT (PLANT=1): J7's "trace: N lines" rewritten to N+1 in a copy - the count must move.
set -u; f=$1; t=$(mktemp); cp "$f" $t
[ "${PLANT:-0}" = 1 ] && perl -pi -e 's/trace: (\d+) lines/"trace: ".($1+1)." lines"/e' $t
row() { awk -v r="== $1 " 'index($0, r)==1 {on=1; next} /^== / {on=0} on' $t; }
for r in J1 J2 J3 J4 J5 J6 J7 P; do
  row $r | grep -E '^  (GET|POST) ' | while IFS= read -r l; do
    st=$(printf '%s' "$l" | sed -E 's/.* -> ([0-9]+|none).*/\1/'); req=$(printf '%s' "$l" | sed -E 's/^  ([A-Z]+ [^ ]+ as (Asha\(two factors, session\)|[^ ]+)( Accept [^ ]+)?) -> .*/\1/')
    k=$(printf '%s' "$l" | grep -oE ' keys [a-z,]+' | sed 's/ keys //'); n=$(printf '%s' "$k" | tr ',' '\n' | grep -c .)
    tr_=$(printf '%s' "$l" | grep -oE 'trace: [0-9]+ lines' | grep -oE '[0-9]+'); ps=$(printf '%s' "$l" | grep -oE 'propertySources listed [0-9]+' | grep -oE '[0-9]+$')
    len=$(printf '%s' "$l" | grep -oE 'file: (yes|no), [0-9]+ chars' | sed -E 's/file: /equals the token file: /'); printf '%s' "$l" | grep -qF '"******" (Boot' && len="Boot's mask \"******\"" 
    echo "$r · $req -> $st${k:+ · keys $n ($k)}${tr_:+ · trace lines $tr_}${ps:+ · property sources $ps}${len:+ · value class: $len}"; done
  row $r | grep -E '^  chain \[' | sed -E "s/^  chain (.*): ([0-9]+) filters/$r · chain \1 · filters \2/"
done
rm -f $t
