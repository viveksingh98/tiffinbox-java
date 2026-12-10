#!/bin/bash
# ev43 2026-12-10: copied from the S7B probe lib6.sh; changed only: the band check in tb() = unit 43 band 21820-21829 (TiffinBox +0, the exercise +8).
# S7 probe 2026-12-09: copied from the S6B probe (2026-12-09) scripts/ (themselves S6 copies) and changed only where a "S7:" comment says so.
# S6B probe 2026-12-09: copied byte-equal from the S6 probe (2026-12-08) scripts/ and changed only where a "S6B:" comment says so.
# lib6.sh — S6 probe 2026-12-08 = the S5B probe's lib5b.sh with: band 21900-21999 (STYLE-CONTRACT §P probes); Kiran (unit 34's kitchen user) gets a password file too; TB_SCHEME/TB_HOST for an https start (unit 40). Was: lib5b.sh = unit 32's harness lib32.sh with Sunil, JOPTS, signin, last.
# lines read with FULL logger names (each start also writes full.log, pattern '%level %logger : %m'; RED #622 / BLUE #653: unit 29's count
# missed abbreviated names) + each start prints the jar's md5. Sourced, never run. Band 21900-21999. Never prints a password, code, token, secret or session id: Basic headers and cookie jars are 600 files built per run;
# Asha's TOTP secret is enrolled per run by the anchor's own scripts/TotpCode.java; a code goes straight into a 600 file.
: "${P:?}"
PY=/Users/viveksingh/.venvs/slides2video/bin/python
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
G=/usr/bin/grep
CK="/usr/bin/curl -q --http1.1 -sS --max-time 30"
die() { echo "DIE: $*" >&2; exit 1; }
listeners() { lsof -nP -iTCP:$1 -sTCP:LISTEN 2>/dev/null | awk 'NR>1' | wc -l | tr -d ' '; }
# tb LABEL TREE PORT [args] — TREE's web jar under env -i from $P/run/LABEL with its own config tree (600).
tb() { local label=$1 tree=$2 port=$3; shift 3; local run=$P/run/$label i=0
  [ $port -ge 21820 ] && [ $port -le 21829 ] || die "port $port outside the unit's band"
  [ "$(listeners $port)" = 0 ] || die "$port bound before $label"
  rm -rf "$P/run/$label"; mkdir -p "$run/secrets/tiffinbox/users" "$run/secrets/tiffinbox/totp" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
  [ -n "${TB_PRE:-}" ] && $TB_PRE "$run"   # S6B: a caller's hook that places files in the run folder before the start (unit 40: ./tls/ + the keystore password in the config tree)
  (umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
   for u in Asha Ravi Meera Sunil Kiran; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
     printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat $run/secrets/tiffinbox/users/$l)" | base64)" > "$run/hdr/$u"; done
   [ -f "$P/$tree/scripts/TotpCode.java" ] || exit 0; cd "$run" && $JAVA_HOME/bin/java "$P/$tree/scripts/TotpCode.java" --new secrets/tiffinbox/totp/asha > enrol.out 2>&1) || die "enrol"
  echo "java ${JOPTS:-} -jar <$tree's tiffinbox-web-1.0.0.jar> --tiffinbox.port=$port $*" > "$run/cmd"
  echo "  $label jar md5 $(md5 -q $P/$tree/tiffinbox-web/target/tiffinbox-web-1.0.0.jar | cut -c1-12) ($tree)${JOPTS:+ · JVM: $JOPTS}${*:+ · args: ${*//$P/<P>}}"
  (cd "$run" && exec env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin HOME="$PWD" LANG=en_US.UTF-8 JAVA_HOME=$JAVA_HOME \
     perl -e 'alarm 900; exec @ARGV' $JAVA_HOME/bin/java -Duser.language=en -Duser.country=US ${JOPTS:-} -jar $P/$tree/tiffinbox-web/target/tiffinbox-web-1.0.0.jar \
     --tiffinbox.port=$port --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG --logging.file.name=full.log "--logging.pattern.file=%level %logger : %m%n" "$@" > jvm.log 2>&1) &
  echo $! > "$run/pid"
  while ! $G -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do
    kill -0 $(cat $run/pid) 2>/dev/null || { echo "  $label EXITED before its Started line · first cause lines:"; $G -E '^(Caused by|[a-z.]+Exception|java.lang.IllegalStateException|.*APPLICATION FAILED)' "$run/jvm.log" | sed -E 's/\$\$[A-Za-z0-9$]+//g' | sort -u | head -6 | sed 's/^/    /'; return 1; }
    i=$((i+1)); [ $i -lt 3000 ] || die "$label no Started"; sleep 0.1; done
  i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:$port${READY:-/actuator/health/readiness} 2>/dev/null)" = 200 ]; do i=$((i+1)); kill -0 $(cat $run/pid) 2>/dev/null || { echo "  $label EXITED after its Started line (an ApplicationRunner failed)"; return 1; }; [ $i -lt 1200 ] || { echo "  $label not ready"; return 1; }; sleep 0.1; done
  echo "  $label up on $port (Started read, readiness 200)"; }
