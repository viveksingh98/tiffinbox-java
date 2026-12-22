#!/bin/bash
# check.sh YAML [CONTRACT] — Course 11 unit 19's exercise check (bash 3.2). YAML = your tiffinbox-web application.yaml; CONTRACT (optional)
# = a contract file in place of the shipped one. It READS first (is the contract the shipped one, byte for byte? which near miss does an
# edited contract match?), then RUNS: a copy of ../after/ with your files, offline, `-pl tiffinbox-web -am test` for the generated contract
# test and OpenApiSpecTest only, and prints the result lines of the Surefire XML. SOLVED only when the contract is the shipped one AND the
# contract test ran and is green AND OpenApiSpecTest is green. An edited contract is NOT SOLVED whatever its colour (the run is still printed).
# NO VERDICT (exit 2, one message) when nothing was judged: an answer it cannot read or copy (the copy would keep the lesson's own application.yaml, and that
# one is green), no offline Maven seed, or a Maven run that never reached both tests. A result counts only if THIS run wrote it: the copy starts without
# any target/ folder. If the run with your files does not reach both tests, the lesson's own files are run the same way: they pass = NOT
# SOLVED (your files keep a test from running); they do not = this machine cannot run the check. Needs: a Mac, JDK 25, mvn, the seed m2-seed-c11-s4 (SEED=...).
set -u
X="$(cd "$(dirname "$0")" && pwd)"; U="$(cd "$X/.." && pwd)"; L="${CHK_LABEL:-ANSWER}"
refuse() { echo "check.sh: $1. Nothing was judged." >&2; exit 2; }
HOW="from the unit folder: bash exercise/check.sh exercise/application.yaml"
F="${1:-}"; [ -n "$F" ] || refuse "no answer file named ($HOW)"
for f in "$F" ${2:+"$2"}; do [ -f "$f" ] && [ -r "$f" ] || refuse "cannot read the answer file '$f' ($HOW)"; done
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u19x.XXXXXX)"; trap 'rm -rf "${P:?}"' EXIT; fi; export P
. "$U/harness/lib19.sh"
[ -d "$SEED" ] || refuse "the course's offline Maven seed is missing; it is not in the repository; set SEED=<the folder m2-seed-c11-s4>"
C0="$U/after/tiffinbox-web/src/test/resources/contracts/ravi_reads_his_record.yml"
C="${2:-$C0}"
if cmp -s "$C" "$C0"; then R="the contract is the shipped one"; ED=no
else ED=yes
  # RED #581 (EV19-FIX): name what the edit IS — which of the shipped body's four fields the contract no longer holds (a type match on the
  # four fields was never measured, so it has no name here)
  del=""; for f in name mealsPerDay pricePerMeal mealType; do grep -qE "^    $f:" "$C" || del="$del $f"; done
  n=$(echo $del | wc -w | tr -d ' ')
  if [ "$n" = 3 ] && grep -qE '^    name:' "$C"; then R="REFUSED by name: the contract was cut down to the one field name (three fields deleted:$del) — it no longer says what the consumer reads"
  elif [ "$n" != 0 ]; then R="REFUSED by name: the contract was cut down ($n of its four fields deleted:$del) — it no longer says what the consumer reads"
  else R="REFUSED by name: the contract was edited (the exercise fixes the producer, not the promise)"; fi
fi
echo "$L file: reading: $R"
# tree NAME — a copy without any target/ folder; go TREE NAME — the one Maven run, "NAME rc=N"; ran TREE NAME "NAME rc=N" — rc 0, BUILD SUCCESS, both tests reported
tree() { local t; t=$(wtree "$1"); find "$t" -type d -name target -prune -exec rm -rf {} + ; echo "$t"; }
go() { m19 "$1" "$2" -pl tiffinbox-web -am test -Dtest=ContractVerifierTest,OpenApiSpecTest -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true; }
ran() { [ "$3" = "$2 rc=0" ] && grep -q "BUILD SUCCESS" "$P/logs/$2.log" && [ "$(sf "$1" --watch | grep -cE "^  (ContractVerifierTest|OpenApiSpecTest): (GREEN|RED) ")" = 2 ]; }
T=$(tree "check-$L"); [ -d "$T" ] && [ -z "$(find "$T" -type d -name target)" ] || refuse "could not make a clean copy of the lesson's tree"
put() { cp "$1" "$T/$2" && cmp -s "$1" "$T/$2" || refuse "could not copy the answer file '$1' into the tree"; }
put "$F" tiffinbox-web/src/main/resources/application.yaml; put "$C" tiffinbox-web/src/test/resources/contracts/ravi_reads_his_record.yml
r=$(go "$T" "check-$L"); STOP=no
if ! ran "$T" "check-$L" "$r"; then
  STOP=yes; why=$(grep -m1 "^\[ERROR\]" "$P/logs/check-$L.log" || head -1 "$P/logs/check-$L.log" | grep -v "^\[INFO\]"); K=$(tree "control-$L"); k=$(go "$K" "control-$L")
  ran "$K" "control-$L" "$k" && [ "$(sf "$K" --watch | grep -cE "^  (ContractVerifierTest|OpenApiSpecTest): GREEN ")" = 2 ] ||
    refuse "Maven did not run both tests, not even with the lesson's own files (JAVA_HOME=$JAVA_HOME, SEED=$SEED${why:+; Maven: $(echo "$why" | cut -c1-240)})"
fi
echo "$L file: run: $(echo "$r" | sed 's/^check-[A-Za-z0-9-]* //') · BUILD SUCCESS $(grep -c 'BUILD SUCCESS' "$P/logs/check-$L.log") · Downloading from $(grep -c 'Downloading from' "$P/logs/check-$L.log")"
sf "$T" --watch | sed "s/^/$L file: /"
[ "$STOP" = no ] || echo "$L file: with your files the two tests do not both run; with the lesson's own files they run and pass${why:+. Maven: $(echo "$why" | cut -c1-240)}"
cg=$(sf "$T" --watch | grep -c '^  ContractVerifierTest: GREEN (0 of 1)$'); og=$(sf "$T" --watch | grep -c '^  OpenApiSpecTest: GREEN (0 of 1)$')
if [ "$STOP" = no ] && [ "$ED" = no ] && [ "$cg" = 1 ] && [ "$og" = 1 ]; then V=SOLVED; else V="NOT SOLVED"; fi
echo "$L file: verdict: $V (contract the shipped one: $( [ $ED = no ] && echo yes || echo no) · contract test green: $( [ $cg = 1 ] && echo yes || echo no) · OpenApiSpecTest green: $( [ $og = 1 ] && echo yes || echo no))"
rm -rf "$P/m2-check-$L" "$P/work check-$L" "$P/m2-control-$L" "$P/work control-$L"
[ "$V" = SOLVED ]
