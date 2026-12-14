#!/bin/bash
# scan.sh — Course 11 unit 18 (ev18 2026-12-14): unit 17's scan.sh with H3 naming ../c11-unit17/after, B7 widened to c11-unit(0x|1[0-8]), B8/B9 naming ev18h, ev18x and edit. Unit 17's: unit 14's scan.sh, its allow-lines kept, with: H3 names ../c11-unit14/after; H10 dropped (no single
# guard file here); B7 widened to c11-unit(0x|1[0-7]); B8 names ev17h, ev17x, ev17y and edit. Unit 14's own header is in ../c11-unit14/harness/scan.sh.
# An allow-line removes only the RUN that matches its own pattern (never the whole line); every other 32+ hex run or 24+ char base64-shaped run
# (>= 2 digits, >= 2 upper, >= 2 lower) left on the line is a HIT. ALLOWS=1 prints, per file, how many runs each allow-line removed.
# usage: P=... bash scan.sh FILE...   Prints counts only (never a value).
set -u; : "${P:?}"
# ---- the NAMED allow-lines: name ;; ERE of the run in its context ;; scope (any file, or README.md files only) ; reason
#AL H3-tree-content-hash ;; (\.\./c11-unit17/after|after/|\.\./c11-tiffinbox) [0-9a-f]{32} ;; any ;; the content hash of a frozen tree (md5 of its sorted per-file md5 list), printed by receipts.sh's tree step
#AL H4-receipt-md5 ;; ^[a-z0-9-]+ [0-9a-f]{32}$ ;; receipts.md5 ;; receipts.md5's own line: the md5 of a shipped capture
#AL H5-git-object ;; (tree|commit|HEAD:[^ ]*|rev-parse[^ ]*) [=:]? ?[0-9a-f]{40} ;; any ;; a git object id printed by git itself: public repository data
#AL H6-readme-md5 ;; `[0-9a-f]{32}` ;; README ;; a README's committed text quoting, in backticks, an md5 a shipped command printed (the jar's, a capture's)
#AL H7-readme-git ;; `[0-9a-f]{40}` ;; README ;; a README quoting, in backticks, a git object id
#AL B4-brief-name ;; _briefs/[A-Z0-9-]+ ;; any ;; a Course 11 brief's file name (UNIT-BRIEFS-S1-..., RED-C11-SETUP-2026-11-23), named by the stale-reader hunt: a file name, no value
#AL B5-course-script ;; (build-and-test|[a-z0-9-]+)/scripts-and-decks/[0-9]{2}-[a-z0-9-]+ ;; any ;; an earlier course's unit script path, read by stale03.sh for its title and quoted lines: a file name, no value
#AL B6-anchor-source-path ;; c11-tiffinbox/tiffinbox-[a-z]+/src/[A-Za-z0-9/_-]+ ;; any ;; a source file's path inside the anchor, read by the stale-reader hunt: a file name, no value
#AL B7-unit-file-path ;; c11-unit(0[0-9]|1[0-8])/[A-Za-z0-9/_.-]+ ;; any ;; a shipped Course 11 unit file's path: a file name, no value
#AL B8-unit18-class-path ;; (harness/|H/)?(ev18[hx]|edit)/[A-Za-z/-]*[A-Z][A-Za-z]+ ;; any ;; unit 18's own harness / exercise class path (ev18h/Ev18hSweepScopeTest): a file name, no value
#AL H9-jar-md5 ;; ^ *(p0-(before|after): |J1 (before|after) build [23]: .*)jar md5 [0-9a-f]{32} ;; any ;; J1's own lines only (p0-before/after, J1 builds 2-3): the md5 of the built tiffinbox-web jar (a build output, no value); a bare 'jar md5' elsewhere stays a HIT (plant8)
#AL H11-b1-record-md5 ;; record harness/b1full-record\.txt md5 [0-9a-f]{32} ;; any ;; the md5 of the B1 record shipped in harness/
#AL B9-unit18-harness-name ;; Ev18h[A-Za-z]+Test ;; any ;; unit 18's harness class names (Ev18hSweepScopeTest): a name, no value
#AL B10-unit18-method-name ;; everyDerivedGetPathAnswersAStranger401 ;; any ;; the shipped GET-path sweep's test method name (three digits in a camel-case name): a name, no value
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
