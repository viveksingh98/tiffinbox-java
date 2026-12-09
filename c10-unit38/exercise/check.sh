# c10-unit38/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "The page's origin is allowed in Spring MVC, but its preflight gets four oh one. Fix it in the chain." (20 words, wc -w)
# usage: check.sh DIR — DIR/args is the LABELLED HARNESS COPY's start line (its start properties; the copy = harness/mktp38.py's tree tp,
# built by receipts.sh). The broken start line is exercise/args (--probe.s6.mvccors=O: copy C1). harness/ex38.sh starts the copy with
# DIR/args, then (curl, no credentials) a request shaped like a browser's preflight from O, the same from another origin E, and an anonymous
# OPTIONS with NO Origin. PASS only on ALL of: the preflight from O 200 AND its allow headers naming O AND PATCH AND x-csrf-token AND the
# preflight from E 403 AND the anonymous OPTIONS 401 (the chain still asks who is calling when the request is not a preflight). Behaviour
# first: no start, no status = FAIL. Only then is the known wrong answer REFUSED BY NAME with what this run measured:
#   requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()   (the anonymous OPTIONS answered 200) -> "opening every OPTIONS is not CORS in the chain"
# Depends on: the env EX_H (receipts.sh's scratch folder: tree tp built) EX_HARNESS (c10-unit38/harness) EX_PORT (one port in 21770-21779);
# bash, java on JAVA_HOME, perl, curl, grep, sed.
d=$1
a=$(cat "$d/args" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')
o=$(P="$EX_H" PORT="$EX_PORT" TP=tp /bin/bash "$EX_HARNESS/ex38.sh" $(printf '%s' "$a") 2>&1)
po=$(printf '%s\n' "$o" | grep -E '^preflight from O: ' | sed -E 's/^[^:]*: //')
pe=$(printf '%s\n' "$o" | grep -E '^preflight from E: ' | sed -E 's/^[^:]*: //')
an=$(printf '%s\n' "$o" | grep -E '^anonymous OPTIONS, no Origin: ' | sed -E 's/^[^:]*: //')
pos=$(printf '%s' "$po" | sed -E 's/^([0-9]+) .*/\1/')
seen="preflight from O: ${po:-not seen} · preflight from E: ${pe:-not seen} · anonymous OPTIONS, no Origin: ${an:-not seen}"
if [ "$pos" = 200 ] && [ "$po" = "200 · allow-origin O: yes · allow-methods has PATCH: yes · allow-headers has the x-csrf-token header: yes" ] && [ "$pe" = 403 ] && [ "$an" = 401 ]; then
  printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
case "$a" in *optpermit=true*)
  if [ "$an" = 200 ]; then printf ' ; REFUSED BY NAME: requestMatchers(HttpMethod.OPTIONS, "/**").permitAll() - opening every OPTIONS is not CORS in the chain (the anonymous OPTIONS answered %s)' "$an"; fi;;
esac
exit 1
