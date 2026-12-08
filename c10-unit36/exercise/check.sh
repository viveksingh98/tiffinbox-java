# c10-unit36/exercise/check.sh — the behavioural exercise check, the Chrome PAIR (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "On the labelled copy, attacker pages on another site and on the same site both add customers. Make both fail without touching
# the forms." (24 words, wc -w)
# usage: check.sh DIR — DIR/args is the labelled attack copy's start line (its start properties; the copy = harness/mktp36.py's tree tp,
# built by receipts.sh). The broken start line is exercise/args (--probe.s6.csrf=off: the token check off). The copy is started with DIR/args
# in sealed headless Chrome by harness/u36b.sh (unchanged), Asha signs in, and two attacker pages auto-submit TiffinBox's form (the four
# fields, NO _csrf) in a FIXED order printed by u36b.sh: the SAME-site page first (localhost, another port: Yusuf), then the page on ANOTHER
# site (127.0.0.1: Xavier), both soon after the sign-in. Witness after Chrome closes: GET /api/v1/customers/<name> as Asha (curl, Basic).
# PASS only on: Yusuf 404 AND Xavier 404 AND both pages' POST /customers seen by Chrome (behaviour first: no start, no Chrome line, no
# witness = FAIL). Only then is the known wrong answer REFUSED BY NAME with what this run measured: SameSite alone (the cross-site post
# BLOCKED, the same-site post still writes Yusuf) -> "SameSite is not CSRF protection: the same-site page still posts".
# Depends on: the env EX_H (receipts.sh's scratch folder: tree tp built, its m2) EX_HARNESS (c10-unit36/harness) EX_PORTS ("TB ATTACKER
# DEVTOOLS", three ports in 21750-21759); bash, node, Google Chrome, java on JAVA_HOME, perl, grep, sed.
d=$1; set -- $(printf '%s' "$EX_PORTS"); tbp=$1; ap=$2; dp=$3   # $(...) is split by bash AND zsh -f (a bare $VAR is not, in zsh)
a=$(cat "$d/args" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')
lbl=EX$tbp
o=$(P="$EX_H" RUN=ex LABEL=$lbl TREE=tp PORT=$tbp AP=$ap DP=$dp AGED=125 \
    STEPS="same=http://localhost:$ap/s1.html cross=http://127.0.0.1:$ap/x1.html" /bin/bash "$EX_HARNESS/u36b.sh" $(printf '%s' "$a") 2>&1)
order=$(printf '%s\n' "$o" | grep -oE 'the step ORDER: [a-z ]+' | sed 's/ *$//')
sp=$(printf '%s\n' "$o" | grep -E '^\[same\]   POST TB/customers -> ' | sed -E 's/.* -> ([0-9]+) · (.*)$/\1 \2/')
cp=$(printf '%s\n' "$o" | grep -E '^\[cross\]   POST TB/customers -> ' | sed -E 's/.* -> ([0-9]+) · (.*)$/\1 \2/')
y=$(printf '%s\n' "$o" | grep -E 'witness: GET /api/v1/customers/Yusuf as Asha -> ' | sed -E 's/.* -> ([0-9]+).*/\1/')
x=$(printf '%s\n' "$o" | grep -E 'witness: GET /api/v1/customers/Xavier as Asha -> ' | sed -E 's/.* -> ([0-9]+).*/\1/')
seen="${order:-no order line} · same-site page: POST ${sp:-not seen} -> Yusuf ${y:-no witness} · cross-site page: POST ${cp:-not seen} -> Xavier ${x:-no witness}"
if [ -n "$sp" ] && [ -n "$cp" ] && [ "$y" = 404 ] && [ "$x" = 404 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
case "$a" in *same-site=lax*|*same-site=strict*)
  if [ "$y" = 200 ] && [ "$x" = 404 ]; then
    printf ' ; REFUSED BY NAME: SameSite alone - SameSite is not CSRF protection: the same-site page still posts (Yusuf %s)' "$y"
  fi;;
esac
exit 1
