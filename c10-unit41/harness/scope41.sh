#!/bin/bash
# scope41.sh — ev41 BLOCK (4), the brief's ⚑S7-1 / RED #1052: the shipped class carries NO comment naming an authority or scope that was not
# measured - lines holding "SCOPE_" counted in SecurityTestToolkitTest.java (expected 0); then a PLANT: a temp copy with the probe tree's own
# comment line added ("// jwt(): default (SCOPE_read) vs the OWNER authority", ProbeS7SecurityTest.java:54) -> the count must be 1.
# usage: bash scope41.sh TREE
set -u; f="$1/tiffinbox-web/src/test/java/com/tiffinbox/web/SecurityTestToolkitTest.java"
echo "SecurityTestToolkitTest.java lines holding SCOPE_: $(grep -c 'SCOPE_' "$f")"
t=$(mktemp); cp "$f" "$t"; printf '    // jwt(): default (SCOPE_read) vs the OWNER authority\n' >> "$t"
echo "PLANT (the probe tree's comment line appended to a temp copy): lines holding SCOPE_: $(grep -c 'SCOPE_' "$t")"; rm -f "$t"
