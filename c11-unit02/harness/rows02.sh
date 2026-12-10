#!/bin/bash
# rows02.sh — every labelled twin row of unit 02, four lanes at a time (each lane its own copy of $P/tw); prints the rows in a fixed order.
set -u; : "${P:?}" "${H:?}"
mkdir -p "$P/rows"
r() { bash "$H/row02.sh" "$@"; }
lane1() { r L1 baseline baseline FeedTest,FeedTwinTest > "$P/rows/01"; r L1 control-tag control-tag FeedTest,FeedTwinTest > "$P/rows/02"
  r L1 contaminated "baseline contaminate" FeedTest,FeedTwinTest > "$P/rows/03"; r L1 p1-classes p1-classes FeedTest,FeedTwinTest > "$P/rows/04"
  r L1 p2-props p2-props FeedTest,FeedTwinTest > "$P/rows/05"; r L1 natural-off "" FeedTest,FullStackTest > "$P/rows/15"; }
lane2() { r L2 p3-profiles p3-profiles FeedTest,FeedTwinTest > "$P/rows/06"; r L2 p4-tps p4-tps FeedTest,FeedTwinTest > "$P/rows/07"
  r L2 p5-init p5-init FeedTest,FeedTwinTest > "$P/rows/08"; r L2 p6-dps p6-dps FeedTest,FeedTwinTest > "$P/rows/09"
  r L2 natural natural FeedTest,FullStackTest > "$P/rows/14"; }
lane3() { r L3 p7-import p7-import FeedTest,FeedTwinTest > "$P/rows/10"; r L3 p8-mockleader p8-mockleader FeedTest,FeedTwinTest > "$P/rows/11"
  r L3 p9-webenv p9-webenv FeedTest,FeedTwinTest > "$P/rows/12"; r L3 p10-hier p10-hier FeedTest,FeedTwinTest > "$P/rows/13"
  r L3 m-dirty m-dirty FeedTest,FeedTwinTest,UsersTableTest > "$P/rows/16"; r L3 threshold "fail-a fail-b" FeedTest,FeedTwinTest,FeedTwin2Test > "$P/rows/22"; }
lane4() { r L4 lru-default baseline FeedTest,FeedTwinTest,TiffinBoxWebTest,UsersTableTest > "$P/rows/17"
  r L4 lru-max1 baseline FeedTest,FeedTwinTest,TiffinBoxWebTest,UsersTableTest -Dspring.test.context.cache.maxSize=1 > "$P/rows/18"
  r L4 pause-default "pause-a pause-z" FeedTwinTest,TiffinBoxWebTest,ZPauseTwinTest > "$P/rows/19"
  r L4 pause-never "pause-a pause-z" FeedTwinTest,TiffinBoxWebTest,ZPauseTwinTest -Dspring.test.context.cache.pause=never > "$P/rows/20"
  r L4 pause-always "pause-a pause-z" FeedTwinTest,TiffinBoxWebTest,ZPauseTwinTest -Dspring.test.context.cache.pause=always > "$P/rows/21"; }
lane1 & a=$!; lane2 & b=$!; lane3 & c=$!; lane4 & d=$!; wait $a $b $c $d
cat "$P"/rows/[0-9][0-9]
