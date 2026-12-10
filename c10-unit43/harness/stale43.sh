#!/bin/bash
# stale43.sh — ev43: the stale-reader hunt for the closure. Every git-tracked script / checker in D (frozen before/ and after/ trees and
# c10-tiffinbox's own files aside) that names the route GET /api/v1/customers (the list, not /{name}); of those, each one that names
# c10-tiffinbox at all, with every such line (file:line) - a LIVE reader would build or start c10-tiffinbox; an equality line
# ("after/ = c10-tiffinbox", a tree hash) reads no route. PLANT=1 adds a temp file that starts ../c10-tiffinbox's jar and reads the list ->
# it must be listed as a live candidate. usage: D=... bash stale43.sh
set -u; : "${D:?}"; cd "$D"; pd=
pat='/api/v1/customers([^/{A-Za-z]|$)'
fl=$(git grep -l -E "$pat" -- '*.sh' '*.py' '*.mjs' ':!*/before/*' ':!*/after/*' ':!c10-tiffinbox/*')
if [ "${PLANT:-0}" = 1 ]; then pd=$(mktemp -d); printf 'java -jar ../c10-tiffinbox/tiffinbox-web/target/tiffinbox-web-1.0.0.jar &\ncurl http://127.0.0.1:1/api/v1/customers\n' > "$pd/plant43.sh"; fl="$fl
$pd/plant43.sh"; fi
echo "stale43 at $(git rev-parse --short HEAD): scripts naming the list route: $(echo "$fl" | grep -c .) · of them naming c10-tiffinbox: $(for f in $fl; do grep -l 'c10-tiffinbox' "$f"; done 2>/dev/null | grep -c .)"
for f in $fl; do grep -q 'c10-tiffinbox' "$f" || continue
  live=$(grep -nE 'c10-tiffinbox[^ ]*/(tiffinbox-web|target)|cd [^;]*c10-tiffinbox|java .*c10-tiffinbox' "$f" | grep -vE 'byte for byte|tree[0-9]+\.py hash|rev-parse' | head -3)
  echo "  ${f#$pd/}: c10-tiffinbox lines $(grep -n 'c10-tiffinbox' "$f" | cut -d: -f1 | paste -sd, -) · live (builds / starts c10-tiffinbox): $([ -n "$live" ] && echo "YES $(echo "$live" | cut -d: -f1 | paste -sd, -)" || echo no - equality / comment / tree-hash lines only)"; done
[ -n "${pd:-}" ] && rm -rf "$pd"; true
