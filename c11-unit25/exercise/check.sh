#!/bin/bash
# check.sh WORKFLOW - Course 11 unit 25's exercise check (bash 3.2). WORKFLOW = your suite.yml. It judges three trees: the lesson's tree as it is (your workflow
# must be GREEN), the tree with one test removed from CustomerReadsTest, and the tree with that test removed and an empty one added to FeedTest (it must be RED
# on both). Maven's line must stay as shipped: it is run ONCE per tree, for every answer, and each time it says BUILD SUCCESS; your other run: lines are then
# executed, unedited, on the reports it wrote. SOLVED only when all three hold; otherwise it names the trees your step does not see. Needs Docker and the seed.
set -u
X="$(cd "$(dirname "$0")" && pwd)"; U="$(cd "$X/.." && pwd)"; L="${CHK_LABEL:-ANSWER}"; F="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u25x.XXXXXX)"; trap 'rm -rf "${P:?}"' EXIT; fi; export P   # its own scratch folder goes at every exit, also when lib25.sh finds no seed
. "$U/harness/lib25.sh"
mvnline() { python3 -I "$U/harness/workflow25.py" "$1" --list | grep -E '^    \| mvn '; }
want=$(mvnline "$X/answers/QUESTION.suite.yml"); got=$(mvnline "$F")
if [ "$want" != "$got" ]; then echo "$L file: verdict: NOT SOLVED - the Maven line is not the shipped one, or the file could not be read"; exit 1; fi
if [ "${CHK_BUILT:-0}" != 1 ]; then repo x; for v in full removed swapped; do [ $v = full ] && Q=$(wfroot full) || Q=$(wfroot $v $v); ( wfrun $v x "$X/answers/QUESTION.suite.yml" > /dev/null ); done; rm -rf "$P/m2-x"; fi
miss=""; blame=no
for v in full removed swapped; do
  case $v in full) s="the tree as it is";; removed) s="a test removed";; *) s="a test removed and another added";; esac
  rm -rf "${P:?}/wf $v/runner temp"; mkdir -p "$P/wf $v/runner temp"; m=$(grep -c '^\[INFO\] BUILD SUCCESS' "$P/wf $v/logs/suite-2.log")
  wfrun $v none "$F" --built > "$P/ex-$L-$v.txt" 2>&1; g=$(grep -c '^WORKFLOW GREEN' "$P/ex-$L-$v.txt"); r=$(grep -c '^WORKFLOW RED' "$P/ex-$L-$v.txt")
  if [ "$g" = 1 ]; then o=GREEN; elif [ "$r" = 1 ]; then o=RED; else o="DID NOT RUN"; fi
  echo "$L file: $s: Maven BUILD SUCCESS $m · your workflow $o"; grep -E '^    > +(missing|not filed|another count): ' "$P/ex-$L-$v.txt" | sed "s/^    > */$L file:   | /"
  if [ $v = full ]; then [ $o = GREEN ] || blame=yes; else [ $o = RED ] || miss="$miss${miss:+; }$s"; fi; done
if [ $blame = no ] && [ -z "$miss" ]; then W=SOLVED; T="green on the tree as it is, red on both others"; else W="NOT SOLVED"; T=""; [ $blame = yes ] && T="it is not green on the tree as it is"; [ -n "$miss" ] && T="$T${T:+; }it does not see: $miss"; fi
echo "$L file: verdict: $W - $T"
[ "$W" = SOLVED ]
