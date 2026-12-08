#!/bin/bash
# u37.sh — ev37 2026-12-08 = the S6 probe's filed u37.sh (unit 37, CSRF with SPAs, by curl) with: lib37.sh, ONE port of the unit's band (rows one
# JVM at a time), CSRF DEBUG on EVERY start (BR0 included) and CsrfFilter's 'Invalid CSRF token' lines counted PER REQUEST (BLUE #879), the
# page value labelled by its LENGTH (96 = masked, 36 = raw; BLUE #878), the XSRF-TOKEN cookie's SameSite read off its bytes, the filter count
# per start, and the row OFF (--probe.s6.csrf=off: the exercise's wrong answer csrf.disable(), the first write with NO token; BLUE #872).
# usage: P=... RUN=r1 PORT=21760 TA=ta TP=tp bash u37.sh        (TA = after/ built; TP = the LABELLED HARNESS COPY built by harness/mktp37.py)
# Per JVM, Asha signs in on the form; then a JSON write shaped like a page script's: PATCH /api/v1/customers/Ravi (merge-patch,
# pricePerMeal = a new value per row) with the cookie jar and ONE CSRF header variant; witness = Ravi's stored pricePerMeal read back by Asha (Basic).
#   S   TA (TiffinBox as shipped: the session-held token)        - X-CSRF-TOKEN page value | X-XSRF-TOKEN page value | none
#   K   TP --probe.s6.csrf=cookie       CookieCsrfTokenRepository.withHttpOnlyFalse(), default (Xor) handler     (LABELLED HARNESS COPY)
#   KP  TP --probe.s6.csrf=cookieplain  the same repository, the plain CsrfTokenRequestAttributeHandler          (LABELLED HARNESS COPY)
#   SPA TP --probe.s6.csrf=spa          csrf.spa()                                                             (LABELLED HARNESS COPY)
#   OFF TP --probe.s6.csrf=off          csrf.disable(): the first PATCH after sign-in with NO token            (LABELLED HARNESS COPY)
#   BR  TP + a per-run RSA public key (the resource-server DSL on): bearer for Ravi, NO CSRF token; Basic as Ravi, no token; a malformed bearer
#   BR0 TA (TiffinBox, no key: no resource server) - the same bearer token, NO CSRF token
set -u; : "${P:?}"; : "${RUN:?}"; PORT=${PORT:-21760}; TA=${TA:-ta}; TP=${TP:-tp}
H=$(cd "$(dirname "$0")" && pwd)
. "$H/lib37.sh"
echo "u37 $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$H/guard.sh" | tail -1
D1=--logging.level.org.springframework.security.web.csrf=DEBUG
ncs() { $G -c 'Invalid CSRF token' $P/run/$1/jvm.log; }
price() { $CK -H @$P/run/$1/hdr/Asha -H 'Accept: application/json' "http://127.0.0.1:$PORT/api/v1/customers/Ravi" | $PY -I -c 'import json,sys; print(json.load(sys.stdin).get("pricePerMeal"))'; }
sc() { $G -i '^set-cookie:' $1 | tr -d '\r' | sed -E 's/^[^:]*: //; s/^([^=]+)=([^;]+)/\1=<masked>/; s/^([^=]+)=;/\1=(empty);/' | $G -E "${2:-.}" | tr '\n' '|'; }
login() { local L=$1 run=$P/run/$1 B=http://127.0.0.1:$PORT; local jar=$run/jar-Asha
  (umask 077; : > "$jar"; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwform)
  local s0; s0=$($CK -c $jar -b $jar -D $run/l0.h -o $run/login.html -w '%{http_code}' $B/login); csrf $run/login.html $run/secrets/tok
  echo "  GET /login (anonymous) -> $s0 · Set-Cookie: $(sc $run/l0.h)"
  echo "  XSRF-TOKEN's Set-Cookie on GET /login carries SameSite: $($G -i '^set-cookie: XSRF-TOKEN=' $run/l0.h | $G -qi 'samesite' && echo yes || echo no) · HttpOnly: $($G -i '^set-cookie: XSRF-TOKEN=' $run/l0.h | $G -qi 'httponly' && echo yes || echo no) · an XSRF-TOKEN Set-Cookie on it: $($G -ci '^set-cookie: XSRF-TOKEN=' $run/l0.h)"
  $CK -c $jar -b $jar -D $run/login.h -o /dev/null --data-urlencode username=Asha --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $B/login
  rm -f $run/secrets/pwform $run/secrets/tok
  echo "  POST /login -> $(head -1 $run/login.h | awk '{print $2}') · Location: $($G -i '^location:' $run/login.h | tr -d '\r' | sed -E 's/^[^:]*: //; s#127\.0\.0\.1:[0-9]+#<host>#') · Set-Cookie: $(sc $run/login.h)"
  $CK -c $jar -b $jar -D $run/g.h -o /dev/null -H 'Accept: application/json' $B/api/v1/customers/Ravi
  echo "  first JSON GET after sign-in (/api/v1/customers/Ravi) -> $(head -1 $run/g.h | awk '{print $2}') · Set-Cookie: $(sc $run/g.h)"
  echo "  XSRF-TOKEN in the jar now: $(sed 's/^#HttpOnly_//' $jar | awk '!/^#/ && $6=="XSRF-TOKEN" && $7!="" {n++} END {print n+0}')"; }
