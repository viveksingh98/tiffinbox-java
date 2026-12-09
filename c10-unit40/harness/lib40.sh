#!/bin/bash
# lib40.sh — ev40 2026-12-09 = c10-unit39/harness/lib39.sh with: band 21790-21799 (unit 40 §P); TB_PRE (the S6B probe lib6.sh hook: files placed in the run folder before the start); nothing else
# changed. Sourced, never run. Never prints a password, token, secret or session id: Basic headers are 600 files built per run.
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
  [ $port -ge 21790 ] && [ $port -le 21799 ] || die "port $port outside the unit's band"
  [ "$(listeners $port)" = 0 ] || die "$port bound before $label"
  rm -rf "$P/run/$label"; mkdir -p "$run/secrets/tiffinbox/users" "$run/secrets/tiffinbox/totp" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
  [ -n "${TB_PRE:-}" ] && $TB_PRE "$run"   # the caller's hook (S6B probe lib6.sh): unit 40 places ./tls/ and the keystore password file here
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
# chainline LABEL — the chain's DEBUG line whole (the S6B probe lib6.sh's; for a byte compare between two starts; never printed into a capture)
chainline() { $G -oE 'Will secure .* with filters: .*' $P/run/$1/jvm.log | head -1; }
