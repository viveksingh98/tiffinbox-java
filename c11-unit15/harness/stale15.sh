#!/bin/bash
# stale15.sh — Course 11 unit 15: Course 3's line (C3) and the stale-reader hunt, by command, from the unit folder. Course 3 (build-and-test)
# U14 "Test Doubles and Mockito" / U15 "Mockito's Sharp Edges" are LIVE: their SPOKEN lines ('> "…"') naming a fake, Mockito, ArgumentCaptor,
# @MockitoBean, @CacheEvict or a proxy are LISTED with file:line, never edited; Course 8's caching section, Courses 9, 10 and Course 11 units
# 01-07 / 10-14 scripts are listed per file (line numbers + the words found); unit 14's close (what it promised of unit 15, by title).
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; S="$L/testing-spring-apps/scripts-and-decks"
C3="$L/build-and-test/scripts-and-decks"; C3A="$C3/14-test-doubles-and-mockito.md"; C3B="$C3/15-mockito-sharp-edges.md"
t() { sed -n 's/^# *//p' "$1" | head -1 | cut -c1-90; }
PAT='Mockito|@MockitoBean|MockitoBean|ArgumentCaptor|[Ff]akes?\b|@CacheEvict|CacheEvict|[Pp]roxy|[Pp]roxies'
echo "-- C3. Course 3's line, byte-exact (grep -nF), LIVE: ${C3B#$L/} · title: $(t "$C3B")"
/usr/bin/grep -nF '> "A mock can only tell you the code does what you think. A fake can tell you it works."' "$C3B" | sed 's/^/   spoken /'
/usr/bin/grep -nF 'a mock can only tell you the code does what you think. A fake can tell you it works.' "$C3B" | cut -c1-140 | sed 's/^/   on screen /'
echo "   the line's md5 (first 12, the whole file line): $(sed -n "$(/usr/bin/grep -nF '> "A mock can only tell you the code does what you think.' "$C3B" | head -1 | cut -d: -f1)p" "$C3B" | md5 -q | cut -c1-12)"
for f in "$C3A" "$C3B"; do echo "-- Course 3 (LIVE) ${f#$L/} · title: $(t "$f") · spoken lines naming a fake / Mockito / ArgumentCaptor / @MockitoBean / @CacheEvict / a proxy (line: the sentence as the file holds it, cut at 160):"
  /usr/bin/grep -nE "^> .*($PAT)" "$f" | cut -c1-170 | sed 's/^/   /'; done
for c in "8 spring-data-beyond-jpa 0[89]|1[0-3]" "9 rest-apis-done-right [0-9][0-9]" "10 spring-security-complete [0-9][0-9]"; do set -- $c
  echo "-- Course $1 ($2) scripts$( [ $1 = 8 ] && echo ' of the caching section (units 08-13)') with spoken lines naming them, per file (line numbers; the words found):"
  for f in "$L/$2"/scripts-and-decks/[0-9][0-9]-*.md; do b=$(basename "$f"); echo "$b" | /usr/bin/grep -qE "^($3)-" || continue
    n=$(/usr/bin/grep -nE "^> .*($PAT)" "$f" | cut -d: -f1 | paste -sd, -)
    [ -n "$n" ] && echo "   ${f#$L/}:$n · $(/usr/bin/grep -E '^> ' "$f" | /usr/bin/grep -oE "$PAT" | LC_ALL=C sort | uniq -c | awk '{printf "%s×%s ", $2, $1}')· title: $(t "$f")"; done; done
echo "-- Course 11 scripts (units 01-07, 10-14) with spoken lines naming them, per file:"
for f in "$S"/0[1-7]-*.md "$S"/1[0-4]-*.md; do [ -f "$f" ] || continue; n=$(/usr/bin/grep -nE "^> .*($PAT)" "$f" | cut -d: -f1 | paste -sd, -)
  [ -n "$n" ] && echo "   ${f#$L/}:$n · $(/usr/bin/grep -E '^> ' "$f" | /usr/bin/grep -oE "$PAT" | LC_ALL=C sort | uniq -c | awk '{printf "%s×%s ", $2, $1}')· title: $(t "$f")"; done
U14S=$(ls "$S"/14-*.md 2>/dev/null | head -1)
echo "-- unit 14's close (${U14S#$L/}), the spoken up-next (line:sentence):"; /usr/bin/grep -noE '"In the next lesson, [^.]*\.' "$U14S" | head -2 | sed 's/^/   /'
echo "-- nothing above is edited by this unit"
