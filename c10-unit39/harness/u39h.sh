#!/bin/bash
# u39h.sh — ev39 2026-12-09, by curl: every response header line, and the body's byte count, of six TiffinBox answers on the tree BEFORE this
# unit (tp, no switch: before/'s chain) and on the NEW anchor (tpx, no switch: after/'s chain), side by side; then the difference counted per
# answer. Date / Keep-Alive / Connection dropped, a Set-Cookie value masked by shape, the stylesheet's hashed name masked. Also C10-17 on the
# new anchor: Course 9's ETag answer under no-store and its If-None-Match round trip, Course 6's stylesheet and its If-Modified-Since
# round trip (= the S6B probe's u39b / u39d rows, on after/). usage: P=... RUN=rec bash u39h.sh      ports 21780 (tp) and 21783 (tpx)
set -u; : "${P:?}"; : "${RUN:?}"
. "$(dirname "$0")/lib39.sh"
echo "u39h $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$(dirname "$0")/guard.sh" | tail -1
tb HB tp 21780 || exit 1
tb HX tpx 21783 || exit 1
one() { local label=$1 port=$2 name=$3 who=$4; shift 4; local h=$P/run/$label/h.$name b=$P/run/$label/b.$name n auth=()
  [ "$who" = Asha ] && auth=(-H @$P/run/$label/hdr/Asha)
  rm -f $b; $CK -D $h -o $b ${auth[@]+"${auth[@]}"} "$@" >/dev/null 2>&1; [ -f $b ] || : > $b; n=$(wc -c < $b | tr -d ' ')
  { echo "$(head -1 $h | tr -d '\r') · body $n bytes"; sed '1d' $h | tr -d '\r' | grep -v '^$' | grep -viE '^(date|keep-alive|connection):' \
     | sed -E 's/^(set-cookie: *[^=]+)=[^;]*/\1=<masked>/I; s/tiffinbox-[0-9a-f]{32}\.css/tiffinbox-<hash>.css/g; s/"[0-9a-f]{32,33}"/"<etag of the list>"/'; } > $P/run/$label/l.$name; }
both() { local name=$1 who=$2 u=$3; shift 3
  for lp in HB:21780 HX:21783; do l=${lp%%:*}; p=${lp#*:}; one $l $p $name $who "$@" "http://127.0.0.1:$p$u"; done
  echo "-- $name: GET $u as $who"
  echo "   before (tp): $(head -1 $P/run/HB/l.$name) · header lines $(sed '1d' $P/run/HB/l.$name | wc -l | tr -d ' ')"
  echo "   after (tpx): $(head -1 $P/run/HX/l.$name) · header lines $(sed '1d' $P/run/HX/l.$name | wc -l | tr -d ' ')"
  sed '1d' $P/run/HX/l.$name | sed 's/^/     after: /'
  echo "   lines only before: $(diff <(sed '1d' $P/run/HB/l.$name) <(sed '1d' $P/run/HX/l.$name) | grep -c '^<') · only after: $(diff <(sed '1d' $P/run/HB/l.$name) <(sed '1d' $P/run/HX/l.$name) | grep -c '^>') · they read: $(diff <(sed '1d' $P/run/HB/l.$name) <(sed '1d' $P/run/HX/l.$name) | grep '^[<>]' | tr '\n' '|') · status lines equal: $([ "$(head -1 $P/run/HB/l.$name)" = "$(head -1 $P/run/HX/l.$name)" ] && echo yes || echo no)"; }
both login - /login
both dashboard Asha /dashboard -H 'Accept: text/html'
both api-ravi Asha /api/v1/customers/Ravi -H 'Accept: application/json'
both api-ravi-inm Asha /api/v1/customers/Ravi -H 'Accept: application/json' -H 'If-None-Match: "v0"'
css=$($CK -H @$P/run/HX/hdr/Asha -H 'Accept: text/html' http://127.0.0.1:21783/dashboard | grep -oE '/css/[^"]+\.css' | head -1)
both css - "$css"
lm=$(grep -i '^last-modified:' $P/run/HX/l.css | sed 's/^[^:]*: //')
both css-ims - "$css" -H "If-Modified-Since: $lm"
stoptb HB; stoptb HX
echo "u39h $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
