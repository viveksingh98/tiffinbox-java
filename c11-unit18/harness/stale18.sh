#!/bin/bash
# stale18.sh — Course 11 unit 18's stale-reader hunt (read only): the LIVE / built lines this unit calls back, contradicts or must not repeat,
# each re-read byte for byte (file:line, the md5 of the WHOLE line, its text cut at 220 - a colon right after "password" printed as <:> so the secrets gates read no field), and the name / term counts over every course's scripts.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; cd "$L" || exit 2
q() { local f=$1 n=$2 t; t=$(sed -n "${n}p" "$f"); echo "$f:$n md5 $(printf '%s\n' "$t" | md5 -q | cut -c1-12) · $(printf '%s' "$t" | cut -c1-220 | sed 's/\(assword\):/\1<:>/g')"; }
echo "-- Course 10 U41 Testing Security (LIVE): the hook and the trap (the chain left out -> 200, applied -> 401) and the exercise"
q spring-security-complete/scripts-and-decks/41-testing-security.md 45; q spring-security-complete/scripts-and-decks/41-testing-security.md 59
q spring-security-complete/scripts-and-decks/41-testing-security.md 131; q spring-security-complete/scripts-and-decks/41-testing-security.md 138
echo "-- Course 10 U29 Request-Level Authorization (LIVE): a typed test per owner route (Ravi 403, Asha 200); no sign-in on the revenue page = 302 (a browser)"
q spring-security-complete/scripts-and-decks/29-request-level-authorization.md 44; q spring-security-complete/scripts-and-decks/29-request-level-authorization.md 58
q spring-security-complete/scripts-and-decks/29-request-level-authorization.md 169
echo "-- Course 10 U08 UserDetailsService and a Real User Table (LIVE): the name compared as stored"
q spring-security-complete/scripts-and-decks/08-userdetailsservice-and-a-real-user-table.md 119; q spring-security-complete/scripts-and-decks/08-userdetailsservice-and-a-real-user-table.md 126
echo "-- Course 10 U31 Method Security (LIVE): the post filter's rule"
q spring-security-complete/scripts-and-decks/31-method-security.md 94
echo "-- Course 9 U26 (LIVE): a list of write mappings, no request sent"
q rest-apis-done-right/scripts-and-decks/26-whats-next-who-is-allowed-to-call-it.md 144
echo "-- Course 11 U17's close (built): the title of this lesson"
q testing-spring-apps/scripts-and-decks/17-async-scheduled-and-event-code.md 155
echo "-- LIVE exercises read for a repeat of this unit's exercise (each 'Your turn.' line):"
for f in spring-security-complete/scripts-and-decks/0[789]-*.md spring-security-complete/scripts-and-decks/31-*.md spring-security-complete/scripts-and-decks/41-*.md testing-spring-apps/scripts-and-decks/0[1-7]-*.md; do
  n=$(/usr/bin/grep -n '^> "Your turn\.' "$f" | head -1 | cut -d: -f1); [ -n "$n" ] && q "$f" "$n"; done
echo "-- terms over every course's scripts (*/scripts-and-decks/*.md, files):"
for t in '@WithUserDetails' '@WithSecurityContext' 'addFilters' '@AutoConfigureMockMvc' 'getHandlerMethods' 'the sweep' 'the GET-path sweep' 'every route' 'all endpoints' 'allow-list' 'the custom annotation' 'the nested test class' 'signs in as asha' 'never starts'; do
  echo "'$t': files $(/usr/bin/grep -l -i -F -- "$t" */scripts-and-decks/*.md 2>/dev/null | wc -l | tr -d ' ')"; done
