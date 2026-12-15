#!/bin/bash
# stale22.sh — Course 11 unit 22's stale-reader hunt (read only): the LIVE / built lines this unit calls back, must not contradict or must not
# widen, each re-read byte for byte (file:line, the md5 of the WHOLE line, its text cut at 220), and the term counts over every course's scripts.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; cd "$L" || exit 2
q() { local f=$1 n=$2 t; t=$(sed -n "${n}p" "$f"); echo "$f:$n md5 $(printf '%s\n' "$t" | md5 -q | cut -c1-12) · $(printf '%s' "$t" | cut -c1-220)"; }
C3=build-and-test/scripts-and-decks/18-test-architecture.md
echo "-- Course 3 U18 Test Architecture (LIVE): the builder line, the shared list, the fix (one class's static list - unit 22 must not widen it to the suite, lesson 34), the call-back line"
q $C3 257; q $C3 298; q $C3 426; q $C3 433
echo "-- Course 11 U02 The Test Context Cache (built): a context added to dodge a neighbour; @DirtiesContext closes a context (it does not empty the H2)"
for n in 40 94; do q testing-spring-apps/scripts-and-decks/02-the-test-context-cache.md $n; done
echo "-- Course 8 U07 Testing the JDBC Layer (LIVE): Kavya is an @Sql row of ANOTHER anchor there (rolled back per test)"
for n in 77 113 120; do q spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md $n; done
echo "-- Course 11 U14 and U18 (built): the context counts they voiced (per suite state)"
f=$(ls testing-spring-apps/scripts-and-decks/14-*.md | head -1); q "$f" 108
f=$(ls testing-spring-apps/scripts-and-decks/18-*.md | head -1); q "$f" 130
echo "-- terms over every course's scripts (*/scripts-and-decks/*.md, files):"
for t in 'runOrder' 'Kavya' 'FeedTest' 'CustomerFieldsTest' 'shared fixture' 'object mother' 'test-data builder' 'order does not matter' 'in any order' 'the fields test' 'the feed test' 'the customer builder'; do
  echo "'$t': files $(/usr/bin/grep -l -i -F -- "$t" */scripts-and-decks/*.md 2>/dev/null | wc -l | tr -d ' ')"; done
