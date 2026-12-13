#!/bin/bash
# stale12.sh — Course 11 unit 12, the stale-reader hunt, by command, from the unit folder. Who already says what MockMvc does or does not do:
# Course 6 unit 28 (LIVE), Course 9's MockMvc lessons, Course 11 units 03 / 05, unit 11's close (what it promised of unit 12), and any shipped
# line saying MockMvc "starts no server" / "is the same as a real request". A LIVE line is LISTED (file:line + the sentence as the file holds
# it), never edited; earlier lessons are called back by TITLE.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; S="$L/testing-spring-apps/scripts-and-decks"
C6="$L/spring-web-mvc/scripts-and-decks/28-testing-the-web-layer.md"; DR="$(cd .. && pwd)"
t() { sed -n 's/^# *//p' "$1" | head -1 | cut -c1-90; }
sx() { /usr/bin/grep -noE "$2" "$1" | head -3 | sed 's/^/   /'; }
echo "-- 1. Course 6 unit 28 (LIVE) ${C6#$L/} · title: $(t "$C6")"
echo "   the gloss, as the file holds it (line:sentence):"; sx "$C6" "MockMvc is Spring's request simulator[^.]*\."
echo "   what it said the slice did not run (line:sentence):"; sx "$C6" "Now, plainly, what the slice did not run\."; sx "$C6" "MockMvc's result is the failure itself[^.]*\."
echo "   spoken lines naming MockMvc: $(/usr/bin/grep -nE '^> .*MockMvc' "$C6" | cut -d: -f1 | paste -sd, -)"
echo "-- 2. Course 9 (rest-apis-done-right) scripts with lines naming MockMvc, per file:"
for f in "$L"/rest-apis-done-right/scripts-and-decks/[0-9][0-9]-*.md; do n=$(/usr/bin/grep -nE 'MockMvc' "$f" | cut -d: -f1 | paste -sd, -); [ -n "$n" ] && echo "   ${f#$L/}:$n · title: $(t "$f")"; done
echo "-- 3. Course 11 scripts with lines naming MockMvc, per file:"
for f in "$S"/[0-9][0-9]-*.md; do n=$(/usr/bin/grep -nE 'MockMvc' "$f" | cut -d: -f1 | paste -sd, -); [ -n "$n" ] && echo "   ${f#$L/}:$n · title: $(t "$f")"; done
echo "   Course 11 unit 05 script, lines naming MockMvc or a real server: $(/usr/bin/grep -ciE 'MockMvc|real server' "$S"/05-*.md 2>/dev/null)"
U11S=$(ls "$S"/11-*.md 2>/dev/null | head -1)
echo "-- 4. unit 11's close (${U11S#$L/}), the spoken up-next (line:sentence):"; sx "$U11S" "In the next lesson, [^.]*\."
echo "-- 5. shipped lines naming MockMvc that match stale12.sh's four phrase patterns (the no-server, no-port and real-request claims; grep -iE, per file:line):"
for f in "$L"/*/scripts-and-decks/*.md "$DR"/c11-unit0[1-8]/README.md "$DR"/c11-unit1[01]/README.md "$DR"/c11-tiffinbox/README.md; do [ -f "$f" ] || continue   # the repo files a sparse clone holds too (runs of record must be md5-equal)
  n=$(/usr/bin/grep -niE "start(s)? no server|no server start|binds no port|same as a real request" "$f" | /usr/bin/grep -i MockMvc | cut -d: -f1 | paste -sd, -)
  case "$f" in "$DR"/*) r="<repo>/${f#$DR/}";; *) r="${f#$L/}";; esac; [ -n "$n" ] && echo "   $r:$n"; done
echo "-- nothing above is edited by this unit"
