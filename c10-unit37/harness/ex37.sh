#!/bin/bash
# ex37.sh — ev37 2026-12-08: the exercise's ONE run (called by exercise/check.sh; harness, never TiffinBox's). The LABELLED HARNESS COPY tp is
# started with the given start properties; Asha signs in on the form (by curl); then, by curl, two writes shaped like a page script's:
#   1. the FIRST write after sign-in: PATCH /api/v1/customers/Ravi pricePerMeal=211 with X-XSRF-TOKEN = the XSRF-TOKEN cookie's value from
#      the jar (empty when the jar holds none) -> status, stored price (witness: GET as Asha by Basic)
#   2. a TOKENLESS write: the same PATCH, pricePerMeal=212, NO CSRF header -> status, stored price, CsrfFilter lines for it
# usage: P=... PORT=2176x TP=tp bash ex37.sh [start properties]     prints one line per fact; never a cookie, token or password value
set -u; : "${P:?}"; : "${PORT:?}"; TP=${TP:-tp}
H=$(cd "$(dirname "$0")" && pwd)
. "$H/lib37.sh"
L=EX$PORT; B=http://127.0.0.1:$PORT
tb $L $TP $PORT --logging.level.org.springframework.security.web.csrf=DEBUG "$@" > $P/ex-$L.start 2>&1 || { echo "START FAILED"; cat $P/ex-$L.start | sed 's/^/  /'; exit 1; }
run=$P/run/$L; jar=$run/jar-Asha
(umask 077; : > "$jar"; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwform)
$CK -c $jar -b $jar -o $run/login.html $B/login; csrf $run/login.html $run/secrets/tok
s1=$($CK -c $jar -b $jar -o /dev/null -w '%{http_code}' --data-urlencode username=Asha --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $B/login)
rm -f $run/secrets/pwform $run/secrets/tok
n=$(sed 's/^#HttpOnly_//' $jar | awk '!/^#/ && $6=="XSRF-TOKEN" && $7!="" {n++} END {print n+0}')
echo "sign-in: POST /login -> $s1 · XSRF-TOKEN in the jar after it: $n"
(umask 077; v=$(sed 's/^#HttpOnly_//' $jar | awk '!/^#/ && $6=="XSRF-TOKEN" {print $7}' | tail -1); printf 'X-XSRF-TOKEN: %s\n' "$v" > $run/hdr/raw)
price() { $CK -H @$run/hdr/Asha -H 'Accept: application/json' "$B/api/v1/customers/Ravi" | $PY -I -c 'import json,sys; print(json.load(sys.stdin).get("pricePerMeal"))'; }
w() { local v=$1; shift; local n0 st; n0=$($G -c 'Invalid CSRF token' $run/jvm.log)
  st=$($CK -b $jar -c $jar -o /dev/null -w '%{http_code}' -X PATCH -H 'Accept: application/json' -H 'Content-Type: application/merge-patch+json' --data "{\"pricePerMeal\":$v}" "$@" $B/api/v1/customers/Ravi)
  echo "$st · stored $(price) · CsrfFilter lines $(( $($G -c 'Invalid CSRF token' $run/jvm.log) - n0 ))"; }
echo "first write (X-XSRF-TOKEN = the cookie's value): $(w 211 -H @$run/hdr/raw)"
echo "tokenless write (no CSRF header): $(w 212)"
stoptb $L
