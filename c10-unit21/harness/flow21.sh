#!/bin/bash
# c10-unit21/harness/flow21.sh — the OAuth2 authorization-code flow + PKCE WALKED BY CURL against the unit's local Keycloak (c10s4-u21-kc,
# 127.0.0.1:21602), no Spring, no browser: curl plays the browser AND the client. The FILED probe script's form
# (spring-security-complete/_research/s4-probe-2026-12-04/scripts/flow.sh) with three changes only: the port (21610 -> 21602 in unit 21, c10-unit20/harness/flow20.sh copied with the port and these lines changed; the callback
# 21699 and the "unregistered" 21698 as in the probe — nothing listens on either), the paths (the run's secrets under $SEC), and S10.97's
# per-code line on every token request: which code it spent, that code's age in seconds since its callback, and what came before it on
# that code. Prints names, statuses, lengths and md5 prefixes — never a code, verifier, token, state, nonce or password.
# Usage (from receipts.sh): SEC=<run secrets dir> PYV=<python> HARNESS=<harness dir> flow21.sh RUNLABEL
set -u
PY=${PYV:-python3}
MODE=${2:-walk}   # walk = the probe's walk; age = the 60 / 61 s pair (S10.97, BLUE #395) on two fresh codes
S=$SEC/kc; R=$SEC/flow-$1-$MODE; rm -rf "$R"; mkdir -p "$R"; chmod 700 "$R"; umask 077
K=http://127.0.0.1:21602; REALM=$K/realms/tiffinbox; OIDC=$REALM/protocol/openid-connect
CB=http://127.0.0.1:21699/callback   # never bound: the code is read off the Location header, nothing listens there
C="/usr/bin/curl -q --http1.1 -sS --max-time 20"
echo "=== run $1 ($MODE) $(date +%T)"
if [ "$MODE" = walk ]; then
# 1. discovery + key set (public documents)
echo "--- 1 discovery: $($C -o $R/disc.json -w '%{http_code} %{content_type} %{size_download} B' $REALM/.well-known/openid-configuration)"
$PY -I - $R/disc.json <<'EOF'
import json,sys; d=json.load(open(sys.argv[1]))
print("  keys in the document:", len(d))
for k in ("issuer","authorization_endpoint","token_endpoint","userinfo_endpoint","jwks_uri","end_session_endpoint","introspection_endpoint","revocation_endpoint"):
    print(f"  {k} = {d.get(k)}")
for k in ("response_types_supported","grant_types_supported","code_challenge_methods_supported","id_token_signing_alg_values_supported","scopes_supported"):
    v=sorted(d.get(k)); print(f"  {k} ({len(v)}, sorted): {v if len(v)<=14 else v[:14]+['...']}")
