#!/bin/bash
# exercise/check.sh DIR LABEL — Course 11 unit 08's exercise check. The answer = DIR/WiringIT.java (package ev08x), run ALONE in Surefire's
# container-tests execution on a copy of the LABELLED tree $P/h (after/ + the census listener, which prints the run's Testcontainers session).
# It reads FOUR things, never the exit alone: the check's presence in the answer (the assertion line, comments left out), Surefire's XML
# (tests, failures, errors), the database that answered (the test's own EX08 line), and the PostgreSQL starts by Docker's events of the run's
# own session (S11.27). SOLVED = the check present · 1 test · 0 failures · 0 errors · PostgreSQL answered · exactly 1 start. Either wiring
# that makes PostgreSQL answer passes (@ServiceConnection, the shipped solution, or @DynamicPropertySource). The check missing = REFUSED by
# name, green or not; red = NOT SOLVED; no EVENTS line = VOID (S11.29). P, H set by receipts.sh.
set -u; d=$1; lab=$2; : "${P:?}" "${H:?}"; . "$H/lib08.sh"; C=$P/ex-$lab
rm -rf "$C"; cp -c -R "$P/h" "$C" 2>/dev/null || cp -R "$P/h" "$C"; X="$C/tiffinbox-web/src/test/java/ev08x"; mkdir -p "$X"; cp "$d/WiringIT.java" "$X/"
chk=$(sed 's#//.*##' "$d/WiringIT.java" | /usr/bin/grep -c 'assertThat(db).as("the database that answered").isEqualTo("PostgreSQL");')
u08_it "$C" "ex-$lab" WiringIT
r=$(python3 -I - "$C/tiffinbox-web/target/surefire-reports-it" <<'PY'
import glob, sys, xml.etree.ElementTree as ET
fs = sorted(glob.glob(f"{sys.argv[1]}/TEST-ev08x.*.xml")); t = f = e = 0
for x in fs:
    r = ET.parse(x).getroot(); t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors"))
print(len(fs), t, f, e)
PY
)
set -- $r; nt=${2:-0} nf=${3:-0} ne=${4:-0}
db=$(/usr/bin/grep -oE '^EX08 the database that answered: [A-Za-z0-9]+' "$LOG" | head -1 | awk '{print $NF}'); db=${db:-none}
bw=$(/usr/bin/grep -c 'but was: "H2"' "$LOG")
ev=$(u08_events "ex-$lab" "$SINCE" "$UNTIL" $(u08_sessions_printed "$LOG"))
st=$(printf '%s\n' "$ev" | /usr/bin/grep -oE 'postgres containers [0-9]+ create=[0-9]+ start=[0-9]+' | sed -E 's/.*start=//'); st=${st:-0}
void=$(printf '%s\n' "$ev" | /usr/bin/grep -c 'VOID')
if [ "$void" != 0 ]; then v="VOID (no EVENTS line, S11.29)"
elif [ "$chk" = 0 ]; then v="REFUSED (the check is missing: green proves nothing)"
elif [ "$nf" != 0 ] || [ "$ne" != 0 ] || [ "$nt" = 0 ]; then v="NOT SOLVED (red)"
elif [ "$db" != PostgreSQL ]; then v="REFUSED ($db answered)"
elif [ "$st" != 1 ]; then v="REFUSED ($st starts)"
else v="SOLVED"; fi
rm -rf "$C"
echo "$lab: maven exit $RC · the check present $chk · tests $nt · failures $nf · errors $ne · the database that answered $db · but was \"H2\" lines $bw · postgres starts by the run's session $st · left $(printf '%s\n' "$ev" | /usr/bin/grep -oE 'left by session label after the run [0-9]+' | awk '{print $NF}') · pulls $(printf '%s\n' "$ev" | /usr/bin/grep -oE 'image pull events in the window [0-9]+' | awk '{print $NF}') · $v"
