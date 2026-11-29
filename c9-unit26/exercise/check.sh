#!/bin/bash
# check.sh COPY: c8-unit28's readme capture in COPY (rd.sh, three rounds) on COPY's README as it is, then on the README as 7698e93 left
# it, then back. PASS when (1) the capture's md5 is one md5 on both READMEs, (2) it differs from the published capture (7698e93's
# c8-unit28/README.md block) in exactly one line, its shown $ line, (3) that line names a ref that is the commit 7698e93, (4)
# receipts.md5's readme line is the md5 the run printed, and (5) COPY's chk28.py readme passes. Each failure ends with its FAIL line.
set -u
export LC_ALL=C
COPY=$(cd "$1" && pwd); EX=$(cd "$(dirname "$0")" && pwd); W="$COPY/.ex-check"; rm -rf "$W"; mkdir -p "$W"
cp "$COPY/README.md" "$W/readme-now.md"
r1=$("$EX/rd.sh" "$COPY" "$W/now") || { echo "FAIL (0) the capture did not run"; exit 1; }
git -C "$COPY" show 7698e93:README.md > "$COPY/README.md"
r2=$("$EX/rd.sh" "$COPY" "$W/then") || { cp "$W/readme-now.md" "$COPY/README.md"; echo "FAIL (0) the capture did not run"; exit 1; }
cp "$W/readme-now.md" "$COPY/README.md"
git -C "$COPY" show 7698e93:c8-unit28/README.md | awk '/^### 1 · readme/ { h = 1 } h && /^```text$/ { f = 1; next } f && /^```$/ { exit } f' > "$W/published"
h1=${r1%% *}; h2=${r2%% *}; hp=$(md5 -q "$W/published")
echo "the readme capture's md5 on the README as it is: $h1 (rounds: $(echo "$r1" | cut -d' ' -f1-3 | tr ' ' '/')) · on 7698e93's README: $h2 · the published capture: $hp"
n=0
[ "$h1" = "$h2" ] && [ "$(echo "$r1" | cut -d' ' -f1-3 | tr ' ' '\n' | sort -u | wc -l | tr -d ' ')" = 1 ] || { echo "FAIL (1) the live read moved with the README"; n=$((n + 1)); }
diff "$W/published" "$W/now/readme.1" > "$W/d" ; nd=$(/usr/bin/grep -c '^[<>]' "$W/d")
echo "the lines that differ from the published capture: $nd"; /usr/bin/grep '^[<>]' "$W/d" | head -4 | cut -c1-120 | sed 's/^/  /'
dl=$(/usr/bin/grep '^> \$ ' "$W/d" | head -1)
if [ "$nd" != 2 ] || [ -z "$dl" ]; then
  if [ "$nd" = 0 ]; then echo "FAIL (2) the capture is the published one byte for byte: its shown \$ line still names the live read"
  else echo "FAIL (2) the capture differs from the published one in more than its \$ line"; fi; n=$((n + 1)); fi
ref=$(echo "$dl" | sed -n 's/^> \$ git -C \.\. show \([^:]*\):README\.md$/\1/p')
if [ -n "$dl" ]; then [ -n "$ref" ] && [ "$(git -C "$COPY" rev-parse "$ref" 2> /dev/null)" = "$(git -C "$COPY" rev-parse 7698e93)" ] || { echo "FAIL (3) the shown pin names '${ref:-?}', not the commit the capture measured (7698e93): it moves with the next commit"; n=$((n + 1)); }; fi
ml=$(awk '$1 == "readme" { print $2 }' "$COPY/c8-unit28/receipts.md5")
[ "$ml" = "$h1" ] || { echo "FAIL (4) receipts.md5's readme line ($ml) is not the md5 this run printed ($h1)"; n=$((n + 1)); }
k=$(echo "$r1" | cut -d' ' -f4-); echo "chk28.py readme on round 1: $k"
case "$k" in "chk28=0 "*) ;; *) echo "FAIL (5) chk28.py readme does not pass: $(/usr/bin/grep '^FAIL' "$W/now/chk.out" | cut -c1-100 | paste -sd';' -)"; n=$((n + 1));; esac
rm -rf "$W"
[ "$n" = 0 ] && echo "PASS: one md5 on the README before and after, the published capture but its \$ line" && exit 0
exit 1
