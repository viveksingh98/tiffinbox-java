#!/bin/bash
# stale13.sh — Course 11 unit 13, the stale-reader hunt, by command, from the unit folder. Who already names TestRestTemplate, WebTestClient,
# RestTestClient or MockMvcTester: Course 6 unit 28 (LIVE, its :138), Courses 6, 9, 10 and Course 11 units 01-07 / 10-12 scripts, and unit 12's
# close (what it promised of unit 13, by title). A LIVE line is LISTED (file:line + the sentence as the file holds it), never edited; earlier
# lessons are called back by TITLE. Only files a sparse clone holds too are read beside the scripts (runs of record must be md5-equal).
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; S="$L/testing-spring-apps/scripts-and-decks"
C6="$L/spring-web-mvc/scripts-and-decks/28-testing-the-web-layer.md"; DR="$(cd .. && pwd)"
t() { sed -n 's/^# *//p' "$1" | head -1 | cut -c1-90; }
sx() { /usr/bin/grep -noE "$2" "$1" | head -3 | sed 's/^/   /'; }
PAT='TestRestTemplate|WebTestClient|RestTestClient|MockMvcTester'
echo "-- 1. Course 6 unit 28 (LIVE) ${C6#$L/} · title: $(t "$C6")"
echo "   line 138's TestRestTemplate sentence, as the file holds it (line:sentence):"; sx "$C6" "TestRestTemplate won't start here: [^.\"]*\."
echo "   line 138's RestTestClient sentence (line:sentence):"; sx "$C6" "RestTestClient, spring-test's test client, makes the calls\."
echo "   line 138 md5 (first 12): $(sed -n 138p "$C6" | md5 -q | cut -c1-12)"
echo "   spoken lines naming the four clients: $(/usr/bin/grep -nE "^> .*($PAT)" "$C6" | cut -d: -f1 | paste -sd, -)"
for c in "6 spring-web-mvc" "9 rest-apis-done-right" "10 spring-security-complete"; do set -- $c
  echo "-- Course $1 ($2) scripts with lines naming the four clients, per file (line numbers; the client names found):"
  for f in "$L/$2"/scripts-and-decks/[0-9][0-9]-*.md; do n=$(/usr/bin/grep -nE "$PAT" "$f" | cut -d: -f1 | paste -sd, -)
    [ -n "$n" ] && echo "   ${f#$L/}:$n · $(/usr/bin/grep -oE "$PAT" "$f" | LC_ALL=C sort | uniq -c | awk '{printf "%s×%s ", $2, $1}')· title: $(t "$f")"; done; done
echo "-- Course 11 scripts (units 01-07, 10-12) with lines naming the four clients, per file:"
for f in "$S"/0[1-7]-*.md "$S"/1[0-2]-*.md; do [ -f "$f" ] || continue; n=$(/usr/bin/grep -nE "$PAT" "$f" | cut -d: -f1 | paste -sd, -)
  [ -n "$n" ] && echo "   ${f#$L/}:$n · $(/usr/bin/grep -oE "$PAT" "$f" | LC_ALL=C sort | uniq -c | awk '{printf "%s×%s ", $2, $1}')· title: $(t "$f")"; done
U12S=$(ls "$S"/12-*.md 2>/dev/null | head -1)
echo "-- unit 12's close (${U12S#$L/}), the spoken up-next (line:sentence):"; sx "$U12S" "In the next lesson, [^.]*\."
echo "-- the anchor's classes using RestTestClient / MockMvcTester and how each binds (<repo>/c11-tiffinbox, grep):"
/usr/bin/grep -rlE 'RestTestClient|MockMvcTester' "$DR/c11-tiffinbox" --include='*Test.java' | LC_ALL=C sort | while read -r f; do
  echo "   <repo>/${f#$DR/}: $(/usr/bin/grep -oE '@AutoConfigureRestTestClient|RestTestClient\.bindTo[A-Za-z]*\(|webEnvironment = WebEnvironment\.[A-Z_]+|@Autowired MockMvcTester' "$f" | LC_ALL=C sort -u | paste -sd' ' -)"; done
echo "-- nothing above is edited by this unit"
