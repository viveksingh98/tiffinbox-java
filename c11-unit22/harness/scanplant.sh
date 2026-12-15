#!/bin/bash
# scanplant.sh — Course 11 unit 22: unit 18's scanplant.sh unchanged (= unit 17's) (= unit 14's) (= unit 13's) (= unit 12's) (= unit 11's) (= unit 08's = unit 07's = … unit 01's; Course 10 unit 43's before it). Its history: scanplantf.sh — EV43-FINISH 2026-12-10: scan.sh must be able to fail. scanplant43.sh's seven plants (a generated value; the scratch path; a
# Basic header shape; a value with NO final newline; a generated 32-hex alone, no final newline; a bare 32-hex the run never made; a 32-char
# base64 run, no final newline) + three plants AIMED AT THE ALLOW-LINES: (8) a bare 32-hex on a line holding the word "md5" (the old whole-line
# ALLOW let it through); (9) a 32-hex in backticks in a file NOT named README.md (H2 is README-only); (10) README.md holding an allowed digest AND
# a bare 32-hex on the same line (an allow-line removes its run only). Each must HIT (exit 1); the empty control must be CLEAN.
# The plant values are made at run time in a 600 run folder under $P and deleted; none is printed. usage: P=... bash scanplantf.sh
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"
R="$P/run/scanplant"; rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/pl"; chmod -R 700 "$R"
(umask 077; openssl rand -hex 16 | tr -d '\n' > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 | tr -d '\n' > "$R/secrets/issuer-secret"
 v="$R/secrets/tiffinbox/users/asha"; w="$R/secrets/issuer-secret"; d=$R/pl
 { printf 'planted: '; cat "$v"; echo; } > $d/plant1.txt; echo "a path: $P/x" > $d/plant2.txt
 printf "%s: %s %s\n" Authorization Basic "$(printf %s planted:value | base64)" > $d/plant3.txt; : > $d/plant0.txt
 printf "tail: %s" "$(cat "$v")" > $d/plant4.txt; cat "$w" > $d/plant5.txt; openssl rand -hex 16 | tr -d '\n' > $d/plant6.txt
 printf 'Ab12Cd34%s' "$(openssl rand -base64 18 | tr -d '\n=' | tr '+/' 'xy')" > $d/plant7.txt
 printf 'the jar md5 %s\n' "$(openssl rand -hex 16)" > $d/plant8.txt; printf 'quoted `%s`\n' "$(openssl rand -hex 16)" > $d/plant9.txt
 mkdir -p $d/p10; printf 'image sha256:%s and %s\n' "$(openssl rand -hex 32)" "$(openssl rand -hex 16)" > $d/p10/README.md)
for n in 1 2 3 4 5 6 7 8 9 10 0; do f="$R/pl/plant$n.txt"; [ $n = 10 ] && f="$R/pl/p10/README.md"
  out=$(bash "$here/scan.sh" "$f" 2>&1); rc=$?
  echo "plant$n -> exit $rc · $(echo "$out" | grep -E '^(HIT|files scanned)' | sed -E 's#^HIT [^:]*:#HIT <plant file>:#' | tr '\n' ' ')"; done
rm -rf "$R"
