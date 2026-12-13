#!/bin/bash
# stale14.sh — Course 11 unit 14's stale-reader re-read: the lines this unit's script may call back to or must not contradict, each re-read
# byte for byte here (file:line, the line's md5, the line). Nothing is edited. L = the LearnProgrammingWithVivek folder; D = its tiffinbox-java.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; D="$L/_deliverables/tiffinbox-java"
rl() { local f=$1 n=$2 lab=$3; local t; t=$(sed -n "${n}p" "$f" 2>/dev/null); echo "$lab ${f#$L/}:$n md5 $(printf '%s\n' "$t" | md5 -q | cut -c1-12)… :: $(printf '%s' "$t" | cut -c1-260)"; }
rl "$L/data-jpa-hibernate/scripts-and-decks/39-capstone-tiffinbox-on-postgres.md" 190 "C7 U39 LIVE (C11-4, paid by title)"
rl "$D/c11-tiffinbox/tiffinbox-web/src/test/java/com/tiffinbox/CustomerEntityRepositoryIT.java" 111 "C7's IT in the anchor (READ FIRST 1)"
rl "$D/c7-unit30/pinned.txt" 1 "C7 U30 pinned (C11-5)"
rl "$L/data-jpa-hibernate/scripts-and-decks/30-n-plus-1-measured.md" 30 "C7 U30 notes"
rl "$L/data-jpa-hibernate/scripts-and-decks/30-n-plus-1-measured.md" 147 "C7 U30 spoken"
rl "$L/spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md" 113 "C8 U07 (call-back by title)"
rl "$L/spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md" 120 "C8 U07 (call-back by title)"
rl "$L/testing-spring-apps/scripts-and-decks/07-a-real-postgres-per-suite.md" 102 "C11 U07"
rl "$L/testing-spring-apps/scripts-and-decks/13-mockmvctester-and-webtestclient.md" 153 "C11 U13 close (this lesson by title)"
pin=$(sed -n 1p "$D/c7-unit30/pinned.txt"); for n in 30 147; do echo "C7 U30 pinned sentence held byte for byte inside 30-n-plus-1-measured.md:$n: $(sed -n "${n}p" "$L/data-jpa-hibernate/scripts-and-decks/30-n-plus-1-measured.md" | /usr/bin/grep -cF "$pin")"; done
