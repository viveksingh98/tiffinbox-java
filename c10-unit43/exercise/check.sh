# c10-unit43/exercise/check.sh — the exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "Ravi, Kiran and the machine token can read every customer. Close GET /api/v1/customers to the owner, and close nothing else."
# (20 words, wc -w)
# usage: check.sh DIR — DIR/TiffinBoxSecurity.java is the answer (exercise/ itself = the broken file = c10-unit43/before's). The check RUNS
# the answer (harness/ex43x.sh: built on a copy of after/, started on 127.0.0.1:21828 beside the issuer on 21840) and READS it (comment lines
# dropped first). PASS only if ALL six rows PASS: Ravi, Kiran (Basic), the machine token -> 403 on GET /api/v1/customers; Asha (Basic) ->
# 200·4; the machine token -> 200 on GET /api/v1/orders; Ravi -> 200 on his own GET /api/v1/customers/Ravi. Behaviour decides; the exit code
# alone never does (a FAIL line always says which rows failed). The known wrong answers are REFUSED BY NAME, each with the rows THIS run failed:
#   anyRequest().hasAuthority("OWNER") in place of anyRequest().authenticated()      -> "W1 ... closes everything that falls through"
#   a .requestMatchers("/api/v1/**").hasAuthority("OWNER") line                      -> "W2 ... locks the whole API"
# Depends on: the env EX_H (receipts.sh's scratch folder: tn = after/ packaged, m2-run) and EX_HARNESS (c10-unit43/harness); grep, sed, bash.
d=$1; f="$d/TiffinBoxSecurity.java"
[ -f "$f" ] || { printf 'FAIL ( no TiffinBoxSecurity.java in %s )' "$d"; exit 1; }
code=$(grep -vE '^[[:space:]]*(//|\*|/\*)' "$f")
w1=$(printf '%s\n' "$code" | grep -c '\.anyRequest()\.hasAuthority("OWNER")')
w2=$(printf '%s\n' "$code" | grep -c 'requestMatchers("/api/v1/\*\*")\.hasAuthority("OWNER")')
out=$(P="$EX_H" /bin/bash "$EX_HARNESS/ex43x.sh" "$f" 2>&1)
sum=$(printf '%s\n' "$out" | grep '^rows: ' | head -1 | sed 's/^rows: //')
failed=$(printf '%s\n' "$out" | grep -- '-> FAIL$' | sed -e 's/^ROW //' -e 's/ · want .* · got / got /' -e 's/ -> FAIL$//' | paste -sd';' -)
seen="read: anyRequest().hasAuthority(OWNER) $w1 · /api/v1/** owner line $w2 ; run: ${sum:-no rows line}"
case "$sum" in "6 PASS 0 FAIL") printf 'PASS ( %s )' "$seen"; exit 0;; esac
printf 'FAIL ( %s ; failed: %s )' "$seen" "${failed:-none}"
if [ "$w1" -ge 1 ]; then printf ' ; REFUSED BY NAME: W1 anyRequest().hasAuthority("OWNER") closes everything that falls through to it, not only the list'; fi
if [ "$w2" -ge 1 ]; then printf ' ; REFUSED BY NAME: W2 a /api/v1/** owner line above the customer lines locks the whole API'; fi
exit 1
