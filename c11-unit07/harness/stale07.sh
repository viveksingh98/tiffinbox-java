#!/bin/bash
# stale07.sh — Course 11 unit 07, BLOCK ev07 item 10: the stale-reader hunt, by command, from the unit folder. Who reads what unit 07 moves:
# the two PostgreSQL ITs' @Container fields, their printBindings, the ConnectionDetails bean names (they change), and c11-tiffinbox itself
# (it no longer equals ../c11-unit04/after). Course 7 / 8 are called back by TITLE only (the series' TITLES tables in the factory folder);
# no LIVE line is quoted. Prints file names and line numbers, never a value.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; B="$L/testing-spring-apps/_builders"; T="$HOME/Desktop/PromptVidya-Automation"
echo "-- 1. shipped c11-unit01..06 files (before/ after/ left out) naming the two ITs' @Container field, printBindings / IT BINDINGS, or a ConnectionDetails bean name:"
for u in ../c11-unit0[1-6]; do find "$u" -type f ! -path '*/before/*' ! -path '*/after/*' | LC_ALL=C sort | while read -r f; do
  n=$(/usr/bin/grep -cE 'CustomerEntityRepositoryIT|CustomerAggregatesIT' "$f" 2>/dev/null); m=$(/usr/bin/grep -cE 'printBindings|IT BINDINGS|ContainerConnectionDetailsFor' "$f" 2>/dev/null)
  [ "${n:-0}" != 0 ] && [ "${m:-0}" != 0 ] && echo "   ${f#../} (lines naming an IT $n · naming printBindings / IT BINDINGS / a ConnectionDetails bean $m)"; done; done > "$P/stale1.txt"
[ -s "$P/stale1.txt" ] && cat "$P/stale1.txt" || echo "   none"
echo "   which tree each of those READS: $(for u in ../c11-unit0[1-6]; do /usr/bin/grep -ohE 'cp -c -R \.\./c11-unit0[0-9]/after' "$u/receipts.sh" 2>/dev/null; done | sort | uniq -c | awk '{printf "%s x%s; ", $5, $1}')(frozen trees unit 07 does not touch)"
echo "-- 2. receipts that compare ../c11-tiffinbox with a frozen tree (they print 'no' if re-run after unit 07's commit; their filed captures stay as filed):"
for u in ../c11-unit0[1-6]; do /usr/bin/grep -nE '^[^#]*\.\./c11-tiffinbox' "$u/receipts.sh" 2>/dev/null | /usr/bin/grep -E 'diff -r' | cut -d: -f1 | sed "s#^#   ${u#../}/receipts.sh:#"; done
echo "-- 3. the builders that assert HEAD:c11-tiffinbox = HEAD:c11-unit04/after (they FAIL after unit 07's commit; the orchestrator re-pins; never edited here):"
/usr/bin/grep -nE 'rev-parse", "HEAD:c11-unit04/after"\)\.strip\(\) == git\("rev-parse", "HEAD:c11-tiffinbox"\)' "$B"/s11*.py 2>/dev/null | cut -d: -f1,2 | sed "s#^$B/#   _builders/#"
echo "-- 4. the anchor's own readers of the moved names, outside the two ITs (c11-tiffinbox, after the change):"
echo "   files naming printBindings or IT BINDINGS: $(/usr/bin/grep -rlE 'printBindings|IT BINDINGS' after --include='*.java' --include='*.md' --include='*.sh' | LC_ALL=C sort | sed 's#^after/##' | tr '\n' ' ')"
echo "   files naming a ConnectionDetails bean name: $(/usr/bin/grep -rlE 'ContainerConnectionDetailsFor' after | wc -l | tr -d ' ')"
echo "   @Container annotations left in the two ITs and slice/SharedPostgres.java: $(/usr/bin/grep -cE '^\s*@Container\b' after/tiffinbox-web/src/test/java/com/tiffinbox/CustomerEntityRepositoryIT.java after/tiffinbox-web/src/test/java/com/tiffinbox/jdbc/CustomerAggregatesIT.java after/tiffinbox-web/src/test/java/slice/SharedPostgres.java | awk -F: '{s+=$2} END{print s}')"
echo "-- 5. LIVE call-backs by TITLE (the factory's series tables; no line of a LIVE script quoted):"
for k in "java7_series.py 39" "java8_series.py 07" "java8_series.py 27"; do set -- $k
  echo "   $(echo $1 | sed -E 's/java([0-9])_series.py/Course \1/') U$2: $(/usr/bin/grep -m1 -E "^ *\"$2\": \"" "$T/$1" | sed -E 's/^ *"[0-9]+": "([^"]*)".*/\1/')"; done
