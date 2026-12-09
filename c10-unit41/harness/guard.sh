#!/bin/bash
# S10.10 guard for C10 ev41 (copy of c10-unit40/harness/guard.sh, band changed). Exit 1 = HIT (another lane's runner, container or listener), 0 = clear.
# This lane's band is 21800-21809 (+ 21890-21899 during verify): printed apart, never counted; every other listener in 20400-21899 / 18425 /
# 18881-18884 is a HIT.
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
hit=0
pids=$(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' || true)
for p in $pids; do echo "GUARD runner PID $p: $(ps -o args= -p $p | cut -c1-160)"; hit=1; done
names=$(docker ps --format '{{.Names}}' | grep -E '^(c9u|c9s|c8u|tiffinbox-dev-|c10u|c10s[12345]|red|blue)' || true)
[ -n "$names" ] && { echo "GUARD containers: $names"; hit=1; }
lst=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '(($1>=20400 && $1<=21899) && !($1>=21800 && $1<=21809) && !($1>=21890 && $1<=21899)) || $1==18425 || ($1>=18881 && $1<=18884)')
[ -n "$lst" ] && { echo "GUARD listeners: $(echo $lst)"; hit=1; }
own=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '($1>=21800 && $1<=21809) || ($1>=21890 && $1<=21899)')
echo "GUARD $(date +%T) own listeners: ${own:-none} -> $([ $hit = 0 ] && echo CLEAR || echo HIT)"
exit $hit
