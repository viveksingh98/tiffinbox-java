#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 16 "Session Fixation and Concurrency Control" — the receipts. NO anchor change (⚑S3-2):
# before/ and after/ point at ../c10-unit14/after (= c10-tiffinbox, git tree 66b9e4a0…); c10-tiffinbox is not touched (its tree checked).
# What runs is a LABELLED COPY of the anchor (copy/: the anchor's TiffinBoxSecurity.java with one labelled block of copy16.* switches, and
# Copy16.java), started with one switch changed at a time, and the anchor's own jar for its printed filter chain. refused-edit/ is ⚑S3-2's
# refused anchor edit (maximumSessions(1) + HttpSessionEventPublisher + its test), run only on a scratch copy of after/ under .harness/.
#   ./receipts.sh            every capture, each checked by harness/chk16.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f (needs .harness/x/copy from a full run)
# Ports (unit 16 = 21550-21559): 21550 the anchor's jar · 21556 the labelled copy · 21558 the exercise · 21559 never bound. 127.0.0.1 only.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s3 (git-ignored); 0 downloads asserted.
# No container. TiffinBox and the copy run under env -i. curl plays both people (the attacker and Asha) — said on screen; no browser.
# Run values: Asha's and Ravi's passwords, the remember-me key and the shutdown token generated per start (600 files under .harness/run/),
# every session id and cookie the harness reads written to .harness/run/ids/secrets/ids (600); captures carry md5 prefixes only, masked by
# harness/mask16.py (check_unit10.mask_s3, S10.78) and scanned by harness/scan16.py (gate v4 + S10.78 + this run's values, with plants)
# before they are published; .harness/run deleted at exit. Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body
# with the per-run numbers masked (md5-equal across runs of record).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
C10=${C10_HOME:-"$D/../../spring-security-complete"}
SEED=${C10_SEED:-"$C10/_research/m2-seed-c10-s3"}; M2="$U/.m2-demo"
TOOLS=${C10_TOOLS:-"$HOME/Desktop/PromptVidya-Automation"}; PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}
BUILDERS=${C10_BUILDERS:-"$C10/_builders"}
RUNNO=${C16_RUN:-0}
GITD=${C16_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  rm -rf "$H/run" "$H/ex" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib16.sh || die "harness/lib16.sh"
[ -x "$PYV" ] || die "the factory's python ($PYV) is absent"
[ -f "$TOOLS/check_unit10.py" ] || die "check_unit10.py is absent from $TOOLS"

echo "== c10-unit16 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands -----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(docker -H "$DOCKER_HOST" ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run"; mkdir -p "$H/out" "$H/run"; : > "$H/run/pids-seen"; : > "$H/run/keys-seen"
gwait "the receipts" | tail -1

# ---- the seed clone, the trees, the builds ----------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST=unix:///nonexistent/docker.sock \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "-DargLine=-Duser.language=en -Duser.country=US" "$@" ) > "$log" 2>&1; rc=$?; return $rc; }
tests() { $G -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$1" | sed 's/^\[[A-Z]*\] //' | paste -sd'|' -; }
SECF=tiffinbox-web/src/main/java/com/tiffinbox/web
capture_build() {
  echo "BUILD — the anchor's tree (after/ -> $(readlink after)) and the labelled copy (copy/ over a copy of after/), offline"
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s3, $(find "$M2" -type f | wc -l | tr -d ' ') files · git-ignored: .m2-demo $(git -C "$GITD" check-ignore -q "c10-unit16/.m2-demo/x" && echo yes || echo no) · .harness $(git -C "$GITD" check-ignore -q "c10-unit16/.harness/run/a/secrets/x" && echo yes || echo no) · .r-* $(git -C "$GITD" check-ignore -q "c10-unit16/.r-build.out" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit14/after)
  echo "anchor tree: HEAD:c10-tiffinbox $t1 · HEAD:c10-unit14/after $t2 · equal $([ "$t1" = "$t2" ] && echo yes || echo no) · status lines under c10-tiffinbox $(git -C "$GITD" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  echo "the copy's switches in the anchor (git grep 'copy16|ProbeS3|probe.<a probe switch>' -- c10-tiffinbox): $(git -C "$GITD" grep -cE 'copy16|ProbeS3|probe\.(fixation|max-sessions|prevents-login|url-rewriting|allow-semicolon|publisher|policy|registry)' -- c10-tiffinbox | awk -F: '{s+=$2} END {print s+0}') · control, the same grep over copy/: $(cat copy/*.java | $G -cE 'copy16|ProbeS3|probe\.(fixation|max-sessions|prevents-login|url-rewriting|allow-semicolon|publisher|policy|registry)')"
  echo "a bare 'probe\\.' in c10-tiffinbox (S10.86's literal grep): $(git -C "$GITD" grep -c 'probe\.' -- c10-tiffinbox | awk -F: '{s+=$2} END {print s+0}') lines, in: $(git -C "$GITD" grep -l 'probe\.' -- c10-tiffinbox | sed 's#^c10-tiffinbox/##' | paste -sd' ' -) (bucket4j's ConsumptionProbe variable and the README's harness name - no switch)"
  echo "copy/TiffinBoxSecurity.java vs the anchor's: $(diff after/$SECF/TiffinBoxSecurity.java copy/TiffinBoxSecurity.java | $G -c '^>') lines added, $(diff after/$SECF/TiffinBoxSecurity.java copy/TiffinBoxSecurity.java | $G -c '^<') removed (the parameter line rewritten) · copy/Copy16.java $(wc -l < copy/Copy16.java | tr -d ' ') lines (new)"
  rm -rf "$H/trees"; mkdir -p "$H/trees"; cp -R after/ "$H/trees/anchor"; cp -R after/ "$H/trees/copy"; rm -rf "$H"/trees/*/target "$H"/trees/*/*/target
  cp copy/TiffinBoxSecurity.java copy/Copy16.java "$H/trees/copy/$SECF/"
  local rc; gwait "the anchor's build" > /dev/null; mb anchor "$H/build-anchor.log" clean package; rc=$?
  echo "anchor build (mvn -o clean package, its tests run): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-anchor.log") · tests per module: $(tests "$H/build-anchor.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-anchor.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "anchor build"
  gwait "the copy's build" > /dev/null; mb copy "$H/build-copy.log" clean package -DskipTests; rc=$?
  echo "copy build (mvn -o clean package -DskipTests): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-copy.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-copy.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "copy build"
  rm -rf "$H/x"; mkdir -p "$H/x"
  java -Djarmode=tools -jar "$H/trees/anchor/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/anchor" > /dev/null || die "extract"
  java -Djarmode=tools -jar "$H/trees/copy/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/copy" > /dev/null || die "extract"
  echo "BOOT-INF/lib: anchor $(ls "$H/x/anchor/lib" | wc -l | tr -d ' ') jars, copy $(ls "$H/x/copy/lib" | wc -l | tr -d ' ') · the same jar names: $(diff <(ls "$H/x/anchor/lib") <(ls "$H/x/copy/lib") > /dev/null && echo yes || echo no) · Spring Security: $(ls "$H/x/anchor/lib" | $G -oE '^spring-security-(web|config)-[0-9.]+\.jar' | paste -sd' ' -) · Tomcat: $(ls "$H/x/anchor/lib" | $G -oE '^tomcat-embed-core-[0-9.]+\.jar')"; }

XA="$U/$H/x/anchor"; XC="$U/$H/x/copy"; PA=21550; PC=21556; BA=http://127.0.0.1:$PA; BC=http://127.0.0.1:$PC

# ---- chain: the anchor's own jar, its printed filter list (RED #272: counted by a command) -----------------------------------------
capture_chain() { gwait "chain" > /dev/null; tb chain $PA "$XA" --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG
  local L=$H/run/chain/jvm.log
  echo "CHAIN — the anchor's jar (after/), --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG"
  echo "chains printed: $($G -c 'Will secure' $L)"
  $G -oE 'Will secure .* with filters: .*' $L | head -1 | sed -E 's/^Will secure (.*) with filters: (.*)$/the chain for "\1": \2/'
  local F; F=$($G -oE 'Will secure .* with filters: .*' $L | head -1 | sed 's/.*with filters: //')
  echo "filters in that chain (the list split at its commas): $(printf '%s' "$F" | tr ',' '\n' | $G -c .) · first: $(printf '%s' "$F" | cut -d, -f1) · DisableEncodeUrlFilter at position $(printf '%s' "$F" | tr ',' '\n' | sed 's/^ //' | $G -nx 'DisableEncodeUrlFilter' | cut -d: -f1) · SessionManagementFilter in it: $(printf '%s' "$F" | tr ',' '\n' | $G -c 'SessionManagementFilter') · ConcurrentSessionFilter in it: $(printf '%s' "$F" | tr ',' '\n' | $G -c 'ConcurrentSessionFilter')"
  echo "the anchor's application.yaml: tracking-modes line: $($G -E '^ +tracking-modes:' after/tiffinbox-web/src/main/resources/application.yaml | sed 's/^ *//') · a session timeout key: $($G -cE '^ +timeout:' after/tiffinbox-web/src/main/resources/application.yaml)"
  termstop chain $PA; }
capture_chain_with() { gwait "chain-copy" > /dev/null; tb chainc $PC "$XC" --copy16.max-sessions=1 --logging.level.org.springframework.security.web.DefaultSecurityFilterChain=DEBUG
  local F; F=$($G -oE 'Will secure .* with filters: .*' $H/run/chainc/jvm.log | head -1 | sed 's/.*with filters: //')
  echo "the copy with --copy16.max-sessions=1: filters $(printf '%s' "$F" | tr ',' '\n' | $G -c .) · ConcurrentSessionFilter in it: $(printf '%s' "$F" | tr ',' '\n' | $G -c 'ConcurrentSessionFilter') · SessionManagementFilter in it: $(printf '%s' "$F" | tr ',' '\n' | $G -c 'SessionManagementFilter') "; termstop chainc $PC; }

# ---- default: the copy with every switch off = the anchor's chain; the id before and after, read at both ends (S10.80) ----------------
capture_default() { gwait "default" > /dev/null; tb default $PC "$XC"; local J=$H/run/default/secrets/jar; mkdir -p $H/run/form/secrets
  echo "DEFAULT — the labelled copy with every copy16 switch off (= the anchor's chain, + /copy16/whoami); Asha signs in with a cookie jar"
  local out; out=$(login default Asha $J $PC); echo "sign-in: $out"
  local b a; b=$(echo "$out" | sed -E 's/.*before (md5:[0-9a-f]+|absent).*/\1/'); a=$(echo "$out" | sed -E 's/.*after (md5:[0-9a-f]+|absent).*/\1/')
  echo "the id before (the sign-in page's) and after: different $([ "$b" != "$a" ] && [ "$b" != absent ] && [ "$a" != absent ] && echo yes || echo no)"
  $CH -b $J -c $J -o $H/run/form/w http://127.0.0.1:$PC/copy16/whoami; local sm; sm=$($G -oE 'session-md5=[0-9a-f]+' $H/run/form/w | cut -d= -f2)
  echo "whoami (the server's end): $(cat $H/run/form/w)"
  echo "the client's cookie md5 = the server's md5 of its session id: $([ "md5:$(echo $sm | cut -c1-12)" = "$a" ] && echo yes || echo no)"
  $CH -c $H/run/form/secrets/j2 -o $H/run/form/secrets/p2 http://127.0.0.1:$PC/login; local tok; tok=$(csrf_from $H/run/form/secrets/p2)
  pwform $H/run/default/secrets/tiffinbox/users/asha Asha "$tok"
  $CH -b $H/run/form/secrets/j2 -o /dev/null -D $H/run/form/h2 --data-binary @$H/run/form/secrets/form http://127.0.0.1:$PC/login; rm -f $H/run/form/secrets/form
  echo "the sign-in POST's Set-Cookie (attributes): $($G -i '^set-cookie' $H/run/form/h2 | tr -d '\r' | sed -E 's/=[^;]+/=<value>/' | paste -sd' ' -)"
  termstop default $PC; }

# ---- fixation: the attack on the copy, then each defence put back ALONE (one flag from the attack's), the victim keeping her own jar ----
FWDBG=--logging.level.org.springframework.security.web=DEBUG
F_URL=--server.servlet.session.tracking-modes=url; F_NONE=--copy16.fixation=none; F_RW=--copy16.url-rewriting=true; F_SEMI=--copy16.allow-semicolon=true
scenario() { local label=$1; shift; local R=$H/run/$label; gwait "$label" > /dev/null
  echo; echo "=== $label · flags: $*"
  tb $label $PC "$XC" $FWDBG "$@"; mkdir -p $H/run/form/secrets; local VJ=$R/secrets/victim.jar AJ=$R/secrets/attacker.jar VC=$R/secrets/control.jar; local L=$R/jvm.log
  # 1 the attacker asks a protected page with no cookie: where does the server write an id?
  $CH -c $AJ -D $R/h1 -o /dev/null $BC/dashboard
  local att src; att=$(idin $R/h1); src="the redirect's Location"
  if [ -z "$att" ]; then att=$(awk '$6=="JSESSIONID"{print $7}' $AJ | tail -1); src="no id in the Location; his own cookie's id, planted into the address by hand"; fi
  if [ -z "$att" ]; then att=$(openssl rand -hex 16 | tr a-f A-F); src="no id written anywhere (not in the Location, no cookie); a made-up id planted"; fi
  remember "$att"
  echo "1 attacker GET /dashboard, no cookie: $(st $R/h1) → $(locn $R/h1) · Set-Cookie lines $($G -ci '^set-cookie' $R/h1) · his id: $src (md5:$(m5 $att))"
  # 2 the victim, with her own jar, opens the planted link
  $CH -c $VJ -b $VJ -D $R/h2 -o $R/secrets/p2 "$BC/login;jsessionid=$att"; local s2; s2=$(st $R/h2)
  echo "2 victim (her own jar) GET /login;jsessionid=<his>: $s2$( [ "$s2" != 200 ] && echo " · body bytes $(wc -c < $R/secrets/p2 | tr -d ' ')")"
  local nid=""
  if [ "$s2" = 200 ]; then
    pwform $R/secrets/tiffinbox/users/asha Asha "$(csrf_from $R/secrets/p2)"
    $CH -c $VJ -b $VJ -D $R/h3 -o /dev/null --data-binary @$H/run/form/secrets/form "$BC/login;jsessionid=$att"; rm -f $H/run/form/secrets/form
    nid=$(idin $R/h3); remember "$nid"
    echo "3 victim POST /login;jsessionid=<his> as Asha: $(st $R/h3) → $(locn $R/h3) · the id in her Location: $([ -z "$nid" ] && echo none || { [ "$nid" = "$att" ] && echo "the attacker's" || echo "a NEW one"; })"
    echo "4 her own whoami (her jar$( [ -n "$nid" ] && echo ", on the id her Location gave her")): $(who $VJ $PC $nid)"
  else
    echo "3 victim POST: not sent (the planted link itself was refused)"
  fi
  # 5 the attacker uses his id: in the address, then as a cookie
  echo "5 attacker GET /copy16/whoami;jsessionid=<his>: $(who $R/secrets/none.jar $PC $att) · as a cookie (Cookie: JSESSIONID=<his>): $( $CH -H "Cookie: JSESSIONID=$att" -D $R/h5 -o $R/secrets/p5 $BC/copy16/whoami; echo "$(st $R/h5)$( l=$(locn $R/h5); [ -n "$l" ] && echo " → $l")$($G -oE 'principal=[A-Za-z]+' $R/secrets/p5 | head -1 | sed 's/^/ /')")"
  # the positive control: her plain sign-in, no planted id, a fresh jar
  local co; co=$(login $label Asha $VC $PC); local cid; cid=$(echo "$co" | $G -oE ';jsessionid=<session>' | head -1)
  local lid; lid=$($G -i '^location:' $H/run/form/h | $G -oE ';jsessionid=[0-9A-F]+' | head -1 | cut -d= -f2); remember "$lid"
  echo "control: her plain sign-in (no planted id, a fresh jar): $(echo "$co" | sed 's/ · JSESSIONID.*//') · her whoami: $(who $VC $PC $lid)"
  sleep 0.3
  echo "the firewall's reject lines in this JVM's log: $($G -cE 'RequestRejectedException' $L)$( w=$($G -hoE 'RequestRejectedException: .{0,140}' $L | head -1); [ -n "$w" ] && echo " · its own words: $w")"
  echo "the access log: request lines carrying ;jsessionid= $($G -c ';jsessionid=' $R/access.log 2>/dev/null)$( x=$($G -m1 -oE '"[A-Z]+ [^"]*;jsessionid=[^"]*" [0-9]{3}' $R/access.log 2>/dev/null); [ -n "$x" ] && echo " · first: $x")"
  termstop $label $PC; }
capture_fixation() {
  echo "FIXATION — the labelled copy: the attack (four relaxings, each the copy's), then each defence put back ALONE; curl plays both people"
  echo "the attack's flags: $F_URL $F_NONE $F_RW $F_SEMI (+ $FWDBG on every scenario, a log level)"
  scenario attack $F_URL $F_NONE $F_RW $F_SEMI
  scenario D1-firewall $F_URL $F_NONE $F_RW
  scenario D2-encodeurl $F_URL $F_NONE $F_SEMI
  scenario D3-changeid $F_URL $F_RW $F_SEMI
  scenario D4-cookieonly $F_NONE $F_RW $F_SEMI
  echo; local s; for s in D1-firewall D2-encodeurl D3-changeid D4-cookieonly; do
    echo "$s: flags differing from the attack's: $(diff <(sed 's/^[^>]*> //' $H/run/attack/cmd | tr ' ' '\n' | $G -- '^--' | sort) <(sed 's/^[^>]*> //' $H/run/$s/cmd | tr ' ' '\n' | $G -- '^--' | sort) | $G -E '^[<>]' | sed -E 's/^< /removed /; s/^> /added /' | paste -sd' ' -)"; done; }

# ---- concurrency: maximumSessions(1) on the copy (Spring Security's in-JVM registry) ----------------------------------------------
crun() { local label=$1 live=$2; shift 2; local R=$H/run/$label; gwait "$label" > /dev/null
  echo; echo "=== $label · flags: $*"; tb $label $PC "$XC" "$@"; mkdir -p $H/run/form/secrets
  local A=$R/secrets/A B=$R/secrets/B C=$R/secrets/C E=$R/secrets/E
  echo "A: Asha signs in: $(login $label Asha $A $PC | sed 's/ · JSESSIONID.*//') · A whoami: $(who $A $PC)"
  echo "B: Asha signs in again: $(login $label Asha $B $PC | sed 's/ · JSESSIONID.*//') · B whoami: $(who $B $PC)"
  echo "A whoami: $(who $A $PC)"
  echo "A again: $(who $A $PC)"
  echo "C: Ravi signs in: $(login $label Ravi $C $PC | sed 's/ · JSESSIONID.*//') · C whoami: $(who $C $PC)"
  if [ "$live" = A ]; then echo "A (the live session) logs out: $(logout $A $PC)"; else echo "B (the live session) logs out: $(logout $B $PC)"; fi
  echo "E: Asha signs in after that logout: $(login $label Asha $E $PC | sed 's/ · JSESSIONID.*//') · E whoami: $(who $E $PC)"
  termstop $label $PC; }
capture_concurrency() {
  echo "CONCURRENCY — the labelled copy with maximumSessions(1); the registry: Spring Security's in-JVM default (sessionRegistry( in copy/: $(cat copy/*.java | $G -c 'sessionRegistry(') · SpringSessionBackedSessionRegistry in copy/: $(cat copy/*.java | $G -c 'SpringSessionBackedSessionRegistry'))"
  crun C1-publisher B --copy16.max-sessions=1 --copy16.publisher=true
  crun C2-no-publisher B --copy16.max-sessions=1
  crun C3-prevents-publisher A --copy16.max-sessions=1 --copy16.prevents-login=true --copy16.publisher=true
  crun C4-prevents-no-publisher A --copy16.max-sessions=1 --copy16.prevents-login=true
  local R=$H/run/C5; gwait C5 > /dev/null; echo; echo "=== C5-remember-me · flags: --copy16.max-sessions=1 --copy16.publisher=true"
  tb C5 $PC "$XC" --copy16.max-sessions=1 --copy16.publisher=true; local A=$R/secrets/A B=$R/secrets/B
  echo "A: Asha signs in with remember-me=on: $(RM=1 login C5 Asha $A $PC | sed 's/ · JSESSIONID.*//') · A's remember-me cookie: $(ck $A remember-me | sed -E 's/md5:[0-9a-f]+/present/') · A whoami: $(who $A $PC)"
  echo "B: Asha signs in again: $(login C5 Asha $B $PC | sed 's/ · JSESSIONID.*//')"
  echo "A whoami: $(who $A $PC) · A's remember-me cookie after: $(ck $A remember-me | sed -E 's/md5:[0-9a-f]+/present/')"
  echo "A again: $(who $A $PC)"
  echo "B whoami: $(who $B $PC)"
  termstop C5 $PC; }

# ---- basic: the costs of maximumSessions(1) — a Basic client gets a session and evicts the browser; the cookie outranks the header -----
brun() { local label=$1; shift; local R=$H/run/$label; gwait "$label" > /dev/null
  local fl="$*"; [ -z "$fl" ] && fl="none (every copy16 switch off = the anchor chain)"
  echo; echo "=== $label · flags: $fl"; tb $label $PC "$XC" "$@"; mkdir -p $H/run/form/secrets
  local J=$R/secrets/jar F=$R/secrets/F PW=$R/secrets/tiffinbox/users/asha WR=$R/secrets/wrong; (umask 077; openssl rand -hex 16 > $WR)
  echo "1 Basic GET /revenue, Asha's password, a cookie jar: $(basic Asha $PW $J $BC/revenue) · the jar's JSESSIONID: $(ck $J JSESSIONID | sed -E 's/md5:[0-9a-f]+/present/')"
  echo "2 the same request, a WRONG password, the same jar: $(basic Asha $WR $J $BC/revenue)"
  echo "3 the same request, a WRONG password, NO jar: $(basic Asha $WR - $BC/revenue)"
  echo "4 Ravi's name + a wrong password, the same jar: $(basic Ravi $WR $J $BC/revenue)"
  echo "eviction: Asha signs in by form (jar F): $(login $label Asha $F $PC | sed 's/ · JSESSIONID.*//') · F whoami: $(who $F $PC)"
  echo "  a Basic GET as Asha, no jar: $(basic Asha $PW - $BC/revenue) · then F whoami: $(who $F $PC) · F again: $(who $F $PC)"
  termstop $label $PC; }
capture_basic() {
  echo "BASIC — HTTP Basic on the copy, every switch off vs maximumSessions(1) with the publisher (the refused anchor edit's two lines)"
  brun B0-anchor-chain
  brun B1-max-sessions --copy16.max-sessions=1 --copy16.publisher=true; }

# ---- refused: ⚑S3-2's anchor edit on a scratch copy of after/ — "19 of 125" derived by a command (RED #267) ----------------------
capture_refused() {
  echo "REFUSED — ⚑S3-2's anchor edit (refused-edit/: maximumSessions(1) + HttpSessionEventPublisher, + ConcurrentSessionsTest), on a scratch copy of after/ under .harness/"
  local dl=$(diff after/$SECF/TiffinBoxSecurity.java refused-edit/TiffinBoxSecurity.java | $G '^>')
  echo "the config's lines (diff vs the anchor's TiffinBoxSecurity.java): $(printf '%s\n' "$dl" | $G -c .) added · code lines (not blank, not a comment): $(printf '%s\n' "$dl" | sed 's/^> *//' | $G -vE '^(//|/\*\*|\*|$)' | $G -c .) · ConcurrentSessionsTest.java $(wc -l < refused-edit/ConcurrentSessionsTest.java | tr -d ' ') lines (the test, apart)"
  rm -rf "$H/trees/refused"; cp -R after/ "$H/trees/refused"; rm -rf "$H"/trees/refused/target "$H"/trees/refused/*/target
  cp refused-edit/TiffinBoxSecurity.java "$H/trees/refused/$SECF/"; cp refused-edit/ConcurrentSessionsTest.java "$H/trees/refused/tiffinbox-web/src/test/java/com/tiffinbox/web/"
  local rc; gwait "the refused edit's suite" > /dev/null; mb refused "$H/refused.log" clean test; rc=$?
  echo "the refused edit (mvn -o clean test): exit $rc · Downloading $($G -c 'Downloading from' "$H/refused.log") · tests per module: $(tests "$H/refused.log")"
  local red; red=$($G -E '^\[ERROR\]   [A-Za-z]+(Test|IT)\.[A-Za-z]+' "$H/refused.log" | sed 's/^\[ERROR\]   //' | cut -d: -f1 | sort -u)
  echo "red tests (named by the log): $(printf '%s\n' "$red" | $G -c .) · by class: $(printf '%s\n' "$red" | cut -d. -f1 | sort | uniq -c | awk '{printf "%s×%s ", $2, $1}')"
  echo "ConcurrentSessionsTest among them: $(printf '%s\n' "$red" | $G -c '^ConcurrentSessionsTest')"
  echo "control — the anchor's own suite in this run (the build capture's log): tests per module: $(tests "$H/build-anchor.log")"; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "EXERCISE — the line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "broken vs solution: $(diff exercise/Exercise16.java exercise/solution/Exercise16.java | $G -c '^[<>]') lines different · refused vs broken: $(diff exercise/Exercise16.java exercise/refused/Exercise16.java | $G -c '^[<>]') lines different"
    local sh v; for sh in bash "zsh -f"; do for v in exercise solution refused; do
      gwait "the exercise" > /dev/null
      echo "-- $sh exercise/check.sh <copy> 21558 <run> $v"; $sh exercise/check.sh "$XC" 21558 "$H/ex" $v 2>&1; echo "   exit $?"; rm -rf "$H/ex"; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""; LASTP=0; LASTK=0
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask16.py out "$TOOLS" < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  local pids keys; pids=$(tail -n +$((LASTP+1)) "$H/run/pids-seen" | paste -sd, -); LASTP=$(wc -l < "$H/run/pids-seen" | tr -d ' ')
  keys=$(tail -n +$((LASTK+1)) "$H/run/keys-seen" | head -1); LASTK=$(wc -l < "$H/run/keys-seen" | tr -d ' ')
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · ${BASH_VERSION:-?} · JVM PIDs ${pids:-none} · sha256 prefix of this capture's first remember-me key: ${keys:-none}"
    "$PYV" -I -B harness/mask16.py run "$TOOLS" < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  python3 -I -B harness/chk16.py check "$n" "$H/out/$n.m" || die "chk16 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XC" ] || die "run ./receipts.sh first (it builds .harness/x/copy)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "${C16_REUSE:-}" = 1 ] && [ -d "$XC" ] && [ -f $H/out/build-raw.txt ]; then echo "(trial only: C16_REUSE=1, the last build reused - never a run of record)"; else
  capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; fi; cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt
{ capture_chain; capture_chain_with; } > $H/out/chain-raw.txt 2>&1 || { cat $H/out/chain-raw.txt; die "chain"; }; pub chain $H/out/chain-raw.txt
capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
capture_fixation > $H/out/fixation-raw.txt 2>&1 || { cat $H/out/fixation-raw.txt; die "fixation"; }; pub fixation $H/out/fixation-raw.txt
capture_concurrency > $H/out/concurrency-raw.txt 2>&1 || { cat $H/out/concurrency-raw.txt; die "concurrency"; }; pub concurrency $H/out/concurrency-raw.txt
capture_basic > $H/out/basic-raw.txt 2>&1 || { cat $H/out/basic-raw.txt; die "basic"; }; pub basic $H/out/basic-raw.txt
capture_refused > $H/out/refused-raw.txt 2>&1 || { cat $H/out/refused-raw.txt; die "refused"; }; pub refused $H/out/refused-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "NUMBERS — every number the script may say, derived from this run's captures by harness/chk16.py numbers (never typed)"
  python3 -I -B harness/chk16.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk16's checks, each run on a planted copy of its capture (each must turn red):"; python3 -I -B harness/chk16.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk16.py plantself $H/out/plants.m || die "the plants check's own plant passed"
# the secrets scan over the unit's files and every capture about to be published, with this run's values still on disk (S10.6 / S10.78)
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -path ./.m2-demo -prune -o -name target -prune -o -path ./harness/scan16.py -prune -o -name '.r-*' -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$H/out/$n.m" >> $SCANLIST; echo "$H/out/$n.run" >> $SCANLIST; done
"$PYV" -I -B harness/scan16.py "$BUILDERS/secrets10v4.py" "$TOOLS" "$H/run" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
cat $H/scan.txt; [ $src = 0 ] || die "the secrets scan refused (or a plant did not hit)"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "anchor-tree $(git -C "$GITD" rev-parse HEAD:c10-tiffinbox)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
