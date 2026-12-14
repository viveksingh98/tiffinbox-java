#!/bin/bash
# stale17.sh — Course 11 unit 17's stale-reader re-read: the lines this unit's script may call back to or must not contradict, each re-read byte
# for byte here (file:line, the line's md5 first 12, the line cut), plus the hunt's counts by command. Nothing is edited.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; D="$L/_deliverables/tiffinbox-java"
rl() { local f=$1 n=$2 lab=$3; local t; t=$(sed -n "${n}p" "$f" 2>/dev/null); echo "$lab ${f#$L/}:$n md5 $(printf '%s\n' "$t" | md5 -q | cut -c1-12)… :: $(printf '%s' "$t" | cut -c1-220)"; }
rl "$L/build-and-test/scripts-and-decks/16-concurrency-and-time.md" 246 "C3 U16 LIVE (the call-back, by TITLE 'Testing Concurrency and Time')"
rl "$L/build-and-test/scripts-and-decks/16-concurrency-and-time.md" 236 "C3 U16 LIVE (Awaitility, said there)"
rl "$L/build-and-test/scripts-and-decks/16-concurrency-and-time.md" 334 "C3 U16 LIVE (the Clock seam - NOT this unit's fixed clock)"
for n in 26 27 28 29; do f=$(ls "$L"/spring-core/scripts-and-decks/$n-*.md | /usr/bin/grep -v -- '-slides\|-prompter' | head -1); rl "$f" 1 "C4 U$n title (by TITLE)"; done
rl "$L/data-jpa-hibernate/scripts-and-decks/26-rollback-rules.md" 199 "C7 U26 LIVE (the transactional listeners)"
rl "$L/data-jpa-hibernate/scripts-and-decks/38-auditing-and-soft-deletes.md" 1 "C7 U38 title (the stamps, by TITLE)"
rl "$L/data-jpa-hibernate/scripts-and-decks/38-auditing-and-soft-deletes.md" 158 "C7 U38 LIVE (stamps set and equal)"
rl "$L/testing-spring-apps/scripts-and-decks/16-testing-http-clients.md" 154 "C11 U16 close (this lesson by title)"
S="build-and-test spring-core spring-boot data-jpa-hibernate spring-data-beyond-jpa rest-apis-done-right spring-security-complete spring-web-mvc testing-spring-apps"
scripts() { for d in $S; do ls "$L/$d"/scripts-and-decks/*.md 2>/dev/null; done | /usr/bin/grep -v -- '-slides\|-prompter' | /usr/bin/grep -vE 'testing-spring-apps/scripts-and-decks/(1[7-9]|2[0-9])-'; }   # EV17d: this unit's own script and later ones are not stale readers
cnt() { scripts | while read -r f; do /usr/bin/grep -lE -- "$1" "$f"; done | sed "s#^$L/##" | LC_ALL=C sort; }
for k in '@RecordApplicationEvents|ApplicationEvents' 'DateTimeProvider|dateTimeProviderRef' '@Scheduled|@EnableScheduling' '@Async|@EnableAsync' 'Awaitility'; do
  echo "hunt '$k': scripts $(cnt "$k" | wc -l | tr -d ' ') :: $(cnt "$k" | paste -sd' ' -)"; done
echo "lesson 20/22 names in the LIVE scripts (a name another lesson uses for ANOTHER mechanism is refused):"
for n in "the committed test" "the transactional test" "the shipped slice" "the fixed-clock slice" "the test's listener" "the counter" "fixed clock"; do
  echo "  '$n': scripts $(scripts | while read -r f; do /usr/bin/grep -liF -- "$n" "$f"; done | wc -l | tr -d ' ')"; done
