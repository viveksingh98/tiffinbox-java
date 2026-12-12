#!/bin/bash
# stale10.sh — Course 11 unit 10, BLOCK ev10 item 6: the stale-reader hunt, by command, from the unit folder. Who names what unit 10 measures:
# TESTCONTAINERS_REUSE_ENABLE, withReuse, forkCount, a JUnit parallel key, Docker's 'port is already allocated', and a start count of six for the
# anchor's verify (unit 07 made it five). Earlier lessons are called back by TITLE; a LIVE line is LISTED (file:line + a count), never edited,
# never quoted here. Prints file names, line numbers and counts, never a value.
set -u
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; S="$L/testing-spring-apps/scripts-and-decks"
echo "-- 1. shipped c11-unit01..08 files + ../c11-tiffinbox (after/ and the gitignored .r-* left out), per term:"
for k in TESTCONTAINERS_REUSE_ENABLE withReuse forkCount junit.jupiter.execution.parallel 'port is already allocated'; do
  fl=$(for u in ../c11-unit0[1-8] ../c11-tiffinbox; do find "$u" -type f ! -path '*/after/*' ! -path '*/target/*' ! -name '.r-*' | LC_ALL=C sort | while read -r f; do /usr/bin/grep -qF "$k" "$f" 2>/dev/null && echo "${f#../}:$(/usr/bin/grep -nF "$k" "$f" | cut -d: -f1 | paste -sd, -)"; done; done)
  echo "   '$k': $(printf '%s\n' "$fl" | awk 'NF' | wc -l | tr -d ' ') files$( [ -n "$fl" ] && echo " - $(printf '%s\n' "$fl" | paste -sd' ' -)")"; done
echo "   (unit 02's 'port is already allocated' is its own measured loser - the same Docker message P4 prints, NOT stale)"
echo "-- 2. Course 11 scripts 01-08 (scripts-and-decks): lines naming six containers / six container starts in a full verify (unit 07 made the verify's count five):"
for f in "$S"/0[1-8]-*.md; do [ -f "$f" ] || continue; /usr/bin/grep -nE '\bsix (integration )?containers|\bsix container starts' "$f" | cut -d: -f1 | while read -r n; do
  echo "   ${f#$L/}:$n · title: $(sed -n 's/^# *//p' "$f" | head -1 | cut -c1-80)"; done; done
echo "-- 3. Course 11 scripts 01-08 lines naming TESTCONTAINERS_REUSE_ENABLE / withReuse / forkCount / 'port is already allocated': $(cat "$S"/0[1-8]-*.md 2>/dev/null | /usr/bin/grep -cE 'TESTCONTAINERS_REUSE_ENABLE|withReuse|forkCount|port is already allocated')"
