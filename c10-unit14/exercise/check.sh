#!/bin/sh
# check.sh JARDIR PORT RUNDIR VARIANT - unit 14's exercise check (bash and zsh -f). VARIANT is exercise (the broken file in exercise/),
# solution or refused/noop-ldif; YOUR copy of TiffinBoxDirectory.java is the one in that folder (a folder's `store` file, if any, names
# the LDIF's password store: clear unless it says otherwise - the refused variant's says noop).
# 1. Compiles your file against the jar in JARDIR (unit 14's tree) into RUNDIR/classes, first on the class path (it shadows the jar's
#    class; never in the jar).
# 2. Generates the run's directory: Asha's and Ravi's DIRECTORY passwords and the LDIF (600, under RUNDIR/secrets/ldap/), and starts
#    UnboundID's in-memory directory in eclipse-temurin:25-jre by digest (--pull never) as c10u14-ex on 127.0.0.1:$LDAPPORT (21535).
# 3. Starts TiffinBox on PORT under env -i with --spring.profiles.active=ldap, the shutdown token, the table passwords, the remember-me
#    key and Asha's unit 12 secret generated into the config tree (600); waits for readiness.
# 4. Asha's GET /revenue with HTTP Basic and her DIRECTORY password, then reads the directory's own operations log.
# PASS only when javac exits 0, the answer is 200 AND the directory recorded a successful BIND as uid=Asha - the directory checked the
# password. A 200 with no bind means TiffinBox read the stored password and checked it itself. The container is removed (rm -fv); the
# run's secrets deleted. Nothing secret is printed.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd); LDAPPORT=${LDAPPORT:-21535}; SRV=${LDAPSRV:-$HERE/../.harness/ldapsrv}
case "$V" in exercise) VD=$HERE;; solution|refused/noop-ldif) VD=$HERE/$V;; *) echo "FAIL: variant $V (exercise, solution or refused/noop-ldif)"; exit 2;; esac
STORE=clear; [ -f "$VD/store" ] && STORE=$(cat "$VD/store")
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
DHOST=${DOCKER_HOST:-unix://$HOME/.orbstack/run/docker.sock}; dk() { docker -H "$DHOST" "$@"; }; IMG=eclipse-temurin@sha256:fcd7fd7b387f94bb2ac461478a7436ad8e349924c374ea8313919624dceae636
C=/usr/bin/curl; TOTPJ=$HERE/../after/scripts/TotpCode.java
[ -f "$SRV/C10u14Ldap.class" ] || { echo "FAIL: the LDAP server is not built ($SRV) - run ./receipts.sh first"; exit 2; }
rm -rf "${R:?}"; mkdir -p "$R/secrets/tiffinbox/users" "$R/secrets/tiffinbox/totp" "$R/secrets/ldap/pw" "$R/classes"; R=$(cd "$R" && pwd)
chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users" "$R/secrets/tiffinbox/totp" "$R/secrets/ldap" "$R/secrets/ldap/pw"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; for u in asha ravi; do openssl rand -hex 16 > "$R/secrets/tiffinbox/users/$u"; openssl rand -hex 16 > "$R/secrets/ldap/pw/$u"; done
 openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key"; cd "$R" && "$JAVA_HOME/bin/java" "$TOTPJ" --new secrets/tiffinbox/totp/asha > /dev/null)
python3 -I -B "$HERE/../harness/ldap/ldif14.py" "$STORE" "$R/secrets/ldap/pw" "$R/secrets/ldap/users.ldif" | sed 's/^/   /'
for p in "$PORT" "$LDAPPORT"; do [ "$(lsof -nP -iTCP:"$p" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { rm -rf "$R/secrets"; echo "FAIL: $p is already bound"; exit 2; }; done
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/TiffinBoxDirectory.java" > "$R/javac.log" 2>&1; jrc=$?
echo "javac $V/TiffinBoxDirectory.java: exit $jrc · $(grep -c ' error: ' "$R/javac.log") error(s) · your sign-in: $(grep -oE 'new (org\.springframework\.security\.config\.ldap\.)?Ldap[A-Za-z]*AuthenticationManagerFactory' "$VD/TiffinBoxDirectory.java" | sed -E 's/^new (org\.springframework\.security\.config\.ldap\.)?//') · the LDIF's store: $STORE"
if [ "$jrc" != 0 ]; then rm -rf "$R/secrets"; echo "FAIL: your file does not compile"; exit 1; fi
dk run -d --pull never --name c10u14-ex -p 127.0.0.1:$LDAPPORT:1389 -v "$SRV:/srv:ro" -v "$R/secrets/ldap:/ldif:ro" $IMG java -cp /srv:/srv/unboundid-ldapsdk-7.0.6.jar C10u14Ldap /ldif/users.ldif 1389 > /dev/null 2> "$R/docker.err" || { rm -rf "$R/secrets"; echo "FAIL: the directory did not start"; exit 2; }
i=0; until dk logs c10u14-ex 2>&1 | grep -q 'LDAP listening on'; do i=$((i+1)); [ $i -lt 300 ] || { dk rm -fv c10u14-ex > /dev/null 2>&1; rm -rf "$R/secrets"; echo "FAIL: the directory is not listening"; exit 2; }; sleep 0.1; done
echo "   the directory: $(dk logs c10u14-ex 2>&1 | grep -m1 'LDAP listening on' | sed "s/listening on 1389/listening (127.0.0.1:<port>)/")"
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" --spring.profiles.active=ldap \
    --tiffinbox.ldap.url="ldap://127.0.0.1:$LDAPPORT/dc=tiffinbox,dc=local" > "$R/jvm.log" 2>&1 ) &
P=$!; i=0
stopall() { kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; RC=$?; dk rm -fv c10u14-ex > /dev/null 2>&1; rm -rf "$R/secrets"; }
while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { stopall; echo "FAIL: TiffinBox exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { stopall; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$($C -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { stopall; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
S=$(printf 'user = "Asha:%s"\n' "$(head -1 "$R/secrets/ldap/pw/asha")" | $C -q -sS --max-time 10 -K - -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/revenue")
sleep 0.3; B=$(dk logs c10u14-ex 2>&1 | grep -c '^OP BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=success')
E=$(grep -m1 -oE 'java\.lang\.IllegalArgumentException: [^.]*' "$R/jvm.log")
echo "   Asha (the directory's password) GET /revenue -> $S"
echo "   the directory's log: BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=success: $B${E:+ · TiffinBox logged: $E}"
stopall; echo "   TiffinBox stopped by SIGTERM (exit $RC) · c10u14-ex removed (rm -fv)"
if [ "$S" = 200 ] && [ "$B" -ge 1 ]; then echo "PASS: javac exit 0, Asha 200, and the DIRECTORY checked her password (a successful bind as uid=Asha)"; exit 0; fi
if [ "$S" = 200 ] && [ "$STORE" = noop ]; then echo "FAIL: {noop} in the LDIF - Asha 200, but the directory never checked her password: TiffinBox read it from the directory and compared it itself (and the directory now holds it in clear text)"; exit 1; fi
if [ "$S" = 500 ]; then echo "FAIL: comparison on a clear store - TiffinBox reads userPassword and its delegating encoder finds no {id} prefix: 500"; exit 1; fi
echo "FAIL: Asha got $S, or the directory did not check her password"; exit 1
