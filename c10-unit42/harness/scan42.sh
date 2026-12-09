#!/bin/bash
# scan42.sh — ev42 2026-12-09 = the S7 probe's FIXED scan.sh (S6B: each secret file's value ends its own line, so a value written WITHOUT a final
# newline is still looked for) + unit 42's S7.c assert. Over every FILE given:
#  (1) every value this run generated (passwords, the shutdown token, the remember-me key, TOTP material, Basic header values, cookie values) AND
#      each shutdown token's md5 / sha1 / sha256 (with and without a newline) and its base64 - count must be 0;
#  (2) the scratch path - 0;  (3) shapes: a JWT, "Authorization: Basic|Bearer <value>";
#  (4) S7.c: an /actuator/env document held whole or in part - a "propertySources" / "activeProfiles" JSON key, or a "value":"…" pair whose value
#      is not Boot's mask "******" - 0.
# PLANTS (PLANT=1): a 32-hex secret file written WITHOUT a final newline + a file holding that value, and a file holding one "value":"…" line
# with a non-mask value - BOTH must HIT, else the scan is broken (exit 2). usage: P=... [PLANT=1] bash scan42.sh FILE...   Prints counts only.
set -u; : "${P:?}"
pl=()
if [ "${PLANT:-0}" = 1 ]; then mkdir -p "$P/run/PLANT/secrets"; (umask 077; openssl rand -hex 16 | tr -d '\n' > "$P/run/PLANT/secrets/nonl")
  (umask 077; { echo "a capture line"; cat "$P/run/PLANT/secrets/nonl"; echo; } > "$P/plant-value.txt"; echo '  {"property":{"source":"x","value":"abc123notmask"}}' > "$P/plant-env.txt")
  pl=("$P/plant-value.txt" "$P/plant-env.txt"); fi
vals=$(mktemp "$P/scanvals.XXXX"); chmod 600 "$vals"
find "$P/run" -type f \( -path '*/secrets/*' -o -path '*/hdr/*' -o -name 'jar*' \) 2>/dev/null | while read -r f; do
  case "$f" in */jar*) sed 's/^#HttpOnly_//' "$f" | awk '!/^#/ && NF>=7 {print $7}';;
    *) tr -d '\n' < "$f" | sed 's/^{noop}//'; echo; sed -E 's/^[A-Za-z-]+: //' "$f"; echo;; esac; done | awk 'length($0)>=16' | sort -u > "$vals"
find "$P/run" -path '*/hdr/*' -type f 2>/dev/null | while read -r f; do sed 's/^Authorization: Basic //' "$f"; done | awk 'length($0)>=16' | sort -u >> "$vals"
find "$P/run" -type f -name shutdown-token 2>/dev/null | while read -r f; do v=$(tr -d '\n' < "$f")
  printf '%s' "$v" | md5; printf '%s\n' "$v" | md5; printf '%s' "$v" | shasum -a 1 | cut -d' ' -f1; printf '%s' "$v" | shasum -a 256 | cut -d' ' -f1
  printf '%s\n' "$v" | shasum -a 256 | cut -d' ' -f1; printf '%s' "$v" | base64; done | sort -u >> "$vals"
echo "generated values (and token digests) to look for: $(wc -l < "$vals" | tr -d ' ')"
hits=0; ph=0
for f in "$@" ${pl[@]+"${pl[@]}"}; do
  n=$(grep -cFf "$vals" "$f" 2>/dev/null); p=$(grep -cE "/privat[e]/tmp/|tm[p]/claude-[0-9]" "$f" 2>/dev/null)
  j=$(grep -cE 'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.' "$f" 2>/dev/null); a=$(grep -ciE 'Authorization: (Basic|Bearer) [A-Za-z0-9+/=._-]{8,}' "$f" 2>/dev/null)
  e=$(grep -cE '"(propertySources|activeProfiles)"|"value" *: *"([^*"][^"]*|\*{1,5}|\*{7,})"' "$f" 2>/dev/null)
  case "$f" in "$P"/plant-*) [ "$n$e" != 00 ] && { echo "PLANT $(basename "$f") HIT: values $n · env document $e"; ph=$((ph+1)); } || echo "PLANT $(basename "$f") NOT HIT"; continue;; esac
  [ "$n$p$j$a$e" != 00000 ] && { echo "HIT $(basename "$f"): values $n · scratch path $p · jwt $j · auth header $a · env document $e"; hits=1; }
done
rm -f "$vals" "$P/plant-value.txt" "$P/plant-env.txt"; rm -rf "$P/run/PLANT"
echo "files scanned: $# · $( [ $hits = 0 ] && echo 'CLEAN (0 generated values or token digests, 0 scratch paths, 0 JWTs, 0 auth headers, 0 env documents)' || echo HITS)${pl[0]+ · plants hit $ph of 2}"
[ "${PLANT:-0}" = 1 ] && [ $ph != 2 ] && { echo "A PLANT PASSED - scan broken"; exit 2; }
exit $hits
