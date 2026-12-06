#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 27 "Spring Authorization Server" — the receipts. ANCHOR CHANGE (on unit 26's):
# before/ = c10-unit26/after, after/ = c10-tiffinbox (+ the module tiffinbox-issuer). What runs: both trees built offline from a cp -c clone of the
# seed (C27_M2); the issuer (after/'s tiffinbox-issuer boot jar) in ITS OWN JVM on 127.0.0.1:21720 with a run-generated client secret in its
# config tree; TiffinBox from the web jars: J (after/, unit 25's profile "resource-server", its issuer-uri set ON THE COMMAND LINE to the issuer —
# the shipped yaml names 127.0.0.1:18885), and for S10.2 A / B (after/ / before/, no profile), A2 / B2 (unit 25's profile), A3 / B3 (unit 26's
# profile "opaque", its introspection-uri on the command line). curl is the issuer's and the API's caller. No Keycloak, no container.
#   C27_M2=<clone> ./receipts.sh           every capture, each checked by harness/chk27.py, compared with receipts.md5 (exit 0 only when all equal)
#   C27_M2=<clone> ./receipts.sh publish   the same, then receipts.md5 written
# Run values (the client secret, TiffinBox's config trees, every token): 600 files in a fresh 700 folder under $TMPDIR, deleted at exit — captures
# carry names, statuses, counts, kid md5 PREFIXES (8 hex). S4-a v2 (harness/scan27.py, plants first, this run's values as substrings) over every
# file of the unit, every capture and every line the edit adds, before anything is published. Unit 27 has NO token on screen.
# Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask27.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C27_RUN:-0}
GITD=${C27_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
M2=${C27_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C27_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  rm -rf "${H:?}/run" "${H:?}/build" "${H:?}/bb" "${H:?}/ex" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "${SEC:?}"; }
trap 'echo "*** interrupted - cleaned up (JVMs, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib27.sh || die "harness/lib27.sh"
SEC=$(mktemp -d -t c10u27s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV
(umask 077; openssl rand -hex 16 | tr -d '\n' > "$SEC/sec-issuer"; openssl rand -hex 16 | tr -d '\n' > "$SEC/sec-rs"); hdrs

echo "== c10-unit27 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), the bands (this unit's own ports apart), the load ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&!($1>=21700&&$1<=21729)' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  local l1; l1=$(sysctl -n vm.loadavg | awk '{print $2}'); awk -v l="$l1" 'BEGIN{exit !(l>=8)}' && hit="$hit load[$l1]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (1-minute load < 8)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "${H:?}/run" "${H:?}/out" "${H:?}/build" "${H:?}/bb" "${H:?}/ex"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"
JAR=$U/$H/build/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
JARB=$U/$H/bb/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
IJAR=$U/$H/build/tiffinbox-issuer/target/tiffinbox-issuer-1.0.0.jar
PROF="--spring.profiles.active=resource-server --spring.security.oauth2.resourceserver.jwt.issuer-uri=$I"
OPQ="--spring.profiles.active=opaque --spring.security.oauth2.resourceserver.opaquetoken.introspection-uri=$I/oauth2/introspect"
DBG="--logging.level.org.springframework.security.oauth2.server.resource.web.authentication=DEBUG"
TV=$SEC/t; mkdir -p "$TV"; chmod 700 "$TV"

capture_build() { local v AJ RSJ
  echo "BUILD — after/ (= c10-tiffinbox) and before/ (= unit 26's after) built offline from the seed clone, tests skipped (mvn verify WITH the ITs x3 is the lane's BLOCK, README)"
  for v in build:after bb:before; do cp -c -R "${v#*:}" "${H:?}/${v%%:*}" && rm -rf "${H:?}/${v%%:*}"/*/target; done
  for v in build bb; do (cd "$H/$v" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build-$v.log" 2>&1; echo $? > "$U/$H/run/build-$v.rc") & done; wait
  for v in build:after/ bb:before/; do echo "mvn -o package (${v#*:}): exit $(cat "$H/run/build-${v%%:*}.rc") · Downloading from: $($G -c 'Downloading from' "$H/run/build-${v%%:*}.log") · the web jar: $([ -f "$H/${v%%:*}/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ] && echo present || echo ABSENT) · the issuer jar: $([ -f "$H/${v%%:*}/tiffinbox-issuer/target/tiffinbox-issuer-1.0.0.jar" ] && echo present || echo ABSENT)"; done
  echo "the root pom's modules: before/ $($G -c '<module>' before/pom.xml) · after/ $($G -c '<module>' after/pom.xml) ($($G -o '<module>[a-z-]*</module>' after/pom.xml | sed 's#</*module>##g' | paste -sd' ' -))"
  diff -ruN -x target before after > "$H/run/edit.diff"
  echo "before -> after (diff -ruN): files $($G -c '^+++ ' "$H/run/edit.diff") · added lines starting with a non-'+' character (^+[^+], blank lines excluded): $($G -cE '^\+[^+]' "$H/run/edit.diff") · added lines in all (^+ minus the +++ headers): $(( $($G -c '^+' "$H/run/edit.diff") - $($G -c '^+++ ' "$H/run/edit.diff") )) · removed lines (^-[^-]): $($G -cE '^-[^-]' "$H/run/edit.diff")"
  echo "the files: $($G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "numstat (read off the diff: added / removed lines per file):"; awk '/^\+\+\+ /{f=$2; sub(/^after\//,"",f); o[++n]=f; next} /^--- /{next} /^\+/{a[f]++} /^-/{r[f]++} END{for(i=1;i<=n;i++) print "  " a[o[i]]+0 " " r[o[i]]+0 " " o[i]}' "$H/run/edit.diff"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = c10-unit26/after byte for byte (diff -r, target excluded): $(diff -r -x target before ../c10-unit26/after > /dev/null 2>&1 && echo yes || echo no)"
  echo "tiffinbox-core / tiffinbox-web / tiffinbox-client in after/ = unit 26's after (diff -r each): $(for m in tiffinbox-core tiffinbox-web tiffinbox-client; do diff -r -x target after/$m ../c10-unit26/after/$m > /dev/null 2>&1 && echo same || echo CHANGED; done | paste -sd' ' -)"
  echo "unit 25's and 26's tests in after/ (ResourceServerJwtTest NoResourceServerByDefaultTest ResourceServerProfileYamlTest ResourceServerOpaqueTest OpaqueProfileYamlTest): $(for f in ResourceServerJwtTest NoResourceServerByDefaultTest ResourceServerProfileYamlTest ResourceServerOpaqueTest OpaqueProfileYamlTest; do cmp -s ../c10-unit26/after/tiffinbox-web/src/test/java/com/tiffinbox/web/$f.java after/tiffinbox-web/src/test/java/com/tiffinbox/web/$f.java && echo same || echo CHANGED; done | paste -sd' ' -)"
  local Y=after/tiffinbox-issuer/src/main/resources/application.yaml
  echo "the SHIPPED issuer yaml (its client keys, as the file writes them): $($G -E '^ +(client-id|client-authentication-methods|authorization-grant-types|scopes):' $Y | sed 's/^ *//' | paste -sd' ' -) · a client secret KEY line in the file (grep -c: the key's name and its colon at a line's start): $($G -cE '^ *client-secret:' $Y) · the config tree import: $($G -c 'optional:configtree:./secrets/' $Y)"
  echo "the issuer module's Java files: $(cd after/tiffinbox-issuer && find src -name '*.java' | sort | sed 's#.*/##' | paste -sd' ' -) · a SecurityFilterChain in the module: $($G -rl 'SecurityFilterChain' after/tiffinbox-issuer/src | wc -l | tr -d ' ') files · the issuer pom's dependencies: $($G -oE '<artifactId>spring-boot-starter[a-z0-9-]*</artifactId>' after/tiffinbox-issuer/pom.xml | sed 's#</*artifactId>##g' | paste -sd' ' -)"
  echo "BOOT-INF/lib entries of the WEB jar (unzip -l | grep -c BOOT-INF/lib/): before/ $(unzip -l "$JARB" | $G -c 'BOOT-INF/lib/') · after/ $(unzip -l "$JAR" | $G -c 'BOOT-INF/lib/')"
  echo "the web jar's library list: before/ = after/ (unzip -Z1 BOOT-INF/lib, sorted): $([ "$(unzip -Z1 "$JARB" | $G '^BOOT-INF/lib/.' | sort)" = "$(unzip -Z1 "$JAR" | $G '^BOOT-INF/lib/.' | sort)" ] && echo yes || echo no)"
  echo "the issuer jar: BOOT-INF/lib entries $(unzip -l "$IJAR" | $G -c 'BOOT-INF/lib/') · its authorization-server jars: $(unzip -Z1 "$IJAR" | $G -oE '[a-z0-9-]*authorization-server-[0-9.]*jar' | paste -sd' ' -)"
  AJ=$(unzip -Z1 "$IJAR" | $G -o 'BOOT-INF/lib/spring-boot-security-oauth2-authorization-server-[0-9.]*jar'); mkdir -p "$H/run/aj"; (cd "$H/run/aj" && unzip -q -o "$IJAR" "$AJ" && unzip -q -o "$AJ" 'org/*')
  local KC c; KC=$(cd "$H/run/aj" && $G -rl --include='*.class' 'generateRsaKey' org | sort | paste -sd' ' -)
  echo "THE KEY'S ORIGIN (read off the issuer's boot jar, ${AJ#BOOT-INF/lib/}): classes naming generateRsaKey: ${KC:-none}"
  for c in $KC; do echo "  javap -p ${c##*/}: $($JAVA_HOME/bin/javap -p "$H/run/aj/$c" | $G -oE '(jwkSource|generateRsaKey|jwtDecoder)\([^)]*\)' | sort -u | paste -sd' ' -) · its constant pool (strings < class): java/security/KeyPairGenerator $(strings < "$H/run/aj/$c" | $G -cx 'java/security/KeyPairGenerator') · java/util/UUID $(strings < "$H/run/aj/$c" | $G -cx 'java/util/UUID') · randomUUID $(strings < "$H/run/aj/$c" | $G -cx 'randomUUID')"; done
  RSJ=$(unzip -Z1 "$JAR" | $G -E 'BOOT-INF/lib/(spring-security-oauth2-(resource-server|jose)|nimbus-jose-jwt)-[0-9.]*jar' | paste -sd' ' -); mkdir -p "$H/run/rsj"; (cd "$H/run/rsj" && unzip -q -o "$JAR" $RSJ)
  echo "WHOSE WORDS (strings of every class in the web boot jar's $(echo $RSJ | sed 's#BOOT-INF/lib/##g'), read off this run's jar):"
  local j e
  for j in $RSJ; do for e in $(unzip -Z1 "$H/run/rsj/$j" | $G '\.class$'); do unzip -p "$H/run/rsj/$j" "$e" | strings | $G -q 'no matching key(s) found' && echo "  \"no matching key(s) found\": ${j#BOOT-INF/lib/} $e"; unzip -p "$H/run/rsj/$j" "$e" | strings | $G -q 'An error occurred while attempting to decode the Jwt: ' && echo "  \"An error occurred while attempting to decode the Jwt: \": ${j#BOOT-INF/lib/} $e"; done; done; true; }

capture_spine() { local t=$TV k1 k2 j0 j1 j2 s0 p
  echo "SPINE — the issuer (after/'s tiffinbox-issuer boot jar) in its own JVM on 127.0.0.1:21720; J = TiffinBox (after/'s web jar) with unit 25's profile \"resource-server\", its issuer-uri set ON THE COMMAND LINE to http://127.0.0.1:21720 (the shipped yaml names 127.0.0.1:18885), on 21708"
  echo "1 the issuer:"; issuer I1 || return 1
  chain I1
  for p in /.well-known/oauth-authorization-server /.well-known/openid-configuration; do
    echo "  GET $p: STATUS $($CK -o $H/run/doc.json -w '%{http_code}' $I$p) $("$PYV" -I -c "import json,sys; d=json.load(open(sys.argv[1])); print('members %d · issuer %s · grant_types_supported %s · token_endpoint_auth_methods_supported %s' % (len(d), d.get('issuer'), d.get('grant_types_supported'), d.get('token_endpoint_auth_methods_supported')))" $H/run/doc.json)"; done
  $CK -o $H/run/d1.json $I/.well-known/oauth-authorization-server; $CK -o $H/run/d2.json $I/.well-known/openid-configuration
  echo "  members only in the OpenID configuration: $("$PYV" -I -c "import json,sys; a=set(json.load(open(sys.argv[1]))); b=set(json.load(open(sys.argv[2]))); print('%s · only in the OAuth metadata: %s' % (sorted(b-a), sorted(a-b)))" $H/run/d1.json $H/run/d2.json)"
  echo "  GET /oauth2/jwks: $(kids)"
  echo "2 client_credentials (tiffinbox-batch):"
  echo "  wrong secret (Basic):  STATUS $($CK -o $t/t0.json -w '%{http_code}' -H @"$SEC/basic-wrong.hdr" -d grant_type=client_credentials -d scope=orders.read $I/oauth2/token) $(err $t/t0.json)"
  echo "  genuine (Basic):       STATUS $(itok $t/t1) $(err $t/t1.json) · token_type $("$PYV" -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(d.get('token_type'), '· expires_in', d.get('expires_in'), '· scope', d.get('scope'))" $t/t1.json)"
  echo "  t1: $(claims $t/t1)"
  echo "  unknown scope orders.write: STATUS $(itok $t/t2 orders.write) $(err $t/t2.json)"
  echo "3 the loop — J trusts the issuer:"
  tb J "$JAR" 21708 $PROF $DBG || return 1
  echo "  J t1 GET /api/v1/customers: $(api 21708 /api/v1/customers $t/t1) · $(auths J)"
  echo "  J no token GET /api/v1/customers: $(api 21708 /api/v1/customers -)"
  echo "  introspect t1 (Basic):        STATUS $($CK -o $H/run/i1.json -w '%{http_code}' -H @"$SEC/basic.hdr" --data-urlencode "token@$t/t1" $I/oauth2/introspect) $(err $H/run/i1.json)"
  echo "  revoke t1 (Basic, token_type_hint access_token): STATUS $($CK -o $H/run/rv.json -w '%{http_code}' -H @"$SEC/basic.hdr" --data-urlencode "token@$t/t1" -d token_type_hint=access_token $I/oauth2/revoke) · body <$(wc -c < $H/run/rv.json | tr -d ' ') bytes>"
  echo "  introspect t1 after the revoke: STATUS $($CK -o $H/run/i2.json -w '%{http_code}' -H @"$SEC/basic.hdr" --data-urlencode "token@$t/t1" $I/oauth2/introspect) $(err $H/run/i2.json)"
  echo "  J t1 after the revoke:         $(api 21708 /api/v1/customers $t/t1)"
  echo "  t3 (a second token, not revoked): STATUS $(itok $t/t3) · J t3: $(api 21708 /api/v1/customers $t/t3)"
  echo "4 the store, read off the RUNNING issuer (jcmd GC.class_histogram; classes whose names end in OAuth2AuthorizationService / RegisteredClientRepository / OAuth2AuthorizationConsentService / JWKSet: instances · class):"
  $JAVA_HOME/bin/jcmd "$(cat $H/run/I1/pid)" GC.class_histogram 2>/dev/null | awk '$4 ~ /(OAuth2AuthorizationService|RegisteredClientRepository|OAuth2AuthorizationConsentService|JWKSet)$/ {print "  " $2 " · " $4}' | sort
  k1=$(kids | sed 's/.*kid md5 prefix //'); j0=$(jwksget I1)
  echo "  TiffinBox's GETs of /oauth2/jwks at the issuer so far (its access log, curl's own calls left out): $j0"
  echo "5 the issuer RESTARTED (same jar, same config tree; the old JVM stopped):"; tbstop I1; issuer I2 || return 1
  k2=$(kids | sed 's/.*kid md5 prefix //')
  echo "  the key set after the restart: $(kids | sed 's/ · kid md5 prefix.*//') · kid md5 prefix before $k1 · after $k2 · differ: $([ "$k1" != "$k2" ] && echo yes || echo no)"
  echo "  introspect t3 at the restarted issuer: STATUS $($CK -o $H/run/i3.json -w '%{http_code}' -H @"$SEC/basic.hdr" --data-urlencode "token@$t/t3" $I/oauth2/introspect) $(err $H/run/i3.json)"
  s0=$(date +%s)
  echo "  J t3 (issued before the restart), ask 1: $(api 21708 /api/v1/customers $t/t3)"
  sleep 20
  echo "  J t3, ask 2 (20 s later, still no new token): $(api 21708 /api/v1/customers $t/t3) · seconds since ask 1: $(( $(date +%s)-s0 ))"
  j1=$(jwksget I2); echo "  TiffinBox's GETs of /oauth2/jwks at the restarted issuer after the two t3 asks: $j1"
  echo "  t4 (a new token, signed with the new key): STATUS $(itok $t/t4)"
  echo "  J t4: $(api 21708 /api/v1/customers $t/t4)"
  j2=$(jwksget I2); echo "  TiffinBox's GETs of /oauth2/jwks at the restarted issuer after t4: $j2"
  echo "  J t3 again: $(api 21708 /api/v1/customers $t/t3)"
  echo "  J t4 again: $(api 21708 /api/v1/customers $t/t4)"
  tbstop J; tbstop I2; }

capture_exercise() {
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's request file is APPLIED to a FRESH issuer on 127.0.0.1:21721 — one client_credentials request built from it; PASS only on 200), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"; local sh v f
  for v in broken solution refused refused-read; do
    case $v in broken) f=exercise/batch-token-request.txt;; solution) f=exercise/solution/batch-token-request.txt;; refused) f=exercise/refused/batch-token-request.txt;; refused-read) f=exercise/refused/batch-token-request-read.txt;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then EX_H="$H" EX_SEC="$SEC" EX_IJAR="$IJAR" EX_PY="$PYV" /bin/bash exercise/check.sh "$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc"
      else EX_H="$H" EX_SEC="$SEC" EX_IJAR="$IJAR" EX_PY="$PYV" /bin/zsh -f exercise/check.sh "$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc"; fi
      echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($f): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"
    done
  done; }

