# c10-unit03/harness/lib03.sh — the receipt's helpers (bash 3.2 and 5; sourced by receipts.sh, never run). The course's harness, never
# TiffinBox's. Ported from c10-unit02/harness/lib02.sh (tb, termstop, genpw, cred, dec) with this unit's ports. Every credential is generated
# per run or read off Boot's own log line into a 600 file under the run's secrets/ and handed to curl on standard input or from a 600 file —
# never on a command line.
G=/usr/bin/grep
CURL=/usr/bin/curl
JL="-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8"
ALP='%m %U%q %s %b "%{User-Agent}i"'
TRACE=--logging.level.org.springframework.security=TRACE
SEC=--logging.level.org.springframework.security=DEBUG
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' '; }

# tb LABEL PORT JARDIR [args] — TiffinBox under env -i from $H/run/LABEL with a generated shutdown token (600, a config tree file)
tb() { local label=$1 port=$2 x=$3; shift 3; local run=$H/run/$label i=0
  [ "$(listeners $port)" = 0 ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox"; chmod 700 "$run/secrets" "$run/secrets/tiffinbox"
  (umask 077 && openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token") || die "token"
  echo "java <JL> -cp ${CPX:+<harness>:}<jar> com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port <access log> $*" > "$run/cmd"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' $JAVA_HOME/bin/java $JL -cp "${CPX:+$CPX:}$x/tiffinbox-web-1.0.0.jar:$x/lib/*" \
     com.tiffinbox.web.TiffinBoxServer --tiffinbox.port=$port \
     --server.tomcat.accesslog.enabled=true --server.tomcat.accesslog.directory="$PWD" --server.tomcat.accesslog.prefix=access \
     --server.tomcat.accesslog.suffix=.log --server.tomcat.accesslog.rotate=false --server.tomcat.accesslog.buffered=false \
     "--server.tomcat.accesslog.pattern=$ALP" "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do kill -0 $p 2>/dev/null || { echo "$label exited before its Started line (its log stays in .harness, never printed)" >&2; die "$label did not start"; }; i=$((i+1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  touch "$run/access.log"
  echo "  $label up on $port ($(basename "$x")'s jar${CPX:+, with the harness ProbeBase on the class path})"; }
forget() { PIDS=$(echo " $PIDS " | sed "s/ $1 / /g"); }
# Course 10's stop (from U02): SIGTERM first — the exit status and Boot's graceful lines are the record
termstop() { local label=$1 port=$2 p rc i=0; p=$(cat $H/run/$label/pid); kill -TERM $p 2>/dev/null
  while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 600 ] || { kill -9 $p; break; }; sleep 0.05; done; wait $p 2>/dev/null; rc=$?; forget $p
  [ "$(listeners $port)" = 0 ] || die "$label: still listening on $port"; echo "$label stopped by SIGTERM (exit $rc)"; }
genpw() { python3 -I -c "import re,sys,os;m=re.search(r'Using generated security password: (\S+)',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(m.group(1)+'\n')" "$1" "$2"; }
cred() { printf 'user = "user:%s"\n' "$(head -1 "$PWF")"; }
# the session's CSRF token from a page into a 600 header file (never printed): tokhdr JAR HDRFILE URL [signed]
tokhdr() { local jar=$1 hdr=$2 url=$3; [ -f "$jar" ] || (umask 077; : > "$jar")
  if [ "${4:-}" = signed ]; then cred | $CURL -q -sS -K - -c "$jar" -b "$jar" -H 'Accept: text/html' -o $H/tmp/l.b "$url"; else $CURL -q -sS -c "$jar" -b "$jar" -o $H/tmp/l.b "$url"; fi
  python3 -I -c "import re,sys,os;m=re.findall(r'name=\"_csrf\" type=\"hidden\" value=\"([^\"]+)\"',open(sys.argv[1]).read());os.umask(0o077);open(sys.argv[2],'w').write(('X-CSRF-TOKEN: '+m[0]+'\n') if m else '');print(' · _csrf fields',len(m),'· length',len(m[0]) if m else 0)" $H/tmp/l.b "$hdr"
  chmod 600 "$hdr"; rm -f $H/tmp/l.b; }
# decisions per dispatch (S10.27 / R.598): the REQUEST and ERROR lines Spring Security printed for one request (lib02's dec)
dec() { tail -n +$(( $1 + 1 )) "$JV" | $G -E 'Securing (POST|GET)|Using default entry point|Invalid CSRF|Responding with 403|AccessDeniedHandlerImpl|Sending AnonymousAuthenticationToken.*entry point|Failed to authorize|Saved request|Set SecurityContextHolder to anonymous|PROBE handler-ran' | sed -E 's/^[0-9T:.+-]+ +[A-Z]+ +[0-9]+ --- \[[^]]*\] //; s/(AnonymousAuthenticationToken|UsernamePasswordAuthenticationToken) \[[^]]*\]/\1 [...]/; s/@[0-9a-f]{6,}//g; s/org\.springframework\.security\.web\.authentication\.www\./o.s.s.w.a.www./' | cut -c1-170 | sed 's/^/   log: /'; }
