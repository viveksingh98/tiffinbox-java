#!/bin/bash
# check.sh POMFILE — Course 11 unit 24's exercise check. POMFILE = your tiffinbox-web/pom.xml. The question: this build never finishes —
# one test's context waits on a bean that never arrives (harness24.PlantedContextHangTest). Make the NIGHTLY build fail it, without touching
# the test. The check has TWO halves (lesson 40): (1) the READING — the effective POM read with and without -Pnightly: a fork limit
# (surefire.timeout or forkedProcessTimeoutInSeconds) in the active model ONLY with -Pnightly, no <activation>, the profile not active by
# default, the limit at most 120 (so the check's held run can wait it out); (2) the HELD RUN — the planted context-load hang under -Pnightly
# on a copy of the frozen tree with your POM, a watchdog of limit + 90 s (60 s when no limit is read): "There was a timeout in the fork"
# must appear AND the build must say BUILD FAILURE (BLUE-24, RED #308: a build that ignores the failure did not fail it). SOLVED only when
# the reading is clean AND the held run is stopped by the fork limit AND fails the build. Reads result lines, never one exit.
# Needs: JDK 25, mvn, the Course 11 seed (SEED=...), the frozen tree ../before/. bash 3.2.
F="$1"; LBL="${CHK_LABEL:-$(basename "$F")}"
U="$(cd "$(dirname "$0")/.." && pwd)"; A="$(cd "$U/before/" && pwd -P)"
P="${P:-$(mktemp -d /tmp/c11u24.XXXXXX)}"; . "$U/harness/lib24.sh"; seed24
W="$P/work check-$LBL"; rm -rf "$W"; mkdir -p "$W"; cp -R "$A" "$W/c11-tiffinbox"; cp "$F" "$W/c11-tiffinbox/tiffinbox-web/pom.xml"
mkdir -p "$W/c11-tiffinbox/tiffinbox-web/src/test/java/harness24"; cp "$U/harness/src/harness24/PlantedContextHangTest.java" "$W/c11-tiffinbox/tiffinbox-web/src/test/java/harness24/"
T="$W/c11-tiffinbox"
m24 "$T" "ex-$LBL-act0" -pl tiffinbox-web help:active-profiles > /dev/null
m24 "$T" "ex-$LBL-eff0" -pl tiffinbox-web help:effective-pom "-Doutput=$P/ex-$LBL-eff0.xml" > /dev/null
m24 "$T" "ex-$LBL-effP" -pl tiffinbox-web help:effective-pom -Pnightly "-Doutput=$P/ex-$LBL-effP.xml" > /dev/null
rd=$(python3 -I "$U/harness/read24.py" "$P/ex-$LBL-eff0.xml" "$P/ex-$LBL-effP.xml" "$P/logs/ex-$LBL-act0.log")
echo "$LBL file: reading: $rd"
B=$(echo "$rd" | sed -n 's/.*limit \([0-9]*\).*/\1/p'); [ -n "$B" ] && WD=$((B + 90)) || WD=60
held "$T" "ex-$LBL-held" "$WD" -pl tiffinbox-web -am test -Dsurefire.failIfNoSpecifiedTests=false -Pnightly -Dtest=PlantedContextHangTest
st=$(grep -c 'There was a timeout in the fork' "$P/logs/ex-$LBL-held.log"); bf=$(grep -c 'BUILD FAILURE' "$P/logs/ex-$LBL-held.log")
echo "$LBL file: held run (the context-load hang, -Pnightly, watchdog $WD s): $( [ "$st" -ge 1 ] && echo 'stopped by the fork limit' || echo 'NOT stopped by the build (stopped by the watchdog)') · BUILD FAILURE $( [ "$bf" -ge 1 ] && echo yes || echo no)"
case "$rd" in clean*) R1=yes;; *) R1=no;; esac
echo "$LBL file: verdict: $( [ $R1 = yes ] && [ "$st" -ge 1 ] && [ "$bf" -ge 1 ] && echo SOLVED || echo 'NOT SOLVED')"