capture_default() { local t=$TV
  echo "DEFAULT — S10.2 with the issuer module present: A (after/'s web jar, no profile) beside B (before/'s = unit 26's anchor, no profile), 21701 / 21702; A2 / B2 unit 25's profile (issuer-uri on the command line = the issuer), 21703 / 21704; A3 / B3 unit 26's profile \"opaque\" (introspection-uri on the command line = the issuer's /oauth2/introspect, a generated secret in each config tree), 21705 / 21706"
  issuer I3 || return 1
  echo "  an issuer token for all six: STATUS $(itok $t/d)"
  tb A "$JAR" 21701 > "$H/run/up-A" & pa=$!; tb B "$JARB" 21702 > "$H/run/up-B" & pb=$!; wait $pa $pb;   # never a bare wait: the issuer I3 is a child of this shell too
  cat "$H/run/up-A" "$H/run/up-B"
  chain A | sed 's/^/ A/'; chain B | sed 's/^/ B/'
  echo "  chain A = chain B (the filter names, in order): $([ "$(chain A)" = "$(chain B)" ] && echo yes || echo no)"
  echo "  A GET /api/v1/customers with the bearer token: $(api 21701 /api/v1/customers $t/d)"
  echo "  B GET /api/v1/customers with the bearer token: $(api 21702 /api/v1/customers $t/d)"
  tbstop A; tbstop B
  tb A2 "$JAR" 21703 $PROF > "$H/run/up-A2" & pa=$!; tb B2 "$JARB" 21704 $PROF > "$H/run/up-B2" & pb=$!; wait $pa $pb;   # never a bare wait: the issuer I3 is a child of this shell too
  cat "$H/run/up-A2" "$H/run/up-B2"
  echo "  A2: $(chain A2 | sed 's/^ *//' | cut -c1-34)… · chain A2 = chain B2: $([ "$(chain A2)" = "$(chain B2)" ] && echo yes || echo no)"
  echo "  A2 the bearer token: $(api 21703 /api/v1/customers $t/d) · B2: $(api 21704 /api/v1/customers $t/d)"
  tbstop A2; tbstop B2
  TB_RS_SECRET=$SEC/sec-rs tb A3 "$JAR" 21705 $OPQ > "$H/run/up-A3" & pa=$!; TB_RS_SECRET=$SEC/sec-rs tb B3 "$JARB" 21706 $OPQ > "$H/run/up-B3" & pb=$!; wait $pa $pb;   # never a bare wait: the issuer I3 is a child of this shell too
  cat "$H/run/up-A3" "$H/run/up-B3"
  echo "  A3: $(chain A3 | sed 's/^ *//' | cut -c1-34)… · chain A3 = chain B3: $([ "$(chain A3)" = "$(chain B3)" ] && echo yes || echo no)"
  tbstop A3; tbstop B3; tbstop I3; }

