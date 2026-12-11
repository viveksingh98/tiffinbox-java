#!/bin/bash
# exercise/check.sh DIR [LABEL] — runs DIR/CustomerCacheTest.java on a copy of the CHANGED anchor ($P/after) and reads THREE things: the test's
# own report (tests / failures / errors), the EXERCISE cache line, and that the assertion line is still in the source. Solved = green AND
# cacheEntryAfterTwoCalls=true AND the assertion present; anything else is refused by name. P, H set by receipts.sh.
set -u; d=$1; lab=${2:-$(basename "$d")}; : "${P:?}" "${H:?}"; C=$P/ex-$lab
rm -rf "$C"; cp -c -R "$P/after" "$C" 2>/dev/null || cp -R "$P/after" "$C"; rm -rf "$C"/*/target; cp "$d/CustomerCacheTest.java" "$C/tiffinbox-web/src/test/java/com/tiffinbox/web/"
bash "$H/build04.sh" "$C" "$P/logs/ex-$lab.log" clean test -pl tiffinbox-web -am -Dtest=CustomerCacheTest -Dsurefire.failIfNoSpecifiedTests=false > /dev/null 2>&1; rc=$?
x="$C/tiffinbox-web/target/surefire-reports/TEST-com.tiffinbox.web.CustomerCacheTest.xml"
r=$(python3 -I -c 'import sys,xml.etree.ElementTree as E; x=E.parse(sys.argv[1]).getroot(); print(x.get("tests"),"run ·",x.get("failures"),"failures ·",x.get("errors"),"errors")' "$x" 2>/dev/null || echo "no report")
c=$(/usr/bin/grep -o 'EXERCISE cacheEntryAfterTwoCalls=[a-z]*' "$P/logs/ex-$lab.log" | head -1)
a=$(/usr/bin/grep -c 'assertThat(cached).isTrue();' "$d/CustomerCacheTest.java")
v="REFUSED"; why=""
[ "$a" = 1 ] || why="the assertion was removed"
[ -z "$why" ] && [ "$c" != "EXERCISE cacheEntryAfterTwoCalls=true" ] && why="no cache entry after two calls"
[ -z "$why" ] && [ "$r" != "1 run · 0 failures · 0 errors" ] && why="the test is not green"
[ -z "$why" ] && v="SOLVED"
rm -rf "$C"
echo "maven exit $rc · $r · ${c:-no cache line} · assertion lines $a · $v${why:+ ($why)}"
