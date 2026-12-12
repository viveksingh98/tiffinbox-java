#!/bin/bash
# stale08.sh — Course 11 unit 08, BLOCK ev08 item 7: the stale-reader hunt, by command, from the unit folder. Who reads what unit 08 adds or
# names: the ConnectionDetails bean names (unit 07 changed the two PostgreSQL ITs' names), spring-boot:test-run, the probe's port 22508,
# TestTiffinBoxApp / devtime, and c11-tiffinbox itself (it no longer equals ../c11-unit07/after). Earlier courses are called back by TITLE (the
# factory's series tables); a LIVE line is counted by grep -F, never quoted. Prints file names, line numbers and counts, never a value.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; B="$L/testing-spring-apps/_builders"; T="$HOME/Desktop/PromptVidya-Automation"
echo "-- 1. shipped c11-unit01..07 files (after/ and the gitignored .r-* captures left out) naming spring-boot:test-run, 22508, TestTiffinBoxApp or devtime:"
for u in ../c11-unit0[1-7]; do find "$u" -type f ! -path '*/after/*' ! -name '.r-*' | LC_ALL=C sort | while read -r f; do
  n=$(/usr/bin/grep -cE 'spring-boot:test-run|22508|TestTiffinBoxApp|devtime' "$f" 2>/dev/null); [ "${n:-0}" != 0 ] && echo "   ${f#../} $n"; done; done > "$P/stale1.txt"
[ -s "$P/stale1.txt" ] && cat "$P/stale1.txt" || echo "   none"
echo "-- 2. shipped c11-unit01..07 files naming a Testcontainers ConnectionDetails bean of the two PostgreSQL ITs, and the name each carries:"
for u in ../c11-unit0[1-7]; do find "$u" -type f ! -path '*/after/*' ! -name '.r-*' | LC_ALL=C sort | while read -r f; do
  o=$(/usr/bin/grep -oE '(jdbc|flyway)ContainerConnectionDetailsFor[A-Za-z.]+' "$f" 2>/dev/null | sort -u | tr '\n' ' ')
  [ -n "$o" ] && echo "   ${f#../}: $o"; done; done
echo "   the names C1 printed on the changed anchor (this receipt's .r-wirings.out): $(/usr/bin/grep -oE '(jdbc|flyway)ContainerConnectionDetailsFor[A-Za-z.]+' .r-wirings.out 2>/dev/null | sort -u | tr '\n' ' ')"
echo "-- 3. receipts that compare ../c11-tiffinbox with a frozen tree (they print 'no' if re-run after unit 08's commit; their filed captures stay as filed):"
for u in ../c11-unit0[1-7]; do /usr/bin/grep -nE '^[^#]*\.\./c11-tiffinbox' "$u/receipts.sh" 2>/dev/null | /usr/bin/grep -E 'diff -r' | cut -d: -f1 | sed "s#^#   ${u#../}/receipts.sh:#"; done
echo "-- 4. the builders that assert HEAD:c11-tiffinbox against a unit's after/ (re-pin-proof since 2026-12-12; never edited here):"
/usr/bin/grep -lE 'HEAD:c11-tiffinbox' "$B"/s11*.py 2>/dev/null | sed "s#^$B/#   _builders/#"
echo "-- 5. LIVE call-backs by TITLE (the factory's series tables) and the lines counted:"
for k in "java5_series.py 17" "java7_series.py 39" "java8_series.py 07"; do set -- $k
  echo "   $(echo $1 | sed -E 's/java([0-9])_series.py/Course \1/') U$2: $(/usr/bin/grep -m1 -E "^ *\"$2\": \"" "$T/$1" | sed -E 's/^ *"[0-9]+": "([^"]*)".*/\1/')"; done
S8="$L/spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md"
echo "   Course 8 U07's script: lines holding Course 8's sentence on the database that answered (grep -F): $(/usr/bin/grep -cF 'Green is not the check, the database that answered is.' "$S8") · lines teaching the neither-trap (At-Container kept, At-Service-Connection off, an embedded H two): $(/usr/bin/grep -c 'Take At-Service-Connection off the field and keep At-Container' "$S8")"
