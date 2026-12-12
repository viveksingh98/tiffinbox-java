#!/bin/bash
# stale11.sh — Course 11 unit 11, the stale-reader hunt, by command, from the unit folder. Who already names what unit 11 measures: the pinned
# sentence (C11-3), the lesson's title, H2 against PostgreSQL, "behaves like PostgreSQL". A LIVE line is LISTED (file:line + a count), never
# edited; earlier lessons are called back by TITLE. Prints file names, line numbers, titles and counts.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; S="$L/testing-spring-apps/scripts-and-decks"
U39="$L/data-jpa-hibernate/scripts-and-decks/39-capstone-tiffinbox-on-postgres.md"; C8="$L/spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md"
pin=$(git show HEAD:c7-unit39/pinned.txt 2>/dev/null | sed -n 1p)
t() { sed -n 's/^# *//p' "$1" | head -1 | cut -c1-90; }
echo "-- 1. Course 7 unit 39 (LIVE) ${U39#$L/} · title: $(t "$U39")"
echo "   the pinned sentence byte-exact at lines: $(/usr/bin/grep -nF "$pin" "$U39" | cut -d: -f1 | paste -sd, -) · lines naming 'Testcontainers vs H': $(/usr/bin/grep -n 'Testcontainers vs H' "$U39" | cut -d: -f1 | paste -sd, -)"
echo "-- 2. Course 8 ${C8#$L/} · title: $(t "$C8") · lines naming H2 / H two AND PostgreSQL: $(/usr/bin/grep -nE '(H2|H two)' "$C8" | /usr/bin/grep -E 'Postgre' | cut -d: -f1 | paste -sd, -)"
echo "-- 3. Course 11 scripts (scripts-and-decks), lines naming H2 / H two AND PostgreSQL, per file:"
for f in "$S"/[0-9][0-9]-*.md; do [ -f "$f" ] || continue; n=$(/usr/bin/grep -nE '(H2|H two)' "$f" | /usr/bin/grep -E 'Postgre' | cut -d: -f1 | paste -sd, -)
  [ -n "$n" ] && echo "   ${f#$L/}:$n · title: $(t "$f")"; done
echo "   Course 11 unit 08 script file present: $(ls "$S"/08-*.md 2>/dev/null | wc -l | tr -d ' ')"
echo "-- 4. lines claiming H2's mode 'behaves like' PostgreSQL (grep -i, one phrase) in shipped scripts of every course: $(cat "$L"/*/scripts-and-decks/*.md 2>/dev/null | /usr/bin/grep -ciE 'behaves like postgres')"
echo "   in the repo's c11-unit01..08 and c11-unit10 files and ../c11-tiffinbox (.r-* and after/ left out): $(for u in ../c11-unit0[1-8] ../c11-unit10 ../c11-tiffinbox; do [ -d "$u" ] && find "$u" -type f ! -path '*/after/*' ! -path '*/target/*' ! -name '.r-*'; done | while read -r f; do /usr/bin/grep -ciE 'behaves like postgres' "$f"; done | awk '{s+=$1} END{print s+0}')"
echo "   lines naming 'PostgreSQL mode' or MODE=PostgreSQL in the same repo files, per file: $(for u in ../c11-unit0[1-8] ../c11-unit10 ../c11-tiffinbox; do [ -d "$u" ] && find "$u" -type f ! -path '*/after/*' ! -path '*/target/*' ! -name '.r-*'; done | LC_ALL=C sort | while read -r f; do c=$(/usr/bin/grep -ciE 'PostgreSQL mode|MODE=PostgreSQL' "$f"); [ "$c" != 0 ] && printf '%s %s; ' "${f#../}" "$c"; done)"
