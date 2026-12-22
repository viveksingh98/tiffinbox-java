# check.sh LINEFILE — Course 10 unit 44's exercise check (runs under bash and zsh -f: invoke as `bash check.sh F` or `zsh -f check.sh F`).
# The learner's line (one shell line, Course 9 unit 26's receipts.sh line 94: it writes the root README's Course 9 slice to .r-lock/c9sec.md)
# is run on TWO scratch trees, each a shared clone of this repository with its working README replaced: E = the EDITED README (this commit's,
# a Course 10 section inside) and O = TODAY's README as unit 26 measured it (31a9744's). Each tree's slice is compared with the pinned slice
# (31a9744's README, the same awk) byte for byte. PASS only if BOTH trees give the pinned bytes. A line that passes E and fails O is REFUSED BY
# NAME when its stop is '^## Course 10' (the named wrong solution). Prints line counts and yes / no only (no path, no time).
F=$1; X=$(cd "$(dirname "$0")" && pwd); REPO=$(cd "$X/../.." && pwd); S=$(mktemp -d "${TMPDIR:-/tmp}/ex44 two trees.XXXXXX")
sl() { awk '/^## Course 9 — /{ f = 1 } f && /^Videos publish/ { exit } f { print }'; }
git -C "$REPO" show 31a9744:README.md | sl > "$S/want.md"
LINE=$(head -1 "$F")
for t in E O; do
  git clone -q --shared --no-checkout "$REPO" "$S/$t" || { echo "FAIL the scratch clone"; rm -rf "$S"; exit 2; }
  if [ $t = E ]; then git -C "$REPO" show d67b024:README.md > "$S/$t/README.md"; else git -C "$REPO" show 31a9744:README.md > "$S/$t/README.md"; fi
  mkdir -p "$S/$t/c9-unit26/.r-lock"
  ( cd "$S/$t/c9-unit26" && eval "$LINE" ) 2> /dev/null
  touch "$S/$t/c9-unit26/.r-lock/c9sec.md"
done
nE=$(grep -c '^## Course 10 — ' "$S/E/README.md"); nO=$(grep -c '^## Course 10 — ' "$S/O/README.md")
[ "$nE" = 1 ] && [ "$nO" = 0 ] || { echo "FAIL the two trees are not the edited and today's README (Course 10 sections $nE / $nO)"; rm -rf "$S"; exit 2; }
eE=no; cmp -s "$S/E/c9-unit26/.r-lock/c9sec.md" "$S/want.md" && eE=yes
eO=no; cmp -s "$S/O/c9-unit26/.r-lock/c9sec.md" "$S/want.md" && eO=yes
lE=$(wc -l < "$S/E/c9-unit26/.r-lock/c9sec.md" | tr -d ' '); lO=$(wc -l < "$S/O/c9-unit26/.r-lock/c9sec.md" | tr -d ' '); lw=$(wc -l < "$S/want.md" | tr -d ' ')
row="pinned slice $lw lines · tree E (edited README) $lE lines, = pinned: $eE · tree O (today's README) $lO lines, = pinned: $eO"
rm -rf "$S"
if [ $eE = yes ] && [ $eO = yes ]; then echo "PASS · $row"; exit 0; fi
if [ $eE = yes ] && printf '%s\n' "$LINE" | grep -qF '/^## Course 10/'; then
  echo "REFUSED BY NAME: the stop '^Videos publish' replaced by '^## Course 10' - it gives the pinned bytes on the edited tree only · $row"; exit 1; fi
echo "FAIL · $row"; exit 1
