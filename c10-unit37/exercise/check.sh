# c10-unit37/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "The copy's first script-shaped write after sign-in gets four oh three. Fix it on the server; a tokenless write must still get
# four oh three." (25 words, wc -w)
# usage: check.sh DIR — DIR/args is the LABELLED HARNESS COPY's start line (its start properties; the copy = harness/mktp37.py's tree tp,
# built by receipts.sh). The broken start line is exercise/args (--probe.s6.csrf=cookie: copy K). harness/ex37.sh starts the copy with
# DIR/args, Asha signs in on the form, then (curl) the FIRST write after sign-in echoes the XSRF-TOKEN cookie into X-XSRF-TOKEN, and a
# TOKENLESS write follows. PASS only on ALL FOUR: the first write 200 AND stored 211 AND the tokenless write 403 AND stored still 211
# (behaviour first: no start, no status, no witness = FAIL; a route that answers 200 to the tokenless write, or 403 to the first write, is red).
# Only then are the known wrong answers REFUSED BY NAME with what this run measured:
#   csrf.disable()          (the tokenless write answered 200)                    -> "CSRF off is not a fix"
#   the plain handler alone (the jar held no cookie after sign-in, first write 403) -> "the handler is not the missing cookie"
# Depends on: the env EX_H (receipts.sh's scratch folder: tree tp built) EX_HARNESS (c10-unit37/harness) EX_PORT (one port in 21760-21769);
# bash, java on JAVA_HOME, perl, curl, grep, sed.
d=$1
a=$(cat "$d/args" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')
o=$(P="$EX_H" PORT="$EX_PORT" TP=tp /bin/bash "$EX_HARNESS/ex37.sh" $(printf '%s' "$a") 2>&1)
jar=$(printf '%s\n' "$o" | grep -E '^sign-in: ' | sed -E 's/.*in the jar after it: ([0-9]+).*/\1/')
f=$(printf '%s\n' "$o" | grep -E '^first write ' | sed -E 's/^[^:]*: //')
t=$(printf '%s\n' "$o" | grep -E '^tokenless write ' | sed -E 's/^[^:]*: //')
fs=$(printf '%s' "$f" | sed -E 's/^([0-9]+) .*/\1/'); fv=$(printf '%s' "$f" | sed -E 's/.* stored ([0-9]+) .*/\1/')
ts=$(printf '%s' "$t" | sed -E 's/^([0-9]+) .*/\1/'); tv=$(printf '%s' "$t" | sed -E 's/.* stored ([0-9]+) .*/\1/')
seen="cookies in the jar after sign-in: ${jar:-no sign-in line} · first write: ${f:-not seen} · tokenless write: ${t:-not seen}"
if [ "$fs" = 200 ] && [ "$fv" = 211 ] && [ "$ts" = 403 ] && [ "$tv" = 211 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
case "$a" in *csrf=off*)
  if [ "$ts" = 200 ]; then printf ' ; REFUSED BY NAME: csrf.disable() - CSRF off is not a fix (the tokenless write answered %s)' "$ts"; fi;;
esac
case "$a" in *csrf=cookieplain*)
  if [ "$jar" = 0 ] && [ "$fs" = 403 ]; then printf ' ; REFUSED BY NAME: the plain handler alone - the handler is not the missing cookie (jar %s, first write %s)' "$jar" "$fs"; fi;;
esac
exit 1