rawhdr() { (umask 077; v=$(sed 's/^#HttpOnly_//' $P/run/$1/jar-Asha | awk '!/^#/ && $6=="XSRF-TOKEN" {print $7}' | tail -1); printf 'X-XSRF-TOKEN: %s\n' "$v" > $P/run/$1/hdr/raw; [ -n "$v" ] && echo "the cookie's value (X-XSRF-TOKEN), ${#v} chars" || echo "NO cookie value (X-XSRF-TOKEN empty)"); }
# lenname N — a CSRF value named by its length (bash 3.2 cannot parse a case pattern's ")" inside $(...), so this is a function)
lenname() { if [ "$1" = 96 ]; then echo masked; elif [ "$1" = 36 ]; then echo raw; else echo 'neither 36 nor 96'; fi; }
# pagehdr L NAME — the hidden _csrf of Spring Security's GET /logout page (signed in) into a 600 header file NAME: VALUE; labelled by LENGTH
pagehdr() { local L=$1 name=$2 run=$P/run/$1 n; $CK -b $run/jar-Asha -c $run/jar-Asha -o $run/lo.html http://127.0.0.1:$PORT/logout; csrf $run/lo.html $run/secrets/tok
  (umask 077; printf '%s: %s\n' $name "$(cat $run/secrets/tok)" > $run/hdr/page); n=$(wc -c < $run/secrets/tok | tr -d ' ')
  echo "the page's value ($name), $n chars = $(lenname $n) by its length"; rm -f $run/secrets/tok; }
patch() { local L=$1 v=$2 what=$3; shift 3; local n0 out; n0=$(ncs $L)
  out=$(req $L $PORT PATCH /api/v1/customers/Ravi jar:$P/run/$L/jar-Asha -H 'Content-Type: application/merge-patch+json' --data "{\"pricePerMeal\":$v}" "$@" | sed -E 's/^PATCH [^>]*-> //')
  echo "   PATCH Ravi pricePerMeal=$v · CSRF header: $what -> $out · CsrfFilter lines for THIS request: $(( $(ncs $L) - n0 )) · Set-Cookie on the answer: $(sc $P/run/req.h) · stored now $(price $L)"; }
csrfline() { echo "   CsrfFilter's last line (host masked): $($G -oE 'CsrfFilter *: Invalid CSRF token.*' $P/run/$1/jvm.log | sed -E 's#https?://127\.0\.0\.1:[0-9]+#<host>#g' | tail -1 | cut -c1-160)"; }
# ---- S: TiffinBox as shipped
echo "== S: TiffinBox (after/ = c10-tiffinbox), as shipped"
tb S $TA $PORT $D1 || exit 1
chain S
login S
patch S 101 "$(pagehdr S X-CSRF-TOKEN)" -H @$P/run/S/hdr/page
patch S 102 "$(pagehdr S X-XSRF-TOKEN)" -H @$P/run/S/hdr/page
patch S 103 "none"
csrfline S
stoptb S
for M in cookie cookieplain spa; do
  case $M in cookie) L=K;; cookieplain) L=KP;; spa) L=SPA;; esac
  echo "== $L: the LABELLED HARNESS COPY, --probe.s6.csrf=$M"
  tb $L $TP $PORT --probe.s6.csrf=$M $D1 || exit 1
  chain $L
  login $L
  patch $L 111 "$(rawhdr $L) (the first write after sign-in)" -H @$P/run/$L/hdr/raw
  csrfline $L
  patch $L 112 "$(pagehdr $L X-XSRF-TOKEN)" -H @$P/run/$L/hdr/page
  patch $L 113 "$(rawhdr $L) (after the page load)" -H @$P/run/$L/hdr/raw
  patch $L 114 "$(pagehdr $L X-CSRF-TOKEN)" -H @$P/run/$L/hdr/page
  patch $L 115 "none"
  stoptb $L
