#!/bin/bash
# check.sh YAML [CLIENT_TEST] [API_TEST] — Course 11 unit 20's exercise check (bash 3.2). YAML = your tiffinbox-web application.yaml; CLIENT_TEST and
# API_TEST (optional) = your CustomerPactTest.java and CustomerPactVerificationTest.java in place of the shipped ones. It READS first (are both
# tests the shipped ones, byte for byte? which near miss is an edited one?), then RUNS both on a copy of the harness tree, offline, and prints
# the result lines. SOLVED only when both tests are the shipped ones AND both ran and are green AND the pact file the client wrote is the filed
# one (harness/record). An edited test is NOT SOLVED whatever its colour (the run is still printed).
# NO VERDICT (exit 2, one message) when nothing was judged: an answer it cannot read or copy (the copy would keep the lesson's own application.yaml, and that
# one is green), no offline Maven seed, or a Maven run that never reached both tests. A result counts only if THIS run wrote it: the copy starts without
# any target/ folder. If the run with your files does not reach both tests, the lesson's own files are run the same way: they pass = NOT
# SOLVED (your files keep a test from running); they do not = this machine cannot run the check. Needs: a Mac, JDK 25, mvn, the seed m2-seed-c11-s4 (SEED=...).
set -u
X="$(cd "$(dirname "$0")" && pwd)"; U="$(cd "$X/.." && pwd)"; L="${CHK_LABEL:-ANSWER}"
refuse() { echo "check.sh: $1. Nothing was judged." >&2; exit 2; }
HOW="from the unit folder: bash exercise/check.sh exercise/application.yaml"
F="${1:-}"; [ -n "$F" ] || refuse "no answer file named ($HOW)"
for f in "$F" ${2:+"$2"} ${3:+"$3"}; do [ -f "$f" ] && [ -r "$f" ] || refuse "cannot read the answer file '$f' ($HOW)"; done
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u20x.XXXXXX)"; trap 'rm -rf "${P:?}"' EXIT; fi; export P
. "$U/harness/lib20.sh"
[ -d "$SEED" ] || refuse "the course's offline Maven seed is missing; it is not in the repository; set SEED=<the folder m2-seed-c11-s4>"
C0="$U/harness/src/client/CustomerPactTest.java"; V0="$U/harness/src/web/CustomerPactVerificationTest.java"; C="${2:-$C0}"; V="${3:-$V0}"; ED=no; R=""
if ! cmp -s "$C" "$C0"; then ED=yes; del=""
  for f in name mealsPerDay pricePerMeal mealType; do grep -q "(\"$f\"" "$C" || del="$del $f"; done
  if [ -n "$del" ]; then R="REFUSED by name: the client's test no longer names$del — the pact no longer says what the client reads"; else R="REFUSED by name: the client's test was edited"; fi; fi
if ! cmp -s "$V" "$V0"; then ED=yes
  if grep -q '^@IgnoreNoPactsToVerify' "$V" && ! grep -q '^@PactFolder("../tiffinbox-client/target/pacts")' "$V"; then R="${R}${R:+; }REFUSED by name: the verification ignores a missing pact file and reads another folder, one with no pact file in it — nothing is replayed"; else R="${R}${R:+; }REFUSED by name: the verification was edited"; fi; fi
echo "$L file: reading: ${R:-both tests are the shipped ones}"
# tree NAME — a copy without any target/ folder; go TREE NAME — the one Maven run, "NAME rc=N"; ran TREE NAME "NAME rc=N" — rc 0, BUILD SUCCESS, both tests reported
tree() { local t; t=$(wtree "$1"); find "$t" -type d -name target -prune -exec rm -rf {} + ; echo "$t"; }
go() { m20 "$1" "$2" -pl tiffinbox-client,tiffinbox-web -am test '-Dtest=CustomerPact*' -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true; }
ran() { [ "$3" = "$2 rc=0" ] && grep -q "BUILD SUCCESS" "$P/logs/$2.log" && [ "$(sf "$1" --watch | grep -cE "^  (CustomerPactTest|CustomerPactVerificationTest): (GREEN|RED) ")" = 2 ]; }
T=$(tree "check-$L"); [ -d "$T" ] && [ -z "$(find "$T" -type d -name target)" ] || refuse "could not make a clean copy of the lesson's tree"
put() { cp "$1" "$T/$2" && cmp -s "$1" "$T/$2" || refuse "could not copy the answer file '$1' into the tree"; }
put "$F" tiffinbox-web/src/main/resources/application.yaml
put "$C" tiffinbox-client/src/test/java/harness20/CustomerPactTest.java; put "$V" tiffinbox-web/src/test/java/harness20/CustomerPactVerificationTest.java
r=$(go "$T" "check-$L"); STOP=no
if ! ran "$T" "check-$L" "$r"; then
  STOP=yes; why=$(grep -m1 "^\[ERROR\]" "$P/logs/check-$L.log" || head -1 "$P/logs/check-$L.log" | grep -v "^\[INFO\]"); K=$(tree "control-$L"); k=$(go "$K" "control-$L")
  ran "$K" "control-$L" "$k" && [ "$(sf "$K" --watch | grep -cE "^  (CustomerPactTest|CustomerPactVerificationTest): GREEN ")" = 2 ] ||
    refuse "Maven did not run both tests, not even with the lesson's own files (JAVA_HOME=$JAVA_HOME, SEED=$SEED${why:+; Maven: $(echo "$why" | cut -c1-240)})"
fi
echo "$L file: run: $(echo "$r" | sed 's/^check-[A-Za-z0-9-]* //') · Downloading from $(grep -c 'Downloading from' "$P/logs/check-$L.log") · interactions replayed $(grep -c '^Verifying a pact between' "$P/logs/check-$L.log")"
sf "$T" --watch | sed "s/^/$L file: /"
[ "$STOP" = no ] || echo "$L file: with your files the two tests do not both run; with the lesson's own files they run and pass${why:+. Maven: $(echo "$why" | cut -c1-240)}"
cg=$(sf "$T" --watch | grep -c '^  CustomerPactTest: GREEN (0 of 1)$'); vg=$(sf "$T" --watch | grep -c '^  CustomerPactVerificationTest: GREEN (0 of 1)$')
same=$(cmp -s "$T/$PACT" "$U/harness/record/tiffinbox-client-tiffinbox.json" && echo yes || echo no)
if [ "$STOP" = no ] && [ "$ED" = no ] && [ "$cg" = 1 ] && [ "$vg" = 1 ] && [ "$same" = yes ]; then W=SOLVED; else W="NOT SOLVED"; fi
yn() { [ "$1" = 1 ] && echo yes || echo no; }
echo "$L file: verdict: $W (both tests the shipped ones: $( [ $ED = no ] && echo yes || echo no) · client test green: $(yn $cg) · verification green: $(yn $vg) · the pact file is the filed one: $same)"
rm -rf "$P/work check-$L" "$P/work control-$L"
[ "$W" = SOLVED ]
