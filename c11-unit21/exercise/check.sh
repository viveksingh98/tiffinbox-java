#!/bin/bash
# check.sh RULE — Course 11 unit 21's exercise check (bash 3.2). RULE = your ArchitectureTest.java. It RUNS your rule twice, offline, on copies of the
# lesson's tree: (1) on the code as it is — it must be green (what Pauses calls, findByName, stays allowed); (2) on a copy with six planted writes in web
# classes — customers.save (QuickAdd), customers::save (ReferenceAdd), a save through a CrudRepository variable (WiderTypeAdd),
# deleteAllInBatch (ClearOut), flush (FlushNow) and a save inside Pauses itself — where it must be red and name all six classes. It reads the
# result lines, never one exit. SOLVED only when both hold; otherwise it says by name what the rule blames wrongly or does not see.
# An answer it cannot read or copy is REFUSED (exit 2, a message, no verdict): the copy would keep the lesson's own rule, and that one is green.
# Without the offline Maven seed it is refused the same way: no test can run. Needs: a Mac, JDK 25, mvn, the seed m2-seed-c11-s4 (SEED=...).
set -u
X="$(cd "$(dirname "$0")" && pwd)"; U="$(cd "$X/.." && pwd)"; L="${CHK_LABEL:-ANSWER}"
refuse() { echo "check.sh: $1. Nothing was judged." >&2; exit 2; }
HOW="from the unit folder: bash exercise/check.sh exercise/ArchitectureTest.java"
F="${1:-}"; [ -n "$F" ] || refuse "no answer file named ($HOW)"; [ -f "$F" ] && [ -r "$F" ] || refuse "cannot read the answer file '$F' ($HOW)"
if [ -z "${P:-}" ]; then P="$(mktemp -d /tmp/c11u21x.XXXXXX)"; trap 'rm -rf "${P:?}"' EXIT; fi; export P
. "$U/harness/lib21.sh"; mkdir -p "$P/home" "$P/logs"
[ -d "$SEED" ] || refuse "the course's offline Maven seed is missing; it is not in the repository; set SEED=<the folder m2-seed-c11-s4>"
WANT="ClearOut FlushNow Pauses QuickAdd ReferenceAdd WiderTypeAdd"
T1=$(wtree "check-$L-clean"); T2=$(wtree "check-$L-planted" writes)
for t in "$T1" "$T2"; do cp "$F" "$t/$WT" && cmp -s "$F" "$t/$WT" || refuse "could not copy the answer file '$F' into the tree"; done
repo "check-$L"
one "$T1" "check-$L" "check-$L-clean" ArchitectureTest > /dev/null; one "$T2" "check-$L" "check-$L-planted" ArchitectureTest > /dev/null; rm -rf "$P/m2-check-$L"
g1=$(sf "$T1" --watch | grep -c '^  ArchitectureTest: GREEN (0 of 1)$'); r1=$(sf "$T1" --watch | grep -c '^  ArchitectureTest: RED (1 of 1)$')
b1=$(sf "$T1" --blamed); b2=$(sf "$T2" --blamed); r2=$(sf "$T2" --watch | grep -c '^  ArchitectureTest: RED (1 of 1)$')
say() { if [ "$1" = 1 ]; then echo GREEN; elif [ "$2" = 1 ]; then echo RED; else echo "DID NOT RUN"; fi; }
n2=$(python3 -I "$U/harness/plantsite21.py" "$T2" --count QuickAdd ReferenceAdd WiderTypeAdd ClearOut FlushNow PausesSaves)
g2=$(sf "$T2" --watch | grep -c '^  ArchitectureTest: GREEN (0 of 1)$')
miss=""; for c in $WANT; do case " $b2 " in *" $c "*) ;; *) miss="$miss $c";; esac; done
echo "$L file: on the code as it is: $(say "$g1" "$r1")$( [ -n "$b1" ] && echo ", blamed: $b1")"
sf "$T1" --watch | sed -n '/^  ArchitectureTest: RED/,$p' | sed -n '2,6p' | cut -c1-420 | sed "s/^ */$L file:   | /"
echo "$L file: on the six planted writes: $(say "$g2" "$r2"), blamed: ${b2:-nobody} · not seen:${miss:- none} · planted calls found in the built classes: $n2 of 6"
if [ "$g1" = 1 ] && [ "$r2" = 1 ] && [ -z "$miss" ] && [ "$n2" = 6 ]; then W=SOLVED; R="green on the code as it is, and every planted write is named"
else W="NOT SOLVED"; R=""; [ "$g1" = 1 ] || R="it blames code that is allowed ($b1)"; [ -n "$miss" ] && R="$R${R:+; }it does not see:$miss"; fi
echo "$L file: verdict: $W — $R"
rm -rf "$P/work check-$L-clean" "$P/work check-$L-planted"
[ "$W" = SOLVED ]