done
# ---- KL: the copy K again, the sign-in's Location followed (a request shaped like a browser landing after sign-in), BEFORE any write
echo "== KL: the LABELLED HARNESS COPY, --probe.s6.csrf=cookie - the sign-in's Location followed before any write"
tb KL $TP $PORT --probe.s6.csrf=cookie $D1 || exit 1
login KL
loc=$($G -i '^location:' $P/run/KL/login.h | tr -d '\r' | sed -E 's/^[^:]*: //')
$CK -L -b $P/run/KL/jar-Asha -c $P/run/KL/jar-Asha -D $P/run/KL/d.h -o $P/run/KL/d.html -w '%{http_code} %{url_effective}' "$loc" | sed -E 's#http://127\.0\.0\.1:[0-9]+#<host>#; s/^/  GET the Location, redirects followed -> /'; echo
echo "  the landing page: hidden _csrf fields $($G -o 'name="_csrf"' $P/run/KL/d.html | wc -l | tr -d ' ') · Set-Cookie on its answers: $(sc $P/run/KL/d.h) · XSRF-TOKEN in the jar now: $(sed 's/^#HttpOnly_//' $P/run/KL/jar-Asha | awk '!/^#/ && $6=="XSRF-TOKEN" && $7!="" {n++} END {print n+0}')"
patch KL 117 "$(rawhdr KL) (the first write, after the landing)" -H @$P/run/KL/hdr/raw
stoptb KL
# ---- OFF: the exercise's wrong answer csrf.disable(), measured before the card (BLUE #872)
echo "== OFF: the LABELLED HARNESS COPY, --probe.s6.csrf=off (csrf.disable(); the exercise's wrong answer)"
tb OFF $TP $PORT --probe.s6.csrf=off $D1 || exit 1
chain OFF
login OFF
patch OFF 116 "none (the first write after sign-in)"
stoptb OFF
# ---- BR: the bearer-token chain's own CSRF behaviour (S10.22)
echo "== BR: the LABELLED HARNESS COPY, no switch + --spring.security.oauth2.resourceserver.jwt.public-key-location (a per-run RSA key; the resource-server DSL turns on)"
mkdir -p $P/run/brkey; chmod 700 $P/run/brkey
(umask 077; openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out $P/run/brkey/priv.pem 2>/dev/null; openssl pkey -in $P/run/brkey/priv.pem -pubout -out $P/run/brkey/pub.pem 2>/dev/null)
tb BR $TP $PORT --spring.security.oauth2.resourceserver.jwt.public-key-location=file:$P/run/brkey/pub.pem $D1 || exit 1
chain BR
(cd $P/run/brkey && $JAVA_HOME/bin/java "$H/JwtMint.java" priv.pem Ravi $P/run/BR/hdr/tok-ravi) | sed 's/^/  JwtMint: /'
br() { local L=$1 what=$2 who=$3 v=$4 n0 out; n0=$(ncs $L); out=$(WHO_NAME=${WN:-token} req $L $PORT PATCH /api/v1/customers/Ravi $who -H 'Content-Type: application/merge-patch+json' --data "{\"mealsPerDay\":$v}" | sed -E 's/^PATCH [^>]*-> //')
  echo "   PATCH mealsPerDay=$v as $what, NO CSRF token -> $out · CsrfFilter lines for THIS request: $(( $(ncs $L) - n0 ))"
  echo "   witness: $(req $L $PORT GET /api/v1/customers/Ravi Asha | sed -E 's/^GET [^>]*-> //')"; }
br BR "bearer(Ravi)" $P/run/BR/hdr/tok-ravi 3
br BR "Ravi by Basic (same JVM)" Ravi 4
(umask 077; echo 'not.a.token' > $P/run/BR/hdr/tok-junk)
WN=junk br BR "Bearer not.a.token" $P/run/BR/hdr/tok-junk 5
stoptb BR
echo "== BR0: TiffinBox (after/, no key: no resource server) - the same bearer token, NO CSRF token"
tb BR0 $TA $PORT $D1 || exit 1
chain BR0
cp $P/run/BR/hdr/tok-ravi $P/run/BR0/hdr/tok-ravi
br BR0 "bearer(Ravi)" $P/run/BR0/hdr/tok-ravi 3
csrfline BR0
stoptb BR0
rm -rf $P/run/brkey
echo "u37 $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
