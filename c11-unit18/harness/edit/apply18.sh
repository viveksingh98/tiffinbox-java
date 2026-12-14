#!/bin/bash
# apply18.sh TREE — Course 11 unit 18's edit: ONE new file, tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java (a test class
# on the shared @TiffinBoxSpringTest key; no src/main line, no pom.xml line). Applies harness/edit/u18-edit-set.diff with patch -p1 to TREE
# (a copy of ../c11-unit17/after); refuses a tree that already has the file. Prints 'applied clean' or the refusal.
set -u; t="${1:?TREE}"; here="$(cd "$(dirname "$0")" && pwd)"
[ -e "$t/tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java" ] && { echo "refused: GetPathSweepTest.java is already there"; exit 1; }
(cd "$t" && patch -p1 -s --no-backup-if-mismatch < "$here/u18-edit-set.diff") && echo "applied clean" || { echo "refused: patch failed"; exit 1; }
