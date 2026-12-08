#!/bin/bash
# u36c.sh — ev36 2026-12-08 = the S6 probe's u36c.sh re-taken: the identity control - tp (the attack copy's tree) with NO switch answers the
# request shaped like another site's form post as unit 35's after does (29 filters, 403, no Mallory), CsrfFilter at DEBUG, its lines counted
# for THAT request. With u36.sh's B (tp --probe.s6.csrf=off) this is the pair that changes ONE thing: the switch. usage: P=... RUN=r1 bash u36c.sh   port 21752
set -u; : "${P:?}"; : "${RUN:?}"; 
. "$(dirname "$0")/lib36.sh"
echo "u36c $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$(dirname "$0")/guard.sh" | tail -1
ATT="http://127.0.0.1:21756"   # the attacker's origin as a header only (no listener is needed for curl)
DBG=--logging.level.org.springframework.security.web.csrf=DEBUG
ncsrf() { $G -c 'Invalid CSRF token' "$P/run/$1/jvm.log"; }
login() { local L=$1 port=$2 run=$P/run/$1 B=http://127.0.0.1:$2; local jar=$run/jar-Asha
  (umask 077; : > "$jar"; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwform)
  $CK -c $jar -b $jar -o $run/login.html $B/login; csrf $run/login.html $run/secrets/tok
  $CK -c $jar -b $jar -D $run/login.h -o /dev/null --data-urlencode username=Asha --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $B/login
  rm -f $run/secrets/pwform $run/secrets/tok
  echo "  POST /login (Asha, the page's _csrf) -> $(head -1 $run/login.h | awk '{print $2}') · Location $(grep -i '^location:' $run/login.h | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#<host>#")"
  echo "  its Set-Cookie, value masked: $(grep -i '^set-cookie:' $run/login.h | tr -d '\r' | sed -E 's/^[^:]*: //; s/^([^=]+)=[^;]*/\1=<masked>/' | tr '\n' '|')"; }
forge() { local L=$1 port=$2 name=$3 tokfile=${4:-} run=$P/run/$1; local extra=() n0 n1
  [ -n "$tokfile" ] && extra=(--data-urlencode _csrf@$tokfile)
  n0=$(ncsrf $L)
  rm -f $run/f.h; $CK -b $run/jar-Asha -D $run/f.h -o $run/f.b -H "Origin: $ATT" -H "Referer: $ATT/attack.html" -H 'Accept: text/html' \
     --data-urlencode name=$name --data-urlencode mealsPerDay=2 --data-urlencode pricePerMeal=1 --data-urlencode mealType=VEG ${extra[@]+"${extra[@]}"} http://127.0.0.1:$port/customers
  sleep 0.3; n1=$(ncsrf $L)
  echo "  POST /customers name=$name (Origin $ATT, Asha's cookie, _csrf $([ -n "$tokfile" ] && echo "the page's" || echo NONE)) -> $(head -1 $run/f.h | awk '{print $2}')$(grep -i '^location:' $run/f.h | tr -d '\r' | sed 's/^[^:]*: / · Location /' | sed -E "s#127\.0\.0\.1:$port#<host>#") · $(grep -i "^content-type:" $run/f.h | tr -d "\r" | sed "s/^[^:]*: //") · body $(wc -c < $run/f.b | tr -d ' ') bytes"
  echo "   CsrfFilter 'Invalid CSRF token' lines written by THIS request: $((n1 - n0))"
  echo "   witness: $(req $L $port GET /api/v1/customers/$name Asha | sed -E 's/"timestamp"[^,]*,//')"; }
tb C tp 21752 $DBG || exit 1
chain C
login C 21752
echo "-- C1 the request shaped like another site's form post (no token), tp with no switch"
forge C 21752 Mallory
stoptb C
echo "u36c $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
