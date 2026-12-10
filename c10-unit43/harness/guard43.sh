#!/bin/bash
# guard43.sh — ev43 2026-12-10 (the S7B probe guard.sh with unit 43's own band): exit 1 = HIT (another lane's runner, container or listener),
# 0 = clear. Unit 43's own: listeners 21820-21829 and 21840, containers c10u43-* (printed apart, never counted). Every other listener in
# 20400-21999 / 18425 / 18881-18884 is a HIT; other lanes' container prefixes are a HIT. open-webui is another owner's and not a HIT.
export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock
hit=0
pids=$(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' | grep -v "^$PPID$" || true)
for p in $pids; do a=$(ps -o args= -p $p | cut -c1-160); case "$a" in *c10-unit43*|*ev43*) continue;; esac; echo "GUARD runner PID $p: $a"; hit=1; done
names=$(docker ps --format '{{.Names}}' | grep -E '^(c9u|c9s|c8u|tiffinbox-dev-|c10u|c10s|red|blue)' | grep -v '^c10u43-' || true)
[ -n "$names" ] && { echo "GUARD containers: $names"; hit=1; }
lst=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '(($1>=20400 && $1<=21999) && !(($1>=21820 && $1<=21829) || $1==21840)) || $1==18425 || ($1>=18881 && $1<=18884)')
[ -n "$lst" ] && { echo "GUARD listeners: $(echo $lst)"; hit=1; }
own=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '($1>=21820 && $1<=21829) || $1==21840' | tr "\n" " ")
mine=$(docker ps --format '{{.Names}}' | grep -E '^c10u43-' | tr '\n' ' ')
echo "GUARD $(date +%T) own listeners: ${own:-none} own containers: ${mine:-none} -> $([ $hit = 0 ] && echo CLEAR || echo HIT)"
exit $hit
