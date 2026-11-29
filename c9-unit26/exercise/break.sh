#!/bin/bash
# break.sh COPY: COPY (a full clone of this repository whose root README.md carries the Course 9 section) gets c8-unit28's reader
# as unit 25's commit shipped it - receipts.sh, harness/chk28.py and receipts.md5 of e6a0ce1, the README read live. Never run it in
# the repository you work in.
set -eu
COPY=$(cd "$1" && pwd -P)
[ "$(git -C "$COPY" rev-parse --show-toplevel)" = "$COPY" ] || { echo "break.sh: $COPY is not a clone's top folder"; exit 2; }
for f in c8-unit28/receipts.sh c8-unit28/harness/chk28.py c8-unit28/receipts.md5; do git -C "$COPY" show "e6a0ce1:$f" > "$COPY/$f"; done
chmod +x "$COPY/c8-unit28/receipts.sh"
echo "broken: c8-unit28's receipts.sh, harness/chk28.py and receipts.md5 as e6a0ce1 shipped them (the README read live)"
