#!/bin/bash
# S6B probe 2026-12-09: copied byte-equal from the S6 probe (2026-12-08) scripts/ and changed only where a "S6B:" comment says so.
# S6B: FOUND by scanplant.sh's first plant (07:51): a secret file written WITHOUT a final newline (every users/<name>, the keystore password) left its
# value glued to the next file's on one line of the value list, so `grep -F -f` never matched the value alone - the S6 copy (and S6's scan.txt)
# could not see those values. Fixed: an `echo` after the sed output, so each file's value ends its own line.
# scan.sh — S6 probe 2026-12-08 (twin of the S5B scan.sh; + the bearer RSA key, the minted token, the TLS folder): every filed file of this lane scanned for (1) every value this run generated (passwords, keys, the issuer's secret,
# any token file left) — count must be 0; (2) the scratch path (must be 0); (3) shapes: a JWT (eyJ…\.…\.…), "Authorization: Basic|Bearer <value>",
# 32+ hex runs. usage: P=... bash scan.sh FILE...   Prints counts only.
set -u; : "${P:?}"
vals=$(mktemp "$P/scanvals.XXXX"); chmod 600 "$vals"
find "$P/run" -type f \( -path '*/secrets/*' -o -path '*/hdr/*' -o -path '*/brkey/*' -o -name 'tlspw-*' -o -name 'jar*' \) 2>/dev/null | while read -r f; do
  case "$f" in */jar*) sed 's/^#HttpOnly_//' "$f" | awk '!/^#/ && NF>=7 {print $7}';;   # a cookie jar: each cookie's VALUE (S6: S5B's joined line missed them)
    *) tr -d '\n' < "$f" | sed 's/^{noop}//'; echo; sed -E 's/^[A-Za-z-]+: //' "$f"; echo;; esac; done | awk 'length($0)>=16' | grep -vF 'not.a.token' | sort -u > "$vals"   # the deliberately malformed bearer (printed by design) is not a secret
# the Basic header values themselves (base64 of name:password)
find "$P/run" -path '*/hdr/*' -type f 2>/dev/null | while read -r f; do sed 's/^Authorization: Basic //' "$f"; done | grep -vF 'not.a.token' | awk 'length($0)>=16' | sort -u >> "$vals"
echo "generated values to look for: $(wc -l < "$vals" | tr -d ' ')"
hits=0
for f in "$@"; do
  n=$(grep -cFf "$vals" "$f" 2>/dev/null); p=$(grep -cE "/privat[e]/tmp/|tm[p]/claude-[0-9]" "$f" 2>/dev/null)  # the scratch PATH (the folder name alone, as the twin files it, is not a path)
  j=$(grep -cE 'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.' "$f" 2>/dev/null); a=$(grep -ciE 'Authorization: (Basic|Bearer) [A-Za-z0-9+/=._-]{8,}' "$f" 2>/dev/null)
  x=$(grep -cE '[0-9a-f]{32,}' "$f" 2>/dev/null)
  [ "$n$p$j$a" != 0000 ] && { echo "HIT $f: values $n · scratch path $p · jwt $j · auth header $a"; hits=1; }
  [ "$x" != 0 ] && echo "note $(basename "$f"): $x line(s) with a 32+ hex run (git trees / md5s expected)"
done
rm -f "$vals"
echo "files scanned: $# · $( [ $hits = 0 ] && echo 'CLEAN (0 generated values, 0 scratch paths, 0 JWTs, 0 auth headers)' || echo HITS)"
exit $hits
