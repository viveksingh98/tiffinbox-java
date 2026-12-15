#!/bin/bash
# apply22.sh TREE — Course 11 unit 22's edit, test code only: ONE new file tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerBuilder.java (a
# test-data builder, no Spring annotation) and tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerFieldsTest.java rewritten (its three list
# tests make, assert on and remove two customers of their own). No src/main line, no pom.xml line. Applies harness/edit/u22-edit-set.diff with
# patch -p1 to TREE (a copy of ../c11-unit18/after); refuses a tree that already has the builder. Prints 'applied clean' or the refusal.
set -u; t="${1:?TREE}"; here="$(cd "$(dirname "$0")" && pwd)"
[ -e "$t/tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerBuilder.java" ] && { echo "refused: CustomerBuilder.java is already there"; exit 1; }
(cd "$t" && patch -p1 -s --no-backup-if-mismatch < "$here/u22-edit-set.diff") && echo "applied clean" || { echo "refused: patch failed"; exit 1; }
