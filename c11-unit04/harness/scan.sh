#!/bin/bash
# scan.sh — Course 11 unit 04 (EV04b 2026-12-11): unit 02's scan.sh (repo fix 22b85e0), its allow-lines re-written for this unit's captures,
# and ONE more value to look for: the profile yaml's shutdown token (harness/probe04/application-test.yaml, LABELLED harness) - a capture
# may show it only as its shape ("<masked> (shape: N chars, ...)"), never as the value (ProbeU04EnvTest's mask; the mask row is its plant).
# Its history: Course 10 unit 43's scan with NAMED allow-lines, one per shape, each with its reason. An allow-line removes only the RUN that
# matches its own pattern (never the whole line); every other 32+ hex run or 24+ char base64-shaped run (>= 2 digits, >= 2 upper, >= 2 lower)
# left on the line is a HIT. ALLOWS=1 prints, per file, how many runs each allow-line removed.
# usage: P=... bash scan.sh FILE...   Prints counts only (never a value).
set -u; : "${P:?}"
# ---- the NAMED allow-lines: name ;; ERE of the run in its context ;; scope (any file, or README.md files only) ; reason
#AL H1-image-digest ;; sha256:[0-9a-f]{64} ;; any ;; a container image's content address pinned by the anchor's ITs (by digest, no pull): public registry data, not a value this run generated
#AL H2-jar-md5 ;; jar md5 46a656e2d029831b705688270d6c2858 ;; any ;; THE executable jar's md5 (S11.9's reference, before/ = after/), named by value: a hash of a build output, no secret
#AL H8-css-fingerprint ;; tiffinbox-[0-9a-f]{32}\.css ;; README ;; the versioned stylesheet's file name (Boot's content-version strategy writes the md5 into the name), quoted by the anchor README's Course 10 notes: a public URL path
#AL H9-md5-table-row ;; ^md5  [0-9a-f]{32}  ;; README ;; the anchor README's committed table row quoting an md5 of a capture file (Course 10 unit 25's notes)
#AL H3-tree-content-hash ;; (before/|after/|\.\./c11-unit02/after) [0-9a-f]{32} ;; any ;; the content hash of a frozen tree (md5 of its sorted per-file md5 list), printed by receipts.sh's build step
#AL H4-receipt-md5 ;; ^[a-z0-9-]+ [0-9a-f]{32}$ ;; receipts.md5 ;; receipts.md5's own line: the md5 of a shipped capture
#AL H5-git-object ;; (tree|commit|HEAD:[^ ]*|rev-parse[^ ]*) [=:]? ?[0-9a-f]{40} ;; any ;; a git object id printed by git itself: public repository data
#AL H6-readme-md5 ;; `[0-9a-f]{32}` ;; README ;; a README's committed text quoting, in backticks, an md5 a shipped command printed (the jar's, a capture's)
#AL H7-readme-git ;; `[0-9a-f]{40}` ;; README ;; a README quoting, in backticks, a git object id
#AL B1-spring-data-method ;; findFirst10ByOrderByNameAsc ;; any ;; the anchor's Spring Data query method name (CustomerEntityRepository, Course 7 unit 39)
#AL B2-jar-entry-path ;; com/fasterxml/jackson/[A-Za-z0-9/]+ ;; README ;; a class's path inside the Jackson jar, quoted by the anchor README (Course 8 notes)
#AL B4-test-method-names ;; (aMergePatchNamingAMemberTheRecordLacksIs422|aStaleIfMatchOnTheMergePatchIs412|aStaleIfMatchOnTheJsonPatchIs412|theShallowTagOnTheListAnswers304) ;; any ;; JUnit test method names of the anchor (an HTTP status in the name), in edit-set files the scan reads (ConditionalGetTest, InputHardeningTest): source identifiers, no value
#AL H10-census-key-md5 ;; (md5: before|· after) [0-9a-f]{32} ;; any ;; the md5 of ctx#1's census key line (identity hashes masked), printed by core04.sh for both trees: a hash of a context key, no secret
#AL B3-seed-path ;; Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s1 ;; any ;; the offline Maven seed folder's path, named by the scripts that use it (a folder name, no value)
AL=$(sed -n 's/^#AL //p' "$0")   # the allow-lines are the '#AL ' comment lines above (read from this file: no here-document inside $(), which bash 3.2 misparses)
vals=$(mktemp "$P/scanvals.XXXX"); chmod 600 "$vals"
find "$P/run" -type f \( -path '*/secrets/*' -o -path '*/hdr/*' -o -path '*/brkey/*' -o -name 'tlspw-*' -o -name 'jar*' \) 2>/dev/null | while read -r f; do
  case "$f" in */jar*) sed 's/^#HttpOnly_//' "$f" | awk '!/^#/ && NF>=7 {print $7}';;
    *) tr -d '\n' < "$f" | sed 's/^{noop}//'; echo; sed -E 's/^[A-Za-z-]+: //; s/^[A-Z_]+=//' "$f"; echo;; esac; done | awk 'length($0)>=16' | grep -vF 'not.a.token' | sort -u > "$vals"
find "$P/run" -path '*/hdr/*' -type f 2>/dev/null | while read -r f; do sed 's/^Authorization: Basic //' "$f"; done | grep -vF 'not.a.token' | awk 'length($0)>=16' | sort -u >> "$vals"
here="$(cd "$(dirname "$0")" && pwd)"; tok=$(sed -n 's/^ *shutdown-token: *//p' "$here/probe04/application-test.yaml" | head -1)
[ -n "$tok" ] && printf '%s\n' "$tok" >> "$vals"   # EV04b: the profile yaml's token (the mask row must show its shape only)
echo "the profile yaml's token added to the values: $([ -n "$tok" ] && echo yes || echo NO) (harness/probe04/application-test.yaml itself is left out of this scan's file list: it is where the value comes from)"
echo "generated values to look for: $( [ -s "$vals" ] && echo "this run's (its count is not printed: it varies run to run with the cookie and token values, the seven's config trees: passwords, header files, tokens)" || echo none)"
hits=0
for f in "$@"; do
  n=$(grep -cFf "$vals" "$f" 2>/dev/null); [ -s "$vals" ] || n=0
  p=$(grep -cE "/privat[e]/tmp/|tm[p]/claude-[0-9]|/tm[p]/c11u[0-9]{2}\.[A-Za-z0-9]{6}/" "$f" 2>/dev/null)   # repo fix 2026-12-11 (unit 01's form): + a path INSIDE this receipt's own mktemp folder, which plant2 writes and the shipped pattern missed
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
