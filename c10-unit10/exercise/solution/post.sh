#!/bin/sh
# post.sh BASE SECRETS — unit 10's exercise, the solution: the CSRF client's way (S10.22). GET /login with a cookie jar (600) gives the
# session and its CSRF token; a python3 -I reader puts the hidden _csrf field into a 600 header file, never printed; the Basic POST then
# sends the jar's cookie AND the token as X-CSRF-TOKEN. CSRF stays on in TiffinBox — nothing in its configuration changes.
B=$1; S=$2; C=/usr/bin/curl; J=$S/jar; T=$S/csrf-header
(umask 077; : > "$J")
$C -q -sS --max-time 10 -c "$J" -b "$J" -o "$S/login.html" "$B/login"
python3 -I -c "import re,sys,os;m=re.search(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+(m.group(1) if m else '')+'\n')" "$S/login.html" "$T"
rm -f "$S/login.html"
printf 'user = "Asha:%s"\n' "$(head -1 "$S/tiffinbox/users/asha")" | $C -q -sS -K - --max-time 10 -c "$J" -b "$J" -H @"$T" -o /dev/null -w '%{http_code}' \
  -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Kiran","mealsPerDay":1,"pricePerMeal":100,"mealType":"VEG"}' "$B/customers"
