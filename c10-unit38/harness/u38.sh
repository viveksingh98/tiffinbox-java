#!/bin/bash
# u38.sh — ev38 2026-12-09 = the S6 probe's filed u38.sh (unit 38, CORS and Security Together, by curl with Origin headers) with: lib38.sh,
# ONE port of the unit's band (one JVM at a time), the mapped-write rows in EVERY run, CORS DEBUG + the chain's DEBUG line on every start,
# each 401 / 403 / 500 attributed PER REQUEST (the entry point's WWW-Authenticate header; DefaultCorsProcessor's 'Reject:' lines; the
# IllegalArgumentException lines and which frame threw: CorsFilter's or the DispatcherServlet's), the CorsFilter's place read off the chain's
# own line, anonymous OPTIONS rows with NO Origin (what the chain answers a request that is not a preflight), a write with NO Origin
# (a client that sends none), and the copy W (the exercise's wrong answer: requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()).
# What a browser then does with an answer is NOT claimed here (every row is curl's - S6.c).
# usage: P=... RUN=r1 PORT=21770 TA=ta TP=tp bash u38.sh      (TA = after/ built; TP = the LABELLED HARNESS COPY built by harness/mktp38.py)
# The page's origin O = http://127.0.0.1:21778 and another origin E = http://localhost:21779 are HEADER VALUES only (nothing listens there).
#   C0 TA                                                        TiffinBox as shipped: no CORS anywhere (no CorsFilter in the chain)
#   C1 TP --probe.s6.mvccors=O                                   Spring MVC's CORS mapping for /api/** only (no http.cors)  (LABELLED COPY)
#   C2 TP --probe.s6.mvccors=O --probe.s6.cors=chain             + http.cors(withDefaults()) - the one thing changed vs C1  (LABELLED COPY)
#   C3 TP --probe.s6.mvccors=* --probe.s6.cred=true --probe.s6.cors=chain   allowCredentials(true) with the origin *        (LABELLED COPY)
#   W  TP --probe.s6.mvccors=O --probe.s6.optpermit=true         C1 + requestMatchers(HttpMethod.OPTIONS, "/**").permitAll(), no http.cors
#                                                                (the exercise's wrong answer)                               (LABELLED COPY)
set -u; : "${P:?}"; : "${RUN:?}"; PORT=${PORT:-21770}; TA=${TA:-ta}; TP=${TP:-tp}
H=$(cd "$(dirname "$0")" && pwd)
. "$H/lib38.sh"
O=http://127.0.0.1:21778; E=http://localhost:21779
echo "u38 $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$H/guard.sh" | tail -1
hd() { $G -iE "^($2):" $1 | tr -d '\r' | sed -E 's/^([^:]*): /\1=/' | tr '\n' ' ' | sed 's/ $//'; }
# cnt L — the per-request attribution counters off the JVM's console log: Reject lines, IllegalArgumentException message lines, the
# CorsFilter frame, the DispatcherServlet's 'Servlet.service()' line
cnt() { local f=$P/run/$1/jvm.log; echo "$($G -c "DefaultCorsProcessor.*Reject: " $f) $($G -c 'IllegalArgumentException: When allowCredentials is true' $f) $($G -c 'at org.springframework.web.filter.CorsFilter.doFilterInternal' $f) $($G -c 'Servlet.service() for servlet \[dispatcherServlet\]' $f)"; }
att() { local a b; a=($1); b=($(cnt $2)); echo "log lines for THIS request: DefaultCorsProcessor Reject $(( ${b[0]} - ${a[0]} )) · IllegalArgumentException $(( ${b[1]} - ${a[1]} )) (CorsFilter frame $(( ${b[2]} - ${a[2]} )), dispatcherServlet $(( ${b[3]} - ${a[3]} )))"; }
# sa — an Allow header's method list SORTED (its order varies from one JVM start to the next: ev38 rec1 vs rec2, the same tree)
sa() { $PY -I -c 'import re,sys; s=sys.stdin.read().rstrip("\n"); print(re.sub(r"(?<![-\w])Allow=([A-Z][A-Z, ]*[A-Z])", lambda m: "Allow(sorted)=" + ",".join(sorted(x.strip() for x in m.group(1).split(","))), s))'; }
oname() { if [ "$1" = "$O" ]; then echo "O $1"; elif [ "$1" = "$E" ]; then echo "E $1"; else echo "none"; fi; }
pre() { local L=$1 origin=$2 path=$3 h=$P/run/pre.h b=$P/run/pre.b c0; rm -f $h $b; c0=$(cnt $L)
  $CK -X OPTIONS -D $h -o $b -H "Origin: $origin" -H 'Access-Control-Request-Method: PATCH' -H 'Access-Control-Request-Headers: content-type,x-csrf-token' "http://127.0.0.1:$PORT$path" >/dev/null 2>&1
  echo "   preflight OPTIONS $path (Origin $(oname $origin), PATCH, content-type + x-csrf-token, no credentials) -> $(head -1 $h | awk '{print $2}') · $(hd $h 'access-control-[a-z-]+|www-authenticate|allow|location') · body $(head -c 120 $b | tr '\n' ' ' | sed -E 's/"timestamp":"[^"]*",?//')" | sa
  echo "    $(att "$c0" $L)"; }
opt() { local L=$1 path=$2 h=$P/run/opt.h b=$P/run/opt.b; rm -f $h $b
  $CK -X OPTIONS -D $h -o $b "http://127.0.0.1:$PORT$path" >/dev/null 2>&1
  echo "   anonymous OPTIONS $path (NO Origin, not a preflight, no credentials) -> $(head -1 $h | awk '{print $2}') · $(hd $h 'allow|www-authenticate|access-control-[a-z-]+|location' | sed -E "s#127\.0\.0\.1:$PORT#<host>#g") · body $(head -c 80 $b | tr '\n' ' ' | sed -E 's/"timestamp":"[^"]*",?//')" | sa; }
act() { local L=$1 origin=$2 h=$P/run/act.h c0 oh=(); rm -f $h; c0=$(cnt $L); [ "$origin" = none ] || oh=(-H "Origin: $origin")
  $CK -D $h -o /dev/null -H @$P/run/$L/hdr/Asha ${oh[@]+"${oh[@]}"} -H 'Accept: application/json' "http://127.0.0.1:$PORT/api/v1/customers/Ravi"
  echo "   GET /api/v1/customers/Ravi as Asha (Basic), Origin $(oname $origin) -> $(head -1 $h | awk '{print $2}') · $(hd $h 'access-control-[a-z-]+|vary') · $(att "$c0" $L)"; }
wr() { local L=$1 origin=$2 name=$3 run=$P/run/$1 h=$P/run/wr.h
  $CK -b $run/jar-Asha -c $run/jar-Asha -o $run/new.html http://127.0.0.1:$PORT/customers/new; csrf $run/new.html $run/secrets/tok
  rm -f $h; $CK -b $run/jar-Asha -D $h -o $run/wr.b -H "Origin: $origin" --data-urlencode name=$name --data-urlencode mealsPerDay=2 --data-urlencode pricePerMeal=1 --data-urlencode mealType=VEG --data-urlencode _csrf@$run/secrets/tok http://127.0.0.1:$PORT/customers
  rm -f $run/secrets/tok
  echo "   simple-request write POST /customers name=$name (Asha's session, the page's _csrf, Origin $(oname $origin)) -> $(head -1 $h | awk '{print $2}') · Location: $($G -i '^location:' $h | tr -d '\r' | sed -E "s/^[^:]*: //; s#127\.0\.0\.1:$PORT#<host>#") · $(hd $h 'access-control-[a-z-]+')"
  echo "    witness: $(req $L $PORT GET /api/v1/customers/$name Asha | sed -E 's/^GET [^>]*-> //; s/\{"detail".*"status":404.*/404 (no such customer)/')"; }
stored() { $CK -H @$P/run/$1/hdr/Asha -H 'Accept: application/json' http://127.0.0.1:$PORT/api/v1/customers/Ravi | $PY -I -c 'import json,sys; print(json.load(sys.stdin).get("pricePerMeal"))' 2>/dev/null; }
mw() { local L=$1 origin=$2 v=$3 c0 oh=() out; c0=$(cnt $L); [ "$origin" = none ] || oh=(-H "Origin: $origin")
  out=$(req $L $PORT PATCH /api/v1/customers/Ravi jar:$P/run/$L/jar-Asha -H @$P/run/$L/hdr/csrf-Asha ${oh[@]+"${oh[@]}"} -H 'Content-Type: application/merge-patch+json' --data "{\"pricePerMeal\":$v}" | sed -E 's/^PATCH [^>]*-> //' | cut -c1-120)
  echo "   mapped write PATCH /api/v1/customers/Ravi pricePerMeal=$v (Asha's session + X-CSRF-TOKEN, Origin $(oname $origin)) -> $out · $(att "$c0" $L)"
  echo "    witness: stored pricePerMeal now $(stored $L) (GET as Asha by Basic, no Origin)"; }
corspos() { $PY -I -c '
import re,sys
m=re.search(r"Will secure (.*?) with filters: (.*)", open(sys.argv[1]).read())
n=[x.strip() for x in m.group(2).split(",")]
if "CorsFilter" in n:
    i=n.index("CorsFilter"); print(f"  CorsFilter in the chain line: position {i+1} of {len(n)}, after {n[i-1]}, before {n[i+1]}")
else: print(f"  CorsFilter in the chain line: absent ({len(n)} filters)")
' $P/run/$1/jvm.log; }
corsline() { echo "   CORS log lines, distinct (DefaultCorsProcessor / CorsFilter / IllegalArgumentException): $($G -E 'CorsProcessor|CorsFilter\.|IllegalArgumentException' $P/run/$1/jvm.log | $G -v 'Will secure' | sed -E 's/^.*(WARN|ERROR|DEBUG|INFO) +[0-9]+ --- \[[^]]*\] *//; s/^[[:space:]]+//' | cut -c1-200 | sort -u | head -4 | tr '\n' '|')"; }
for C in C0 C1 C2 C3 W; do
  case $C in
    C0) T=$TA; A=(); NO=Aarav; NE=Aditi; what="TiffinBox as shipped (after/), no CORS anywhere";;
    C1) T=$TP; A=(--probe.s6.mvccors=$O); NO=Bhavna; NE=Bilal; what="LABELLED HARNESS COPY: Spring MVC's CORS mapping /api/** for O only";;
    C2) T=$TP; A=(--probe.s6.mvccors=$O --probe.s6.cors=chain); NO=Chitra; NE=Chetan; what="LABELLED HARNESS COPY: C1 + http.cors(withDefaults())";;
    C3) T=$TP; A=('--probe.s6.mvccors=*' --probe.s6.cred=true --probe.s6.cors=chain); NO=Divya; NE=Deepak; what="LABELLED HARNESS COPY: allowCredentials(true) with the origin *, + http.cors";;
    W)  T=$TP; A=(--probe.s6.mvccors=$O --probe.s6.optpermit=true); NO=Waman; NE=Wasim; what="LABELLED HARNESS COPY: C1 + requestMatchers(HttpMethod.OPTIONS, \"/**\").permitAll(), no http.cors (the exercise's wrong answer)";;
  esac
  echo "== $C: $what"
  tb $C $T $PORT ${A[@]+"${A[@]}"} --logging.level.org.springframework.web.cors=DEBUG --logging.level.org.springframework.web.filter.CorsFilter=DEBUG || { echo "   ($C did not start)"; continue; }
  chain $C; corspos $C
  pre $C $O /api/v1/customers/Ravi
  pre $C $E /api/v1/customers/Ravi
  opt $C /api/v1/customers/Ravi
  opt $C /dashboard
  opt $C /actuator/env
  act $C $O; act $C $E; act $C none
  signin $C $PORT Asha > /dev/null
  wr $C $O $NO
  wr $C $E $NE
  mw $C $O 131
  mw $C $E 132
  mw $C none 133
  corsline $C
  stoptb $C
done
echo "u38 $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
