#!/bin/bash
# core29.sh — ev29 BLOCK (3) + (4) + loud + S10.2, one JVM at a time. usage: P=... bash core29.sh RUN
#   A  = the anchor (ta = git archive c4de79c:c10-tiffinbox, unchanged), no profile
#   C  = tw (the S5A probe's filed tree tp-vs-anchor.diff + ev29's one-option patch) with probe.s5a.order=bug   ("/**" authenticated ABOVE the owner line)
#   Dc = tw, probe.s5a.order=ctl     (the SAME line BELOW the owner line: one thing changed vs C — the line's position)
#   W  = tw, probe.s5a.order=wrong   (C + the literal wrong solution: a SECOND requestMatchers("/revenue").hasAuthority("OWNER") below "/**";
#                                    one thing changed vs C — one line added)
#   L  = tw, probe.s5a.order=anyfirst (anyRequest() written first: every later rule comes after it) — the start, expected to stop
#   Pd = ta with org.springframework.security at DEBUG — BLOCK (4): /revenue/by-customer as Ravi and the firewall's paths, whose words by logger
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib29.sh"
echo "== core $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
echo "-- A anchor (ta, no profile)"; tb A ta 21681 || exit 1; chain A
for w in Ravi Asha -; do req A 21681 GET /revenue $w; done
req A 21681 GET /kitchen Ravi; req A 21681 GET /dashboard Ravi
stoptb A
echo "-- C plant: probe.s5a.order=bug"; tb C tw 21682 --probe.s5a.order=bug || exit 1; chain C
for w in Ravi Asha -; do req C 21682 GET /revenue $w; done
req C 21682 GET /kitchen Ravi; req C 21682 GET /dashboard Ravi
stoptb C
echo "-- Dc control: probe.s5a.order=ctl (the line moved below the owner line)"; tb Dc tw 21683 --probe.s5a.order=ctl || exit 1; chain Dc
for w in Ravi Asha -; do req Dc 21683 GET /revenue $w; done
req Dc 21683 GET /kitchen Ravi; req Dc 21683 GET /dashboard Ravi
stoptb Dc
echo "-- W the literal wrong solution: probe.s5a.order=wrong (C + a second /revenue owner line below \"/**\")"; tb W tw 21684 --probe.s5a.order=wrong || exit 1; chain W
for w in Ravi Asha -; do req W 21684 GET /revenue $w; done
req W 21684 GET /kitchen Ravi; req W 21684 GET /dashboard Ravi
stoptb W
echo "-- S10.2 / quiet: the WARN and ERROR lines of each start, by TEXT (logger + message, sorted), diffed against A's"
warns A > $P/run/wA; for x in C Dc W; do warns $x > $P/run/w$x; echo "  $x vs A: lines $(wc -l < $P/run/w$x | tr -d ' ') vs $(wc -l < $P/run/wA | tr -d ' ') · differing lines $(diff $P/run/wA $P/run/w$x | $G -c '^[<>]')"; done
echo "  A's WARN / ERROR lines (logger : message, sorted):"; sed 's/^/    /' $P/run/wA
echo "  of them from a logger under org.springframework.security (o.s.s.*): $($G -cE '^o\.s\.s\.|^org\.springframework\.security' $P/run/wA)"
echo "-- L loud: probe.s5a.order=anyfirst"; tb L tw 21685 --probe.s5a.order=anyfirst && { echo "  L STARTED (not expected)"; stoptb L; }
echo "  L's refusal (the exception lines naming 'Can't configure', class and message, sorted unique):"
$G -oE "[A-Za-z.]+(Exception|Error): Can't configure [^\"]*" $P/run/L/jvm.log | sed -E 's/ *$//' | sort -u | sed 's/^/    /'
echo "  L java process left: $(kill -0 $(cat $P/run/L/pid) 2>/dev/null && echo yes || echo no)"
echo "-- Pd BLOCK (4) on the anchor, org.springframework.security at DEBUG"; tb Pd ta 21686 --logging.level.org.springframework.security=DEBUG || exit 1
for p in /revenue/by-customer /revenue '/revenue;x=1' //revenue /./revenue /revenue%2F /revenue/ /REVENUE /revenue.json; do
  n0=$(wc -l < $P/run/Pd/jvm.log); req Pd 21686 GET "$p" Ravi --path-as-is
  tail -n +$((n0+1)) $P/run/Pd/jvm.log | $G -vE '^[[:space:]]+at ' | $G -E 'Secured GET|Rejecting request|RequestRejected|Responding with 403|Failed to authorize|Authorization denied|No static resource' | sed -E 's/^[0-9T:.+-]+ +([A-Z]+) +[0-9]+ --- \[[^]]*\] */\1 /; s/@[0-9a-f]{6,}//g' | cut -c1-200 | sort -u | sed 's/^/     log: /'
done
stoptb Pd
echo "== core $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
