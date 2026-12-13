#!/bin/bash
# exercise/check.sh ANSWER-DIR — Course 11 unit 12's exercise check: "This test should fail if the cookie loses SameSite. It passes through
# MockMvc. Move it to the socket." receipts.sh runs every answer class (copied as package ev12x.<answer>) twice: as shipped (x-shipped.log) and
# with the same-site attribute removed (x-removed.log, QUESTION.txt's REMOVED line). SOLVED only if the answer is GREEN as shipped with a
# printed Set-Cookie holding SameSite=Lax (a check that ran on a cookie) AND RED with the attribute removed, its printed Set-Cookie without
# SameSite. A check green in both runs cannot fail: NOT SOLVED. Read off the EV12X lines and Surefire's per-class line, never the exit alone.
set -u; d="$1"; : "${EXLOGS:?}"
case "$d" in */.|*/exercise) pk=broken; name=shipped;; *) b=$(basename "$d"); pk=${b#near-miss-}; pk=$(echo "$pk" | tr -d '-'); name=$b;; esac
out="$name (package ev12x.$pk)"; why=""
for run in shipped removed; do
  log="$EXLOGS/x-$run.log"
  sc=$(/usr/bin/grep -E "^EV12X ev12x\.$pk\.SessionCookieSameSiteTest Set-Cookie " "$log" | head -1 | sed -E 's/^EV12X [^ ]+ Set-Cookie //')
  tr=$(/usr/bin/grep -E "Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+.* -- in ev12x\.$pk\.SessionCookieSameSiteTest" "$log" | head -1 | sed -E 's/^.*Tests run: ([0-9]+), Failures: ([0-9]+), Errors: ([0-9]+).*/\1 \2 \3/')
  set -- $tr; [ "${1:-0}" -ge 1 ] && [ "${2:-1}" = 0 ] && [ "${3:-1}" = 0 ] && v=green || v=red
  [ -z "$sc" ] && { why="$why [$run] no EV12X line"; sc="(none)"; }
  out="$out · [$run] Set-Cookie $sc · test $v"
  case $run in
    shipped) [ $v = green ] || why="$why [shipped] red"; case "$sc" in *SameSite=Lax*) ;; *) why="$why [shipped] no cookie with SameSite=Lax was checked";; esac;;
    removed) [ $v = red ] || why="$why [removed] green: the check cannot fail"; case "$sc" in *JSESSIONID=*SameSite*) why="$why [removed] the attribute was not removed";; *JSESSIONID=*) ;; *) why="$why [removed] no cookie printed";; esac;;
  esac
done
[ -z "$why" ] && echo "$out -> SOLVED" || echo "$out -> NOT SOLVED:$why"
