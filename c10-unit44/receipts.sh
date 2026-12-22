#!/bin/bash
# c10-unit44/receipts.sh — Course 10 unit 44 "What's Next: Proving It Stays Working": the unit's runs of record (bash 3.2 and 5.x). Run from
# anywhere: bash c10-unit44/receipts.sh   (needs: git, python3, perl-free; awk, md5, zsh, openssl for the scan's plants). NO CODE CHANGE: no JVM,
# no Maven, no container, no port bound (unit 44's band 21830-21839 stays free; Course 9 unit 26's own band is not used).
# Captures (.r-<name>.out, md5 in receipts.md5): edit (the edit set's files against b402642 = unit 43's commit, and edit44.py re-applied to
# b402642's files reproducing them byte for byte) · counts (harness/derive44.sh: the registry, the roadmap, the anchor's tests per runner, Course
# 9 unit 26's close) · promise (harness/promise44.py: the opening CHECK and its PLANT) · readers (harness/cls44.py and its PLANT) · pin
# (harness/pin44.sh: unit 26's awk line three ways, its prose gate, unit 26's own captures at b402642 and HEAD against the published md5s,
# the existence readers) · open (harness/open44.sh: the three open rows, the roadmap lines, the anchor README's paragraph and its readers) ·
# exercise (exercise/check.sh under bash AND zsh -f: broken, solution, the named wrong solution, a planted near-miss) · scan (harness/scan.sh,
# NAMED allow-lines, its plants) · chk (harness/chk44.py: each check, each red on its own plant). No date, load or commit hash in a capture:
# timing and load go to .r-<name>.run.
# Course 11 set-up (2026-12-10): the edit capture reads unit 44's OWN commit (git diff b402642 d67b024; the generator against d67b024's
# files) and then lists, apart, what changed after it (d67b024 -> the working tree: the Course 10 repo fixes of that set-up).
# Course 11 unit 26 (2026-12-22): the root README gained its Course 11 section, so every read of it here is pinned to d67b024, and the edit capture's
# list of what changed after d67b024 ends at 2b9eb54, this unit's last commit (its printed label is unchanged: the published bytes).
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"; R=$(cd .. && pwd); H="$U/harness"; LT="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" LC_ALL=C
P=$(mktemp -d "${TMPDIR:-/tmp}/c10u44.XXXXXX"); export P; trap 'rm -rf "$P"' EXIT
pub() { sed -E "s#$P#<P>#g; s#$R#<repo>#g; s#$HOME#<HOME>#g" "$1" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run; log all "start · bash $BASH_VERSION"
EF="README.md c9-unit26/receipts.sh c9-unit26/harness/chk26.py c9-unit26/receipts.md5 c9-unit26/README.md c10-tiffinbox/README.md"
# ---- edit
{ echo "THE EDIT SET against b402642 (unit 43's commit), at unit 44's commit d67b024: files changed outside c10-unit44/ (git diff --numstat b402642 d67b024)"
  git -C "$R" diff --numstat b402642 d67b024 -- . ':!c10-unit44' | sed 's/^/  /'
  echo "  files changed outside c10-unit44/: $(git -C "$R" diff --name-only b402642 d67b024 -- . ':!c10-unit44' | wc -l | tr -d ' ') · the edit set's six: $(for f in $EF; do git -C "$R" diff --quiet b402642 d67b024 -- "$f" || echo x; done | wc -l | tr -d ' ') · any other path: $(git -C "$R" diff --name-only b402642 d67b024 -- . ':!c10-unit44' | grep -vxF "$(printf '%s\n' $EF)" | wc -l | tr -d ' ')"
  echo "  c10-tiffinbox/ changed outside its README.md: $(git -C "$R" diff --name-only b402642 d67b024 -- c10-tiffinbox | grep -vxF c10-tiffinbox/README.md | wc -l | tr -d ' ') (no code, no test)"
  bash "$H/derive44.sh" "$R" > "$P/dv.txt" 2> /dev/null
  S="$P/edit base"; git clone -q --shared --no-checkout "$R" "$S" && git -C "$S" checkout -q b402642 -- $EF
  python3 -I "$H/edit44.py" "$S" "$P/dv.txt" | sed -E 's/ · chk26\.py md5 [0-9a-f]{32}$//; s/^/  re-applied to b402642: /'
  for f in $EF; do echo "  $f: the generator's output = the working file: $(git -C "$R" show "d67b024:$f" | cmp -s "$S/$f" - && echo yes || echo no)"; done
  echo "  the root README's new section (as filled):"; awk '/^## Course 10 — /{ f = 1 } f && /^Videos publish/ { exit } f { print "    | " $0 }' <(git -C "$R" show d67b024:README.md)
  echo "  the root README, git diff --numstat b402642: $(git -C "$R" diff --numstat b402642 d67b024 -- README.md | awk '{print "+" $1 " -" $2}') · its lines removed: $(git -C "$R" diff b402642 d67b024 -- README.md | grep -cE '^-[^-]') (the three top lines) · 'starts from' in the new section: $(awk '/^## Course 10 — /{ f = 1 } f && /^Videos publish/ { exit } f' <(git -C "$R" show d67b024:README.md) | grep -c 'starts from')"
  echo "AFTER unit 44's commit (the Course 11 set-up's Course 10 repo fixes): files changed d67b024 -> the working tree outside c10-unit44/ (git diff --numstat d67b024)"
  git -C "$R" diff --numstat d67b024 2b9eb54 -- . ':!c10-unit44' | sed 's/^/  /'
  echo "  c10-tiffinbox/ changed after d67b024: $(git -C "$R" diff --name-only d67b024 -- c10-tiffinbox | wc -l | tr -d ' ') · the root README changed after d67b024: $(git -C "$R" diff --name-only d67b024 2b9eb54 -- README.md | wc -l | tr -d ' ')"
} > "$P/edit.txt" 2>&1; pub "$P/edit.txt" edit; log edit end
# ---- counts, promise, readers
bash "$H/derive44.sh" "$R" > "$P/counts.txt" 2>> "$U/.r-counts.run"; pub "$P/counts.txt" counts; log counts end
{ python3 -I -B "$H/promise44.py"; echo "promise44 exit $?"; } > "$P/promise.txt" 2>&1; pub "$P/promise.txt" promise
{ echo "READERS (harness/cls44.py, the S7B probe's classifier; files at HEAD read with git cat-file)"; python3 -I -B "$H/cls44.py" "$LT" "$R"
  printf '%s\n' 'x = git("show", "HEAD:README.md")   # PLANT' > "$P/plant44.py"
  echo "-- PLANT (one temp file with a git show HEAD:README.md line added to the list: ROOT must read +1)"; python3 -I -B "$H/cls44.py" "$LT" "$R" "$P/plant44.py" | sed -n 1p
  echo "-- the exercise/ scripts of D at HEAD naming README (RED #1153's search widened to exercise/): $(git -C "$R" grep -l -E '\.\./README\.md|show [^ ]*:README\.md' HEAD -- '*/exercise/*.sh' ':!c10-unit44' | sed 's/^HEAD://' | paste -sd' ' -)"
} > "$P/readers.txt" 2>&1; pub "$P/readers.txt" readers; log readers end
# ---- pin, open
bash "$H/pin44.sh" "$R" > "$P/pin.txt" 2>&1; pub "$P/pin.txt" pin; log pin end
{ bash "$H/open44.sh" "$R"; echo "== (6) unit 43's live read of the anchor: c10-unit43/after = c10-tiffinbox byte for byte (diff -r): $(diff -r "$R/c10-unit43/after" "$R/c10-tiffinbox" > /dev/null 2>&1 && echo yes || echo no) · files that differ: $(diff -rq "$R/c10-unit43/after" "$R/c10-tiffinbox" 2>/dev/null | sed -E "s#$R/##g" | paste -sd' ' -)"; } > "$P/open.txt" 2>&1; pub "$P/open.txt" open; log open end
# ---- exercise: bash then zsh -f
{ echo "EXERCISE — exercise/check.sh: the learner's line on TWO trees (E = the edited README, O = today's = 31a9744's); PASS only on both = the pinned slice"
  for sh in bash zsh; do for v in broken solution wrong-course10-stop planted-near-miss; do
    if [ $sh = bash ]; then o=$(/bin/bash exercise/check.sh exercise/$v.line 2>&1); rc=$?; else o=$(/bin/zsh -f exercise/check.sh exercise/$v.line 2>&1); rc=$?; fi
    echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan
{ echo "SCAN (harness/scan.sh: the scratch path, JWT and auth-header shapes, any 32+ hex or 24+ char base64-shaped run outside a NAMED allow-line)"
  fl=$(cd "$U" && { ls .r-edit.out .r-counts.out .r-promise.out .r-readers.out .r-pin.out .r-open.out .r-exercise.out README.md receipts.sh; find harness exercise -type f | sort; } | tr '\n' ' ')
  mkdir -p "$P/added" "$P/root"; git -C "$R" show d67b024:README.md > "$P/root/README.md"; for f in c9-unit26/receipts.sh c9-unit26/harness/chk26.py c9-unit26/receipts.md5 c9-unit26/README.md; do git -C "$R" diff -U0 b402642 -- "$f" | grep -E '^\+[^+]' > "$P/added/$(echo $f | tr / _).added"; done
  echo "(the root README and the anchor README whole; of Course 9 unit 26's four files, the lines this commit ADDS — their other lines are the published lesson's)"
  ALLOWS=1 bash "$H/scan.sh" $fl "$P/root/README.md" ../c10-tiffinbox/README.md "$P"/added/*.added 2>&1 | sed -E "s#$P#<P>#g"
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk44.py" "$U" > "$P/chk.txt" 2>&1; echo "chk44 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in edit counts promise readers pin open exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
