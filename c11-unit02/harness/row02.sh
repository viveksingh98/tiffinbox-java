#!/bin/bash
# row02.sh LANE ROW "TWIN-FILES" "TESTS" "EXTRA-ARGLINE" — one labelled twin run on a fresh copy of $P/tw (= after/ + census + harness02),
# offline, clean. Prints the row's expectation BEFORE the run, then the run's masked summary. P, H set by the caller.
set -u; lane=$1 row=$2 files=$3 tests=$4 extra=${5:-}
W=$P/w-$lane; rm -rf "$W"; cp -c -R "$P/tw" "$W" 2>/dev/null || cp -R "$P/tw" "$W"
T=$W/tiffinbox-web/src/test/java/com/tiffinbox/web
for f in $files; do case $f in
  natural) cp "$H/plants/natural-FeedTest.java" "$T/FeedTest.java";;
  contaminate) cp "$H/plants/ContaminatingConfig.java" "$T/";;
  *) src=$(ls "$P/twins/$f-"*.java); cp "$src" "$T/$(basename "$src" | sed "s/^$f-//")";; esac; done
exp=$(python3 -I "$H/twins.py" --expect | awk -v r="$row" '$1==r{$1=""; e=substr($0,2)} END{print e}')
echo "ROW $row · tests $tests${extra:+ · fork adds $extra} · expected (written before the run): ${exp:-see the row label}"
log=$P/logs/row-$row.log
bash "$H/build02.sh" "$W" "$log" -pl tiffinbox-web -am clean test -Dsurefire.runOrder=alphabetical "-Dtest=$tests" -Dsurefire.failIfNoSpecifiedTests=false \
  "-DargLine=-Duser.language=en -Duser.country=US${extra:+ $extra}" > /dev/null 2>&1; rc=$?
python3 -I "$H/sum02.py" "$log" "$W/tiffinbox-web/target/surefire-reports" | sed "s/^/  /"
echo "  maven exit $rc"
rm -rf "$W"