capture_sweep() { echo "SWEEP — the JVMs stopped"
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21700-21799: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21700&&$1<=21799' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit27/after 2>/dev/null)
  echo "HEAD:c10-tiffinbox = HEAD:c10-unit27/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo "no (not committed yet)")"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask27.py out < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · the issuer on 127.0.0.1:21720-21721 · TiffinBox on 21701-21708"
    "$PYV" -I -B harness/mask27.py run < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk27.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; [ -n "${C27_TRIAL:-}" ] || die "chk27 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
gwait "the spine" > /dev/null; capture_spine > $H/out/spine-raw.txt 2>&1 || { cat $H/out/spine-raw.txt; die "spine"; }; pub spine $H/out/spine-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
{ echo "PLANTS — chk27's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk27.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; [ -n "${C27_TRIAL:-}" ] || die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
# receipts.md5 left out: it exists only after the first publish (md5 hex only), and the scan's file count must not depend on it (ev26's measured choice)
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -name receipts.md5 -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
# the edit set: every line this unit ADDS (^+[^+] off before/ -> after/)
$G -E '^\+[^+]' "$H/run/edit.diff" > "$H/run/edit-added.txt"; echo "$U/$H/run/edit-added.txt" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan27.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 scan refused (or a plant did not hit)"
cleanup
rm -f .r-*.out .r-*.run; for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed -e "s#$U#<unit>#g" $H/scan.txt > .r-scan.out
echo "== the captures (md5 of each published body; scan included — RED #527):"; for n in $NAMES scan; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
cp $H/out/md5s.txt $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the JVMs stopped"
