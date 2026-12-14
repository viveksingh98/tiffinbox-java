#!/bin/bash
# apply17.sh TREE - the unit 17 anchor change on a copy of c11-tiffinbox (= ../c11-unit14/after), TEST code only: harness/edit/u17-edit-set.diff
# (diff -ruN before/ after/, its header dates cut) applied with patch -p1. Three new files, all in tiffinbox-web/src/test/java: slice/
# FixedClockDataSlice.java (the data slice with a fixed DateTimeProvider; slice. like DataSlice, outside com.tiffinbox), com/tiffinbox/
# FixedClockStampsTest.java and com/tiffinbox/web/CustomerAddedEventsTest.java (test classes, no @Configuration / @Component). No src/main
# line, no pom.xml line; DataSlice and FeedTest untouched. Refuses a tree it does not fit (applied a second time included).
set -eu; HERE=$(cd "$(dirname "$0")" && pwd); T=$1
for f in $(/usr/bin/grep '^+++ ' "$HERE/u17-edit-set.diff" | awk '{print $2}' | sed 's#^after/##'); do   # a new file that is already there = applied before
  [ -e "$T/$f" ] && { echo "apply17: $f already in $T - nothing changed"; exit 1; }; done
patch -p1 -s -f --dry-run -d "$T" -i "$HERE/u17-edit-set.diff" > /dev/null 2>&1 || { echo "apply17: the edit set does not fit $T - nothing changed"; exit 1; }
patch -p1 -s -f -d "$T" -i "$HERE/u17-edit-set.diff"
left=$(find "$T" -name '*.orig' -o -name '*.rej' | wc -l | tr -d ' '); [ "$left" = 0 ] || { echo "apply17: $left .orig / .rej files"; exit 1; }
echo "apply17: $(/usr/bin/grep -c '^diff ' "$HERE/u17-edit-set.diff") files ($(/usr/bin/grep -c '^@@ -0,0 ' "$HERE/u17-edit-set.diff") new), applied clean"
