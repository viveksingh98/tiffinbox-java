#!/bin/bash
# ex42.sh — ev42 2026-12-09: the exercise's ONE run (called by exercise/check.sh; harness, never TiffinBox's). The LABELLED HARNESS COPY tp is
# started with the given start properties; then GET /actuator/env/tiffinbox.shutdown-token as Ravi (Basic) and as Asha (Basic). Prints the
# status and the value's CLASS only (S7.c): "******" (Boot's mask) or <masked: equals this run's shutdown-token file: yes|no, N chars>.
# usage: P=... PORT=2181x TP=tp [EX_CACHE=dir] bash ex42.sh [start properties]     never prints a password, header, token or value
# EX_CACHE (receipts.sh sets it): ONE JVM per start line - the answers of a start line already run are re-read from EX_CACHE (the second shell's
# pass reads the first pass's answers; the check's own words are what that pass tests).
set -u; : "${P:?}"; : "${PORT:?}"; TP=${TP:-tp}
H=$(cd "$(dirname "$0")" && pwd); here=$H
. "$H/lib42.sh"
L=EX$PORT
if [ -n "${EX_CACHE:-}" ]; then k=$(printf '%s\n' "$*" | md5 -q); [ -f "$EX_CACHE/$k" ] && { cat "$EX_CACHE/$k"; exit 0; }; fi
tb $L $TP $PORT "$@" > $P/ex-$L.start 2>&1 || { echo "START FAILED"; $G -E 'EXITED|DIE' $P/ex-$L.start | sed 's/^/  /'; exit 1; }
TK=/actuator/env/tiffinbox.shutdown-token
# envread's body reader, reused: status + value class
rd() { local who=$1 b=$P/run/ex.b h=$P/run/ex.h; rm -f $b $h
  (umask 077; $CK -D $h -o $b -H 'Accept: application/json' -H @$P/run/$L/hdr/$who "http://127.0.0.1:$PORT$TK" > /dev/null 2>&1)
  local s c; s=$(head -1 $h 2>/dev/null | awk '{print $2}')
  c=$($PY -I "$here/exread.py" "$b" "$P/run/$L/secrets/tiffinbox/shutdown-token")
  rm -f $b $h; echo "as $who: ${s:-none} · ${c}"; }
out=$(rd Ravi; rd Asha); stoptb $L; echo "$out"
[ -n "${EX_CACHE:-}" ] && { mkdir -p "$EX_CACHE"; echo "$out" > "$EX_CACHE/$k"; }
exit 0
