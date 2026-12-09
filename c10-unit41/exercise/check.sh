# c10-unit41/exercise/check.sh — the exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "This test expects 401 for a stranger asking for TiffinBox's customers, and fails: it got 200. Fix the test, not the
# expected status." (23 words, wc -w)
# usage: check.sh DIR — DIR/CustomersChainTest.java is the answer. The check READS the class (comments stripped by perl first) AND RUNS it
# (harness/ex41.sh: the class alone on a copy of after/). PASS only if ALL: .apply(springSecurity()) in the code AND 401 asserted
# (isEqualTo(401) or isUnauthorized()) AND the run's report has >= 1 test, 0 failures, 0 errors. Behaviour and reading both: a class that
# passes its run but does not apply the chain FAILS. The known wrong answers are REFUSED BY NAME with what this check read:
#   the expected status changed to 200 (no chain applied, 200 asserted)  -> "the expected status changed to 200: it pins the hole"
#   @WithMockUser added (no chain applied)                               -> "@WithMockUser is not the chain: no springSecurity() applied"
# Depends on: the env EX_H (receipts.sh's scratch folder, the tree EX_TREE built there) EX_HARNESS (c10-unit41/harness); perl, grep, sed,
# bash, mvn, JDK 25. MockMvc binds no port.
d=$1; f="$d/CustomersChainTest.java"
[ -f "$f" ] || { printf 'FAIL ( no CustomersChainTest.java in %s )' "$d"; exit 1; }
code=$(perl -0pe 's{/\*.*?\*/}{}gs; s{//[^\n]*}{}g' "$f")
ap=$(printf '%s\n' "$code" | grep -c '\.apply(springSecurity())')
a401=$(printf '%s\n' "$code" | grep -cE 'isEqualTo\(401\)|isUnauthorized\(\)')
a200=$(printf '%s\n' "$code" | grep -cE 'isEqualTo\(200\)|isOk\(\)')
mu=$(printf '%s\n' "$code" | grep -c '@WithMockUser')
run=$(P="$EX_H" TREE="${EX_TREE:-tn}" /bin/bash "$EX_HARNESS/ex41.sh" "$d" 2>&1 | sed -n 's/^run: //p' | head -1)
t=$(printf '%s\n' "$run" | sed -n 's/^tests \([0-9]*\) .*/\1/p'); fl=$(printf '%s\n' "$run" | sed -n 's/.* failures \([0-9]*\) .*/\1/p'); er=$(printf '%s\n' "$run" | sed -n 's/.* errors \([0-9]*\).*/\1/p')
seen="read: .apply(springSecurity()) $ap · 401 asserted $a401 · 200 asserted $a200 · @WithMockUser $mu ; run: ${run:-no line}"
if [ "$ap" -ge 1 ] && [ "$a401" -ge 1 ] && [ "${t:-0}" -ge 1 ] && [ "$fl" = 0 ] && [ "$er" = 0 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
if [ "$ap" = 0 ] && [ "$a200" -ge 1 ]; then printf ' ; REFUSED BY NAME: the expected status changed to 200: it pins the hole'; fi
if [ "$ap" = 0 ] && [ "$mu" -ge 1 ]; then printf ' ; REFUSED BY NAME: @WithMockUser is not the chain: no springSecurity() applied'; fi
exit 1
