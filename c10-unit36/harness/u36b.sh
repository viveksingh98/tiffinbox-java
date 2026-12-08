#!/bin/bash
# u36b.sh — ev36 2026-12-08 (= the S6 probe's u36b.sh: lib36.sh, the unit's band, attacker 21756 / DevTools 21757, the step ORDER printed,
# CsrfFilter at DEBUG with its lines counted per step by cdp36.mjs, optional AFTERGET=1), unit 36's BROWSER rows in sealed headless Chrome (S10.30 + S10.43 flags, Course 10 unit 09's form; a profile
# of its own, deleted at the end; NetLog read for TCP connects off loopback). usage: P=... RUN=r1 LABEL=A TREE=ta PORT=21753 bash u36b.sh [tiffin args]
# TiffinBox at http://localhost:PORT. The attacker: the JDK's jwebserver serving three static pages (text/html) from a folder of its own on
# 127.0.0.1:PORT+40, each auto-submitting TiffinBox's form (POST /customers, the four fields, NO _csrf):
#   cross = http://127.0.0.1:PORT+40/x1.html  (another SITE: 127.0.0.1 vs localhost)   name Xavier
#   same  = http://localhost:PORT+40/s1.html  (the SAME site, another port = another origin)   name Yusuf
#   aged  = http://127.0.0.1:PORT+40/x2.html  (another site, AFTER the cookie is older than AGED s)   name Zoya
# STEPS (env) replaces the three steps' order (e.g. same first). Witness after Chrome closes: GET /api/v1/customers/<name> as Asha by Basic (curl).
set -u; : "${P:?}"; : "${RUN:?}"; : "${LABEL:?}"; : "${TREE:?}"; : "${PORT:?}"; AGED=${AGED:-125}
. "$(dirname "$0")/lib36.sh"
CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; AP=${AP:-21756}; DP=${DP:-21757}   # receipts.sh runs three trees at once: each its own TiffinBox / attacker / DevTools ports, all in 21750-21759
[ "$(listeners $AP)" = 0 ] && [ "$(listeners $DP)" = 0 ] || die "attacker / DevTools port bound"
echo "u36b $RUN $LABEL head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$(dirname "$0")/guard.sh" | tail -1
STEPS=${STEPS:-cross=http://127.0.0.1:$AP/x1.html same=http://localhost:$AP/s1.html aged=http://127.0.0.1:$AP/x2.html}
echo "  tree $TREE${*:+ · args: $*} · the step ORDER: $(for st in $STEPS; do printf '%s ' "${st%%=*}"; done)"
tb $LABEL $TREE $PORT --logging.level.org.springframework.security.web.csrf=DEBUG "$@" || exit 1
run=$P/run/$LABEL; att=$run/attacker; mkdir -p $att
page() { printf '<!DOCTYPE html>\n<html><head><title>Win a free tiffin</title></head>\n<body onload="document.forms[0].submit()">\n<form method="post" action="http://localhost:%s/customers">\n<input type="hidden" name="name" value="%s"><input type="hidden" name="mealsPerDay" value="2">\n<input type="hidden" name="pricePerMeal" value="1"><input type="hidden" name="mealType" value="VEG">\n</form></body></html>\n' $PORT $2 > $att/$1; }
page x1.html Xavier; page s1.html Yusuf; page x2.html Zoya
echo "  attacker pages: 3 files, each one form posting to TiffinBox's /customers with name / mealsPerDay / pricePerMeal / mealType, no _csrf (md5 x1 $(sed "s/$PORT/<port>/" $att/x1.html | md5 -q | cut -c1-12))"
(cd $att && exec perl -e 'alarm 900; exec @ARGV' $JAVA_HOME/bin/jwebserver -b 127.0.0.1 -p $AP -d $att -o info > $run/jweb.log 2>&1) & echo $! > $run/jweb.pid
for i in $(seq 1 100); do [ "$(listeners $AP)" = 1 ] && break; sleep 0.1; done
echo "  jwebserver: $(/usr/bin/curl -q -s -o /dev/null -w '%{http_code} %{content_type}' http://127.0.0.1:$AP/x1.html) for x1.html"
rm -rf $run/chrome; mkdir -p $run/chrome; chmod 700 $run/chrome
"$CH" --headless=new --user-data-dir="$run/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=$DP --log-net-log="$run/chrome/netlog.json" about:blank > $run/chrome/chrome.out 2>&1 &
CPID=$!
(umask 077; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwchrome)
JVMLOG=$run/jvm.log /opt/homebrew/bin/node "$(dirname "$0")/cdp36.mjs" $DP http://localhost:$PORT $run/secrets/pwchrome $AGED \
   $STEPS 2>&1 | sed -E "s/Chrome\/[0-9.]+/Chrome\/<version>/; s#localhost:$PORT#localhost:<port>#g; s#127\.0\.0\.1:$AP#127.0.0.1:<attacker>#g; s#localhost:$AP#localhost:<attacker>#g" | cut -c1-260
rm -f $run/secrets/pwchrome
for i in $(seq 1 100); do kill -0 $CPID 2>/dev/null || break; sleep 0.1; done; kill $CPID 2>/dev/null; sleep 0.5
echo "  Chrome processes left from this profile: $(pgrep -f "user-data-dir=$run/chrome/profile" | wc -l | tr -d ' ')"
echo "  NetLog (netlog6.py, by event type): $($PY -I "$(dirname "$0")/netlog6.py" $run/chrome/netlog.json 2>&1 | sed -E "s#:$PORT#:<port>#g; s#:$AP#:<attacker>#g")"
echo "  jwebserver's log (what it served): $(grep -oE '"GET /[^ ]+ HTTP/1.1" [0-9]+' $run/jweb.log | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
kill $(cat $run/jweb.pid) 2>/dev/null; pkill -f "jwebserver -b 127.0.0.1 -p $AP" 2>/dev/null
for nm in Xavier Yusuf Zoya; do echo "  witness: $(req $LABEL $PORT GET /api/v1/customers/$nm Asha | sed -E 's/\{"detail".*"status":404.*/404 (no such customer)/')"; done
echo "  CsrfFilter lines in the JVM log: $(grep -cE 'Invalid CSRF token' $run/jvm.log)"
stoptb $LABEL; rm -rf $run/chrome
echo "u36b $RUN $LABEL tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ') · jwebserver $(pgrep -f jwebserver | wc -l | tr -d ' ')"
