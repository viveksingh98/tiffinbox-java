#!/bin/bash
# check.sh YAML [CONTRACT] — Course 11 unit 19's exercise check (bash 3.2). YAML = your tiffinbox-web application.yaml; CONTRACT (optional)
# = a contract file in place of the shipped one. It READS first (is the contract the shipped one, byte for byte? which near miss does an
# edited contract match?), then RUNS: a copy of ../after/ with your files, offline, `-pl tiffinbox-web -am test` for the generated contract
# test and OpenApiSpecTest only, and prints the result lines of the Surefire XML. SOLVED only when the contract is the shipped one AND the
# contract test ran and is green AND OpenApiSpecTest is green. An edited contract is NOT SOLVED whatever its colour (the run is still printed).
set -u
X="$(cd "$(dirname "$0")" && pwd)"; U="$(cd "$X/.." && pwd)"; L="${CHK_LABEL:-ANSWER}"
OWNP=no; if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u19x.XXXXXX)"; OWNP=yes; fi; export P
. "$U/harness/lib19.sh"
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
T=$(wtree "check-$L")
cp "$1" "$T/tiffinbox-web/src/main/resources/application.yaml"; cp "$C" "$T/tiffinbox-web/src/test/resources/contracts/ravi_reads_his_record.yml"
r=$(m19 "$T" "check-$L" -pl tiffinbox-web -am test -Dtest=ContractVerifierTest,OpenApiSpecTest -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true)
echo "$L file: run: $(echo "$r" | sed 's/^check-[A-Za-z0-9-]* //') · BUILD SUCCESS $(grep -c 'BUILD SUCCESS' "$P/logs/check-$L.log") · Downloading from $(grep -c 'Downloading from' "$P/logs/check-$L.log")"
sf "$T" --watch | sed "s/^/$L file: /"
cg=$(sf "$T" --watch | grep -c '^  ContractVerifierTest: GREEN (0 of 1)$'); og=$(sf "$T" --watch | grep -c '^  OpenApiSpecTest: GREEN (0 of 1)$')
if [ "$ED" = no ] && [ "$cg" = 1 ] && [ "$og" = 1 ]; then V=SOLVED; else V="NOT SOLVED"; fi
echo "$L file: verdict: $V (contract the shipped one: $( [ $ED = no ] && echo yes || echo no) · contract test green: $( [ $cg = 1 ] && echo yes || echo no) · OpenApiSpecTest green: $( [ $og = 1 ] && echo yes || echo no))"
rm -rf "$P/m2-check-$L" "$P/work check-$L"
[ "$OWNP" = yes ] && rm -rf "${P:?}"
[ "$V" = SOLVED ]
