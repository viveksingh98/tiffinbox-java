#!/bin/bash
# u42.sh — ev42 2026-12-09 (= the S7 probe's u42.sh; changed only where an "ev42:" comment says so): unit 42's rows, one TiffinBox JVM at a time (lib6.sh's tb: env -i, a config tree of its own per start,
# generated passwords and shutdown token in 600 files, never printed). Ports 21810-21817 (unit 42's §P band; ev42: was the probe's 21920-21926).
# ev42: TA / TP name the trees (default ta = c10-tiffinbox, tp = the LABELLED HARNESS COPY = ta + harness/ProbeS7Env.java); the probe's tp42.
#   J1 ta, no flag ............................ error answers (404 JSON / page); /actuator/env/<token key> as Ravi and anonymous
#   J2 ta + env exposed + show-values=when-authorized ... Ravi (Basic), Asha (Basic = one factor), Asha (form + TOTP = two factors)
#   J3 $TP probe.s7.env=authenticated + the same two keys, roles EMPTY .... Ravi, anonymous
#   J4 J3 + management.endpoint.env.roles=OWNER ............................. Ravi, Asha
#   J5 $TP probe.s7.boom=on ......................... /probe42/boom as Asha: Boot's error answer, defaults
#   J6 J5 + server.error.include-message=always + include-stacktrace=always (Boot 3's names) ... the same request
#   J7 J5 + spring.web.error.include-message=always + include-stacktrace=always (the pin's names) ... the same request (port 21816)
# /actuator/env answers are NEVER printed or filed whole: envread prints the status, the property's source (scratch path masked) and the
# value's CLASS only - "******" (Boot's mask), or "<masked: equals this run's shutdown-token file: yes|no, N chars>" - and, for the
# non-secret control key tiffinbox.port, the value itself. usage: P=... bash u42.sh RUN
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"; . "$here/lib42.sh"; run=$1; TA=${TA:-ta}; TP=${TP:-tp}   # ev42: lib42.sh, TA / TP
echo "u42 $run head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$here/guard.sh" | tail -1
TK=/actuator/env/tiffinbox.shutdown-token; PK=/actuator/env/tiffinbox.port
# envread LABEL PORT PATH WHO  (WHO = Asha|Ravi (Basic) | - | jar:FILE)
envread() { local label=$1 port=$2 path=$3 who=$4 b=$P/run/env.b h=$P/run/env.h auth=()
  case $who in -) ;; jar:*) auth=(-b ${who#jar:});; *) auth=(-H @$P/run/$label/hdr/$who);; esac
  (umask 077; rm -f $b $h; $CK -D $h -o $b -H 'Accept: application/json' ${auth[@]+"${auth[@]}"} "http://127.0.0.1:$port$path" > /dev/null 2>&1)
  local s loc; s=$(head -1 $h | awk '{print $2}'); loc=$($G -i '^location:' $h | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#<host>#g")   # S7 r1: Location added after r0
  local d; d=$($PY -I "$here/envread.py" "$b" "$P/run/$label/secrets/tiffinbox/shutdown-token" "$P")
  local wn=$who; case $who in jar:*) wn="Asha(two factors, session)";; -) wn=anonymous;; *) wn="$who(Basic)";; esac
  echo "  GET $path as $wn -> ${s:-none}${loc:+ · Location: $loc} · $d"; rm -f $b $h; }
# errread LABEL PORT PATH WHO ACCEPT — an error answer: status, content type, then the JSON keys with message / trace classified, or a page's <title>
errread() { local label=$1 port=$2 path=$3 who=$4 acc=$5 b=$P/run/err.b h=$P/run/err.h auth=()
  case $who in -) ;; *) auth=(-H @$P/run/$label/hdr/$who);; esac
  rm -f $b $h; $CK -D $h -o $b -H "Accept: $acc" ${auth[@]+"${auth[@]}"} "http://127.0.0.1:$port$path" > /dev/null 2>&1
  local s ct; s=$(head -1 $h | awk '{print $2}'); ct=$($G -i '^content-type:' $h | tr -d '\r' | sed 's/^[^:]*: //')
  local d; d=$($PY -I "$here/errread.py" "$b")
  echo "  GET $path as ${who/-/anonymous} Accept $acc -> ${s:-none} · $ct · $d"; rm -f $b $h; }
EXP=(--management.endpoints.web.exposure.include=health,prometheus,env --management.endpoint.env.show-values=when-authorized)