stoptb() { local p i; p=$(cat $P/run/$1/pid 2>/dev/null) || return 0; kill -TERM $p 2>/dev/null; for i in $(seq 1 200); do kill -0 $p 2>/dev/null || break; sleep 0.1; done; kill -9 $p 2>/dev/null; true; }
chain() { $PY -I -c '
import re,sys
s=open(sys.argv[1]).read()
for m in re.finditer(r"Will secure (.*?) with filters: (.*)", s):
    names=[x.strip() for x in m.group(2).split(",")]
    print(f"  chain [{m.group(1)}]: {len(names)} filters")
' $P/run/$1/jvm.log; }
# chainline LABEL — the chain's DEBUG line whole (for a byte compare between two starts; never printed into a capture)
chainline() { $G -oE 'Will secure .* with filters: .*' $P/run/$1/jvm.log | head -1; }
# warns LABEL — the start's WARN / ERROR lines by TEXT: logger name + message part, sorted (S10.116); never a count alone
warns() { $G -E '^(WARN|ERROR) ' $P/run/$1/full.log | sed -E 's/@[0-9a-f]{6,}//g' | cut -c1-220 | sort; }
# secwarns LABEL — of those, the lines whose FULL logger name is under org.springframework.security
secwarns() { warns $1 | $G -cE '^(WARN|ERROR) org\.springframework\.security\.'; }
# req LABEL PORT METHOD PATH WHO|- [curl args] — status, WWW-Authenticate, Location (port masked), then the body (JSON / text ≤ 300 whole)
# WHO = Asha | Ravi | Meera (Basic from the run's header file) | - (anonymous) | jar:FILE (a 600 cookie jar).
req() { local label=$1 port=$2 m=$3 path=$4 who=$5; shift 5; local h=$P/run/req.h b=$P/run/req.b auth=()
  case $who in -) ;; Asha|Ravi|Meera|Sunil|Kiran) auth=(-H @$P/run/$label/hdr/$who);; jar:*) auth=(-b ${who#jar:} -c ${who#jar:});;
    *) (umask 077; printf 'Authorization: Bearer %s\n' "$(cat $who)" > $P/run/$label/hdr/bearer); auth=(-H @$P/run/$label/hdr/bearer);; esac
  rm -f $h $b; $CK -X $m -D $h -o $b -H 'Accept: application/json, text/plain, text/csv' ${auth[@]+"${auth[@]}"} "$@" "http://127.0.0.1:$port$path" > /dev/null 2>&1
  local st ch loc ct n body; st=$(head -1 $h 2>/dev/null | awk '{print $2}')
  ch=$($G -i '^www-authenticate:' $h | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#127.0.0.1:<port>#g")
  loc=$($G -i '^location:' $h | tr -d '\r' | sed 's/^[^:]*: //' | sed -E "s#127\.0\.0\.1:$port#<host>#g")
  ct=$($G -i '^content-type:' $h | tr -d '\r' | sed 's/^[^:]*: //'); n=$(wc -c < $b 2>/dev/null | tr -d ' ')
  if [ "${n:-0}" -le 300 ] && echo "$ct" | $G -qiE 'text/plain|json'; then body=$(tr '\n' ' ' < $b | sed -E 's/"timestamp":"[^"]*",?//; s/"instance":"[^"]*",?//; s/sig=[A-Za-z0-9_-]{20,}/sig=<masked>/g; s/expires=[0-9]+/expires=<masked>/g')
  else body="<$n bytes; first line: $(head -1 $b 2>/dev/null | cut -c1-80 | tr -d '\r')>"; fi
  local wn=${who%%:*}; case $who in -|Asha|Ravi|Meera|Sunil|jar:*) ;; *) wn="bearer(${WHO_NAME:-token})";; esac
  local shown; shown=$(echo "$path" | sed -E 's/sig=[A-Za-z0-9_-]+/sig=<masked>/g; s/expires=[0-9]+/expires=<masked>/g')
  echo "$m $shown as $wn -> ${st:-none}${ch:+ · WWW-Authenticate: $ch}${loc:+ · Location: $loc} · $body"; }
