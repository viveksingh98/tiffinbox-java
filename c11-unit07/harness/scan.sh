#!/bin/bash
# scan.sh — Course 11 unit 07 (ev07 2026-12-12): unit 06's scan.sh, its allow-lines re-pointed: H3 also names after/ (unit 07 keeps a frozen
# after/), H9 added (J1's line: the executable jar's md5 per build, printed by md5 -q), H10 + B11 added (the filed B1 batch capture's md5 and path), B9 kept (unit 06's header below names its
# harness class), B10 added (a Spring Data query method of the changed CustomerEntityRepositoryIT, scanned as an edited anchor file). Unit 06's header follows.
# scan.sh — Course 11 unit 06 (ev06 2026-12-11): unit 05's scan.sh, its allow-lines re-pointed: H3 at ../c11-unit04/after (unit 06's frozen tree),
# H8 added (the anchor's PostgreSQL image digest, printed by docker inspect and written in harness/u06/U06LifecycleIT.java: public image data),
# B9 added (the harness class's path), B7 / B8 dropped (unit 05's builder path and test-method name appear nowhere here). Unit 05's header follows.
# scan.sh — Course 11 unit 05 (ev05 2026-12-11): unit 03's scan.sh (unit 01's, as fixed for unit 02 in 22b85e0: the scratch-path pattern that CAN hit,
# a path inside this receipt's own mktemp folder included), its allow-lines re-pointed: B5 now names the five earlier courses' unit scripts
# the stale-reader hunt reads by title (Course 6 U28, Course 7 U39, Course 8 U07 / U18 / U21, Course 9 U10 / U21), not Course 6's alone.
# scan.sh — Course 11 unit 01 (ev01 2026-12-11): unit 02's scan.sh, its allow-lines cut to the shapes this unit's captures print (H3 re-pointed
# at unit 01's trees; B4 / B5 / B6 added for the file names this unit's scripts read; the scratch-path test also knows a path inside this receipt's
# own mktemp folder; the image digest, jar md5, stylesheet, md5-table row, query method and jar-entry lines dropped: none of those appears here).
# Unit 02's header: Course 10 unit 43's scan.sh, its allow-lines re-written for this unit's captures. Its history: scan43.sh (ev43's FIXED scan + RED #1152 closed) with its broad whole-line ALLOW word list
# ('md5|tree|digest|...' let ANY run on a line holding such a word through) REPLACED by NAMED allow-lines, one per shape, each with its reason.
# An allow-line removes only the RUN that matches its own pattern (never the whole line); every other 32+ hex run or 24+ char base64-shaped run
# (>= 2 digits, >= 2 upper, >= 2 lower) left on the line is a HIT. ALLOWS=1 prints, per file, how many runs each allow-line removed.
# usage: P=... bash scan.sh FILE...   Prints counts only (never a value).
set -u; : "${P:?}"
# ---- the NAMED allow-lines: name ;; ERE of the run in its context ;; scope (any file, or README.md files only) ; reason
#AL H3-tree-content-hash ;; (\.\./c11-unit04/after|after/|\.\./c11-tiffinbox) [0-9a-f]{32} ;; any ;; the content hash of a frozen tree (md5 of its sorted per-file md5 list), printed by receipts.sh's tree step
#AL H8-image-digest ;; (postgres@)?sha256:[0-9a-f]{64} ;; any ;; the anchor's PostgreSQL image digest (Config.Image / Image off docker inspect, the harness's image constant): public image data, no secret
#AL H4-receipt-md5 ;; ^[a-z0-9-]+ [0-9a-f]{32}$ ;; receipts.md5 ;; receipts.md5's own line: the md5 of a shipped capture
#AL H5-git-object ;; (tree|commit|HEAD:[^ ]*|rev-parse[^ ]*) [=:]? ?[0-9a-f]{40} ;; any ;; a git object id printed by git itself: public repository data
#AL H6-readme-md5 ;; `[0-9a-f]{32}` ;; README ;; a README's committed text quoting, in backticks, an md5 a shipped command printed (the jar's, a capture's)
#AL H7-readme-git ;; `[0-9a-f]{40}` ;; README ;; a README quoting, in backticks, a git object id
#AL B4-brief-name ;; _briefs/[A-Z0-9-]+ ;; any ;; a Course 11 brief's file name (UNIT-BRIEFS-S1-..., RED-C11-SETUP-2026-11-23), named by the stale-reader hunt: a file name, no value
#AL B5-course-script ;; (build-and-test|[a-z0-9-]+)/scripts-and-decks/[0-9]{2}-[a-z0-9-]+ ;; any ;; an earlier course's unit script path, read by stale03.sh for its title and quoted lines: a file name, no value
#AL B6-anchor-source-path ;; c11-tiffinbox/tiffinbox-[a-z]+/src/[A-Za-z0-9/_-]+ ;; any ;; a source file's path inside the anchor, read by the stale-reader hunt: a file name, no value
#AL B9-harness-class-path ;; harness/u06/U06LifecycleIT ;; any ;; unit 06's harness class's path, named in unit 06's header kept below: a file name, no value
#AL B10-query-method ;; findFirst10ByOrderByNameAsc ;; any ;; a Spring Data derived-query method name in the changed CustomerEntityRepositoryIT (Course 8's), no value
#AL B11-batch-path ;; Content/LearnProgrammingWithVivek/testing-spring-apps/_research/ev07-2026-12-12/wip/captures/b1-batch30 ;; any ;; the filed S11.5 batch capture's path, read by receipts.sh's tree step: a file name, no value
#AL H9-jar-md5 ;; J1 (before|after): [0-9a-f]{32} [0-9a-f]{32} [0-9a-f]{32} ;; any ;; J1's line: the executable jar's md5 for builds 1-3 of a tree, printed by md5 -q (S11.9): a build fingerprint, no secret
#AL H10-batch-md5 ;; B1 filed capture md5 [0-9a-f]{32} ;; any ;; the md5 of the filed S11.5 batch capture (lane EV07a's b1-batch30.txt), printed by md5 -q: a file fingerprint, no secret
#AL B3-seed-path ;; Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1 ;; any ;; the offline Maven seed folder's path, named by the scripts that use it (a folder name, no value)
AL=$(sed -n 's/^#AL //p' "$0")   # the allow-lines are the '#AL ' comment lines above (read from this file: no here-document inside $(), which bash 3.2 misparses)
vals=$(mktemp "$P/scanvals.XXXX"); chmod 600 "$vals"
find "$P/run" -type f \( -path '*/secrets/*' -o -path '*/hdr/*' -o -path '*/brkey/*' -o -name 'tlspw-*' -o -name 'jar*' \) 2>/dev/null | while read -r f; do
  case "$f" in */jar*) sed 's/^#HttpOnly_//' "$f" | awk '!/^#/ && NF>=7 {print $7}';;
    *) tr -d '\n' < "$f" | sed 's/^{noop}//'; echo; sed -E 's/^[A-Za-z-]+: //; s/^[A-Z_]+=//' "$f"; echo;; esac; done | awk 'length($0)>=16' | grep -vF 'not.a.token' | sort -u > "$vals"
