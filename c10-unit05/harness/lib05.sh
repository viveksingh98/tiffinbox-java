# c10-unit05/harness/lib05.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. tb / termstop / listeners from c10-unit04/harness/lib04.sh (unit 04's users: every TiffinBox start gets Asha's and Ravi's
# passwords generated per run into its config tree, secrets/tiffinbox/users/, 600), and this unit's own: the wrong password, generated per
# run into a 600 file too (never a literal); who() hands a user's curl config line to curl on standard input, never on a command line.
G=/usr/bin/grep
CURL=/usr/bin/curl
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
SEC=--logging.level.org.springframework.security=DEBUG
EXP=--management.endpoints.web.exposure.include=health,prometheus
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }

# tb LABEL PORT JARDIR [args] — TiffinBox under env -i from $H/run/LABEL: a generated shutdown token, Asha's and Ravi's passwords and the
# wrong password (each 600, the first three in the config tree TiffinBox reads); the harness classes first on the class path when CPX is set
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox" "$run/secrets/tiffinbox/users"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token" && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/asha" \
     && openssl rand -hex 16 > "$run/secrets/tiffinbox/users/ravi" && openssl rand -hex 16 > "$run/secrets/wrong") || die "secrets"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "${CPX:+$CPX:}$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { tail -20 "$run/jvm.log" | mask05 >&2; die "$label exited before its Started line"; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  JV=$run/jvm.log; UDIR=$run/secrets/tiffinbox/users; WRONG=$run/secrets/wrong
  echo "  $label up on $port ($(basename "$x")'s jar${CPX:+, the harness classes first on the class path})"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "  $label stopped by SIGTERM (exit $rc)"; }
# who WHO: the curl config line (Asha / Ravi: the config tree's file; wrong: the user Asha with the run's generated wrong password)
who() { case "$1" in wrong) printf 'user = "Asha:%s"\n' "$(head -1 "$WRONG")";; *) printf 'user = "%s:%s"\n' "$1" "$(head -1 "$UDIR/$(echo $1 | tr A-Z a-z)")";; esac; }
# the decision lines Spring Security printed (DEBUG) and the harness listener's event lines, from line $1 of the JVM log on; tokens -> [...]
dec() { tail -n +$(( $1 + 1 )) "$JV" | $G -E 'Securing GET|Secured GET|Failed to authenticate|Authentication failed with provider|Denying authentication|Failed to process authentication request|Authenticated user|Set SecurityContextHolder to|Responding with 403|Sending .* to (authentication entry point|access denied)|C10U05 event' \
  | sed -E 's/^[0-9T:.+-]+ +[A-Z]+ +[0-9]+ --- \[[^]]*\] //; s/(UsernamePasswordAuthenticationToken|AnonymousAuthenticationToken) \[.*$/\1 [...]/; s/@[0-9a-f]{6,}//g; s/org\.springframework\.security\.web\.authentication\.www\./o.s.s.w.a.www./; s/ +: /: /' | cut -c1-170 | sed 's/^/   /'; }
# events from line $1 on, counted by class (and granted=) — names of principals left out of the count
evc() { tail -n +$(( $1 + 1 )) "$JV" | $G -oE 'C10U05 event [A-Za-z]+( granted=[a-z]+)?' | sed 's/C10U05 event //' | sort | uniq -c | awk '{printf "%s%s×%s", (NR>1?" · ":""), $2 ($3?" "$3:""), $1}'; }
# one GET as WHO (anon|wrong|Asha|Ravi): the status, the decisions, the events
q() { local label=$1 w=$2 url=$3; shift 3; local j0; j0=$(wc -l < "$JV")
  case $w in anon) s=$($CURL -q -sS -o $H/tmp/q.b -w '%{http_code}' --max-time 10 "$@" "$url");;
    *) s=$(who $w | $CURL -q -sS -K - -o $H/tmp/q.b -w '%{http_code}' --max-time 10 "$@" "$url");; esac; sleep 0.3
  echo "== $label -> $s"; dec $j0; echo "   events: $(evc $j0)"; }
