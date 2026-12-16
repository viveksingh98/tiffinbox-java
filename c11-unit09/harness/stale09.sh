#!/bin/bash
# stale09.sh — Course 11 unit 09's stale-reader hunt (read-only; lists, never edits). Run from the unit folder by receipts.sh.
# (1) the brief / probe notes lines that say WHY name = "redis" is redundant (the substitute vs the image's own name: names' N1NoSubstitute
# answers it); (2) shipped Course 11 unit READMEs calling Redis "a module" (it runs on the core GenericContainer here); (3) the anchor's ITs
# that carry name = "redis" (the line the unit's N1 removes on a copy); (4) Course 8's lessons named for the call-backs, by TITLE, read off
# java8_series.py; (5) Kafka / LocalStack in this unit's own shipped files (DECISION U09: neither is run here).
C11="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps"
T="$HOME/Desktop/PromptVidya-Automation"
echo "STALE (1) lines in the Course 11 briefs that tie the redundant name to asCompatibleSubstituteFor (file:line; N1NoSubstitute in .r-names.out is the measurement):"
for f in "$C11/_briefs/UNIT-BRIEFS-S2-TESTCONTAINERS.md" "$C11/_briefs/S2-PROBE-NOTES-2026-12-11.md"; do
  echo "  _briefs/$(basename "$f"): $(/usr/bin/grep -nE 'asCompatibleSubstituteFor\("redis"\)' "$f" 2>/dev/null | cut -d: -f1 | paste -sd, -)"; done
echo "STALE (2) shipped Course 11 unit READMEs that call Redis a module (case-insensitive 'redis module' / 'redis is a module' / 'redis container module'): $(for f in $(ls ../c11-unit*/README.md | /usr/bin/grep -v '^\.\./c11-unit09/'); do n=$(/usr/bin/grep -ciE 'redis module|redis is a module|redis (container )?module' "$f"); [ "$n" != 0 ] && printf '%s %s; ' "${f#../}" "$n"; done; echo end)"
echo "STALE (3) the anchor's ITs carrying @ServiceConnection(name = \"redis\") in c11-unit08/after: $(/usr/bin/grep -rlF '@ServiceConnection(name = "redis")' ../c11-unit08/after --include='*.java' | sed 's#.*/##' | LC_ALL=C sort | paste -sd' ' -) (count $(/usr/bin/grep -rlF '@ServiceConnection(name = "redis")' ../c11-unit08/after --include='*.java' | wc -l | tr -d ' '))"
echo "STALE (4) Course 8 call-backs by TITLE (java8_series.py TITLES): $(for n in 14 15 18 20 21; do printf 'U%s \"%s\"; ' $n "$(/usr/bin/grep -E "^ *\"$n\": \"" "$T/java8_series.py" | head -1 | sed -E 's/^ *"[0-9]+": "([^"]*)",.*/\1/')"; done)"
echo "STALE (5) this unit's Java files naming Kafka or LocalStack (harness/ev09h, exercise/): $(cat harness/ev09h/*.java exercise/*.java exercise/*/*.java 2>/dev/null | /usr/bin/grep -ciE 'kafka|localstack')"