find "$P/run" -path '*/hdr/*' -type f 2>/dev/null | while read -r f; do sed 's/^Authorization: Basic //' "$f"; done | grep -vF 'not.a.token' | awk 'length($0)>=16' | sort -u >> "$vals"
echo "generated values to look for: $( [ -s "$vals" ] && echo "this run's (its count is not printed: it varies run to run with the cookie and token values, the seven's config trees: passwords, header files, tokens)" || echo none)"
hits=0
for f in "$@"; do
  n=$(grep -cFf "$vals" "$f" 2>/dev/null); [ -s "$vals" ] || n=0
  p=$(grep -cE "/privat[e]/tmp/|tm[p]/claude-[0-9]|/tm[p]/c11u[0-9]{2}\.[A-Za-z0-9]{6}/" "$f" 2>/dev/null)   # unit 01: + a path INSIDE this receipt's own mktemp folder, which plant2 writes and unit 02's pattern missed
  j=$(grep -cE 'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.' "$f" 2>/dev/null); a=$(grep -ciE 'Authorization: (Basic|Bearer) [A-Za-z0-9+/=._-]{8,}' "$f" 2>/dev/null)
  bn=$(basename "$f"); case "$bn" in README.md) sc=README;; receipts.md5) sc=receipts.md5;; *) sc=none;; esac
  sedx=$(echo "$AL" | awk -F' ;; ' -v sc="$sc" '$3=="any" || $3==sc {printf "s#%s#<allowed:%s>#g;", $2, $1}')
  rest=$( (cat "$f"; echo) | sed -E "$sedx")
  x=$(printf '%s\n' "$rest" | grep -cE '[0-9a-f]{32,}')
  b=$(printf '%s\n' "$rest" | grep -oE '[A-Za-z0-9+/_-]{24,}={0,2}' | awk '{d=gsub(/[0-9]/,"&"); u=gsub(/[A-Z]/,"&"); l=gsub(/[a-z]/,"&"); if (d>=2 && u>=2 && l>=2) n++} END{print n+0}')
  [ "${ALLOWS:-0}" = 1 ] && echo "allow-lines used in $(basename "$f"): $(echo "$AL" | awk -F' ;; ' '{print $1}' | while read -r k; do c=$(printf '%s\n' "$rest" | grep -o "<allowed:$k>" | wc -l | tr -d ' '); [ "$c" != 0 ] && printf '%s %s; ' "$k" "$c"; done)"
  [ "$n$p$j$a$x$b" != 000000 ] && { echo "HIT $f: values $n · scratch path $p · jwt $j · auth header $a · 32-hex not allow-listed $x · base64-24 not allow-listed $b"; hits=1; }
done
rm -f "$vals"
echo "files scanned: $# · $( [ $hits = 0 ] && echo 'CLEAN (0 generated values, 0 scratch paths, 0 JWTs, 0 auth headers, 0 32-hex / base64-24 runs outside the named allow-lines)' || echo HITS)"
exit $hits
