#!/bin/bash
# scan.sh — Course 11 unit 20 (EV20b+c 2026-12-22): unit 19's scan.sh; changed ONLY the allow-lines: U21 (the blog read's path) is gone, U22 (the pact
# file's md5) and U23 (a Pact class's qualified name) are new. The scanning body is unit 22's, unchanged.
# (unit 24's header: unit 23's scan.sh with unit 24's allow-lines; the scanning body is unit 22's, unchanged.)
# usage: P=... bash scan.sh FILE...   Prints counts only (never a value).
set -u; : "${P:?}"
#AL U1-content-hash ;; content hash [0-9a-f]{32} ;; any ;; the content hash of a frozen tree (md5 of its sorted per-file md5 list), printed by receipts.sh's tree part
#AL U2-receipt-md5 ;; ^[A-Za-z0-9._/-]+ [0-9a-f]{32}$ ;; receipts.md5 ;; receipts.md5's own line: the md5 of a shipped capture or record
#AL U3-record-md5 ;; (batch_rows_md5: |prereg23[A-Za-z0-9-]*\.txt( md5)? |file md5 |diff md5 |\(md5 )[0-9a-f]{32} ;; any ;; the md5 of a shipped record, pre-registration or harness file (public text, no value)
#AL U4-git-object ;; (tree|commit|HEAD:[^ ]*|rev-parse[^ ]*) [=:]? ?[0-9a-f]{40} ;; any ;; a git object id printed by git itself
#AL U5-readme-md5 ;; `[0-9a-f]{32}` ;; README ;; a README quoting, in backticks, an md5 a shipped command printed
#AL U6-seed-path ;; Content/LearnProgrammingWithVivek/testing-spring-apps/_research/m2-seed-c11-s4 ;; any ;; the offline Maven seed folder's path (a folder name, no value)
#AL U7-builders-path ;; Content/LearnProgrammingWithVivek/testing-spring-apps/_builders ;; any ;; the Course 11 builders folder read by chk23 / secrets23 (a folder name, no value)
#AL U9-harness-path ;; [A-Za-z0-9/_.-]*harness24/[A-Za-z]*(\.java)? ;; any ;; a harness23 source file's path (a file name, no value)
#AL U10-java-md5 ;; \.java [0-9a-f]{32} ;; any ;; the pre-registration's md5 of a harness source file (public text, no value)
#AL U11-filed-command-md5 ;; (unit 22's, )md5 [0-9a-f]{32} ;; any ;; the pre-registration's md5 of a filed command (public text, no value)
#AL U12-check-tree ;; check-(QUESTION|SOLUTION)/c11-tiffinbox ;; any ;; the exercise check's scratch tree name (a folder name, no value)
#AL U13-record-file-md5 ;; (runs\.tsv|ledger) md5 [0-9a-f]{32} ;; any ;; the md5 of the shipped batch record / ledger (public text, no value)
#AL U14-services-path ;; [A-Za-z0-9/_.-]*META-INF/services[A-Za-z0-9/_.-]* ;; any ;; the JUnit extension services file's path in a work tree (a file name, no value)
#AL U8-image-digest ;; @sha256:[0-9a-f]{12,64} ;; any ;; a public container image digest named by the candidates' records
#AL U15-jar-md5 ;; jar md5 \([^)]*\): [0-9a-f]{32} ;; any ;; the md5 of an executable jar the receipt built or step 0 recorded (public, no value)
#AL U22-pact-md5 ;; pact file md5 [0-9a-f]{32} ;; any ;; the md5 of the pact file the client's test writes (public text, no value)
#AL U24-test-path ;; [A-Za-z0-9/_.-]*/(harness20|src/client|src/web|answers|tiffinbox/web)/[A-Za-z.-]*(CustomerPact[A-Za-z]*|PlantRenamedField|PlantedTestConfig)(\.java)? ;; any ;; the path of one of the lesson's test or plant sources (a file name, no value)
#AL U23-pact-class ;; au[./]com[./]dius[./]pact[A-Za-z0-9./_]* ;; any ;; a Pact class's qualified name (a name, no value)
#AL U20-c11-path ;; c11-unit[0-9]{2}/(after|before|step0)[A-Za-z0-9/_.-]* ;; any ;; a frozen tree's or record's path (a path, no value)
#AL U16-prereg-md5 ;; (CET|CEST) md5 [0-9a-f]{32} ;; any ;; the filing stamp of a pre-registration file and md5 (public text, no value)
#AL U17-xml-schema ;; org/2001/XMLSchema-instance ;; any ;; the XML Schema namespace every POM declares (public, no value)
#AL U18-diff-path ;; (a/|b/)?c11-tiffinbox/[A-Za-z0-9/_.-]+ ;; any ;; a file path inside a filed edit diff of harness/edit/ (BLUE-24: a path, no value)
#AL U19-class-name ;; com\.tiffinbox(\.[a-z0-9]+)*\.[A-Z][A-Za-z0-9]+ ;; any ;; a test class's qualified name in a filed class list of harness/record/classes/ (BLUE-24b: a name, no value)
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
  bn=$(basename "$f"); case "$bn" in README.md) sc=README;; receipts.md5) sc=receipts.md5;; order-prereg.txt) sc=order-prereg.txt;; *) sc=none;; esac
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
