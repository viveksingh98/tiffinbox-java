#!/bin/bash
# s1_10.sh — Course 11 unit 10, BLOCK ev10 item 3: S1, the starts per clean verify of the web module on the before this unit names
# (../c11-unit08/after, a copy with NO harness), and the one fork (session count; no POM sets forkCount / parallel / a JUnit parallel key).
# Run by receipts.sh (needs P H RID). The run's sessions = every Testcontainers session that created a container in its window (the receipt runs
# ALONE: the guard is CLEAN at its head); events read >= 3 s after the run (S11.27); counts per image, never an id.
set -u; . "$H/lib10.sh"
echo "S1 expect (unit 07's receipt, re-read on this tree): 5 starts (elasticsearch 1, mongo 1, postgres 1, redis 2), container-tests 15 tests / 6 classes and 6 contexts, default-test 192 / 51, 1 session, 0 left"
unset TESTCONTAINERS_REUSE_ENABLE
m10 b S1 -pl tiffinbox-web -am clean verify; rc=$?; settle S1; log="$P/logs/S1.log"
echo "S1 maven exit $rc · Downloading from $(dls S1) · image pulls $(pulls S1) · BUILD SUCCESS lines $(/usr/bin/grep -c '^\[INFO\] BUILD SUCCESS$' "$log")"
# the two summaries in order (default-test, container-tests: no 'Time elapsed' on a summary line) and the witness line before each
awk '/^\[(INFO|WARNING|ERROR)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$/ {n++; t=$0; sub(/^\[[A-Z]+\] /, "", t);
     printf "S1 summary %d: %s · the witness before it: %s\n", n, t, w}
     /context cache: [0-9]+ contexts loaded in this test JVM, [0-9]+ held/ {w=$0; sub(/.*context cache: /, "", w); sub(/, last by .*/, "", w)}' "$log"
echo "S1 test classes run (Surefire's per-class lines, default-test + container-tests): $(/usr/bin/grep -cE 'Tests run: [0-9]+, .* -- in ' "$log")"
ss=$($DK events --since "$(win0 S1)" --until "$(win1 S1)" --filter type=container --filter event=create --format '{{index .Actor.Attributes "org.testcontainers.sessionId"}}' | awk 'NF' | sort -u)
for s in $ss; do echo "$s" >> "$P/sessions.txt"; done
echo "S1 sessions that created a container in the window: $(echo "$ss" | awk 'NF' | wc -l | tr -d ' ') (shapes: $(for s in $ss; do shp "$SH_UUID" "$s"; done | sort | uniq -c | awk '{printf "%s %s ", $2, $1}'))"
for s in $ss; do ev=$($DK events --since "$(win0 S1)" --until "$(win1 S1)" --filter type=container --filter "label=org.testcontainers.sessionId=$s" --format '{{.Action}}|{{.Actor.Attributes.image}}')
  bi=$(printf '%s\n' "$ev" | awk -F'|' '$1=="start"{split($2,a,"@"); n=split(a[1],b,"/"); print b[n]}' | LC_ALL=C sort | uniq -c | awk '{printf "%s=%s ", $2, $1}')
  echo "S1 EVENTS session <session>: create $(printf '%s\n' "$ev" | /usr/bin/grep -c '^create|') · start $(printf '%s\n' "$ev" | /usr/bin/grep -c '^start|') · destroy $(printf '%s\n' "$ev" | /usr/bin/grep -c '^destroy|') · starts by image: ${bi% }"
  echo "S1 left by the session label: $($DK ps -aq --filter "label=org.testcontainers.sessionId=$s" | wc -l | tr -d ' ')"; done
echo "S1 one fork - the anchor's POMs (grep -r --include=pom.xml over ../c11-tiffinbox): forkCount $(/usr/bin/grep -r --include=pom.xml -c 'forkCount' "$U/../c11-tiffinbox" | awk -F: '{s+=$2} END{print s+0}') · <parallel> $(/usr/bin/grep -r --include=pom.xml -c '<parallel>' "$U/../c11-tiffinbox" | awk -F: '{s+=$2} END{print s+0}') · junit.jupiter.execution.parallel $(/usr/bin/grep -r -c 'junit.jupiter.execution.parallel' "$U/../c11-tiffinbox" | awk -F: '{s+=$2} END{print s+0}') (any file) · reuseForks $(/usr/bin/grep -r --include=pom.xml -c 'reuseForks' "$U/../c11-tiffinbox" | awk -F: '{s+=$2} END{print s+0}') · junit-platform.properties files $(find "$U/../c11-tiffinbox" -name junit-platform.properties | wc -l | tr -d ' ')"
exit 0
