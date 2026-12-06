#!/bin/bash
# S10.10 guard for the C10 ev28 (S4B) (twin of the S3 probe's guard.sh). Exit 1 = HIT (another lane's runner, container or listener), 0 = clear.
# The probe's own band is 21700-21799 (printed apart, never counted); every other listener in 20400-21899 / 18425 / 18881-18884 is a HIT.
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
hit=0
pids=$(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' || true)
for p in $pids; do echo "GUARD runner PID $p: $(ps -o args= -p $p | cut -c1-160)"; hit=1; done
names=$(docker ps --format '{{.Names}}' | grep -E '^(c9u|c9s|c8u|tiffinbox-dev-|c10u|c10s[123]|c10s4-|red|blue)' || true)
[ -n "$names" ] && { echo "GUARD containers: $names"; hit=1; }
lst=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '(($1>=20400 && $1<=21899) && !($1>=21700 && $1<=21799)) || $1==18425 || ($1>=18881 && $1<=18884)')
[ -n "$lst" ] && { echo "GUARD listeners: $(echo $lst)"; hit=1; }
own=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=21700 && $1<=21799')
mine=$(docker ps --format '{{.Names}}' | grep -E '^c10s4b-' | tr '\n' ' ')
echo "GUARD $(date +%T) own probe listeners: ${own:-none} own containers: ${mine:-none} -> $([ $hit = 0 ] && echo CLEAR || echo HIT)"
exit $hit
