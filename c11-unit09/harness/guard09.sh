#!/bin/bash
# guard09.sh — Course 11 unit 09's guard (unit 11's guard11.sh, its own names and band 22180-22189): the factory lock's holder, other receipt
# runners, containers of another lane by name, listeners 20400-23999 not in this unit's band, ~/.testcontainers.properties, the reuse variable.
# Prints what it saw; exit 0 CLEAN, 1 HIT. Never touches the lock. receipts.sh strips every 'GUARD ' line from a hashed capture.
# EV09 2026-12-16 (deviation, said in the README): ~/.testcontainers.properties was found PRESENT at this lane's start (written 03:09 CET by
# Testcontainers, by another run: one docker.client.strategy line). It is not this lane's file and is not removed. Every test JVM of this unit
# runs with user.home = the receipt's scratch home, so Testcontainers reads and writes ITS file there, never this one. The guard HITs if the
# file holds a reuse key (S11.28's concern) or if its md5 changes while the receipt runs (G09_TCP_MD5, set by receipts.sh at its start).
L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
hit=0
lock="$L/spring-boot/.factory-lock"
if [ -f "$lock" ]; then echo "GUARD lock: $(/usr/bin/grep '^holder:' "$lock" | cut -c1-60)"; else echo "GUARD lock: absent"; fi
r=""
for pid in $(pgrep -f '^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh' 2>/dev/null); do
  a=$(ps -o args= -p $pid 2>/dev/null); case "$a" in *c11-unit09/receipts.sh*) ;; *) r="$r $pid";; esac
done
if [ -n "$r" ]; then echo "GUARD runners: HIT$r"; hit=1; else echo "GUARD runners: none but ours"; fi
names=$($DK ps --format '{{.Names}}' 2>/dev/null)
echo "GUARD containers running, by name: $(echo $names)"
bad=$(echo "$names" | /usr/bin/grep -E '^(c10|c9|c8|tiffinbox-dev-|c11red-|c11blue-|c11s[0-9]+-|c11u0[0-8]-|c11u1[0-9]-|c11u2[0-9]-|ev11a-|u1[01]r)' ; echo "$names" | /usr/bin/grep -E '^u09r' | /usr/bin/grep -v "^${RID:-no-rid}-")
bad=$(echo "$bad" | awk 'NF')
if [ -n "$bad" ]; then echo "GUARD containers: HIT $(echo $bad)"; hit=1; else echo "GUARD containers: none of another lane"; fi
ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{print $9}' | sed 's/.*://' | sort -un | awk '$1>=20400&&$1<=23999 && !($1>=22180&&$1<=22189)')
if [ -n "$ls" ]; then echo "GUARD listeners 20400-23999 (unit 09's own band 22180-22189 left out): HIT $(echo $ls)"; hit=1; else echo "GUARD listeners 20400-23999 (unit 09's own band 22180-22189 left out): none"; fi
tp="$HOME/.testcontainers.properties"
if [ -e "$tp" ]; then
  rk=$(/usr/bin/grep -c 'reuse' "$tp"); m=$(md5 -q "$tp")
  if [ "$rk" != 0 ]; then echo "GUARD ~/.testcontainers.properties: PRESENT with a reuse key - HIT (S11.28)"; hit=1
  elif [ -n "${G09_TCP_MD5:-}" ] && [ "$m" != "$G09_TCP_MD5" ]; then echo "GUARD ~/.testcontainers.properties: CHANGED during this receipt - HIT"; hit=1
  else echo "GUARD ~/.testcontainers.properties: present, no reuse key, not this lane's (the test JVMs read user.home = the scratch home)"; fi
else echo "GUARD ~/.testcontainers.properties: absent"; fi
[ -n "${TESTCONTAINERS_REUSE_ENABLE+x}" ] && { echo "GUARD TESTCONTAINERS_REUSE_ENABLE: SET - HIT (no reuse in this unit)"; hit=1; } || echo "GUARD TESTCONTAINERS_REUSE_ENABLE: unset"
echo "GUARD load1 $(sysctl -n vm.loadavg | awk '{print $2}') · $([ $hit = 0 ] && echo CLEAN || echo HIT)"
exit $hit
