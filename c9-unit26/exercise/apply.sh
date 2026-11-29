#!/bin/bash
# apply.sh COPY PINNED_DIR [VARIANT]: SOLUTION.md's edit applied to COPY's c8-unit28 - the PIN8 line and the four reads inside readme()
# (each copied from the pinned receipts.sh in PINNED_DIR, never retyped), then chk28.py's two lines (the reader's second step), then
# receipts.md5's readme line set from a re-run of the capture. VARIANT (the refused ones): three (one of the four reads left live) ·
# head (the pin names HEAD, not the commit) · labels (the shown labels rewritten too) · byhand (no edit; the md5 typed by hand) ·
# dollar (the reads pinned, the shown $ line left as it was).
set -eu
COPY=$(cd "$1" && pwd); P=$(cd "$2" && pwd); V=${3:-}; EX=$(cd "$(dirname "$0")" && pwd)
python3 -I - "$COPY/c8-unit28" "$P" "$V" <<'PY'
import sys
c, p, v = sys.argv[1], sys.argv[2], sys.argv[3]
S = open(c + "/receipts.sh", encoding="utf-8").read().split("\n"); N = open(p + "/receipts.sh", encoding="utf-8").read().split("\n")
K = open(c + "/harness/chk28.py", encoding="utf-8").read().split("\n"); KN = open(p + "/harness/chk28.py", encoding="utf-8").read().split("\n")
if v == "byhand": sys.exit(0)
pin = [l for l in N if l.startswith("PIN8=")]; assert len(pin) == 1, "the pinned receipts.sh has one PIN8 line"
if v == "head": pin = ["PIN8=HEAD" + pin[0][len("PIN8=7698e93"):]]
b = S.index(next(l for l in S if l.startswith("BASE="))); S.insert(b + 1, pin[0])
a0 = next(i for i, l in enumerate(S) if l.startswith("readme() {")); a1 = S.index('CHH=""; cap readme readme')
n0 = next(i for i, l in enumerate(N) if l.startswith("readme() {")); n1 = N.index('CHH=""; cap readme readme')
old, new = S[a0:a1 + 1], N[n0:n1 + 1]; assert len(old) == len(new), "readme() has the same number of lines in both files"
moved = [i for i in range(len(old)) if old[i] != new[i]]; assert len(moved) == 4, ("four reads differ", len(moved))
for k, i in enumerate(moved):
    if v == "three" and k == 2: continue
    if v == "dollar" and "view28" in new[i]: S[a0 + i] = old[i].replace("view28 ../README.md", "view28 .harness/readme-after.md"); continue
    S[a0 + i] = new[i]
if v == "labels":
    for i in range(a0, a1):
        if "6 · the README as it is now, read live by this unit" in S[i]: S[i] = S[i].replace("read live by this unit", "read at its pinned commit by this unit")
open(c + "/receipts.sh", "w", encoding="utf-8").write("\n".join(S))
ki = next(i for i, l in enumerate(K) if l == '    i = L.index("$ cat ../README.md")')
K[ki:ki + 2] = KN[ki:ki + 3]
open(c + "/harness/chk28.py", "w", encoding="utf-8").write("\n".join(K))
PY
if [ "$V" = byhand ]; then sed -e 's/^readme [0-9a-f]*$/readme 8dfaf66f07e38bbbb19dddc1605dbe1b/' "$COPY/c8-unit28/receipts.md5" > "$COPY/c8-unit28/receipts.md5.n"
else h=$("$EX/rd.sh" "$COPY" "$COPY/.ex-apply" | cut -d' ' -f1); sed -e "s/^readme [0-9a-f]*\$/readme $h/" "$COPY/c8-unit28/receipts.md5" > "$COPY/c8-unit28/receipts.md5.n"; rm -rf "$COPY/.ex-apply"; fi
mv "$COPY/c8-unit28/receipts.md5.n" "$COPY/c8-unit28/receipts.md5"
echo "applied${V:+ (refused variant: $V)}"
