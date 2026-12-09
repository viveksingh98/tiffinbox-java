#!/bin/bash
# u39.sh — ev39 2026-12-09 = the S6B probe's u39c.sh (`_research/s6b-probe-2026-12-09/scripts/u39c.sh`) with: lib39.sh and unit 39's band
# (TiffinBox PORT, jwebserver PORT+1, DevTools PORT+2 — all in 21780-21789; AP / DP may be given); TREE named (tp = before/ + the harness,
# tpx = after/ + the harness); Chrome's "GET data:" lines (the images of Chrome's own error page in a refused frame) dropped from the capture;
# a ROW summary per Chrome read off this run's own output, and EXPECT asserted on it (ASSERT ... PASS / FAIL); MODE=framer runs Chrome 1's
# sign-in and the same-site framer only (the exercise's check).
# usage: P=... RUN=rec LABEL=A TREE=tp PORT=21780 [EXPECT="xfo=yes csp=no inside=no passkey=1 referer=origin"] bash u39.sh [switches...]
# TiffinBox = TREE at http://localhost:PORT, always --probe.s6.page=on (the LABELLED harness page /probe39/page). The attacker: the JDK's
# jwebserver on 127.0.0.1:PORT+1 serving frame.html (an iframe of TiffinBox's /dashboard) - opened as http://localhost:PORT+1 (the SAME site,
# another origin) and as http://127.0.0.1:PORT+1 (ANOTHER site) - and r.html (a landing page for the Referer row).
# Steps: Asha signs in · the same-site framer · the cross-site framer · the harness page (inline script + text/plain script) · /dashboard ·
# fetch twice /api/v1/customers/Ravi (C10-17) · leave /dashboard for another site (Referer) · then a FRESH second Chrome profile (anonymous):
# /login and its passkey button, /login again.
set -u; : "${P:?}"; : "${RUN:?}"; : "${LABEL:?}"; : "${TREE:?}"; : "${PORT:?}"
. "$(dirname "$0")/lib39.sh"
CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; AP=${AP:-$((PORT+1))}; DP=${DP:-$((PORT+2))}
[ $AP -le 21789 ] && [ $DP -le 21789 ] || die "attacker / DevTools port outside the band"
[ "$(listeners $AP)" = 0 ] && [ "$(listeners $DP)" = 0 ] || die "attacker / DevTools port bound"
echo "u39 $RUN $LABEL head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$(dirname "$0")/guard.sh" | tail -1
echo "  tree $TREE · switches: --probe.s6.page=on${*:+ $*}"
tb $LABEL $TREE $PORT --probe.s6.page=on "$@" || exit 1
run=$P/run/$LABEL; att=$run/attacker; mkdir -p $att
printf '<!DOCTYPE html>\n<html><head><title>Win a free tiffin</title></head>\n<body><h1>Click the button to win</h1>\n<iframe src="http://localhost:%s/dashboard" width="900" height="500"></iframe>\n</body></html>\n' $PORT > $att/frame.html
printf '<!DOCTYPE html>\n<html><head><title>another site</title></head><body>another site</body></html>\n' > $att/r.html
echo "  attacker pages (the harness's): frame.html (one iframe of TiffinBox's /dashboard) · r.html (a landing page)"
hl() { local h=$run/hl.h; rm -f $h; $CK -D $h -o $run/hl.b "$@" >/dev/null 2>&1; echo "$(head -1 $h | tr -d '\r') · $(sed '1d' $h | tr -d '\r' | grep -iE '^(x-frame-options|x-content-type-options|content-security-policy|referrer-policy|permissions-policy|content-type):' | tr '\n' '|')"; }
echo "-- curl: the header lists Chrome will be judging"
echo "   GET /dashboard (Asha, Basic): $(hl -H @$run/hdr/Asha -H "Accept: text/html" http://127.0.0.1:$PORT/dashboard)"
echo "   GET /dashboard X-Frame-Options lines: $(grep -ci '^x-frame-options:' $run/hl.h)"
if [ "${MODE:-full}" = full ]; then
echo "   GET /probe39/page (Asha, Basic): $(hl -H @$run/hdr/Asha http://127.0.0.1:$PORT/probe39/page)"
echo "   GET /probe39/typed (Asha, Basic): $(hl -H @$run/hdr/Asha http://127.0.0.1:$PORT/probe39/typed)"
echo "   GET /login (anonymous): $(hl http://127.0.0.1:$PORT/login)"
fi
(cd $att && exec perl -e 'alarm 900; exec @ARGV' $JAVA_HOME/bin/jwebserver -b 127.0.0.1 -p $AP -d $att -o info > $run/jweb.log 2>&1) & echo $! > $run/jweb.pid
for i in $(seq 1 100); do [ "$(listeners $AP)" = 1 ] && break; sleep 0.1; done
(umask 077; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwchrome)
chrome() { local tag=$1; shift; rm -rf $run/chrome-$tag; mkdir -p $run/chrome-$tag; chmod 700 $run/chrome-$tag
  "$CH" --headless=new --user-data-dir="$run/chrome-$tag/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=$DP --log-net-log="$run/chrome-$tag/netlog.json" about:blank > $run/chrome-$tag/chrome.out 2>&1 &
  local CPID=$!
  /opt/homebrew/bin/node "$(dirname "$0")/cdp39.mjs" $DP http://localhost:$PORT $run/secrets/pwchrome "$@" 2>&1 | sed -E "s/Chrome\/[0-9.]+/Chrome\/<version>/; s#:$PORT([^0-9]|$)#:<port>\1#g; s#:$AP([^0-9]|$)#:<attacker>\1#g" | grep -v '\]   GET data:' | cut -c1-320 | tee $run/out-$tag.txt
  for i in $(seq 1 100); do kill -0 $CPID 2>/dev/null || break; sleep 0.1; done; kill $CPID 2>/dev/null; sleep 0.5
  echo "  Chrome ($tag) processes left from this profile: $(pgrep -f "user-data-dir=$run/chrome-$tag/profile" | wc -l | tr -d ' ') · NetLog (netlog6.py): $($PY -I "$(dirname "$0")/netlog6.py" $run/chrome-$tag/netlog.json 2>&1 | sed -E "s#:$PORT([^0-9]|$)#:<port>\1#g; s#:$AP([^0-9]|$)#:<attacker>\1#g")"
  rm -rf $run/chrome-$tag; }
