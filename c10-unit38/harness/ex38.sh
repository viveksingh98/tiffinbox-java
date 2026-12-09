#!/bin/bash
# ex38.sh — ev38 2026-12-09: the exercise's ONE run (called by exercise/check.sh; harness, never TiffinBox's). The LABELLED HARNESS COPY tp
# is started with the given start properties; then, by curl, three requests with no credentials:
#   1. a request shaped like a browser's preflight from the page's origin O: OPTIONS /api/v1/customers/Ravi, Origin O, Access-Control-Request-
#      Method PATCH, -Headers content-type,x-csrf-token -> status, and whether the allow headers name O, PATCH and x-csrf-token
#   2. the same from another origin E -> status
#   3. an anonymous OPTIONS /api/v1/customers/Ravi with NO Origin (not a preflight) -> status
# usage: P=... PORT=2177x TP=tp bash ex38.sh [start properties]     prints one line per fact; never a cookie, token or password value
set -u; : "${P:?}"; : "${PORT:?}"; TP=${TP:-tp}
H=$(cd "$(dirname "$0")" && pwd)
. "$H/lib38.sh"
L=EX$PORT; B=http://127.0.0.1:$PORT; O=http://127.0.0.1:21778; E=http://localhost:21779
tb $L $TP $PORT "$@" > $P/ex-$L.start 2>&1 || { echo "START FAILED"; sed 's/^/  /' $P/ex-$L.start; exit 1; }
h=$P/run/$L/ex.h
yn() { $G -iE "^$1:" $h | tr -d '\r' | $G -qiE "$2" && echo yes || echo no; }
$CK -X OPTIONS -D $h -o /dev/null -H "Origin: $O" -H 'Access-Control-Request-Method: PATCH' -H 'Access-Control-Request-Headers: content-type,x-csrf-token' $B/api/v1/customers/Ravi
echo "preflight from O: $(head -1 $h | awk '{print $2}') · allow-origin O: $(yn access-control-allow-origin "^[^:]*: *http://127\.0\.0\.1:21778$") · allow-methods has PATCH: $(yn access-control-allow-methods 'PATCH') · allow-headers has the x-csrf-token header: $(yn access-control-allow-headers 'x-csrf-token')"
$CK -X OPTIONS -D $h -o /dev/null -H "Origin: $E" -H 'Access-Control-Request-Method: PATCH' -H 'Access-Control-Request-Headers: content-type,x-csrf-token' $B/api/v1/customers/Ravi
echo "preflight from E: $(head -1 $h | awk '{print $2}')"
$CK -X OPTIONS -D $h -o /dev/null $B/api/v1/customers/Ravi
echo "anonymous OPTIONS, no Origin: $(head -1 $h | awk '{print $2}')"
stoptb $L
