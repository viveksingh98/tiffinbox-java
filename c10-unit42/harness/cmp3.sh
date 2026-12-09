#!/bin/bash
# ev42 2026-12-09: the S7 probe's cmp3.sh, byte-equal below this line (its own S7 normalisation drops head / tail / GUARD / jar md5 / "up on" lines).
# cmp3.sh — S6B probe 2026-12-09: are the three runs of a row the same? For each capture stem given (e.g. u39c-%s-A), r1 / r2 / r3 compared
# line for line with the head / tail / GUARD / jar-md5 / "up on" / keystore / SPKI lines dropped (times, load, per-run values) - and
# the NetLog line's URL-request and on-loopback counts (Chrome's own background attempts vary) reduced to <n> - the TCP connects OFF loopback count is kept; a CSP hash in a message is <per load> (it changes per load - measured, u39c D). Prints "r1 = r2 = r3" or the differing
# lines (≤ 6 each). Also dropped: "GET data:" request lines - the images of Chrome's own error page in a refused frame, listed or not by the instant of the snapshot (seen r1 vs r2, 06:55). usage: CAP=<captures> bash cmp3.sh STEM...   (STEM holds %s where the run goes). A PLANT: PLANT=1 appends one line to r3's
# normalised copy - the stem must then print DIFFER (the check can fail). CUT=REGEX stops each file at the first line matching it (u40b: r1
# carries two rows more, T3 and R2, so CUT='^== T3' compares the rows every run has).
set -u; : "${CAP:?}"
norm() { awk -v cut="${CUT:-}" 'cut != "" && $0 ~ cut {exit} {print}' "$1" | grep -vE ' (head|tail): 20[0-9]{2}-|^GUARD |jar md5 |up on [0-9]+ \(Started|keystore: |^u40b r[0-9] (head|tail)|readiness over https|\]   GET data:' \
  | sed -E "s/'sha256-[^']*'/'sha256-<per load>'/g" | sed -E 's/URL requests to loopback [0-9]+ · to another host [0-9]+ \(hosts: [^)]*\)/URL requests <n>/; s/TCP connects on loopback [0-9]+/TCP connects on loopback <n>/; s/(Started line read · Tomcat started on port[s]? )[^·]*/\1<…> /; s/^(  T[0-9A-Z]+): Started line read · .*/\1: Started line read/' \
  | grep -vE '^build [A-Za-z0-9-]+ (head|tail): |^run4[0-9][a-z]? r[0-9] (head|tail): ' | sed -E 's/-r[0-9]( |\)|:|\/|$)/-rN\1/g; s/ r[0-9] (head|tail)/ rN \1/'; }   # S7: the build / run head and tail lines and the run tag (tp41-r1 ...) dropped / normalised
for stem in "$@"; do
  a=$(printf "$stem" r1); b=$(printf "$stem" r2); c=$(printf "$stem" r3)
  for f in "$a" "$b" "$c"; do [ -f "$CAP/$f.txt" ] || { echo "$stem: $f.txt MISSING"; continue 2; }; done
  t=$(mktemp -d); norm "$CAP/$a.txt" > $t/1; norm "$CAP/$b.txt" > $t/2; norm "$CAP/$c.txt" > $t/3; [ "${PLANT:-0}" = 1 ] && echo "PLANT line" >> $t/3
  if cmp -s $t/1 $t/2 && cmp -s $t/2 $t/3; then echo "$(printf "$stem" 'r*'): r1 = r2 = r3 ($(wc -l < $t/1 | tr -d ' ') lines compared)"
  else echo "$(printf "$stem" 'r*'): DIFFER"; diff $t/1 $t/2 | grep '^[<>]' | head -6 | sed 's/^/   r1|r2 /'; diff $t/2 $t/3 | grep '^[<>]' | head -6 | sed 's/^/   r2|r3 /'; fi
  rm -rf $t
done
