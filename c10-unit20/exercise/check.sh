#!/bin/bash
# c10-unit20/exercise/check.sh — BEHAVIOURAL check of the exercise (runs under bash AND zsh -f; receipts.sh runs both).
#   check.sh EXCHANGE_FILE      (Keycloak at 127.0.0.1:21692 with the unit's realm — ./receipts.sh starts it; EX_SEC = a 700 folder)
# It signs Asha in through the realm's public client pkce-cli (curl plays the browser), reads a FRESH code off the callback Location,
# then sources the learner's file, which defines `exchange` (the token request(s), the last response written to $OUT). It prints the
# code's age when the learner's exchange began, and PASS only when the last response is 200 with an access_token of 3 parts; otherwise
# FAIL with Keycloak's own error and description. It never prints a code, verifier, token, state or password.
K=http://127.0.0.1:21692; OIDC=$K/realms/tiffinbox/protocol/openid-connect; CB=http://127.0.0.1:21699/callback
PY=${PYV:-python3}
cq() { /usr/bin/curl -q --http1.1 -sS --max-time 20 "$@"; }   # a function, not a word-split variable: zsh -f does not split
W=$EX_SEC/w$$; rm -rf "$W"; mkdir -p "$W"; chmod 700 "$W"; umask 077
mk() { openssl rand -base64 48 | tr '+/' '-_' | tr -d '=\n' | cut -c1-$1; }
VERF=$W/verifier; CODEF=$W/code; OUT=$W/out.json; TOKEN=$OIDC/token
printf "%s" "$(mk 64)" > "$VERF"   # no newline: the challenge is the hash of exactly the 64 characters sent
CH=$(openssl dgst -sha256 -binary < "$VERF" | openssl base64 | tr '+/' '-_' | tr -d '=\n')
Q="response_type=code&client_id=pkce-cli&redirect_uri=$CB&scope=openid&state=$(mk 32)&code_challenge=$CH&code_challenge_method=S256"
cq -c "$W/jar" -b "$W/jar" -o "$W/page" "$OIDC/auth?$Q"
ACT=$($PY -I -c "import re,sys,html; s=open(sys.argv[1]).read(); m=re.search(r'<form[^>]*id=\"kc-form-login\"[^>]*action=\"([^\"]+)\"',s); print(html.unescape(m.group(1)) if m else '')" "$W/page")
[ -n "$ACT" ] || { echo "SETUP ERROR: no sign-in form"; rm -rf "$W"; exit 2; }
cq -c "$W/jar" -b "$W/jar" -o /dev/null -D "$W/h" -d username=asha --data-urlencode "password@$EX_SEC/asha-pw" -d credentialId= "$ACT"
T0=$(date +%s)
$PY -I -c "import sys,urllib.parse as u; l=[x for x in open(sys.argv[1]) if x.lower().startswith('location:')][0].split(':',1)[1].strip(); print(u.parse_qs(u.urlsplit(l).query)['code'][0], end='')" "$W/h" > "$CODEF" || { echo "SETUP ERROR: no code"; rm -rf "$W"; exit 2; }
# the one helper the learner calls: one token request on THIS code (redirect_uri as at the authorize step), the answer to $OUT
send() { echo $(( $(cat "$W/n" 2>/dev/null || echo 0) + 1 )) > "$W/n"; cq -o "$OUT" -d grant_type=authorization_code -d client_id=pkce-cli --data-urlencode "code@$CODEF" --data-urlencode "redirect_uri=$CB" "$@" "$TOKEN"; }
. "$1"
AGE=$(( $(date +%s) - T0 ))
exchange
R=$($PY -I -c "
import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: print('FAIL no JSON answer'); sys.exit()
if 'access_token' in d and d['access_token'].count('.')==2: print('PASS 200 access_token (3 parts)')
else: print('FAIL %s %r' % (d.get('error'), d.get('error_description')))" "$OUT")
echo "code age when the exchange began: $([ $AGE -lt 60 ] && echo 'under 60 s' || echo "$AGE s") · token requests sent on this code: $(cat "$W/n" 2>/dev/null || echo '?') · $R"
rm -rf "$W"
case $R in PASS*) exit 0;; *) exit 1;; esac
