#!/bin/sh
# check.sh JARDIR PORT RUNDIR [CHAIN.java] - unit 03's exercise check (bash and zsh -f). Starts the TiffinBox in JARDIR on 127.0.0.1:PORT under
# env -i (a generated shutdown token in a 600 config-tree file) with DefaultSecurityFilterChain at DEBUG, so the chain prints its
# "Will secure any request with filters: ..." line. With CHAIN.java (package c10ex, class ExerciseChain) it is compiled against the jar and
# loaded beside TiffinBox (--spring.main.sources); without it the chain is the default one (unit 02's: Actuator's). The check counts the
# filters in that line and finds CorsFilter and CsrfFilter in it. PASS only when the chain holds 16 filters AND no CorsFilter AND CsrfFilter
# is still there (CORS switched off, nothing else). Stops TiffinBox by SIGTERM.
X=$1; PORT=$2; R=$3; CH=${4:-}
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
SRC=""
if [ -n "$CH" ]; then
  "$JAVA_HOME/bin/javac" -nowarn -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$CH" > "$R/javac.log" 2>&1 || { echo "FAIL: $(basename "$CH") did not compile"; head -5 "$R/javac.log"; exit 1; }
  SRC=--spring.main.sources=c10ex.ExerciseChain
  echo "the chain: $CH compiled (javac exit 0)"
else
  echo "the chain: the default (no SecurityFilterChain bean declared)"
fi
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" \
    --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG $SRC > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
ws=$(grep -o 'Will secure any request with filters: .*' "$R/jvm.log" | tail -1 | sed 's/^Will secure any request with filters: //')
st=$(/usr/bin/curl -q -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/customers")
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
n=$(printf '%s\n' "$ws" | tr ',' '\n' | grep -c '[A-Za-z]')
pos() { printf '%s\n' "$ws" | tr ',' '\n' | sed 's/^ *//' | grep -n "^$1\$" | cut -d: -f1; }
cp_=$(pos CorsFilter); cs=$(pos CsrfFilter)
echo "Will secure any request with filters: $ws"
at() { if [ -n "$1" ]; then echo "at $1"; else echo absent; fi; }
echo "filters $n · CorsFilter $(at "$cp_") · CsrfFilter $(at "$cs") · anonymous GET /customers -> $st · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
if [ -z "$ws" ]; then echo "FAIL: no \"Will secure\" line - the chain was not printed"; exit 1; fi
if [ -n "$cp_" ] && [ "$n" = 16 ]; then echo "FAIL: 16 filters, but CorsFilter is still in the chain (at $cp_) - another filter was switched off, not CORS"; exit 1; fi
if [ -n "$cp_" ]; then echo "FAIL: $n filters, CorsFilter at $cp_ - CORS is still on"; exit 1; fi
if [ -z "$cs" ]; then echo "FAIL: CorsFilter is gone, but so is CsrfFilter - switch off CORS only"; exit 1; fi
if [ "$n" != 16 ]; then echo "FAIL: $n filters (16 expected with CORS off)"; exit 1; fi
echo "PASS: 16 filters, no CorsFilter, CsrfFilter kept"; exit 0
