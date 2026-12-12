#!/bin/bash
# exercise/check.sh DIR LABEL — Course 11 unit 07's exercise check. The answer = exercise/PostgresBase.java, FirstIT.java, SecondIT.java
# (package ev07x) with DIR's .java files laid over them and DIR/DELETE's files removed; it runs as FirstIT,SecondIT in Surefire's container-
# tests execution on a copy of the LABELLED tree $P/h (after/ + the census listener, which prints the run's Testcontainers session id).
# The check reads THREE things, never the exit alone: Surefire's XML (classes, tests, failures, errors), the PSQLException refusal lines in
# the log, and the PostgreSQL container STARTS by Docker's events of the run's own session (S11.27). SOLVED = 2 classes · 2 tests · 0 failures
# · 0 errors · exactly 1 start; red = NOT SOLVED; green with 2 starts = REFUSED (a second container); green with fewer than 2 classes =
# REFUSED (a test class removed). P, H set by receipts.sh.
set -u; d=$1; lab=$2; : "${P:?}" "${H:?}"; . "$H/lib07.sh"; E=$(cd "$(dirname "$0")" && pwd); C=$P/ex-$lab
rm -rf "$C"; cp -c -R "$P/h" "$C" 2>/dev/null || cp -R "$P/h" "$C"; X="$C/tiffinbox-web/src/test/java/ev07x"; mkdir -p "$X"
cp "$E/PostgresBase.java" "$E/FirstIT.java" "$E/SecondIT.java" "$X/"; [ "$d" = "$E" ] || for f in "$d"/*.java; do [ -f "$f" ] && cp "$f" "$X/"; done
[ -f "$d/DELETE" ] && while read -r f; do [ -n "$f" ] && rm -f "$X/$f"; done < "$d/DELETE"
u07_it "$C" "ex-$lab" FirstIT,SecondIT
r=$(python3 -I - "$C/tiffinbox-web/target/surefire-reports-it" <<'PY'
import glob, sys, xml.etree.ElementTree as ET
fs = sorted(glob.glob(f"{sys.argv[1]}/TEST-ev07x.*.xml")); t = f = e = 0
for x in fs:
    r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors"))
print(len(fs), t, f, e)
PY
)
set -- $r; nc=${1:-0} nt=${2:-0} nf=${3:-0} ne=${4:-0}
rf=$(/usr/bin/grep -c 'org.postgresql.util.PSQLException: Connection to localhost:[0-9]* refused' "$LOG")
ev=$(u07_events "ex-$lab" "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG"))
st=$(printf '%s\n' "$ev" | /usr/bin/grep -oE 'postgres containers [0-9]+ create=[0-9]+ start=[0-9]+' | sed -E 's/.*start=//'); st=${st:-0}
void=$(printf '%s\n' "$ev" | /usr/bin/grep -c 'VOID')
if [ "$void" != 0 ]; then v="VOID (no EVENTS line, S11.29)"
elif [ "$nf" != 0 ] || [ "$ne" != 0 ] || [ "$nt" = 0 ]; then v="NOT SOLVED (red)"
elif [ "$st" -gt 1 ]; then v="REFUSED ($st starts: a second container)"
elif [ "$nc" -lt 2 ]; then v="REFUSED ($nc of 2 classes ran: a test class removed)"
elif [ "$st" = 1 ]; then v="SOLVED"; else v="NOT SOLVED (no start)"; fi
rm -rf "$C"
echo "$lab: maven exit $RC · classes $nc · tests $nt · failures $nf · errors $ne · refusal lines $rf · postgres starts by the run's session $st · left $(printf '%s\n' "$ev" | /usr/bin/grep -oE 'left by session label after the run [0-9]+' | awk '{print $NF}') · pulls $(printf '%s\n' "$ev" | /usr/bin/grep -oE 'image pull events in the window [0-9]+' | awk '{print $NF}') · $v"