st() { req "$@" | sed -E 's/^.* -> ([0-9]+|none).*/\1/'; }
# csrf FILE.html OUT — the hidden _csrf of a page into a 600 file (never printed)
csrf() { $PY -I -c "import re,sys,os;t=open(sys.argv[1]).read();m=re.search(r'name=\"_csrf\"[^>]*value=\"([^\"]+)\"',t) or re.search(r'value=\"([^\"]+)\"[^>]*name=\"_csrf\"',t);os.umask(0o077);open(sys.argv[2],'w').write(m.group(1) if m else '')" "$1" "$2"; }
# asha2f LABEL PORT JAR — Asha signs in on the form (password from the config tree), then her TOTP code (the anchor's scripts/TotpCode.java,
# straight into a 600 file) on POST /login/totp; prints the statuses and Locations only.
asha2f() { local label=$1 port=$2 jar=$3 run=$P/run/$1 B=http://127.0.0.1:$2 s1 s2
  (umask 077; : > "$jar"; tr -d '\n' < $run/secrets/tiffinbox/users/asha > $run/secrets/pwform)
  $CK -c $jar -b $jar -o $run/login.html $B/login; csrf $run/login.html $run/secrets/tok
  s1=$($CK -c $jar -b $jar -o /dev/null -w '%{http_code} %{redirect_url}' --data-urlencode username=Asha --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $B/login | sed -E "s#127\.0\.0\.1:$port#<host>#g")
  $CK -c $jar -b $jar -o $run/totp.html $B/login/totp; csrf $run/totp.html $run/secrets/tok
  (cd $run && umask 077 && $JAVA_HOME/bin/java "$P/${TREE:-ta}/scripts/TotpCode.java" secrets/tiffinbox/totp/asha > secrets/code)
  s2=$($CK -c $jar -b $jar -o /dev/null -w '%{http_code} %{redirect_url}' --data-urlencode code@$run/secrets/code --data-urlencode _csrf@$run/secrets/tok $B/login/totp | sed -E "s#127\.0\.0\.1:$port#<host>#g")
  rm -f $run/secrets/code $run/secrets/pwform $run/secrets/tok
  echo "  Asha two factors: POST /login -> $s1 · POST /login/totp (<6 digits> from scripts/TotpCode.java) -> $s2"; }
# href LABEL PORT NAME WHO — WHO mints a link to NAME's bill; the href goes to the 600 file $P/run/href, never printed (its sig and expires)
href() { (umask 077; $CK -H @$P/run/$1/hdr/$4 -H 'Accept: application/json' "http://127.0.0.1:$2/api/v1/customers/$3/bill-link" | sed -n 's/.*"href":"\([^"]*\)".*/\1/p' > $P/run/href); }
# last LABEL PORT — the harness counter's answer for the request before (GET /ev32/last as Asha; not counted itself)
last() { echo "   counted: $($CK -H @$P/run/$1/hdr/Asha "http://127.0.0.1:$2/ev32/last")"; }
# signin LABEL PORT USER — USER signs in on the form (password from the config tree) into the 600 jar $P/run/LABEL/jar-USER; then a signed-in
# GET /logout (Spring Security's page) gives the session's CSRF token -> the 600 header file $P/run/LABEL/hdr/csrf-USER. Prints statuses only.
signin() { local label=$1 port=$2 u=$3 run=$P/run/$1 B=http://127.0.0.1:$2 s1 s2; local jar=$run/jar-$u l=$(echo $3 | tr A-Z a-z)
  (umask 077; : > "$jar"; tr -d '\n' < $run/secrets/tiffinbox/users/$l > $run/secrets/pwform)
  $CK -c $jar -b $jar -o $run/login.html $B/login; csrf $run/login.html $run/secrets/tok
  s1=$($CK -c $jar -b $jar -o /dev/null -w '%{http_code} %{redirect_url}' --data-urlencode username=$u --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $B/login | sed -E "s#127\.0\.0\.1:$port#<host>#g")
  s2=$($CK -c $jar -b $jar -o $run/logout.html -w '%{http_code}' $B/logout); csrf $run/logout.html $run/secrets/tok
  (umask 077; printf 'X-CSRF-TOKEN: %s\n' "$(cat $run/secrets/tok)" > $run/hdr/csrf-$u)
  echo "  $u signs in: POST /login -> $s1 · GET /logout (a _csrf on it: $([ -s $run/secrets/tok ] && echo yes || echo no); value to a 600 file) -> $s2"
  rm -f $run/secrets/pwform $run/secrets/tok; }
