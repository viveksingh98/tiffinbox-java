#!/bin/bash
# count41.sh — ev41 BLOCK (3): the S7 probe's derive44.sh section (3) - the anchor's test classes and @Test lines per runner (surefire's
# default-test = not *IT; the second surefire execution container-tests = *IT) per module - applied to a TREE's files instead of
# `git show HEAD:` (the edited tree is not yet a commit when it is counted; the same loop, the same case patterns). A PLANT (PLANT=1): a temp
# FooPlantTest.java with one @Test is added to tiffinbox-web's file list -> its default-test count must rise by 1 class / 1 @Test.
# usage: bash count41.sh TREE
set -u; t=$1
for m in tiffinbox-web tiffinbox-client tiffinbox-issuer tiffinbox-core; do
  fl=$( [ -d "$t/$m/src/test" ] && find "$t/$m/src/test" -name '*.java' | sort)
  [ "${PLANT:-0}" = 1 ] && [ $m = tiffinbox-web ] && { pd=$(mktemp -d); printf 'class FooPlantTest {\n    @Test void p() {}\n}\n' > "$pd/FooPlantTest.java"; fl="$fl
$pd/FooPlantTest.java"; }
  [ -n "$fl" ] || { echo "  $m: no test tree"; continue; }
  ut=0; uc=0; it=0; ic=0
  for f in $fl; do n=$(grep -cE '^\s*@Test\b' "$f"); [ "$n" = 0 ] && continue
    case $f in *IT.java) it=$((it+n)); ic=$((ic+1));; *Test.java|*Tests.java|*/Test*.java|*TestCase.java) ut=$((ut+n)); uc=$((uc+1));; *) echo "  $m: @Test in a file neither runner includes: ${f##*/}";; esac; done
  echo "  $m: default-test (surefire, not *IT) $uc classes / $ut @Test lines · container-tests (surefire's second execution, *IT) $ic classes / $it @Test lines"
  [ -n "${pd:-}" ] && rm -rf "$pd"; pd=
done
