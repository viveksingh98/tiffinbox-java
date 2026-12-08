#!/bin/bash
# u36x.sh — ev36 2026-12-08 (BLOCK (5)), unit 36's SameSite key by curl: the sign-in's Set-Cookie bytes (values masked) with remember-me
# ticked, on the NEW anchor (ta: the key in application.yaml, no argument) and on unit 35's after (tbe: no key). usage: P=... RUN=r1 bash u36x.sh   ports 21753-21754
set -u; : "${P:?}"; : "${RUN:?}"
. "$(dirname "$0")/lib36.sh"
echo "u36x $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$(dirname "$0")/guard.sh" | tail -1
for v in anchor before; do
  case $v in anchor) PT=21753; TR=ta;; before) PT=21754; TR=tbe;; esac; A=()
  tb X$v $TR $PT ${A[@]+"${A[@]}"} > /dev/null || exit 1
  run=$P/run/X$v; jar=$run/jar; B=http://127.0.0.1:$PT
  (umask 077; : > $jar; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwform)
  $CK -c $jar -b $jar -D $run/l0.h -o $run/login.html $B/login; csrf $run/login.html $run/secrets/tok
  $CK -c $jar -b $jar -D $run/l1.h -o /dev/null --data-urlencode username=Asha --data-urlencode password@$run/secrets/pwform --data-urlencode remember-me=on --data-urlencode _csrf@$run/secrets/tok $B/login
  rm -f $run/secrets/pwform $run/secrets/tok
  echo "== tree: $v ($TR)"
  echo "   GET /login (anonymous) Set-Cookie: $(grep -i '^set-cookie:' $run/l0.h | tr -d '\r' | sed -E 's/^[^:]*: //; s/^([^=]+)=[^;]*/\1=<masked>/' | tr '\n' '|')"
  echo "   POST /login (remember-me ticked) -> $(head -1 $run/l1.h | awk '{print $2}') · Set-Cookie: $(grep -i '^set-cookie:' $run/l1.h | tr -d '\r' | sed -E 's/^[^:]*: //; s/^([^=]+)=[^;]*/\1=<masked>/; s/Expires=[^;]*/Expires=<date>/' | tr '\n' '|')"
  stoptb X$v
done
echo "u36x $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
