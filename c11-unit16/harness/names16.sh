#!/bin/bash
# names16.sh — Course 11 unit 16, lesson 20 (RED-U15 #205: a NAME in a harness is a claim). Every class name, method name and printed label
# word of this harness, checked against the LIVE lessons' vocabulary: Course 3 (build-and-test) U14 / U15 / U16, Course 6 (spring-web-mvc)
# U25 / U26 / U28, Course 9 (rest-apis-done-right) U10 / U21, Course 11 units 01-07, 10-15. For each name: the count of spoken lines that use
# it and the first lines (file:line, cut at 220) so a reader sees what the LIVE lesson means by it. REFUSED names (another mechanism there)
# are listed by chk16, which refuses them in this unit's files.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
FILES=$(ls "$L"/build-and-test/scripts-and-decks/1[456]-*.md "$L"/spring-web-mvc/scripts-and-decks/2[568]-*.md "$L"/rest-apis-done-right/scripts-and-decks/10-*.md \
  "$L"/rest-apis-done-right/scripts-and-decks/21-*.md "$L"/testing-spring-apps/scripts-and-decks/0[1-7]-*.md "$L"/testing-spring-apps/scripts-and-decks/1[0-5]-*.md 2>/dev/null | /usr/bin/grep -v '\.bak')
echo "NAMES — the LIVE vocabulary read: $(echo "$FILES" | wc -l | tr -d ' ') scripts"
for n in "mock server" "loopback server" "loopback" "real server" "stub" "stub.s" "strict stub" "fake" "spy" "journal" "read limit" "CustomerReader" "transport" "the fix" "components alone"; do
  h=$(echo "$FILES" | while read -r f; do /usr/bin/grep -niE "^> .*\b$n\b" "$f" 2>/dev/null | sed "s#^#${f#$L/}:#"; done)
  echo "NAME \"$n\": spoken lines $(printf '%s' "$h" | /usr/bin/grep -c .) · per file: $(printf '%s\n' "$h" | /usr/bin/grep . | sed -E 's#^[a-z-]+/scripts-and-decks/([0-9]{2})-[^:]*:([0-9]+):.*#\1:\2#' | paste -sd' ' -)"
  printf '%s\n' "$h" | /usr/bin/grep . | head -3 | cut -c1-220 | sed 's/^/   /'; done
echo "-- the names this harness uses (class, method, printed label), counted in its own sources:"
for n in MockServerTest LoopbackServerTest ComponentsOnlyTest NoConfigurationTest TransportFailureTest CustomerReader theMockServer theLoopbackServer onTheMockServer onTheLoopbackServer checkTheFailure "the mock server" "the loopback server"; do
  echo "   $n: $(cat "$H"/ev16h/*.java "$H"/ev16t/*.java "$U"/exercise/TransportFailureTest.java | /usr/bin/grep -c "$n")"; done
