#!/bin/bash
# S7 probe 2026-12-09: copied from the S6B probe (2026-12-09) scripts/ (themselves S6 copies) and changed only where a "S7:" comment says so.
# S6B probe 2026-12-09: copied byte-equal from the S6 probe (2026-12-08) scripts/ and changed only where a "S6B:" comment says so.
# build.sh — S6 probe 2026-12-08 (= the S5B probe build.sh, seed m2-seed-c10-s5b unchanged): offline Maven of a tree under $P. usage: P=... build.sh TREE GOALS...   (m2 = a cp -c clone of m2-seed-c10-s5b)
set -u; : "${P:?}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
SEED="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b"
[ -d "$P/m2-run" ] || { cp -c -R "$SEED" "$P/m2-run" && echo "m2-run cloned: $(find "$P/m2-run" -type f | wc -l | tr -d ' ') files"; }
t=$1; shift; tag=${TAG:-$t}; mkdir -p "$P/log"; log="$P/log/build-$tag.log"
echo "build $tag head: $(date +%T) · $(uptime | sed 's/.*load/load/')"
(cd "$P/$t" && mvn -o -B -Dmaven.repo.local="$P/m2-run" "$@" > "$log" 2>&1); rc=$?
echo "build $tag ($*): exit $rc · Downloading $(grep -c 'Downloading from' "$log") · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$log" | tail -1)"
grep -E 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$log" | sed 's/^\[[A-Z]*\] */  totals: /' | sort | uniq -c | sed 's/^ */  /'
grep -E '^\[INFO\] (tiffinbox|TiffinBox)[^ ]* .*(SUCCESS|FAILURE|SKIPPED)' "$log" | sed -E 's/ \[ *[0-9.:]+ (s|min)\]//; s/\.{2,}/ /' | sed 's/^/  reactor: /'
[ $rc = 0 ] || grep -E '^\[ERROR\]' "$log" | head -20
echo "build $tag tail: $(date +%T) · $(uptime | sed 's/.*load/load/')"
exit $rc
