#!/bin/bash
# apply07.sh TREE — the unit 07 anchor change on a copy of c11-tiffinbox (= ../c11-unit04/after), TEST code only: harness/edit/u07-edit-set.diff
# (diff -ruN before/ after/, its header dates cut) applied with patch -p1. New: tiffinbox-web/src/test/java/slice/SharedPostgres.java (one
# PostgreSQL definition, a static field with @ServiceConnection, no @Container). Changed: CustomerEntityRepositoryIT and CustomerAggregatesIT
# (no @Testcontainers / @Container field: @ImportTestcontainers(SharedPostgres.class); printBindings a once-only @BeforeEach; 7 dead imports
# out; a dated Javadoc paragraph; CustomerAggregatesIT asserts the database it printed is PostgreSQL - S11.31). Refuses a tree it does not fit.
set -eu; HERE=$(cd "$(dirname "$0")" && pwd); T=$1
patch -p1 -s -f --dry-run -d "$T" -i "$HERE/u07-edit-set.diff" > /dev/null || { echo "apply07: the edit set does not fit $T - nothing changed"; exit 1; }
patch -p1 -s -f -d "$T" -i "$HERE/u07-edit-set.diff"
left=$(find "$T" -name '*.orig' -o -name '*.rej' | wc -l | tr -d ' '); [ "$left" = 0 ] || { echo "apply07: $left .orig / .rej files"; exit 1; }
echo "apply07: $(/usr/bin/grep -c '^diff ' "$HERE/u07-edit-set.diff") files ($(/usr/bin/grep -c '^@@ -0,0 ' "$HERE/u07-edit-set.diff") new), applied clean"
