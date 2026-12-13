#!/bin/bash
# stale16.sh — Course 11 unit 16: the stale-reader hunt, by command, from the unit folder (unit 15's stale15.sh, its names changed). LIVE and
# built scripts' SPOKEN lines ('> "…"', plus the header lines '> …' of Course 9 / 11 that name the module's test) naming MockRestServiceServer,
# @RestClientTest, WireMock, withException, an HTTP/2 upgrade offer / h2c, a read timeout, or the mock server: Course 6 (spring-web-mvc) U25 / U26 / U28,
# Course 9 (rest-apis-done-right) U03 / U10 / U16 / U21, Course 10 (spring-security-complete) all, Course 11 units 01-07 / 10-15 — listed with
# file:line and the line as the file holds it (cut at 300), never edited; per file, how many spoken lines name RestClient. Unit 15's close.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; S="$L/testing-spring-apps/scripts-and-decks"
t() { sed -n 's/^# *//p' "$1" | head -1 | cut -c1-90; }
PAT='MockRestServiceServer|@RestClientTest|RestClientTest|Rest-Client-Test|WireMock|Wire Mock|withException|with exception|h2c|HTTP/2|HTTP two|[Uu]pgrade to HTTP|mock server|read timeout'
list() { for f in "$@"; do case "$f" in *.bak*) continue;; esac; [ -f "$f" ] || continue
    n=$(/usr/bin/grep -cE '^> .*\bRestClient\b' "$f"); h=$(/usr/bin/grep -nE "^> .*($PAT)" "$f")
    [ -n "$h" ] || [ "$n" != 0 ] || continue
    echo "   ${f#$L/} · title: $(t "$f") · spoken or header lines naming RestClient: $n"
    [ -n "$h" ] && echo "$h" | cut -c1-300 | sed 's/^/      /'; done; }
echo "-- Course 6 (spring-web-mvc) U25 / U26 / U28, LIVE:"; list "$L"/spring-web-mvc/scripts-and-decks/2[568]-*.md
echo "-- Course 9 (rest-apis-done-right) U03 / U10 / U16 / U21:"; list "$L"/rest-apis-done-right/scripts-and-decks/0[3]-*.md "$L"/rest-apis-done-right/scripts-and-decks/1[06]-*.md "$L"/rest-apis-done-right/scripts-and-decks/21-*.md
echo "-- Course 10 (spring-security-complete), every script:"; list "$L"/spring-security-complete/scripts-and-decks/[0-9][0-9]-*.md
echo "-- Course 11 units 01-07, 10-15:"; list "$S"/0[1-7]-*.md "$S"/1[0-5]-*.md
U15S=$(ls "$S"/15-*.md 2>/dev/null | /usr/bin/grep -v '\.bak' | head -1)
echo "-- unit 15's close (${U15S#$L/}), the spoken up-next (line:sentence):"; /usr/bin/grep -noE '"In the next lesson, [^.]*\.' "$U15S" | sed 's/^/   /'
echo "-- WireMock on this machine (the seed's com/github/tomakehurst and org/wiremock folders): $(ls -d "${SEED:-/nonexistent}"/com/github/tomakehurst "${SEED:-/nonexistent}"/org/wiremock 2>/dev/null | wc -l | tr -d ' ') · NOT MEASURED (NEEDS #2), never shown"
echo "-- nothing above is edited by this unit"
