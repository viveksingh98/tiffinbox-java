#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 22 "OAuth2 Client: Log In With Google" — the receipts. ANCHOR CHANGE (⚑S4-3): TiffinBox's own
# account link (TiffinBoxOAuth2Users: the provider's user -> the app_user row named by preferred_username, case ignored, its authority added),
# client-name in application-oauth2.yaml, AppUserRepository.findByUsernameIgnoreCase, and OAuth2AccountLinkTest. before/ = U21's after,
# after/ = c10-tiffinbox byte for byte. What runs: after/ built OFFLINE (Maven -o from a seed clone, C21_M2), its jar on 21610 (the default run;
# then the profile "oauth2" against Keycloak 26.8.2 BY DIGEST — already on this Mac, --pull never, 127.0.0.1:21612 only, container c10s4-u22-kc,
# rm -fv at the end), and curl in front of both: curl plays the browser (S10.89 — say "curl", never "the browser"; Chrome is UNMEASURED here).
# Google is configuration only: its preset is READ off the pin's jar (harness/Presets22.java, a dead SOCKS proxy, no request); never called.
#   ./receipts.sh            every capture, each checked by harness/chk22.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
# Ports: 21610 TiffinBox · 21612 Keycloak · 21619 never bound (the plain registration's text endpoints). The exercise's check runs the unit's
# test with no port (MockMvc). The anchor's ITs (21890-21895) are verify's, never this script's.
# Run values (Keycloak's admin, Asha's and Kiran's passwords, the client secret, TiffinBox's generated secrets, every code, state, nonce and
# session id): 600 files in a fresh 700 folder under $TMPDIR, never printed, deleted at exit — captures carry names, statuses, lengths, md5
# prefixes. S4-a v2 (harness/scan22.py, plants first, this run's values as substrings too) over every unit file and capture before anything is
# published. Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask22.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C22_RUN:-0}
GITD=${C22_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
M2=${C22_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C22_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
KCUP=0; PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" rm -fv c10s4-u22-kc > /dev/null 2>&1; KCUP=0; }
  rm -rf "$H/run" "$H/build" "$H/bw" "$H/be" "$H/ex" "$H/presets" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (JVMs, container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib22.sh || die "harness/lib22.sh"
SEC=$(mktemp -d -t c10u22s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit22 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own ports apart) ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4-u22-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&$1!=21612&&$1!=21610' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run" "$H/out" "$H/build" "$H/bw" "$H/be" "$H/ex" "$H/presets"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"
JAR=$U/$H/build/tiffinbox-web/target/tiffinbox-web-1.0.0.jar

capture_build() { local rc
  echo "BUILD — after/ (= c10-tiffinbox) built offline from the seed clone, tests skipped (mvn verify WITH the ITs x3 is the lane's, README)"
  cp -c -R after "${H:?}/build" && rm -rf "${H:?}/build"/*/target
  (cd "$H/build" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build.log" 2>&1); rc=$?
  echo "mvn -o package (after/): exit $rc · Downloading from: $($G -c 'Downloading from' "$H/run/build.log") · the jar: $([ -f "$JAR" ] && echo present || echo ABSENT)"
  diff -ruN -x target before after > "$H/run/edit.diff"
  echo "before -> after (diff -ruN): files $($G -c '^+++ ' "$H/run/edit.diff") · added lines starting with a non-'+' character (^+[^+], blank lines excluded): $($G -cE '^\+[^+]' "$H/run/edit.diff") · added lines in all (^+ minus the +++ headers): $(( $($G -c '^+' "$H/run/edit.diff") - $($G -c '^+++ ' "$H/run/edit.diff") )) · removed lines (^-[^-]): $($G -cE '^-[^-]' "$H/run/edit.diff")"
  echo "the files: $($G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "before/ = c10-unit21/after byte for byte (diff -r, target excluded): $(diff -r -x target before ../c10-unit21/after > /dev/null 2>&1 && echo yes || echo no)"
  echo "ProbeS4 / DRAFT in after/: $($G -rlE 'ProbeS4|DRAFT' after --include='*.java' --include='*.yaml' --include='*.xml' | wc -l | tr -d ' ') files"
  # the two variant jars the WRONG capture runs (the planted edits are printed; neither tree is ever committed)
  cp -c -R after "${H:?}/bw" && rm -rf "${H:?}/bw"/*/target
  cp -c -R after "${H:?}/be" && rm -rf "${H:?}/be"/*/target
  "$PYV" -I - "$H/bw/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java" "$H/be/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxOAuth2Users.java" <<'PY'
import sys
f=sys.argv[1]; t=open(f).read(); old='.requestMatchers("/revenue", "/kitchen", "/dashboard").hasAuthority("OWNER")'; n=t.count(old)
open(f,"w").write(t.replace(old,'.requestMatchers("/revenue", "/kitchen").hasAuthority("OWNER").requestMatchers("/dashboard").hasAnyAuthority("OWNER", "OIDC_USER")'))
print('variant W (the wrong solution): /dashboard hasAnyAuthority("OWNER", "OIDC_USER") - %d rule replaced' % n)
g=sys.argv[2]; t=open(g).read(); old="users.findByUsernameIgnoreCase(name)"; n2=t.count(old)
open(g,"w").write(t.replace(old,"users.findById(name)")); print("variant E (the name matched exactly): findById(name) - %d call replaced" % n2)
PY
  local v; for v in bw be; do (cd "$H/$v" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build-$v.log" 2>&1; echo $? > "$U/$H/run/build-$v.rc") & done; wait
  for v in bw be; do echo "mvn -o package ($v): exit $(cat "$H/run/build-$v.rc") · Downloading from: $($G -c 'Downloading from' "$H/run/build-$v.log")"; done; }
capture_default() { local o
  echo "DEFAULT — after/'s jar, no profile, no registration (S10.2 / S10.100): the client starter and TiffinBoxOAuth2Users are on the class path"
  tb d22 "$JAR" || die "d22"
  chain d22
  o=$($CH -o /dev/null -D - -w 'STATUS %{http_code}' $T/oauth2/authorization/keycloak); echo "GET /oauth2/authorization/keycloak: $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  $CH -o "$H/run/login0.html" $T/login; echo "/login page: oauth2 links=$($G -c '/oauth2/authorization/' "$H/run/login0.html") forms=$($G -c '<form' "$H/run/login0.html")"
  echo "log lines naming OAuth2 / ClientRegistration: $($G -ciE 'oauth2|ClientRegistration' "$H/run/d22/jvm.log")"
  tbstop d22; echo "d22 stopped"; }
capture_presets() { local CP="" j
  echo "PRESETS — Spring Security 7.1.3's CommonOAuth2Provider read off the pin's jars (harness/Presets22.java; Google, GitHub, Facebook, X, Okta as TEXT)"
  for j in org/springframework/security/spring-security-config/7.1.3/spring-security-config-7.1.3.jar org/springframework/security/spring-security-oauth2-client/7.1.3/spring-security-oauth2-client-7.1.3.jar org/springframework/security/spring-security-oauth2-core/7.1.3/spring-security-oauth2-core-7.1.3.jar org/springframework/spring-core/7.0.11/spring-core-7.0.11.jar org/springframework/security/spring-security-core/7.1.3/spring-security-core-7.1.3.jar commons-logging/commons-logging/1.2/commons-logging-1.2.jar; do
    [ -f "$M2/$j" ] || die "missing $j in the seed clone"; CP="$CP:$M2/$j"; echo "  jar: $(basename "$j")"; done
  rm -rf "${H:?}/presets"; mkdir -p "$H/presets"
  $JAVA_HOME/bin/javac -d "$H/presets" -cp "${CP#:}" harness/Presets22.java || die "javac Presets22"
  echo "the reader runs with a dead SOCKS proxy (127.0.0.1:9) and no proxy exemption: any connection it opened would fail"
  (cd "$H/presets" && env -i PATH=/usr/bin:/bin $JAVA_HOME/bin/java -DsocksProxyHost=127.0.0.1 -DsocksProxyPort=9 -Djava.net.useSystemProxies=false -cp ".$CP" Presets22 > out.txt 2> err.txt); echo "reader: exit $? · stderr lines $(wc -l < "$H/presets/err.txt" | tr -d ' ')"
  cat "$H/presets/out.txt"; }
signin() {  # signin JARFILE USER LABEL — a fresh cookie jar: anonymous /dashboard, "Sign in with", Keycloak's form, the callback; the dashboard and a customer page after
  local J=$1 who=$2 lbl=$3 o L CB f=$H/run/page-$4
  o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' $T/dashboard)
  o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' $T/oauth2/authorization/keycloak); L=$(echo "$o" | hdr location)
  $CH -c $J -b $J -o "$f-kc.html" "$L"
  CB=$(kclogin $J "$f-kc.html" "$who"); [ "$CB" = NOFORM ] && { echo "$lbl: no Keycloak form"; return; }
  (umask 077; printf '%s' "$L" > "$SEC/auth-$4.loc"; printf '%s' "$CB" > "$SEC/cb-$4.loc")   # run values: the scan refuses them in every file
  o=$($CH -c $J -b $J -o /dev/null -D - -w 'STATUS %{http_code}' "$CB")
  local cbs dash cust; cbs="$(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  dash=$($CH -b $J -o "$f-dash.html" -w 'STATUS %{http_code}' $T/dashboard); cust=$($CH -b $J -o /dev/null -w 'STATUS %{http_code}' $T/customers/new)
  echo "$lbl: callback $cbs · GET /dashboard (OWNER): $dash · GET /customers/new (any signed-in user): $cust"; }
capture_signin() { local J=$SEC/jar i; mkdir -p "$J"; chmod 700 "$J"
  echo "SIGNIN — the profile oauth2 against the run's Keycloak (issuer on the command line, the client secret only in the config tree); curl in front"
  CLIENTSECRET=1 tb o22 "$JAR" --spring.profiles.active=oauth2 --spring.security.oauth2.client.provider.keycloak.issuer-uri=$K/realms/tiffinbox || die "o22"
  chain o22
  $CH -c $J/b0 -b $J/b0 -o "$H/run/login1.html" $T/login
  echo "/login page: oauth2 links=$($G -o 'href="/oauth2/authorization/[^"]*"' "$H/run/login1.html" | tr '\n' ' ')forms=$($G -c '<form' "$H/run/login1.html") link-text=$($G -o '/oauth2/authorization/keycloak">[^<]*' "$H/run/login1.html" | sed 's/.*">//')"
  for i in 1 2 3; do signin $J/a$i asha "sign-in $i as Keycloak's asha (created as Asha, stored as asha; TiffinBox's row Asha OWNER)" a$i; done
  signin $J/k1 kiran "sign-in as Keycloak's kiran (no TiffinBox row)" k1
  echo "the dashboard page Asha got (sign-in 3): title=$($G -o '<title>[^<]*' "$H/run/page-a3-dash.html" | sed 's/<title>//')"
  echo "Keycloak's own event list (type, client; oldest first): $(kcevents)"
  tbstop o22; echo "o22 stopped"; }
capture_wrong() { local J=$SEC/jarw; mkdir -p "$J"; chmod 700 "$J"
  echo "WRONG — the same profile and Keycloak, two variant jars built in BUILD (never committed)"
  CLIENTSECRET=1 tb w22 "$U/$H/bw/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --spring.profiles.active=oauth2 --spring.security.oauth2.client.provider.keycloak.issuer-uri=$K/realms/tiffinbox || die "w22"
  echo "variant W - the wrong solution hasAnyAuthority(\"OWNER\", \"OIDC_USER\") on /dashboard:"
  signin $J/k kiran "  Keycloak's kiran (no TiffinBox row)" wk
  tbstop w22
  CLIENTSECRET=1 tb e22 "$U/$H/be/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --spring.profiles.active=oauth2 --spring.security.oauth2.client.provider.keycloak.issuer-uri=$K/realms/tiffinbox || die "e22"
  echo "variant E - the name matched exactly (findById):"
  signin $J/a asha "  Keycloak's asha (TiffinBox's row Asha OWNER)" ea
  tbstop e22; echo "variants stopped"; }
capture_exercise() { local sh v lbl
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's file(s) in a copy of after/, OAuth2AccountLinkTest run offline; PASS only when its three methods pass), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"
  for sh in bash zsh; do
    for v in broken solution refused; do
      case $v in broken) set -- "$U/exercise/TiffinBoxOAuth2Users.java";; solution) set -- "$U/exercise/solution/TiffinBoxOAuth2Users.java";; refused) set -- "$U/exercise/TiffinBoxOAuth2Users.java" "$U/exercise/refused/TiffinBoxSecurity.java";; esac
      if [ $sh = bash ]; then (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/bash exercise/check.sh "$@" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") &
      else (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/zsh -f exercise/check.sh "$@" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") & fi
    done; wait
  done
  for sh in bash zsh; do for v in broken solution refused; do
    case $v in broken) lbl="exercise/TiffinBoxOAuth2Users.java";; solution) lbl="exercise/solution/TiffinBoxOAuth2Users.java";; refused) lbl="exercise/TiffinBoxOAuth2Users.java + exercise/refused/TiffinBoxSecurity.java — hasAnyAuthority(\"OWNER\",\"OIDC_USER\")";; esac
    echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($lbl): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"; done; done; }
capture_sweep() { echo "SWEEP — the JVMs stopped, the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21600-21699: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21600&&$1<=21699' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit22/after 2>/dev/null)
  echo "HEAD:c10-tiffinbox = HEAD:c10-unit22/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo "no (not committed yet)")"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask22.py out < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP · TiffinBox on $TP"
    "$PYV" -I -B harness/mask22.py run < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk22.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; die "chk22 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
capture_presets > $H/out/presets-raw.txt 2>&1 || { cat $H/out/presets-raw.txt; die "presets"; }; pub presets $H/out/presets-raw.txt
gwait "the default run" > /dev/null; capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
gwait "Keycloak" > /dev/null; KCUP=1; kcstart > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_signin > $H/out/signin-raw.txt 2>&1 || { cat $H/out/signin-raw.txt; die "signin"; }; pub signin $H/out/signin-raw.txt
capture_wrong > $H/out/wrong-raw.txt 2>&1 || { cat $H/out/wrong-raw.txt; die "wrong"; }; pub wrong $H/out/wrong-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
{ echo "NUMBERS — every number the script may say, read off this run's masked captures by harness/chk22.py numbers (never typed)"
  "$PYV" -I -B harness/chk22.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk22's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk22.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
# after/: the edit set's files (the new content this unit commits; read off the build capture's diff) - c10-unit21's scan-list rule.
$G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed "s#^#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan22.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 scan refused (or a plant did not hit)"
cleanup
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed "s#$U#<unit>#g" $H/scan.txt > .r-scan.txt
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
cp $H/out/md5s.txt $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the JVMs stopped, the container removed"
