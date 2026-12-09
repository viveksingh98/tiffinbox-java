#!/bin/bash
# S10.10 guard for C10 ev42 (copy of c10-unit41/harness/guard.sh, band changed; a runner of THIS unit's receipts.sh is not counted - it is
# the caller). Exit 1 = HIT (another lane's runner, container or listener), 0 = clear. This lane's band is 21810-21819: printed apart, never
# counted; every other listener in 20400-21899 / 18425 / 18881-18884 is a HIT.
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
hit=0
pids=$(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' || true)
for p in $pids; do a=$(ps -o args= -p $p | cut -c1-160); case "$a" in *c10-unit42/receipts.sh*|"/bin/bash receipts.sh") continue;; esac; echo "GUARD runner PID $p: $a"; hit=1; done
names=$(docker ps --format '{{.Names}}' 2>/dev/null | grep -E '^(c9u|c9s|c8u|tiffinbox-dev-|c10u|c10s[1234567]|red|blue)' || true)
[ -n "$names" ] && { echo "GUARD containers: $names"; hit=1; }
lst=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '(($1>=20400 && $1<=21899) && !($1>=21810 && $1<=21819)) || $1==18425 || ($1>=18881 && $1<=18884)')
[ -n "$lst" ] && { echo "GUARD listeners: $(echo $lst)"; hit=1; }
own=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=21810 && $1<=21819' | tr '\n' ' ')
echo "GUARD $(date +%T) own listeners: ${own:-none} -> $([ $hit = 0 ] && echo CLEAR || echo HIT)"
exit $hit
