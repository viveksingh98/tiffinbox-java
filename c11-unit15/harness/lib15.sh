#!/bin/bash
# lib15.sh — Course 11 unit 15: sourced by receipts.sh (never run alone). Needs P (the receipt's scratch folder; the scratch tree is $P/h),
# H (this folder) and A (the anchor's frozen tree, ../c11-unit14/after). NO container: DOCKER_HOST points nowhere for the test JVM.
# Unit 13's lib13.sh, its names changed; the per-METHOD rows come from Surefire's XML (rows15.py), never from the console's per-class line
# (which credits the 9 MockFakeTest methods to its @Nested class — printed beside the XML's own attribution as the hazard).
CR=tiffinbox-core/src/main/java/com/tiffinbox/CustomerRepository.java
# plant NAME — the scratch copy's CustomerRepository.java put back from the anchor, then NAME's filed diff applied (none for clean).
plant() { cp "$A/$CR" "$P/h/$CR"; [ "$1" = clean ] && return 0
  (cd "$P/h/tiffinbox-core/src/main/java/com/tiffinbox" && patch -s -p1 < "$H/plants/$1.diff") || echo "PLANT-FAIL $1"; }
# m15 NAME TESTS — offline Maven on $P/h (clean: a plant changes main code), the run's own repo clone, JDK 25, en-US, Surefire's
# default-test execution; the XML reports kept in $P/xml/NAME.
m15() { local n=$1 tests=$2; shift 2; local log="$P/logs/$n.log"
  { bash "$H/guard15.sh" 2>&1; echo "RUN $n execution=default-test tests=$tests"; } > "$log"
  (cd "$P/h" && MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" -pl tiffinbox-web -am clean test-compile surefire:test@default-test -Dtest="$tests" \
       -Dsurefire.failIfNoSpecifiedTests=false -Dsurefire.runOrder=alphabetical \
       -DargLine="-Duser.language=en -Duser.country=US -Duser.home=$P/home" >> "$log" 2>&1 < /dev/null); local rc=$?
  echo "MAVEN-EXIT $rc" >> "$log"; rm -rf "$P/xml/$n"; mkdir -p "$P/xml/$n"
  cp "$P/h/tiffinbox-web/target/surefire-reports/"TEST-ev15*.xml "$P/xml/$n/" 2>/dev/null; return $rc; }
# mask — an object's identity hash (@hex); the scratch path is cut by pub().
mask() { sed -E 's/@[0-9a-f]{4,8}\b/@<hash>/g'; }
shape() { /usr/bin/grep -nE '@[0-9a-f]{4,8}\b' | sed -E 's/^([0-9]+):.*/SHAPE-FAIL line \1: a value left unmasked/'; }
# rows NAME — one ROW line per test METHOD (rows15.py), masked
rows() { python3 -I -B "$H/rows15.py" "$P/xml/$1" "$1" ev15 | mask; }
# body NAME — what cannot vary in a run: maven exit, Downloading from, the EV15 lines masked, the console's per-class lines (elapsed cut),
# the Mockito self-attach warning's count, the ROW lines. Never a time, a port or the load.
body() { local log="$P/logs/$1.log"
  echo "maven exit $(sed -n 's/^MAVEN-EXIT //p' "$log") · Downloading from $(/usr/bin/grep -c 'Downloading from' "$log")"
  /usr/bin/grep -E '^EV15' "$log" | mask; /usr/bin/grep -E '^EV15' "$log" | shape
  /usr/bin/grep -E 'Tests run:.*-- in ev15' "$log" | sed -E 's/, Time elapsed: [0-9.,]+ s//; s/ <<< FAILURE!//; s/^\[(INFO|ERROR|WARNING)\] /CONSOLE /'
  echo "WARN Mockito self-attach lines $(/usr/bin/grep -c '^Mockito is currently self-attaching' "$log") · 'A Java agent has been loaded dynamically' lines $(/usr/bin/grep -c 'WARNING: A Java agent has been loaded dynamically' "$log")"
  rows "$1"; }
# style METHOD — one plain name per test style (the table's column label)
style() { case "$1" in
  t1MockVerifyAny) echo "T1 mock, verify(save(any()))";; t1MockCaptor) echo "T1 mock, ArgumentCaptor";; t1Fake) echo "T1 fake, read back";;
  t2MockStrictStub) echo "T2 mock, strict stub of findAll(Sort.by(name))";; t2Fake) echo "T2 fake, findAll";;
  t3Mock) echo "T3 mock, willThrow 23505";; t3Fake) echo "T3 fake, unique name";;
  t4PlainNewFake) echo "T4 plain new + fake (no Spring)";; t4ContextFake) echo "T4 Spring context + fake";; *) echo "?";; esac; }
