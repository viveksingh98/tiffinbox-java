#!/bin/bash
# u36.sh — ev36 2026-12-08, unit 36 by curl (a browser's rows are u36b.sh / cdp36.mjs's) = the S6 probe's u36.sh re-taken on the NEW anchor, with
# CsrfFilter's lines counted PER REQUEST (BLOCK (10), RED #879) instead of the probe's `tail -1`. usage: P=... RUN=r1 bash u36.sh   ports 21750 / 21751
#  A = the NEW anchor (ta = after/, with server.servlet.session.cookie.same-site: lax), CsrfFilter at DEBUG: Asha signs in on the form; the
#      Set-Cookie bytes (value masked); the add-customer page's hidden _csrf (present? length? two loads equal?); a request SHAPED LIKE another
#      site's form post (form fields only, Origin of another site, Asha's cookie, NO _csrf) -> status + CsrfFilter lines for THAT request + the
#      witness (GET /api/v1/customers/Mallory as Asha by Basic); the CONTROL in the same JVM: the same POST with the page's _csrf; the first
#      page's token used after the second page was served.
#  B = the labelled attack copy (tp = unit 35's after + ProbeS6, --probe.s6.csrf=off; CSRF OFF — never run as TiffinBox), CsrfFilter at DEBUG
#      (it has no CsrfFilter: 28 filters) — the same request shape -> status + witness.
set -u; : "${P:?}"; : "${RUN:?}"; PORTA=${PORTA:-21750}; PORTB=${PORTB:-21751}
. "$(dirname "$0")/lib36.sh"
echo "u36 $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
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
# ---- A: the NEW anchor
tb A ta $PORTA $DBG || exit 1
r=$P/run/A; chain A
login A $PORTA
$CK -b $r/jar-Asha -c $r/jar-Asha -o $r/new1.html http://127.0.0.1:$PORTA/customers/new; csrf $r/new1.html $r/secrets/t1
$CK -b $r/jar-Asha -c $r/jar-Asha -o $r/new2.html http://127.0.0.1:$PORTA/customers/new; csrf $r/new2.html $r/secrets/t2
echo "  GET /customers/new (Thymeleaf's form): hidden _csrf $([ -s $r/secrets/t1 ] && echo "present, $(wc -c < $r/secrets/t1 | tr -d ' ') chars" || echo absent) · form fields: $(grep -oE 'name="[^"]+"' $r/new1.html | sort -u | tr '\n' ' ')"
echo "  two loads of the page: the two _csrf values equal: $(cmp -s $r/secrets/t1 $r/secrets/t2 && echo true || echo false)"
echo "  a CSRF cookie in Asha's jar: $(grep -ciE 'XSRF|CSRF' $r/jar-Asha) · cookie names: $(sed 's/^#HttpOnly_//' $r/jar-Asha | awk '!/^#/ && NF>=7 {print $6}' | sort | tr '\n' ' ')"
echo "-- A1 a request shaped like another site's form post (no token)"
forge A $PORTA Mallory
echo "   Spring Security's line (the last CsrfFilter line, host masked): $(grep -E 'CsrfFilter' $r/jvm.log | grep -oE 'CsrfFilter *: .*' | sed -E 's#https?://127\.0\.0\.1:[0-9]+#<host>#g' | tail -1 | cut -c1-200)"
n0=$(ncsrf A); echo "   the 403 for a JSON client: $(req A $PORTA POST /customers jar:$r/jar-Asha -H "Origin: $ATT" --data-urlencode name=Mallory2 --data-urlencode mealsPerDay=2 --data-urlencode pricePerMeal=1 --data-urlencode mealType=VEG) · CsrfFilter lines for it: $(( $(sleep 0.3; ncsrf A) - n0 ))"
echo "-- A2 the control: the same post with the second page's _csrf"
forge A $PORTA Malini $r/secrets/t2
echo "-- A3 the FIRST page's _csrf, after the second page was served"
forge A $PORTA Manoj $r/secrets/t1
rm -f $r/secrets/t1 $r/secrets/t2
stoptb A
# ---- B: the labelled attack copy
echo "== B: tp --probe.s6.csrf=off (THE ATTACK COPY, CSRF OFF, labelled; unit 35's after + ProbeS6)"
tb B tp $PORTB --probe.s6.csrf=off $DBG || exit 1
chain B
login B $PORTB
echo "-- B1 the same request shape (no token)"
forge B $PORTB Mallory
stoptb B
echo "u36 $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