yn() { grep -qE "$1" "$2" && echo yes || echo no; }
if [ "${MODE:-full}" = full ]; then
  echo "== Chrome 1 (signed in): framers, the harness page, C10-17's fetch pair, the Referer"
  chrome one signin open:same-site-framer=http://localhost:$AP/frame.html open:cross-site-framer=http://127.0.0.1:$AP/frame.html \
    open:harness-page=http://localhost:$PORT/probe39/page open:dashboard=http://localhost:$PORT/dashboard fetch2:c10-17=/api/v1/customers/Ravi \
    leave:referrer=http://127.0.0.1:$AP/r.html
  echo "== Chrome 2 (a fresh profile, anonymous): Spring Security's sign-in page and its passkey button"
  chrome two open:login=http://localhost:$PORT/login passkey:passkey-button open:login-again=http://localhost:$PORT/login
else
  echo "== Chrome 1 (signed in): the same-site framer only"
  chrome one signin open:same-site-framer=http://localhost:$AP/frame.html
fi
rm -f $run/secrets/pwchrome
o1=$run/out-one.txt; grep '^\[same-site-framer\]' $o1 > $run/ss.txt
ROWxfo=$(yn "Refused to display .* 'X-Frame-Options' to 'deny'" $run/ss.txt); ROWso=$(yn "'X-Frame-Options' to 'sameorigin'" $run/ss.txt)
ROWcsp=$(yn 'kURLViolation directive=frame-ancestors' $run/ss.txt); ROWin=$(yn 'child frame url .*read inside it: Dashboard' $run/ss.txt)
echo "  ROW same-site framer (Chrome's words, this run): 'X-Frame-Options' to 'deny' refusal: $ROWxfo · 'X-Frame-Options' to 'sameorigin' line: $ROWso · kURLViolation directive=frame-ancestors: $ROWcsp · the dashboard read inside the frame: $ROWin"
ROWpk=-; ROWref=-
if [ "${MODE:-full}" = full ]; then
  ROWpk=$(sed -n 's/.*requests to \/webauthn\/ after the click: \([0-9]*\).*/\1/p' $run/out-two.txt | head -1)
  ROWref=$(sed -n 's/.*Referer sent: \([^ ]*\).*/\1/p' $o1 | head -1); [ "$ROWref" = none ] || ROWref=origin:$ROWref
  echo "  ROW passkey button requests to /webauthn/: $ROWpk · Referer sent leaving /dashboard for another site: $ROWref · fetches that sent If-None-Match: $(grep -c 'request sent If-None-Match: yes' $o1) of $(grep -c 'request sent If-None-Match:' $o1)"
fi
for e in ${EXPECT:-}; do k=${e%%=*}; v=${e#*=}
  case $k in xfo) got=$ROWxfo;; so) got=$ROWso;; csp) got=$ROWcsp;; inside) got=$ROWin;; passkey) got=$ROWpk;; referer) got=$ROWref; [ "$v" = origin ] && got=${got%%:*};; *) got='?';; esac
  echo "  ASSERT $LABEL $k=$v: got $got -> $([ "$got" = "$v" ] && echo PASS || echo FAIL)"; done
echo "  jwebserver's log (what it served): $(grep -oE '"GET /[^ ]+ HTTP/1.1" [0-9]+' $run/jweb.log | grep -v favicon | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
kill $(cat $run/jweb.pid) 2>/dev/null; pkill -f "jwebserver -b 127.0.0.1 -p $AP" 2>/dev/null; for i in $(seq 1 50); do pgrep -f "jwebserver -b 127.0.0.1 -p $AP" >/dev/null || break; sleep 0.1; done
stoptb $LABEL
echo "u39 $RUN $LABEL tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ') · jwebserver $(pgrep -f jwebserver | wc -l | tr -d ' ')"
