#!/bin/bash
# census29.sh — ev29 BLOCK (1): the route census against every route source, on the ANCHOR (ta = git archive c4de79c:c10-tiffinbox), default run.
# THE ACCESS CHANGE (named, a run setting, never shipped): this JVM is started with
#   --management.endpoints.web.exposure.include=health,mappings,prometheus   (the shipped list is health,prometheus, application.yaml:210)
# and /actuator/mappings is read by Asha WITH both factors (the form sign-in + her TOTP code) — the anchor's own owner line, unchanged.
# Then every GET-answering dispatcher row is asked as Ravi (Basic), Asha (Basic: password factor only) and Asha with two factors (cookie jar).
# Path variables: {name} -> Meera, {id} -> 1, other {x} -> x, a trailing /** -> /x. Writes are listed, never sent. usage: P=... bash census29.sh RUN
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib29.sh"
echo "== census $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
EXPO=--management.endpoints.web.exposure.include=health,mappings,prometheus
tb M ta 21680 $EXPO --logging.level.org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping=TRACE || exit 1
echo "  the access change: $EXPO (run setting) · shipped: $($G -A1 '^      exposure:' $P/ta/tiffinbox-web/src/main/resources/application.yaml | $G -oE 'include: .*')"
J=$P/run/M/secrets/jar; asha2f M 21680 $J
echo "  $(req M 21680 GET /actuator/mappings Ravi | cut -c1-120)"
echo "  $(req M 21680 GET /actuator/mappings Asha | cut -c1-160)"
$CK -b $J -c $J -o $P/run/mappings.json -w '  GET /actuator/mappings as Asha (two factors) -> %{http_code} %{content_type}\n' http://127.0.0.1:21680/actuator/mappings
$PY -I -B "$S/census29.py" rows $P/run/mappings.json $P/run/M/jvm.log $P/run/ask.tsv
$PY -I -B "$S/census29.py" s1 $P/run/mappings.json | head -2
echo "-- the GET-answering rows asked (path | kind | handler | Ravi | Asha password | Asha two factors), sorted:"
: > $P/run/asked.tsv
while IFS="$(printf '\t')" read -r p kind h; do
  u=$(echo "$p" | sed -E 's/\{name\}/Meera/g; s/\{id\}/1/g; s/\{[^}]+\}/x/g; s#/\*\*$#/x#; s#\*\*#x#g; s#\*#x#g')
  r=$(st M 21680 GET "$u" Ravi); a=$(st M 21680 GET "$u" Asha); a2=$(st M 21680 GET "$u" jar:$J)
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$p" "$u" "$kind" "$h" "$r" "$a" "$a2" >> $P/run/asked.raw
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$p" "$kind" "$h" "$r" "$a" "$a2" >> $P/run/asked.tsv
done < $P/run/ask.tsv
sort $P/run/asked.raw | awk -F'\t' '{printf "  %s (asked %s) | %s | %s | Ravi %s | Asha %s | Asha two factors %s\n", $1, $2, $3, $4, $5, $6, $7}'
rm -f $P/run/asked.raw
$PY -I -B "$S/census29.py" table $P/run/asked.tsv
stoptb M
echo "-- S1's own tree (c10-unit01/after = c10-unit02/before, built from the seed), its /actuator/mappings read with the same run setting (no chain in S1)"
READY=/actuator/health tb S1 s1 21681 $EXPO || exit 1
$CK -o $P/run/mappings-s1.json -w '  GET /actuator/mappings anonymous (S1 has no security) -> %{http_code} %{content_type}\n' http://127.0.0.1:21681/actuator/mappings
stoptb S1
$PY -I -B "$S/census29.py" s1diff $P/run/mappings-s1.json $P/run/mappings.json
cp $P/run/asked.tsv $P/run/asked-$RUN.tsv; cp $P/run/mappings.json $P/run/mappings-$RUN.json
echo "== census $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
