#!/bin/bash
# guard04.sh (unit 02's guard02.sh, its own names and band) — Course 11 unit 04's guard (S11.12): the factory lock's what:, the runners, Docker names of other lanes, listeners in other
# courses' bands and 22000-23999 not ours. Prints what it saw; exit 0 CLEAN, 1 HIT. Never touches the lock.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
hit=0
lock="$L/spring-boot/.factory-lock"
if [ -f "$lock" ]; then echo "GUARD lock: $(/usr/bin/grep '^holder:' "$lock" | cut -c1-60)"; else echo "GUARD lock: absent"; fi
r=""
for pid in $(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' 2>/dev/null); do
  a=$(ps -o args= -p $pid 2>/dev/null); case "$a" in *c11-unit04/receipts.sh*) ;; *) r="$r $pid";; esac
done
if [ -n "$r" ]; then echo "GUARD runners: HIT$r"; hit=1; else echo "GUARD runners: none but ours"; fi
names=$($DK ps --format '{{.Names}}' 2>/dev/null)
bad=$(echo "$names" | /usr/bin/grep -E '^(c10|c9|c8|tiffinbox-dev-|c11red-|c11blue-|c11s[0-9]+-|c11u0[0-35-9]-|c11u[1-9][0-9]-)')
if [ -n "$bad" ]; then echo "GUARD containers: HIT $(echo $bad)"; hit=1; else echo "GUARD containers: none of another lane"; fi
ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=20400&&$1<=23999 && !($1>=22130&&$1<=22139)')
if [ -n "$ls" ]; then echo "GUARD listeners 20400-23999 (unit 04's own band 22130-22139 left out): HIT $(echo $ls)"; hit=1; else echo "GUARD listeners 20400-23999 (unit 04's own band 22130-22139 left out): none"; fi
echo "GUARD load1 $(sysctl -n vm.loadavg | awk '{print $2}') · $([ $hit = 0 ] && echo CLEAN || echo HIT)"
exit $hit
