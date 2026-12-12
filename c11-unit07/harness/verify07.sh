#!/bin/bash
# verify07.sh — Course 11 unit 07, BLOCK ev07 items 1 and 5: S1 (container starts per `verify`, before / after) and J1 (the executable jar's
# md5, before / after, 3 builds each). A REAL `clean verify -pl tiffinbox-web -am` (offline, the six ITs in Surefire's container-tests
# execution, Ryuk off by env, images by digest, no pull) on a CLEAN copy of each tree with NO harness file: before = ../c11-unit04/after,
# after = after/. With no harness the run prints no session id, so its sessions are the ones that CREATED a container inside its window
# (unit 04's verify04.sh rule; a second session in the window - another lane's - shows as "sessions 2" and the check goes red). Docker's
# events are read >= 3 s after the run (S11.27) per session; a run with no EVENTS line is void (S11.29). Then two `clean package -DskipTests`
# per tree for J1. Needs P H (receipts.sh); trees at $P/before and $P/after.
set -u; . "$H/lib07.sh"
JAR=tiffinbox-web/target/tiffinbox-web-1.0.0.jar
echo "== S1 - container starts per verify (expectation printed BEFORE the runs, from the probe and lane EV07a; the runs' own numbers are what they print):"
echo "   expected: before 6 starts (postgres 2, redis 2, mongo 1, elasticsearch 1) -> after 5 starts (postgres 1); container-tests 6 classes · 15 tests · 0 failures · 0 errors, 6 contexts, both; default-test 51 classes · 192 tests, 15 contexts, both (package numbers do not move)"
for t in before after; do
  u07_load "verify-$t" || { echo "S1 $t: NOT RUN"; continue; }
  s=$(( $(date +%s) - 1 )); DH=$SOCK u07_build "$P/$t" "$P/logs/verify-$t.log" -pl tiffinbox-web -am clean verify > /dev/null 2>&1; rc=$?; u=$(date +%s)
  ids=$($DK events --since "$s" --until "$u" --filter type=container --filter event=create --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}' | awk 'NF' | sort -u)
  printf '%s\n' "$ids" | awk 'NF' >> "$P/sessions.txt"
  echo; echo "S1 $t: clean verify -pl tiffinbox-web -am · maven exit $rc · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$P/logs/verify-$t.log")"
  u07_sum "$P/$t/tiffinbox-web/target" "S1 $t"
  m=$(/usr/bin/grep -n 'surefire:[0-9.]*:test (container-tests)' "$P/logs/verify-$t.log" | head -1 | cut -d: -f1)
  echo "S1 $t: witness, default-test's last: $(head -n "${m:-1}" "$P/logs/verify-$t.log" | /usr/bin/grep '^context cache:' | tail -1 | sed 's/, last by .*//')"
  echo "S1 $t: witness, container-tests' last: $(tail -n +"${m:-1}" "$P/logs/verify-$t.log" | /usr/bin/grep '^context cache:' | tail -1 | sed 's/, last by .*//')"
  u07_events "verify-$t" "$s" "$u" $ids
  md5 -q "$P/$t/$JAR" > "$P/j1-$t-1" 2>/dev/null
done
echo; echo "== J1 - the executable jar $JAR (S11.9), build 1 = the verify above, builds 2 and 3 = clean package -DskipTests"
for t in before after; do for n in 2 3; do
  u07_build "$P/$t" "$P/logs/j1-$t-$n.log" -pl tiffinbox-web -am clean package -DskipTests > /dev/null 2>&1; echo "J1 $t build $n: maven exit $? · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$P/logs/j1-$t-$n.log")"
  md5 -q "$P/$t/$JAR" > "$P/j1-$t-$n" 2>/dev/null; done; done
for t in before after; do echo "J1 $t: $(for n in 1 2 3; do cat "$P/j1-$t-$n" 2>/dev/null || echo none; done | paste -sd' ' -)"; done
echo "J1 the six md5s equal: $([ "$(cat "$P"/j1-*-[123] 2>/dev/null | sort -u | wc -l | tr -d ' ')" = 1 ] && [ "$(cat "$P"/j1-*-[123] 2>/dev/null | wc -l | tr -d ' ')" = 6 ] && echo yes || echo no)"
