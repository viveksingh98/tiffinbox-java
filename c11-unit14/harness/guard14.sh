#!/bin/bash
# guard14.sh — Course 11 unit 14's guard (unit 13's guard13.sh, its own names and band 22230-22239; this unit starts ONE PostgreSQL container (E14-C) by its own Testcontainers session; Docker is read here
# only by `ps` and `volume ls`): the factory lock's holder, other receipt runners, containers of another lane by name, listeners 20400-23999 not
# in this unit's band, the volume count. Prints what it saw; exit 0 CLEAN, 1 HIT. Never touches the lock. receipts.sh strips every 'GUARD ' line
# from a hashed capture.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
hit=0
lock="$L/spring-boot/.factory-lock"
if [ -f "$lock" ]; then echo "GUARD lock: $(/usr/bin/grep '^holder:' "$lock" | cut -c1-60)"; else echo "GUARD lock: absent"; fi
r=""
for pid in $(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' 2>/dev/null); do
  a=$(ps -o args= -p $pid 2>/dev/null); case "$a" in *c11-unit14/receipts.sh*) ;; *) r="$r $pid";; esac
done
if [ -n "$r" ]; then echo "GUARD runners: HIT$r"; hit=1; else echo "GUARD runners: none but ours"; fi
names=$($DK ps --format '{{.Names}}' 2>/dev/null)
echo "GUARD containers running, by name: $(echo $names)"
bad=$(echo "$names" | /usr/bin/grep -E '^(c10|c9|c8|tiffinbox-dev-|c11red-|c11blue-|c11s[0-9]+-|c11u[0-9]+-|ev1[0-9][a-c]-|u1[0-9]r)' | awk 'NF')
if [ -n "$bad" ]; then echo "GUARD containers: HIT $(echo $bad)"; hit=1; else echo "GUARD containers: none of another lane"; fi
ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=20400&&$1<=23999 && !($1>=22230&&$1<=22239)')
if [ -n "$ls" ]; then echo "GUARD listeners 20400-23999 (unit 14's own band 22230-22239 left out): HIT $(echo $ls)"; hit=1; else echo "GUARD listeners 20400-23999 (unit 14's own band 22230-22239 left out): none"; fi
echo "GUARD volumes $($DK volume ls -q 2>/dev/null | wc -l | tr -d ' ') · load1 $(sysctl -n vm.loadavg | awk '{print $2}') · $([ $hit = 0 ] && echo CLEAN || echo HIT)"
exit $hit
