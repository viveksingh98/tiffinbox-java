#!/bin/bash
# S10.10 guard for c10-unit33 (ev33 2026-12-08) = the S5B probe's guard.sh with the band 21720-21729 (was 21720-21799). Exit 1 = HIT (another lane's runner, container or
# listener), 0 = clear. The unit's own band is 21720-21729 (printed apart, never counted); every other listener in 20400-21899 / 18425 /
# 18881-18884 is a HIT. HIT containers: other lanes' prefixes incl. c10s4-* / c10s4b-*; this lane's c10s5b-* printed apart.
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
hit=0
pids=$(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' || true)
for p in $pids; do echo "GUARD runner PID $p: $(ps -o args= -p $p | cut -c1-160)"; hit=1; done
names=$(docker ps --format '{{.Names}}' | grep -E '^(c9u|c9s|c8u|tiffinbox-dev-|c10u|c10s[123]|c10s4|c10s5a|red|blue)' || true)
[ -n "$names" ] && { echo "GUARD containers: $names"; hit=1; }
lst=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '(($1>=20400 && $1<=21899) && !($1>=21720 && $1<=21729)) || $1==18425 || ($1>=18881 && $1<=18884)')
[ -n "$lst" ] && { echo "GUARD listeners: $(echo $lst)"; hit=1; }
own=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=21720 && $1<=21729')
mine=$(docker ps --format '{{.Names}}' | grep -E '^c10s5b-' | tr '\n' ' ')
echo "GUARD $(date +%T) own probe listeners: ${own:-none} own containers: ${mine:-none} -> $([ $hit = 0 ] && echo CLEAR || echo HIT)"
exit $hit