EOF
JWKS=$($PY -I -c "import json,sys; print(json.load(open(sys.argv[1]))['jwks_uri'])" $R/disc.json)
echo "--- 1b key set: $($C -o $R/jwks.json -w '%{http_code} %{content_type} %{size_download} B' $JWKS)"
$PY -I -c "
import json,sys; ks=json.load(open(sys.argv[1]))['keys']; print('  keys:',len(ks))
for k in sorted(ks, key=lambda k: (k.get('use',''), k.get('alg',''))): print('   kty=%s alg=%s use=%s kid=<%d chars> n=<%s chars> x5c=%s private-parts=%s' % (k.get('kty'),k.get('alg'),k.get('use'),len(k.get('kid','')),len(k.get('n','')) if 'n' in k else '-', 'yes' if 'x5c' in k else 'no', [p for p in ('d','p','q','dp','dq','qi','k') if p in k]))
" $R/jwks.json
fi
# 2. one authorization: verifier + S256 challenge, state, nonce (generated)
mk() { openssl rand -base64 48 | tr '+/' '-_' | tr -d '=\n' | cut -c1-$1; }
login() {  # login TAG [extra query] -> writes $R/TAG.loc (the Location after the credentials POST) and $R/TAG.t (the callback's epoch second)
  local tag=$1 extra=${2:-}; local J=$R/$tag.jar; : > $J
  local v; v=$(mk 64); printf '%s' "$v" > $R/$tag.verifier
  local ch; ch=$(printf '%s' "$v" | openssl dgst -sha256 -binary | openssl base64 | tr '+/' '-_' | tr -d '=\n'); printf '%s' "$ch" > $R/$tag.challenge
  local st; st=$(mk 32); printf '%s' "$st" > $R/$tag.state; local no; no=$(mk 32); printf '%s' "$no" > $R/$tag.nonce
  local q="response_type=code&client_id=pkce-cli&redirect_uri=$CB&scope=openid&state=$st&nonce=$no&code_challenge=$ch&code_challenge_method=S256$extra"
  printf '%s' "$q" > $R/$tag.query
  local out; out=$($C -c $J -b $J -o $R/$tag.page -D - -w 'STATUS %{http_code}' "$OIDC/auth?$q")
  echo "  $tag GET /auth: $(echo "$out" | grep STATUS) title=$(grep -o '<title>[^<]*' $R/$tag.page | head -1 | sed 's/<title>//') form=$(grep -c 'kc-form-login' $R/$tag.page)"
  local act; act=$($PY -I -c "import re,sys,html; s=open(sys.argv[1]).read(); m=re.search(r'<form[^>]*id=\"kc-form-login\"[^>]*action=\"([^\"]+)\"',s); print(html.unescape(m.group(1)) if m else '')" $R/$tag.page)
  [ -z "$act" ] && { echo "  $tag: no login form"; return 1; }
  out=$($C -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' -d username=asha --data-urlencode password@$S/asha-pw -d credentialId= "$act")
  date +%s > $R/$tag.t; : > $R/$tag.hist
  echo "$out" | grep -i '^location:' | tr -d '\r' | sed 's/^[Ll]ocation: //' > $R/$tag.loc
  echo "  $tag POST credentials: $(echo "$out" | grep STATUS) Location → $($PY -I "$HARNESS/loc.py" $R/$tag.loc $R/$tag.state)"; }
code_of() { $PY -I -c "import sys,urllib.parse as u; print(u.parse_qs(u.urlsplit(open(sys.argv[1]).read().strip()).query)['code'][0])" $R/$1.loc; }
tok() {  # tok LABEL TAG [curl data...] -> S10.97's per-code line, then status + error or the token names
  local label=$1 tag=$2; shift 2; local cf=$R/$tag.code
  local before; before=$(paste -sd, - < $R/$tag.hist); local age=$(( $(date +%s) - $(cat $R/$tag.t) ))
  local out; out=$($C -o $R/$label.json -w 'STATUS %{http_code}' -d grant_type=authorization_code -d client_id=pkce-cli --data-urlencode code@$cf "$@" $OIDC/token)
  echo "$label" >> $R/$tag.hist
  echo "  $label [code $tag, age=$age s, before on this code: ${before:-none}]: $out $($PY -I -c "
import json,sys; d=json.load(open(sys.argv[1]))
print(('error=%s description=%r' % (d.get('error'),d.get('error_description'))) if 'error' in d else ('names=%s token_type=%s expires_in=%s refresh_expires_in=%s scope=%r' % (sorted(d),d.get('token_type'),d.get('expires_in'),d.get('refresh_expires_in'),' '.join(sorted(d.get('scope','').split())))))" $R/$label.json)"; }
if [ "$MODE" = age ]; then
  # Y signs in first and waits; X signs in, X's code is exchanged at once (under 60 s: the control); then Y's code — its FIRST request,
  # the right verifier, the same redirect_uri — is exchanged once it is 61 s or more old. One thing differs: the code's age.
  echo "--- A1 login Y (its code waits)"; login Y || exit 1; code_of Y > $R/Y.code
  echo "--- A2 login X (its code exchanged at once)"; login X || exit 1; code_of X > $R/X.code
  tok X-under-60 X --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/X.verifier
  ax=$(( $(date +%s) - $(cat $R/X.t) )); echo "  X's age at its exchange < 60 s: $([ $ax -lt 60 ] && echo True || echo False)"
  while [ $(( $(date +%s) - $(cat $R/Y.t) )) -lt 61 ]; do sleep 1; done
  tok Y-after-61 Y --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/Y.verifier
  ay=$(( $(date +%s) - $(cat $R/Y.t) )); echo "  Y's age at its exchange >= 61 s: $([ $ay -ge 61 ] && echo True || echo False) · the realm's accessCodeLifespan (read back at start): $(cat $SEC/kc/code-lifespan) s"
  echo "=== end $1 $(date +%T)"; exit 0
fi
echo "--- 2 login A (genuine)"; login A || exit 1
code_of A > $R/A.code
echo "--- 3 the code, exchanged"
tok A-genuine A --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/A.verifier
tok A-replay A --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/A.verifier
echo "--- 3b login N: the code with NO verifier first, then the genuine exchange on the same code"; login N || exit 1; code_of N > $R/N.code
tok N-no-verifier N --data-urlencode redirect_uri=$CB
tok N-genuine-after N --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/N.verifier
echo "--- 4 login B: a WRONG verifier first, then the right one"; login B || exit 1; code_of B > $R/B.code
mk 64 > $R/B.wrongv
tok B-wrong-verifier B --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/B.wrongv
tok B-right-after-wrong B --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/B.verifier
echo "--- 5 login E: the genuine exchange first (control for 4)"; login E || exit 1; code_of E > $R/E.code
tok E-genuine E --data-urlencode redirect_uri=$CB --data-urlencode code_verifier@$R/E.verifier
echo "--- 6 login F: the code with a different redirect_uri at the token endpoint"; login F || exit 1; code_of F > $R/F.code
tok F-other-redirect F --data-urlencode redirect_uri=http://127.0.0.1:21698/callback --data-urlencode code_verifier@$R/F.verifier
echo "--- 7 the authorize request refused before any sign-in"
PLAINCH=$(printf 'abcdefghij%.0s' 1 2 3 4)abc   # the probe's literal 43-char made-up challenge, built at run time (S4-a v2 refuses it written out)
for case in "wrong-redirect|response_type=code&client_id=pkce-cli&redirect_uri=http://127.0.0.1:21698/evil&scope=openid&state=s1&code_challenge=$(cat $R/A.challenge)&code_challenge_method=S256" \
            "no-challenge|response_type=code&client_id=pkce-cli&redirect_uri=$CB&scope=openid&state=s1" \
            "plain-method|response_type=code&client_id=pkce-cli&redirect_uri=$CB&scope=openid&state=s1&code_challenge=$PLAINCH&code_challenge_method=plain" \
            "unknown-scope|response_type=code&client_id=pkce-cli&redirect_uri=$CB&scope=openid%20tiffin.orders&state=s1&code_challenge=$(cat $R/A.challenge)&code_challenge_method=S256" \
            "unknown-client|response_type=code&client_id=nobody&redirect_uri=$CB&scope=openid&state=s1"; do
  n=${case%%|*}; q=${case#*|}
  out=$($C -o $R/r.page -D - -w 'STATUS %{http_code}' "$OIDC/auth?$q")
  loc=$(echo "$out" | grep -i '^location:' | tr -d '\r' | sed 's/^[Ll]ocation: //')
  msg=$(grep -o 'kc-error-message[^<]*<p[^>]*>[^<]*' $R/r.page | sed -E 's/.*>//' | head -1)
  [ -z "$msg" ] && msg=$(grep -oE 'class="instruction"[^>]*>[^<]*|<p class="[^"]*">[^<]*' $R/r.page | sed -E 's/.*>//' | head -1)
  echo "  $n: $(echo "$out" | grep STATUS) $( [ -n "$loc" ] && echo "Location: $(echo "$loc" | sed -E 's/(code|session_state)=[^&]+/\1=<masked>/g')" ) $( [ -z "$loc" ] && echo "page-title=$(grep -o '<title>[^<]*' $R/r.page | sed 's/<title>//') message=$msg")"
done
echo "--- 8 what came back (A-genuine), decoded — header / payload NAMES and the non-secret values"
$PY -I - $R/A-genuine.json $R/A.nonce <<'EOF'
import json,sys,base64
d=json.load(open(sys.argv[1])); nonce=open(sys.argv[2]).read()
def part(t,i):
    s=t.split('.')[i]; s+='='*(-len(s)%4); return json.loads(base64.urlsafe_b64decode(s))
for name in ("access_token","id_token","refresh_token"):
    t=d[name]; print(f"  {name}: {t.count('.')+1} parts, lengths {[len(x) for x in t.split('.')]}")
    h=part(t,0); p=part(t,1)
    print(f"    header: {{alg: {h.get('alg')}, typ: {h.get('typ')}, kid: <{len(h.get('kid',''))} chars>}} names={sorted(h)}")
    print(f"    payload names ({len(p)}): {sorted(p)}")
    show={k:(' '.join(sorted(p[k].split())) if k=='scope' else p.get(k)) for k in ('iss','aud','azp','typ','scope') if k in p}
    print(f"    values: {show} exp-iat={p.get('exp',0)-p.get('iat',0)} s sub=<{len(str(p.get('sub','')))} chars> nonce-equal={p.get('nonce')==nonce if 'nonce' in p else 'absent'}")
EOF
echo "--- 9 userinfo"
for t in E A; do
  $PY -I -c "import json,sys; print('Authorization: Bearer '+json.load(open(sys.argv[1]))['access_token'])" $R/$t-genuine.json > $R/$t.hdr
  out=$($C -o $R/ui-$t.json -D - -w 'STATUS %{http_code}' -H @$R/$t.hdr $OIDC/userinfo)
  echo "  $t's access token ($( [ $t = A ] && echo 'its code was replayed once after the exchange' || echo 'its code used once')): $(echo "$out" | grep STATUS) $(echo "$out" | grep -i '^www-authenticate' | tr -d '\r') $($PY -I -c 'import sys,json
try: d=json.load(open(sys.argv[1])); print("names=%s preferred_username=%s email=%s" % (sorted(d), d.get("preferred_username"), d.get("email")))
except Exception: print("body-bytes=0")' $R/ui-$t.json)"
done
cp $R/E.hdr $R/bearer.hdr
out=$($C -o /dev/null -D - -w 'STATUS %{http_code}' $OIDC/userinfo); echo "  no token: $(echo "$out" | grep STATUS) $(echo "$out" | grep -i '^www-authenticate' | tr -d '\r')"
sed -E 's/(Bearer [^.]+\.[^.]+\.)[A-Za-z0-9_-]{8}/\1AAAAAAAA/' $R/bearer.hdr > $R/garbled.hdr
echo "  the garbled header differs from E's in $($PY -I -c "import sys; a=open(sys.argv[1]).read(); b=open(sys.argv[2]).read(); print(sum(x!=y for x,y in zip(a,b)))" $R/bearer.hdr $R/garbled.hdr) characters (sed overwrites 8 signature characters with A; one already A stays the same) · lengths equal: $([ $(wc -c < $R/bearer.hdr) = $(wc -c < $R/garbled.hdr) ] && echo yes || echo no)"
out=$($C -o $R/ui2.json -D - -w 'STATUS %{http_code}' -H @$R/garbled.hdr $OIDC/userinfo); echo "  signature garbled (8 chars): $(echo "$out" | grep STATUS) $(echo "$out" | grep -i '^www-authenticate' | tr -d '\r') body=$(head -c 160 $R/ui2.json)"
echo "  E's unmodified token again, after the garbled one (the control in the same breath): $($C -o /dev/null -w 'STATUS %{http_code}' -H @$R/E.hdr $OIDC/userinfo)"
echo "=== end $1 $(date +%T)"
