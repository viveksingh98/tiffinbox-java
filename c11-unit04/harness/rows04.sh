#!/bin/bash
# rows04.sh — every LABELLED row of unit 04, three lanes side by side (each row its own copy of $P/after); printed in a fixed order.
set -u; : "${P:?}" "${H:?}"; mkdir -p "$P/rows"
r() { bash "$H/row04.sh" "$1" > "$P/rows/$2" 2>&1; }
lane1() { r table 01; r mask 02; r enforce 03; r twobeans 04; r nested 05; }
lane2() { r base 06; r leak 07; }
lane3() { r testyaml 08; }
lane1 & a=$!; lane2 & b=$!; lane3 & c=$!; wait $a $b $c
cat "$P"/rows/0[1-8]
