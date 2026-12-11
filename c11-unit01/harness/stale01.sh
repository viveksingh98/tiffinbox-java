#!/bin/bash
# stale01.sh CENSUSLOG — BLOCK item 8: readers that would carry a stale form of what unit 01 names. Counts and names only.
#  (a) Course 11's S11.21 bean-check table (_builders/s1checks11.py SETUP_CENSUS) beside this receipt's census on unit 02's tree;
#  (b) citations of TiffinBoxServer's main at a line other than today's, in the repository at HEAD (c11-* folders) and the Course 11 briefs;
#  (c) the outbound sample count the brief struck ("224") still standing in a Course 11 brief or script;
#  (d) the factory's Course 11 tools naming unit 01's probe classes or folder (read only).
set -u; R=$(cd "$(dirname "$0")/../.." && pwd); cd "$R"; log=$1
C11="${C11_DIR:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps}"
T="${FACTORY_TOOLS:-$HOME/Desktop/PromptVidya-Automation}"
echo "(a) _builders/s1checks11.py SETUP_CENSUS (the S11.21 bean check's table) vs this receipt's census (unit 02's tree):"
python3 -I - "$C11/_builders/s1checks11.py" "$log" <<'PY'
import re, sys
src = open(sys.argv[1]).read(); log = open(sys.argv[2], errors="replace").read()
tab = eval(re.search(r"^SETUP_CENSUS = (\{.*\})$", src, re.M).group(1))
for cls, (b, t) in sorted(tab.items()):
    m = re.search(r"^CENSUS class=\S+\." + cls + r" ctx#\d+ (?:NEW|reused) beans=(\d+) tiffinbox=(\d+)", log, re.M)
    got = f"{m.group(1)} / {m.group(2)}" if m else "not in this run"
    print(f"    {cls}: table {b} / {t} · this census {got} · {'EQUAL' if m and (int(m.group(1)), int(m.group(2))) == (b, t) else ('STALE' if m else 'not compared')}")
m = re.search(r"^CENSUS class=\S+\.ProbeEnvMockTest ctx#\d+ NEW beans=(\d+) tiffinbox=(\d+)", log, re.M)
print(f"    a MOCK row (unit 01's hook, ProbeEnvMockTest): in the table {'yes' if 'ProbeEnvMockTest' in tab else 'no'} · this census {m.group(1) + ' / ' + m.group(2) if m else '?'}")
PY
main=$(/usr/bin/grep -n 'public static void main' c11-tiffinbox/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxServer.java | cut -d: -f1)
echo "(b) TiffinBoxServer's main is at :$main today; citations of TiffinBoxServer.java:4NN in c11-* at HEAD: $(git grep -hoE 'TiffinBoxServer\.java:4[0-9]{2}' HEAD -- 'c11-*' 2>/dev/null | sort | uniq -c | awk '{printf "%s x%s; ", $2, $1}')(none = nothing listed)"
echo "    in the Course 11 briefs and scripts, the setup's old main lines (:423 / :424): $(cd "$C11" && /usr/bin/grep -lE 'TiffinBoxServer\.java:42[34]' _briefs/*.md scripts-and-decks/*.md 2>/dev/null | paste -sd' ' -) - $(cd "$C11" && cat _briefs/*.md scripts-and-decks/*.md 2>/dev/null | /usr/bin/grep -cE 'TiffinBoxServer\.java:42[34]') lines; the S1 brief's READ FIRST 6(c) records the move to :455; no unit 01 script exists yet (scripts-and-decks: $(ls "$C11"/scripts-and-decks/01-* 2>/dev/null | wc -l | tr -d ' ') files)"
echo "(c) the struck sample count ('224 samples' or '\"224\"') in a Course 11 brief or script: $(cd "$C11" && /usr/bin/grep -c '224 samples\|"224"' _briefs/UNIT-BRIEFS-S1-SPRING-TEST-CONTEXT.md) line(s) in the S1 brief, $(cd "$C11" && /usr/bin/grep -c '224.*struck\|struck.*224' _briefs/UNIT-BRIEFS-S1-SPRING-TEST-CONTEXT.md) of them saying it is struck · "224 samples" in scripts-and-decks: $(cd "$C11" && cat scripts-and-decks/*.md 2>/dev/null | /usr/bin/grep -c '224 samples')"
echo "(d) the factory's Course 11 tools naming ProbeEnv / c11-unit01 (read only): $(cd "$T" 2>/dev/null && /usr/bin/grep -lE 'ProbeEnv|c11-unit01' *11*.py 2>/dev/null | paste -sd' ' -)(empty = none)"
