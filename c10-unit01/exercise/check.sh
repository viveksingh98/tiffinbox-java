#!/bin/sh
# check.sh JARDIR PORT RUNDIR [WRITER] - unit 01's exercise check (bash and zsh -f). Starts the TiffinBox in JARDIR on 127.0.0.1:PORT under
# env -i (a generated shutdown token in a 600 config-tree file), then two terminals: subscriber A, anonymous, opens GET /customers/feed
# (an alarm of 6 s); 1.5 s later terminal B adds the customer Wasim. B signs in only where the tree asks for it: when Boot's
# "Using generated security password" line is in the log, B is Boot's user (the password read into RUNDIR/secrets/generated, 600, handed
# to curl on standard input) with the session's CSRF token from /login (a 600 file, sent as a header from a 600 file); WRITER=anon makes
# B anonymous on any tree. PASS only when B's write landed (201) AND A's stream holds no event (and A was not answered 200).
X=$1; PORT=$2; R=$3; WRITER=${4:-auto}
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
C=/usr/bin/curl; B=http://127.0.0.1:$PORT
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
signed=no; grep -q 'Using generated security password' "$R/jvm.log" && signed=yes
echo "TiffinBox up on $PORT · Boot's generated-password line in its log: $signed · terminal B: $([ "$signed" = yes ] && [ "$WRITER" != anon ] && echo "Boot's user + the session's CSRF token" || echo anonymous)"
# terminal A: the anonymous subscriber (headers + whatever arrives in 6 s)
( perl -e 'alarm 6; exec @ARGV' $C -q --noproxy '*' --http1.1 -sS -N -D "$R/a.h" -H 'Accept: text/event-stream' -A subscriber-A "$B/customers/feed" > "$R/a.b" 2>/dev/null ) &
A=$!
sleep 1.5
W='{"name":"Wasim","mealsPerDay":1,"pricePerMeal":100,"mealType":"VEG"}'
if [ "$signed" = yes ] && [ "$WRITER" != anon ]; then
  python3 -I -c "import re,sys,os;m=re.search(r'Using generated security password: (\S+)',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1)+'\n')" "$R/jvm.log" "$R/secrets/generated"
  (umask 077; : > "$R/secrets/jar"); $C -q -sS -c "$R/secrets/jar" -b "$R/secrets/jar" -o "$R/login.b" "$B/login"
  python3 -I -c "import re,sys,os;m=re.findall(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write('X-CSRF-TOKEN: '+m[0]+'\n')" "$R/login.b" "$R/secrets/csrfhdr"
  rm -f "$R/login.b"
  w=$(printf 'user = "user:%s"\n' "$(head -1 "$R/secrets/generated")" | $C -q -sS -K - -c "$R/secrets/jar" -b "$R/secrets/jar" -H @"$R/secrets/csrfhdr" -A client-B -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$W" "$B/customers")
else
  w=$($C -q -sS -A client-B -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' --data-binary "$W" "$B/customers")
fi
wait $A 2>/dev/null
st=$(tr -d '\r' < "$R/a.h" | head -1 | cut -d' ' -f2); loc=$(tr -d '\r' < "$R/a.h" | grep -i '^Location:' | sed -E 's/127\.0\.0\.1:[0-9]+/127.0.0.1:<port>/')
ev=$(grep -c '^event:customer-added' "$R/a.b"); wa=$(grep -c 'Wasim' "$R/a.b")
echo "terminal B adds Wasim -> $w"
echo "terminal A (anonymous) GET /customers/feed -> ${st:-none}${loc:+ · $loc} · events customer-added $ev · Wasim in its stream $wa"
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null
if [ "$w" != 201 ]; then echo "FAIL: terminal B's write did not land ($w) - no event proves nothing"; exit 1; fi
if [ "$wa" != 0 ]; then echo "FAIL: the anonymous subscriber got the event (Wasim) - the feed is open"; exit 1; fi
if [ "$st" = 200 ]; then echo "FAIL: the feed answered the anonymous subscriber 200"; exit 1; fi
echo "PASS: the write landed (201) and the anonymous subscriber got ${st:-no answer}, no event"; exit 0
