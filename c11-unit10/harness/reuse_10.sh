#!/bin/bash
# reuse_10.sh — Course 11 unit 10, BLOCK ev10 items 1-2: R1-R4 (the four reuse runs), L1 (the reused container's labels), C1 (the session-id
# sweep that removes 0, then cleanup by label). Run by receipts.sh (needs P H RID). Prints counts, yes/no comparisons and masked shapes only:
# ids, fingerprints, session ids and labels' run-unique part never reach this text raw (ruling 7). Each expectation is printed BEFORE its run.
set -u; . "$H/lib10.sh"
V0=$(vols); echo "volumes at the part's start: $V0" >> "$P/varying.txt"; echo "start: foreign containers (no label of this run), by name: $(foreign)"
echo "R1 expect: TESTCONTAINERS_REUSE_ENABLE=true, a first run on label A -> EVENTS create 1 start 1, rows found []"
rrun R1 A r1 true; rline R1 A; ID1=$ID; S1=$(/usr/bin/grep -m1 -oE 'tcSession [0-9a-f-]{36}' "$P/logs/R1.log" | awk '{print $2}')
echo "R2 expect: the same label A again, env true -> EVENTS create 0 start 0 in R2's own window, the id = R1's, R1's row read ([r1])"
rrun R2 A r2 true; rline R2 A
ru=$(/usr/bin/grep -m1 -oE 'Reusing existing container \([0-9a-f]{64}\)' "$P/logs/R2.log" | tr -d '()' | awk '{print $4}')
echo "R2 compared with R1: the run's own id = R1's: $([ -n "$ID" ] && [ "$ID" = "$ID1" ] && echo yes || echo no) · fingerprint (first 4 hex, shape $(shp "$SH_FP" "${ID:0:4}")) = R1's: $([ -n "$ID" ] && [ "${ID:0:4}" = "${ID1:0:4}" ] && echo yes || echo no) · the id in TC's 'Reusing existing container (' line = R1's: $([ -n "$ru" ] && [ "$ru" = "$ID1" ] && echo yes || echo no) · R1's row read: $([ "$ROWS" = "[r1]" ] && echo yes || echo no)"
echo "R2 note: TC's own log prints 'Creating container for image' ($CR) BEFORE 'Reusing existing container (' ($RU): the count of containers made is Docker's EVENTS line above, never TC's log (ruling 3)"
echo "R3 expect: another label B, env true -> a second container: EVENTS create 1 start 1, another id"
rrun R3 B r3 true; rline R3 B; echo "R3 compared with R1: the id = R1's: $([ "$ID" = "$ID1" ] && echo yes || echo no) · fingerprint = R1's: $([ "${ID:0:4}" = "${ID1:0:4}" ] && echo yes || echo no)"
echo "R4 expect: env UNSET, withReuse(true), label C -> TC's warning once, EVENTS create 1 start 1, gone after the run (the TEST stops it: Ryuk is off)"
rrun R4 C r4 unset; rline R4 C
echo "R4 the warning as THIS tree prints it (after the logger's ' -- '): $(/usr/bin/grep -m1 ' -- Reuse was requested' "$P/logs/R4.log" | sed 's/.* -- //') · its level: $(/usr/bin/grep -m1 ' -- Reuse was requested' "$P/logs/R4.log" | awk '{print $3}')"
echo "R4 the test's own stop line ('EV10 stopped by the test (reuse not in effect)'): $(/usr/bin/grep -c '^EV10 stopped by the test (reuse not in effect)$' "$P/logs/R4.log") · Ryuk: TESTCONTAINERS_RYUK_DISABLED=$TESTCONTAINERS_RYUK_DISABLED in the run's environment"
# ---- L1: the reused container's labels (docker inspect), keys counted and listed, values masked where run-unique
C=$($DK ps -aq --no-trunc --filter "label=c11.reuse=$RID-A" | head -1)
echo "L1 the container on label A: rows $($DK ps -aq --filter "label=c11.reuse=$RID-A" | wc -l | tr -d ' ') · its id = R1's: $([ "$C" = "$ID1" ] && echo yes || echo no)"
lab=$($DK inspect --format '{{range $k, $v := .Config.Labels}}{{$k}}={{$v}}{{"\n"}}{{end}}' "$C" 2>/dev/null | awk 'NF' | /usr/bin/grep -v '^org\.opencontainers\.' | LC_ALL=C sort)
echo "L1 labels (org.opencontainers.* of the image left out: $($DK inspect --format '{{range $k, $v := .Config.Labels}}{{$k}}{{"\n"}}{{end}}' "$C" | /usr/bin/grep -c '^org\.opencontainers\.')): $(echo "$lab" | awk 'NF' | wc -l | tr -d ' ')"
echo "$lab" | sed -E "s/=$RID-/=<rid>-/; s/^(org\.testcontainers\.(copied_files\.)?hash)=([0-9a-f]+)$/\1=<hash>/" | sed 's/^/   /'
echo "L1 the session label org.testcontainers.sessionId on the reused container: $(echo "$lab" | /usr/bin/grep -c '^org\.testcontainers\.sessionId=')"
# ---- C1: the plant first (S11.28) - a sweep by R1's own session id leaves the reused container; then the cleanup by label
echo "C1 R1's session id (shape $(shp "$SH_UUID" "$S1")) - containers by label=org.testcontainers.sessionId=<session>: $($DK ps -aq --filter "label=org.testcontainers.sessionId=$S1" | wc -l | tr -d ' ') · by label=c11.reuse=<rid>-A: $($DK ps -aq --filter "label=c11.reuse=$RID-A" | wc -l | tr -d ' ')"
vb=$(vols); tot=0
for l in A B C; do n=$($DK ps -aq --filter "label=c11.reuse=$RID-$l" | wc -l | tr -d ' '); [ "$n" != 0 ] && $DK rm -fv $($DK ps -aq --filter "label=c11.reuse=$RID-$l") > /dev/null
  tot=$((tot + n)); echo "C1 docker rm -fv by label=c11.reuse=<rid>-$l: removed $n · left $($DK ps -aq --filter "label=c11.reuse=$RID-$l" | wc -l | tr -d ' ')"; done
va=$(vols); echo "volumes before the cleanup $vb, after $va" >> "$P/varying.txt"
echo "C1 removed in all $tot · volumes (docker volume ls -q | wc -l) over the part's start: before the cleanup +$((vb - V0)), after +$((va - V0)) · after = the part's start: $([ "$va" = "$V0" ] && echo yes || echo no)"
echo "end: foreign containers (no label of this run), by name: $(foreign) · containers with a c11.reuse label of this run: $($DK ps -a --format '{{.Label "c11.reuse"}}' | /usr/bin/grep -c "^$RID-")"
exit 0
