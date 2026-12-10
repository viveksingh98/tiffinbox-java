#!/bin/bash
# seven02.sh BEFORE-TREE AFTER-TREE — H1.12's determinism check, LABELLED: the seven (../c5-unit11/curlset.sh, never edited) anonymous and
# signed in as Asha (Basic, a 600 header file read through CURL_HOME), against before/'s jar on 127.0.0.1:22110 and after/'s on 22111 (§P,
# unit 02's band), one JVM at a time. Course 10's start recipe (c10-unit43/harness/lib43.sh tb()/stoptb(), cut down): env -i, a config tree of
# 600 files generated per run, readiness = the "Started" line + GET /actuator/health/readiness 200 anonymous; stop = kill -TERM, then -9.
# The jars are byte-equal (S11.9), so this checks the receipt's recipe, not the code. Prints the outputs' md5 and EQUAL / DIFFER; never a secret.
set -u; : "${P:?}"; before=$1 after=$2
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
SEVEN="$(cd "$(dirname "$0")/../.." && pwd)/c5-unit11/curlset.sh"; [ -f "$SEVEN" ] || SEVEN="${SEVEN_SH:?}"
out=$P/seven; rm -rf "$out"; mkdir -p "$out"; chmod 700 "$out"
listeners() { lsof -nP -iTCP:$1 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' '; }
tb() { local label=$1 tree=$2 port=$3 run=$P/run/$1 i=0
  [ $port -ge 22110 ] && [ $port -le 22119 ] || { echo "port outside unit 02's band"; return 1; }
  [ "$(listeners $port)" = 0 ] || { echo "$port bound before $label"; return 1; }
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users" "$run/secrets/tiffinbox/totp" "$run/hdr" "$run/curl"; chmod -R 700 "$run"
  (umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
   for u in Asha Ravi Meera Sunil Kiran; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
     printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat $run/secrets/tiffinbox/users/$l)" | base64)" > "$run/hdr/$u"; done
   printf 'header = "@%s"\n' "$run/hdr/Asha" > "$run/curl/.curlrc"
   cd "$run" && $JAVA_HOME/bin/java "$tree/scripts/TotpCode.java" --new secrets/tiffinbox/totp/asha > enrol.out 2>&1)
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e 'alarm 600; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US -jar "$tree/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" \
     --tiffinbox.port=$port > jvm.log 2>&1) &
  echo $! > "$run/pid"
  while ! /usr/bin/grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $(cat $run/pid) 2>/dev/null || { echo "  $label EXITED"; return 1; }
    i=$((i+1)); [ $i -lt 3000 ] || { echo "  $label no Started line"; return 1; }; sleep 0.1; done
  i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port/actuator/health/readiness 2>/dev/null)" = 200 ]; do
    i=$((i+1)); kill -0 $(cat $run/pid) 2>/dev/null || { echo "  $label EXITED after Started"; return 1; }; [ $i -lt 1200 ] || { echo "  $label not ready"; return 1; }; sleep 0.1; done
  echo "  $label: jar md5 $(md5 -q "$tree/tiffinbox-web/target/tiffinbox-web-1.0.0.jar") · up on 127.0.0.1:<port> (Started read, readiness 200 anonymous)"; }
stoptb() { local p i; p=$(cat $P/run/$1/pid 2>/dev/null) || return 0; kill -TERM $p 2>/dev/null; for i in $(seq 1 200); do kill -0 $p 2>/dev/null || break; sleep 0.1; done; kill -9 $p 2>/dev/null; true; }
mask() { sed -E "s/127\.0\.0\.1:$1/127.0.0.1:<port>/g; s/\"timestamp\":\"[^\"]*\"/\"timestamp\":\"<masked>\"/g; s/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/<uuid>/g"; }
trap 'stoptb seven-b; stoptb seven-a' EXIT   # the run folders (600 secrets) stay for scan.sh; receipts.sh deletes $P
for pair in "b:$before:22110" "a:$after:22111"; do lab=${pair%%:*}; rest=${pair#*:}; tree=${rest%:*}; port=${rest##*:}
  for who in anon signed; do
    tb seven-$lab "$tree" $port || continue
    run=$P/run/seven-$lab
    if [ $who = anon ]; then (cd /tmp && CURL_HOME=/nonexistent-c11u02 HOME=/nonexistent-c11u02 sh "$SEVEN" $port $run/secrets/tiffinbox/shutdown-token) 2>&1 | mask $port > $out/$who-$lab.txt
    else (cd /tmp && CURL_HOME=$run/curl HOME=/nonexistent-c11u02 sh "$SEVEN" $port $run/secrets/tiffinbox/shutdown-token) 2>&1 | mask $port > $out/$who-$lab.txt; fi
    stoptb seven-$lab
    for f in $(find $run -path '*/secrets/*' -type f) $run/hdr/*; do v=$(tr -d '\n' < $f | sed 's/^Authorization: Basic //'); [ -n "$v" ] && /usr/bin/grep -qF "$v" $out/$who-$lab.txt && echo "  SECRET IN OUTPUT ($who-$lab)"; done
    cp -R "$run" "$P/run/kept-$who-$lab"; rm -f "$P/run/kept-$who-$lab/pid"; rm -rf "$run"
  done
done
for who in anon signed; do echo "  $who: the seven's status lines, before/ jar vs after/ jar: $(cmp -s $out/$who-b.txt $out/$who-a.txt && echo EQUAL || echo DIFFER) ($(wc -l < $out/$who-a.txt | tr -d ' ') lines; statuses: $(awk '{print $4}' $out/$who-a.txt | paste -sd' ' -))"; done
