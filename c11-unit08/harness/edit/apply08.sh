#!/bin/bash
# apply08.sh TREE — the unit 08 anchor change on a copy of c11-tiffinbox (= ../c11-unit07/after), TEST code only: harness/edit/u08-edit-set.diff
# (diff -ruN before/ after/, its header dates cut) applied with patch -p1. New, and the only file: tiffinbox-web/src/test/java/devtime/
# TestTiffinBoxApp.java (+ its nested DevContainers: a PostgreSQL bean container with @ServiceConnection), package devtime, OUTSIDE com.tiffinbox
# (S11.33: the bare component scan of com.tiffinbox would put it into every test context and package would start containers). No src/main line,
# no pom.xml line. Refuses a tree it does not fit (applied a second time included).
set -eu; HERE=$(cd "$(dirname "$0")" && pwd); T=$1
for f in $(/usr/bin/grep '^+++ ' "$HERE/u08-edit-set.diff" | awk '{print $2}' | sed 's#^after/##'); do   # a new file that is already there = applied before
  [ -e "$T/$f" ] && { echo "apply08: $f already in $T - nothing changed"; exit 1; }; done
patch -p1 -s -f --dry-run -d "$T" -i "$HERE/u08-edit-set.diff" > /dev/null 2>&1 || { echo "apply08: the edit set does not fit $T - nothing changed"; exit 1; }
patch -p1 -s -f -d "$T" -i "$HERE/u08-edit-set.diff"
left=$(find "$T" -name '*.orig' -o -name '*.rej' | wc -l | tr -d ' '); [ "$left" = 0 ] || { echo "apply08: $left .orig / .rej files"; exit 1; }
echo "apply08: $(/usr/bin/grep -c '^diff ' "$HERE/u08-edit-set.diff") files ($(/usr/bin/grep -c '^@@ -0,0 ' "$HERE/u08-edit-set.diff") new), applied clean"
