# c10-unit39/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "On the labelled copy, another page frames Asha's dashboard. Make Chrome refuse the frame without turning X-Frame-Options back on."
# (19 words, wc -w)
# usage: check.sh DIR — DIR/args holds the LABELLED HARNESS COPY's start properties, one per line (the copy = harness/mktp39.py's tree tp:
# before/ + harness/ProbeS6B.java + one hook line, built by receipts.sh; never TiffinBox). The broken start line is exercise/args
# (--probe.s6.frame=off: the pin's X-Frame-Options switched off). The copy is started with DIR/args by harness/u39.sh (MODE=framer) in sealed
# headless Chrome: Asha signs in, then a page on the SAME site (localhost, another port: the harness's frame.html, one iframe of /dashboard).
# PASS only if BOTH (i) Chrome's words for that framer include "kURLViolation directive=frame-ancestors" (the frame refused by the policy) AND
# (ii) curl's header list on GET /dashboard (Asha) has NO X-Frame-Options line — and the framer page was served (behaviour first: no start, no
# Chrome line, no header list = FAIL). Only then are the known wrong answers REFUSED BY NAME with what this run measured:
#   default-src 'self' alone   -> "with default-src 'self' alone, Chrome still framed her dashboard" (the dashboard read inside the frame)
#   frameOptions sameOrigin    -> "X-Frame-Options is back on: the task forbids it" (an X-Frame-Options line in curl's header list)
# Depends on: the env EX_H (receipts.sh's scratch folder: tree tp built) EX_HARNESS (c10-unit39/harness) EX_PORTS ("TB ATTACKER DEVTOOLS",
# three ports in 21780-21789); bash, node, Google Chrome, java on JAVA_HOME, perl, curl, grep, sed.
d=$1; set -- $(printf '%s' "$EX_PORTS"); tbp=$1; ap=$2; dp=$3   # $(...) is split by bash AND zsh -f (a bare $VAR is not, in zsh)
IFS='
'
set -- $(cat "$d/args" 2>/dev/null)   # one start property per line (a value may hold a space: frame-ancestors 'none')
unset IFS
a=$(cat "$d/args" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')
o=$(P="$EX_H" RUN=ex LABEL=EX$tbp TREE=tp PORT=$tbp AP=$ap DP=$dp MODE=framer /bin/bash "$EX_HARNESS/u39.sh" "$@" 2>&1)
served=$(printf '%s\n' "$o" | grep -cE '^\[same-site-framer\]   GET http://localhost:<attacker>/frame.html -> 200')
row=$(printf '%s\n' "$o" | grep -E '^  ROW same-site framer ')
csp=$(printf '%s\n' "$row" | sed -n 's/.*kURLViolation directive=frame-ancestors: \([a-z]*\).*/\1/p')
inside=$(printf '%s\n' "$row" | sed -n 's/.*the dashboard read inside the frame: \([a-z]*\).*/\1/p')
xfo=$(printf '%s\n' "$o" | sed -n 's/^   GET \/dashboard X-Frame-Options lines: \([0-9]*\).*/\1/p')
xfov=$(printf '%s\n' "$o" | grep -E '^   GET /dashboard \(Asha, Basic\): ' | grep -oE 'X-Frame-Options: [A-Za-z-]+' | sed 's/X-Frame-Options: //')
seen="framer page served: ${served:-0} · Chrome kURLViolation directive=frame-ancestors: ${csp:-no line} · dashboard read inside the frame: ${inside:-no line} · X-Frame-Options lines on /dashboard: ${xfo:-no header list}${xfov:+ ($xfov)}"
if [ "$served" = 1 ] && [ "$csp" = yes ] && [ "$xfo" = 0 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
case "$a" in *default-src*)
  if [ "$inside" = yes ]; then printf " ; REFUSED BY NAME: default-src 'self' alone - with default-src 'self' alone, Chrome still framed her dashboard"; fi;;
esac
case "$a" in *frame=sameorigin*)
  if [ "${xfo:-0}" != 0 ]; then printf ' ; REFUSED BY NAME: frameOptions sameOrigin - X-Frame-Options is back on: the task forbids it (X-Frame-Options: %s)' "$xfov"; fi;;
esac
exit 1
