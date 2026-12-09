#!/bin/bash
# t42.sh — ev42 2026-12-09, BLOCK (2) second half: the LOGIN FORM timing beat, CONDITIONAL (rule S7.d). The load gate is IN the script: the
# 1-min load must be < 8 at the head (before the JVM starts) AND at the tail; a failed gate prints the loads and NO ratio, no median, no verdict.
# Only if the gate holds: TiffinBox as shipped on 21818, POST /login on the FORM, a fresh session and a fresh CSRF token per attempt; pairs
# alternated: (a user that exists, wrong password) vs (a name that does not exist), plus an A/A control (exists-wrong vs exists-wrong);
# the POST's time_total only. usage: P=... [TA=ta] [N=30] bash t42.sh RUN
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"; . "$here/lib42.sh"; run=$1; TA=${TA:-ta}; N=${N:-30}
l1() { uptime | sed -E 's/.*load averages?: *//; s/,//g' | awk '{print $1}'; }
gate() { awk -v l="$1" 'BEGIN{exit !(l < 8)}'; }
h=$(l1); echo "t42 $run head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · gate (1-min < 8): $(gate $h && echo HOLDS || echo FAILS)"
gate $h || { echo "  GATE FAILED at the head (1-min $h): NO timing run, NO ratio - the timing beat is DROPPED for this run (S7.d)"; exit 0; }
tb T-$run $TA 21818 || exit 1
B=http://127.0.0.1:21818; R=$P/run/T-$run
one() { local u=$1 jar=$R/tj; (umask 077; : > $jar; openssl rand -hex 12 > $R/secrets/pwwrong)
  $CK -c $jar -b $jar -o $R/l.html $B/login; csrf $R/l.html $R/secrets/tok
  $CK -c $jar -b $jar -o /dev/null -w '%{time_total}\n' --data-urlencode username=$u --data-urlencode password@$R/secrets/pwwrong --data-urlencode _csrf@$R/secrets/tok $B/login
  rm -f $R/secrets/tok $R/secrets/pwwrong $jar; }
: > $R/t-exist; : > $R/t-absent; : > $R/t-a1; : > $R/t-a2
for i in $(seq 1 $N); do one Ravi >> $R/t-exist; one Nobody$i >> $R/t-absent; one Ravi >> $R/t-a1; one Ravi >> $R/t-a2; done
stoptb T-$run
t=$(l1); echo "t42 $run tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · gate (1-min < 8): $(gate $t && echo HOLDS || echo FAILS)"
gate $t || { echo "  GATE FAILED at the tail (1-min $t): NO ratio printed - the timing beat is DROPPED for this run (S7.d)"; exit 0; }
med() { sort -n $1 | awk '{a[NR]=$1} END{print (NR%2)? a[(NR+1)/2] : (a[NR/2]+a[NR/2+1])/2}'; }
me=$(med $R/t-exist); ma=$(med $R/t-absent); m1=$(med $R/t-a1); m2=$(med $R/t-a2)
echo "  pairs $N · median POST /login exists-wrong / absent ratio $(awk -v a=$me -v b=$ma 'BEGIN{printf "%.3f", a/b}') · A/A control ratio $(awk -v a=$m1 -v b=$m2 'BEGIN{printf "%.3f", a/b}')"