echo "== J1 $TA (TiffinBox as shipped), no flag"
tb J1-$run $TA 21810 || exit 1
errread J1-$run 21810 /no-such-route Asha 'application/json'
errread J1-$run 21810 /no-such-route Asha 'text/html'
envread J1-$run 21810 $TK Ravi; envread J1-$run 21810 $TK -
stoptb J1-$run
echo "== J2 $TA (TiffinBox as shipped) + ${EXP[*]}"
tb J2-$run $TA 21811 "${EXP[@]}" || exit 1
envread J2-$run 21811 $TK Ravi; envread J2-$run 21811 $TK Asha
TREE=$TA asha2f J2-$run 21811 $P/run/J2-$run/jar-asha2f
envread J2-$run 21811 $TK jar:$P/run/J2-$run/jar-asha2f; envread J2-$run 21811 $PK jar:$P/run/J2-$run/jar-asha2f
stoptb J2-$run
echo "== J3 $TP (THE LABELLED HARNESS COPY) --probe.s7.env=authenticated + ${EXP[*]} (roles empty)"
tb J3-$run $TP 21812 --probe.s7.env=authenticated "${EXP[@]}" || exit 1
chain J3-$run
envread J3-$run 21812 $TK Ravi; envread J3-$run 21812 $PK Ravi; envread J3-$run 21812 $TK -
stoptb J3-$run
echo "== J4 J3 + --management.endpoint.env.roles=OWNER"
tb J4-$run $TP 21813 --probe.s7.env=authenticated "${EXP[@]}" --management.endpoint.env.roles=OWNER || exit 1
envread J4-$run 21813 $TK Ravi; envread J4-$run 21813 $PK Ravi; envread J4-$run 21813 $TK Asha; envread J4-$run 21813 $PK Asha
stoptb J4-$run
echo "== J5 $TP --probe.s7.boom=on"
tb J5-$run $TP 21814 --probe.s7.boom=on || exit 1
errread J5-$run 21814 /probe42/boom Asha 'application/json'
errread J5-$run 21814 /probe42/boom Asha 'text/html'
stoptb J5-$run
echo "== J6 J5 + --server.error.include-message=always --server.error.include-stacktrace=always (Boot 3's key names)"
tb J6-$run $TP 21815 --probe.s7.boom=on --server.error.include-message=always --server.error.include-stacktrace=always || exit 1
errread J6-$run 21815 /probe42/boom Asha 'application/json'
errread J6-$run 21815 /probe42/boom Asha 'text/html'
# ev42 BLOCK (4): J6's FULL start log (console jvm.log + the pattern file full.log) grepped with a fixed string and an extended pattern; a copy
# with ONE planted line must match one more (the grep can hit). Matching lines are printed (logger + message, ≤ 200 chars, scratch path masked).
logg() { local f=$1 tag=$2; echo "  J6 log $tag: over 100 lines: $([ $(wc -l < $f) -gt 100 ] && echo yes || echo no) · grep -F 'server.error' $($G -cF 'server.error' $f) · grep -E 'server\.error|deprecat' $($G -cE 'server\.error|deprecat' $f) · grep -iE 'deprecat' $($G -ciE 'deprecat' $f)"
  $G -E 'server\.error|deprecat' $f | sed "s#$P#<P>#g" | cut -c1-200 | sed 's/^/    match: /'; }
logg $P/run/J6-$run/jvm.log 'console (jvm.log)'; logg $P/run/J6-$run/full.log 'pattern file (full.log)'
cp $P/run/J6-$run/jvm.log $P/run/J6-$run/plant.log; echo 'WARN o.s.b.c.p.PlantedLogger : PLANTED server.error.include-message is deprecated' >> $P/run/J6-$run/plant.log
echo "  PLANT (jvm.log + 1 planted line): grep -F 'server.error' $($G -cF 'server.error' $P/run/J6-$run/plant.log) · grep -E 'server\.error|deprecat' $($G -cE 'server\.error|deprecat' $P/run/J6-$run/plant.log)"
stoptb J6-$run
# S7 (measured, then changed 18:46): r0's J6 showed no message / trace - meta42 then read server.error.include-* as deprecated at level
# "error" since 4.0.0, replacement spring.web.error.include-*. J7 = J5 + the pin's own key names.
echo "== J7 J5 + --spring.web.error.include-message=always --spring.web.error.include-stacktrace=always (the pin's key names)"
tb J7-$run $TP 21816 --probe.s7.boom=on --spring.web.error.include-message=always --spring.web.error.include-stacktrace=always || exit 1
errread J7-$run 21816 /probe42/boom Asha 'application/json'
errread J7-$run 21816 /probe42/boom Asha 'text/html'
stoptb J7-$run
# ev42 BLOCK (2), first half: WHICH AuthenticationProvider handles TiffinBox's FORM sign-in (POST /login)? TiffinBox as shipped with ONE run-time key,
# ProviderManager at TRACE (it names each provider it tries); Ravi signs in on the form; the TRACE lines printed (logger + message).
echo "== P $TA (TiffinBox as shipped) + --logging.level.org.springframework.security.authentication.ProviderManager=TRACE · Ravi signs in on the FORM"
tb P-$run $TA 21817 --logging.level.org.springframework.security.authentication.ProviderManager=TRACE || exit 1
signin P-$run 21817 Ravi
echo "  ProviderManager TRACE lines in full.log: $($G -c '^TRACE org.springframework.security.authentication.ProviderManager' $P/run/P-$run/full.log)"
$G '^TRACE org.springframework.security.authentication.ProviderManager' $P/run/P-$run/full.log | sed -E 's/@[0-9a-f]{6,}//g' | cut -c1-200 | sort | uniq -c | sed 's/^ */    /'
stoptb P-$run
echo "JVMs of this lane left: $(for p in $(pgrep -x java); do ps -o args= -p $p | grep -c "$P"; done | awk '{s+=$1} END{print s+0}')"
echo "u42 $run tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
