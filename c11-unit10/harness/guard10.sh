#!/bin/bash
# guard10.sh (unit 08's guard08.sh, its own names and band) — Course 11 unit 10's guard (S11.12): the factory lock's what:, the runners, Docker
# names of other lanes, listeners in other courses' bands and 20400-23999 not ours (unit 10's own band 22190-22199 left out), and - new in unit
# 10 (ruling 6) - the containers running, by name, and the reused containers of another run (a c11.reuse label that is not this run's RID).
# Prints what it saw; exit 0 CLEAN, 1 HIT. Never touches the lock. receipts.sh strips every 'GUARD ' line from a hashed capture.
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
hit=0
lock="$L/spring-boot/.factory-lock"
if [ -f "$lock" ]; then echo "GUARD lock: $(/usr/bin/grep '^holder:' "$lock" | cut -c1-60)"; else echo "GUARD lock: absent"; fi
r=""
for pid in $(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' 2>/dev/null); do
  a=$(ps -o args= -p $pid 2>/dev/null); case "$a" in *c11-unit10/receipts.sh*) ;; *) r="$r $pid";; esac
done
if [ -n "$r" ]; then echo "GUARD runners: HIT$r"; hit=1; else echo "GUARD runners: none but ours"; fi
names=$($DK ps --format '{{.Names}}' 2>/dev/null)
echo "GUARD containers running, by name: $(echo $names)"
bad=$(echo "$names" | /usr/bin/grep -E '^(c10|c9|c8|tiffinbox-dev-|c11red-|c11blue-|c11s[0-9]+-|c11u0[0-9]-|c11u1[1-9]-)')
if [ -n "$bad" ]; then echo "GUARD containers: HIT $(echo $bad)"; hit=1; else echo "GUARD containers: none of another lane"; fi
other=$($DK ps -a --filter label=c11.reuse --format '{{.Label "c11.reuse"}}' 2>/dev/null | /usr/bin/grep -v "^${RID:-no-rid}-" | awk 'NF')
if [ -n "$other" ]; then echo "GUARD reused containers of another run (c11.reuse label not this run's): HIT $(echo "$other" | wc -l | tr -d ' ')"; hit=1; else echo "GUARD reused containers of another run: none"; fi
ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=20400&&$1<=23999 && !($1>=22190&&$1<=22199)')
if [ -n "$ls" ]; then echo "GUARD listeners 20400-23999 (unit 10's own band 22190-22199 left out): HIT $(echo $ls)"; hit=1; else echo "GUARD listeners 20400-23999 (unit 10's own band 22190-22199 left out): none"; fi
[ -e "$HOME/.testcontainers.properties" ] && { echo "GUARD ~/.testcontainers.properties: PRESENT - HIT (S11.28: never created here; a reuse flag in it would change R4 and X1)"; hit=1; } || echo "GUARD ~/.testcontainers.properties: absent"
echo "GUARD load1 $(sysctl -n vm.loadavg | awk '{print $2}') · $([ $hit = 0 ] && echo CLEAN || echo HIT)"
exit $hit
