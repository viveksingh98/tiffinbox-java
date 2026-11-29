#!/bin/bash
# rd.sh COPY OUT: c8-unit28's readme capture alone, cut out of COPY's own c8-unit28/receipts.sh (its mask(), its helpers and readme(),
# the cut BLUE B1's rd.sh made), three rounds in COPY/c8-unit28, each masked by its own mask(); writes OUT/readme.1-3 and OUT/chk.out
# (COPY's harness/chk28.py readme on round 1) and prints the three md5s. COPY is a full clone of this repository (never the repository
# you work in: the capture rewrites COPY/c8-unit28/.harness). Offline, no JVM, no Maven.
set -u
export LC_ALL=C
COPY=$(cd "$1" && pwd) || exit 2; mkdir -p "$2"; OUT=$(cd "$2" && pwd)
cd "$COPY/c8-unit28" || exit 2
U="$PWD"; UP="$(cd .. && pwd)"; ME="$(id -un)"; G=/usr/bin/grep; pid=""; mpid=""; hpid=""
exec 3>&1
die() { echo "  *** $* ***" >&3; exit 1; }
BASE=$(sed -n 's/^BASE=\([0-9a-f]*\) .*/\1/p' receipts.sh); PIN8=$(sed -n 's/^PIN8=\([0-9A-Za-z]*\) .*/\1/p' receipts.sh)
PIN7=$(sed -n 's/^PIN7=\([0-9a-f]*\) .*/\1/p' ../c7-unit40/receipts.sh)
python3 -I -c '
import sys
L = open("receipts.sh", encoding="utf-8").read().split("\n")
a = next(i for i, l in enumerate(L) if l.startswith("mask() {")); b = next(i for i in range(a, len(L)) if L[i] == "    print }'"'"'; }")
c = next(i for i, l in enumerate(L) if l.startswith("# ---- helpers")); d = next(i for i, l in enumerate(L) if l == "CHH=\"\"; cap readme readme")
sys.stdout.write("\n".join(L[a:b + 1] + L[c:d]) + "\n")' > "$OUT/fns.sh" || exit 3
rm -rf .harness; mkdir -p .harness; git -C .. show $BASE:c7-unit40/harness/chk40.py > .harness/rs-chk40-shipped.py
eval "$(cat "$OUT/fns.sh")"
for i in 1 2 3; do mkdir -p .harness; git -C .. show $BASE:c7-unit40/harness/chk40.py > .harness/rs-chk40-shipped.py; readme > .harness/cap.raw 2>&1; mask < .harness/cap.raw > "$OUT/readme.$i"; done
e=0; python3 -I -B harness/chk28.py readme "$OUT/readme.1" > "$OUT/chk.out" 2>&1 || e=$?
echo "$(md5 -q "$OUT/readme.1") $(md5 -q "$OUT/readme.2") $(md5 -q "$OUT/readme.3") chk28=$e ok=$($G -c '^ok ' "$OUT/chk.out") fail=$($G -c '^FAIL ' "$OUT/chk.out")"
rm -rf .harness
