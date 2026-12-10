#!/bin/bash
# scan.sh — Course 10 unit 44: unit 43's harness/scan.sh (the fixed form) with unit 44's NAMED allow-lines added (C1-C5, B4-B5). Unit 43's header: scan43.sh (ev43's FIXED scan + RED #1152 closed) with its broad whole-line ALLOW word list
# ('md5|tree|digest|...' let ANY run on a line holding such a word through) REPLACED by NAMED allow-lines, one per shape, each with its reason.
# An allow-line removes only the RUN that matches its own pattern (never the whole line); every other 32+ hex run or 24+ char base64-shaped run
# (>= 2 digits, >= 2 upper, >= 2 lower) left on the line is a HIT. ALLOWS=1 prints, per file, how many runs each allow-line removed.
# unit 44 also counts the run's scratch folder ($P) as a fixed string (its plant2 wrote a path the two shapes above did not match).
# usage: P=... bash scan.sh FILE...   Prints counts only (never a value).
set -u; : "${P:?}"
# ---- the NAMED allow-lines: name ;; ERE of the run in its context ;; scope (any file, or README.md files only) ; reason
#AL H1-image-digest ;; sha256:[0-9a-f]{64} ;; any ;; a container image's content address pinned by the anchor (compose.yaml, the ITs, earlier units' notes): public registry data, not a value this or any run generated
#AL H2-seven-responses-md5 ;; `[0-9a-f]{32}` ;; README ;; the anchor README's committed text quotes, in backticks, the md5 of an earlier unit's curl response set (the "seven"): a hash of public responses, written by units 04-40
#AL H3-css-fingerprint ;; tiffinbox-[0-9a-f]{32}\.css ;; README ;; the versioned stylesheet's file name (Boot's content-version strategy writes the md5 into the name): a public URL path
#AL H4-md5-table-row ;; ^md5  [0-9a-f]{32}  ;; README ;; the anchor README's committed table row quoting an md5 of a capture file (unit 25's notes)
#AL H5-git-object ;; (tree|commit|HEAD:[^ ]*|rev-parse[^ ]*) [=:]? ?[0-9a-f]{40} ;; any ;; a git object id printed by git itself: public repository data
#AL H6-receipt-md5 ;; ^[a-z0-9-]+ [0-9a-f]{32}$ ;; receipts.md5 ;; receipts.md5's own line: the md5 of a shipped capture
#AL B1-spring-data-method ;; findFirst10ByOrderByNameAsc ;; any ;; the anchor's Spring Data query method name (CustomerEntityRepository, Course 7 unit 39)
#AL B2-jar-entry-path ;; com/fasterxml/jackson/[A-Za-z0-9/]+ ;; README ;; a class's path inside the Jackson jar, quoted by the anchor README (Course 8 notes)
#AL B3-seed-path ;; Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b ;; any ;; the offline Maven seed folder's path, named by the scripts that use it (a folder name, no value)
#AL C1-pin-slice-md5 ;; lines · md5 [0-9a-f]{32} ;; any ;; the md5 of a README slice, printed by md5 in the pin receipt (pin44.sh): a hash of the committed README text
#AL C2-unit26-capture-md5 ;; md5 [0-9a-f]{32} · published [0-9a-f]{32} ;; any ;; Course 9 unit 26's capture md5 beside its published receipts.md5 value (pub26.sh): hashes of public captures
#AL C3-source-file-md5 ;; (script|roadmap TRACK-ROADMAP\.md|bytes 320 ·) md5 [0-9a-f]{32} ;; any ;; the md5 of a named source file or of the quoted sentence (derive44.sh): hashes of committed text
#AL C4-ledger-md5 ;; \(ledger: (320 B, )?[0-9a-f]{32}\) ;; any ;; the promise ledger's own md5 of Course 9 unit 26's script / quote, quoted beside the measured one
#AL C5-receipt-file-line ;; ^\+?file harness/chk26\.py [0-9a-f]{32}$ ;; any ;; Course 9 unit 26's receipts.md5 line for the pinned chk26.py: the md5 of a shipped file
#AL B4-track-path ;; Content/LearnProgrammingWithVivek/[A-Za-z0-9/_.-]+ ;; any ;; a folder or file path under the track's own folder, named by the scripts that read it (no value)
#AL B5-registry-path ;; /Desktop/PromptVidya-Automation/java10_series ;; any ;; the registry's path, named by the scripts that read it (no value)
AL=$(sed -n 's/^#AL //p' "$0")   # the allow-lines are the '#AL ' comment lines above (read from this file: no here-document inside $(), which bash 3.2 misparses)
vals=$(mktemp "$P/scanvals.XXXX"); chmod 600 "$vals"
find "$P/run" -type f \( -path '*/secrets/*' -o -path '*/hdr/*' -o -path '*/brkey/*' -o -name 'tlspw-*' -o -name 'jar*' -o -path '*/u43-*/*' -o -name 'itok*' \) 2>/dev/null | while read -r f; do
  case "$f" in */jar*) sed 's/^#HttpOnly_//' "$f" | awk '!/^#/ && NF>=7 {print $7}';;
    *) tr -d '\n' < "$f" | sed 's/^{noop}//'; echo; sed -E 's/^[A-Za-z-]+: //; s/^[A-Z_]+=//' "$f"; echo;; esac; done | awk 'length($0)>=16' | grep -vF 'not.a.token' | sort -u > "$vals"
find "$P/run" -path '*/hdr/*' -type f 2>/dev/null | while read -r f; do sed 's/^Authorization: Basic //' "$f"; done | grep -vF 'not.a.token' | awk 'length($0)>=16' | sort -u >> "$vals"
echo "generated values to look for: $( [ -s "$vals" ] && echo "this run's (its count is not printed: it varies run to run with the cookie and token values, seen 138 / 139 at EV43-FINISH r1 / r2)" || echo none)"
hits=0
for f in "$@"; do
  n=$(grep -cFf "$vals" "$f" 2>/dev/null); [ -s "$vals" ] || n=0
  p=$(grep -cE "/privat[e]/tmp/|tm[p]/claude-[0-9]" "$f" 2>/dev/null); q=$(grep -cF "$P" "$f" 2>/dev/null); [ "$q" -gt "$p" ] && p=$q   # unit 44: the run's own scratch folder, as a fixed string, too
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
