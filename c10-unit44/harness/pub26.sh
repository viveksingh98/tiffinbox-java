#!/bin/bash
# pub26.sh REPO — Course 9 unit 26's own captures that need no build, no JVM and no day rule (counts promise readers readme next stale), each made
# EXACTLY as c9-unit26/receipts.sh's cap() makes it (its header echo + harness/chk26.py <mode>, masked by its mask()); md5 against the PUBLISHED
# receipts.md5 line (git show 31a9744:c9-unit26/receipts.md5). OUT=prefix keeps each capture (OUT.<name>).
set -u; R=$(cd "$1" && pwd); U="$R/c9-unit26"; UP="$R"; cd "$U"
export TRACK_DIR="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek" T9="$HOME/Desktop/PromptVidya-Automation" LC_ALL=C
mask() { sed -e "s#$U#<unit>#g" -e "s#$UP#<repo>#g" -e "s#$HOME#~#g"; }
chk() { python3 -I -B harness/chk26.py "$@"; }
PUBM=$(git -C "$R" show 31a9744:c9-unit26/receipts.md5)
for n in counts promise readers readme next stale; do
  case $n in counts) h="== counts: the course's numbers, each read off its file on the day (S5.7, R.579)";; promise) h="== promise: Course 8 unit 28's hand-off read back (LED C9-10, C9-10b)";;
    readers) h="== readers: every reader of the root README, classed (R.580); the readers of the Course 8 files the pin edits (D3)";; readme) h="== readme: the root README, once (C3 (a))";;
    next) h="== next: Course 10 by title (C9-13)";; stale) h="== stale: the sentences the pin makes stale, each with its disposition (D7)";; esac
  o=$( { echo "$h"; chk $n; [ $n = stale ] && echo "  disposition: c8-unit28/README.md :62 told by the dated paragraph beside it; the readme block republished; every other hit left - a frozen measurement of its own day"; true; } 2>&1 | mask ); e=$(printf '%s\n' "$o" | grep -c '^FAIL'); m=$(printf '%s\n' "$o" | md5 -q); w=$(printf '%s\n' "$PUBM" | awk -v n=$n '$1 == n { print $2 }')
  printf '%s\n' "$o" > "${OUT:-$PWD/.x}.$n"
  echo "  $n: md5 $m · published $w · = published: $([ "$m" = "$w" ] && echo yes || echo no) · FAIL lines $e"
done
