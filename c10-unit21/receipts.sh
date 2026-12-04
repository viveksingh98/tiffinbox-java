#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
# Course 10 (Spring Security — complete), unit 21 "Authorization Code + PKCE, Step by Step" — the receipts. ANCHOR CHANGE (⚑S4-2): the OAuth2
# client starter in tiffinbox-web/pom.xml, oauth2Login() only where a ClientRegistrationRepository exists, the profile "oauth2"
# (application-oauth2.yaml), and three tests (OAuth2LoginTest, NoOAuth2ClientByDefaultTest, OAuth2ProfileYamlTest). before/ = U19's after,
# after/ = c10-tiffinbox byte for byte. What runs: after/ built OFFLINE (Maven -o from a seed clone, C21_M2), its jar on 21600 (the default run;
# then the profile "oauth2" against Keycloak 26.8.2 BY DIGEST — already on this Mac, --pull never, 127.0.0.1:21602 only, container c10s4-u21-kc,
# rm -fv at the end), and curl in front of both: curl plays the browser (S10.89 — say "curl", never "the browser"; Chrome is UNMEASURED here).
#   ./receipts.sh            every capture, each checked by harness/chk21.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
# Ports: 21600 TiffinBox · 21602 Keycloak · 21607 sealed Chrome's DevTools (loopback) · 21609 never bound · 21699 / 21698 the walk's callback / unregistered target (never bound). The
# exercise's check runs the unit's tests on random ports. The anchor's ITs (21890-21895) are verify's, never this script's.
# Run values (Keycloak's admin and Asha's passwords, the client secret, TiffinBox's generated secrets, every code, verifier, state, nonce, token
# and session id): 600 files in a fresh 700 folder under $TMPDIR, never printed, deleted at exit — captures carry names, statuses, lengths, md5
# prefixes. S4-a v2 (harness/scan21.py, plants first, this run's values as substrings too) over every unit file and capture before anything is
# published. Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask21.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C21_RUN:-0}
GITD=${C21_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
M2=${C21_M2:-}; [ -n "$M2" ] && [ -d "$M2" ] || { echo "*** C21_M2 must name a cp -c clone of m2-seed-c10-s4 (offline builds)" >&2; exit 1; }
KCUP=0; PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; PIDS=""
  [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" rm -fv c10s4-u21-kc > /dev/null 2>&1; KCUP=0; }
  rm -rf "$H/run" "$H/build" "$H/ex" "$H/chrome" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (JVMs, container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib21.sh || die "harness/lib21.sh"
SEC=$(mktemp -d -t c10u21s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit21 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own ports apart) ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4-u21-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&$1!=21602&&$1!=21600' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run" "$H/out" "$H/build" "$H/ex"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"
JAR=$U/$H/build/tiffinbox-web/target/tiffinbox-web-1.0.0.jar

capture_build() { local rc
  echo "BUILD — after/ (= c10-tiffinbox) built offline from the seed clone, tests skipped (mvn verify WITH the ITs x3 is the lane's, README)"
  cp -c -R after "$H/build" && rm -rf "$H/build"/*/target
  (cd "$H/build" && mvn -o -B -q -Dmaven.repo.local="$M2" -DskipTests package > "$U/$H/run/build.log" 2>&1); rc=$?
  echo "mvn -o package (after/): exit $rc · Downloading from: $($G -c 'Downloading from' "$H/run/build.log") · the jar: $([ -f "$JAR" ] && echo present || echo ABSENT)"
  diff -ruN -x target before after > "$H/run/edit.diff"
  echo "before -> after (diff -ruN): files $($G -c '^+++ ' "$H/run/edit.diff") · added lines starting with a non-'+' character (^+[^+], blank lines excluded): $($G -cE '^\+[^+]' "$H/run/edit.diff") · added lines in all (^+ minus the +++ headers): $(( $($G -c '^+' "$H/run/edit.diff") - $($G -c '^+++ ' "$H/run/edit.diff") )) · removed lines (^-[^-]): $($G -cE '^-[^-]' "$H/run/edit.diff")"
  echo "the files: $($G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed 's#^after/##' | paste -sd' ' -)"
  echo "after/ = c10-tiffinbox byte for byte (diff -r, target excluded): $(diff -r -x target after ../c10-tiffinbox > /dev/null 2>&1 && echo yes || echo no)"
  echo "ProbeS4 / DRAFT in after/: $($G -rlE 'ProbeS4|DRAFT' after --include='*.java' --include='*.yaml' --include='*.xml' | wc -l | tr -d ' ') files"; }
capture_default() { local o
  echo "DEFAULT — after/'s jar, no profile, no registration (S10.2 / S10.100): the starter is on the class path"
  tb d21 "$JAR" || die "d21"
  chain d21
  o=$($CH -o /dev/null -D - -w 'STATUS %{http_code}' $T/oauth2/authorization/keycloak); echo "GET /oauth2/authorization/keycloak: $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  $CH -o "$H/run/login0.html" $T/login; echo "/login page: oauth2 links=$($G -c '/oauth2/authorization/' "$H/run/login0.html") forms=$($G -c '<form' "$H/run/login0.html")"
  echo "log lines naming OAuth2 / ClientRegistration: $($G -ciE 'oauth2|ClientRegistration' "$H/run/d21/jvm.log")"
  tbstop d21; echo "d21 stopped"; }
capture_signin() { local J=$SEC/jar o L CB CB3 CB3T E b a; mkdir -p "$J"; chmod 700 "$J"
  echo "SIGNIN — the profile oauth2 against the run's Keycloak (issuer on the command line, the client secret only in the config tree); curl in front"
  CLIENTSECRET=1 tb o21 "$JAR" --spring.profiles.active=oauth2 --spring.security.oauth2.client.provider.keycloak.issuer-uri=$K/realms/tiffinbox \
     --logging.level.org.springframework.web.client=DEBUG --logging.level.org.springframework.security.oauth2.client.web=TRACE || die "o21"
  chain o21
  $CH -c $J/b1 -b $J/b1 -o "$H/run/login1.html" $T/login
  echo "/login page: oauth2 links=$($G -o 'href="/oauth2/authorization/[^"]*"' "$H/run/login1.html" | tr '\n' ' ')forms=$($G -c '<form' "$H/run/login1.html") link-text=$($G -o '/oauth2/authorization/keycloak">[^<]*' "$H/run/login1.html" | sed 's/.*">//')"
  o=$($CH -c $J/b1 -b $J/b1 -o /dev/null -D - -w 'STATUS %{http_code}' $T/customers/new); echo "anonymous GET /customers/new: $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  o=$($CH -c $J/b1 -b $J/b1 -o /dev/null -D - -w 'STATUS %{http_code}' $T/dashboard); echo "anonymous GET /dashboard: $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  b=$(ck $J/b1 JSESSIONID)
  o=$($CH -c $J/b1 -b $J/b1 -o /dev/null -D - -w 'STATUS %{http_code}' $T/oauth2/authorization/keycloak); L=$(echo "$o" | hdr location)
  echo "GET /oauth2/authorization/keycloak: $(echo "$o" | st) -> $(shape "$L")"
  o=$($CH -c $J/b1 -b $J/b1 -o "$H/run/kc1.html" -D - -w 'STATUS %{http_code}' "$L"); echo "Keycloak's authorize: $(echo "$o" | st) title=$($G -o '<title>[^<]*' "$H/run/kc1.html" | sed 's/<title>//') password form=$($G -c kc-form-login "$H/run/kc1.html")"
  CB=$(kclogin $J/b1 "$H/run/kc1.html"); printf '%s' "$CB" > "$SEC/cb1.loc"; echo "credentials POST -> $(shape "$CB")"
  o=$($CH -c $J/b1 -b $J/b1 -o /dev/null -D - -w 'STATUS %{http_code}' "$CB"); a=$(ck $J/b1 JSESSIONID)
  echo "TiffinBox's callback: $(echo "$o" | st) Location: $(echo "$o" | hdr location) · JSESSIONID before=$b after=$a · changed: $([ "$b" != "$a" ] && [ "$a" != absent ] && echo yes || echo no)"
  o=$($CH -b $J/b1 -o /dev/null -w 'STATUS %{http_code}' $T/customers/new); echo "GET /customers/new (any signed-in user) signed in through Keycloak: $o"
  o=$($CH -b $J/b1 -o /dev/null -w 'STATUS %{http_code}' $T/dashboard); echo "GET /dashboard (OWNER) as Keycloak's asha: $o"
  echo "BACK CHANNEL, TiffinBox's side (org.springframework.web.client at DEBUG — method + path, counted; the log is never filed):"
  for x in "GET /realms/tiffinbox/.well-known/openid-configuration" "POST /realms/tiffinbox/protocol/openid-connect/token" "GET /realms/tiffinbox/protocol/openid-connect/userinfo" "GET /realms/tiffinbox/protocol/openid-connect/certs"; do
    echo "  HTTP ${x%% *} ${x#* }: $($G -c "HTTP ${x%% *} $K${x#* }" "$H/run/o21/jvm.log")"; done
  echo "REPLAY — the same callback URL sent again"
  $CH -c $J/b2 -b $J/b2 -o /dev/null $T/oauth2/authorization/keycloak
  o=$($CH -c $J/b2 -b $J/b2 -o /dev/null -D - -w 'STATUS %{http_code}' "$CB"); E=$(echo "$o" | hdr location); echo "replayed in a fresh client that started its own sign-in: $(echo "$o" | st) Location: $E"
  $CH -c $J/b2 -b $J/b2 -o "$H/run/err2.html" "$E"; echo "  the page it lands on says: $(alert "$H/run/err2.html")"
  o=$($CH -c $J/b1 -b $J/b1 -o /dev/null -D - -w 'STATUS %{http_code}' "$CB"); E=$(echo "$o" | hdr location); echo "replayed in the signed-in client: $(echo "$o" | st) Location: $E"
  $CH -c $J/b1 -b $J/b1 -o "$H/run/err1.html" "$E"; echo "  the page it lands on says: $(alert "$H/run/err1.html")"
  echo "STATE — a genuine sign-in at Keycloak, the callback's state changed by one character, then the same code with the genuine state"
  o=$($CH -c $J/b3 -b $J/b3 -o /dev/null -D - $T/oauth2/authorization/keycloak); L=$(echo "$o" | hdr location)
  $CH -c $J/b3 -b $J/b3 -o "$H/run/kc3.html" "$L"; CB3=$(kclogin $J/b3 "$H/run/kc3.html"); printf '%s' "$CB3" > "$SEC/cb3.loc"
  CB3T=$("$PYV" -I -c 'import sys,re; u=sys.argv[1]; m=re.search(r"state=([^&]+)",u); s=m.group(1); t=("A" if s[0]!="A" else "B")+s[1:]; print(u.replace("state="+s,"state="+t))' "$CB3")
  o=$($CH -c $J/b3 -b $J/b3 -o /dev/null -D - -w 'STATUS %{http_code}' "$CB3T"); E=$(echo "$o" | hdr location); echo "tampered state: $(echo "$o" | st) Location: $E"
  $CH -c $J/b3 -b $J/b3 -o "$H/run/err3.html" "$E"; echo "  the page it lands on says: $(alert "$H/run/err3.html")"
  o=$($CH -c $J/b3 -b $J/b3 -o /dev/null -D - -w 'STATUS %{http_code}' "$CB3"); echo "then the genuine state, the SAME code: $(echo "$o" | st) Location: $(echo "$o" | hdr location)"
  o=$($CH -b $J/b3 -o /dev/null -w 'STATUS %{http_code}' $T/customers/new); echo "GET /customers/new after it: $o"
  echo "the refusals' reasons in TiffinBox's log (TRACE on org.springframework.security.oauth2.client.web: 'Failed to process authentication request' lines $($G -c 'Failed to process authentication request' "$H/run/o21/jvm.log"); the exception's bracketed error code, counted): $($G -oE 'OAuth2AuthenticationException: \[[a-z_]+\]' "$H/run/o21/jvm.log" | $G -oE '\[[a-z_]+\]' | sort | uniq -c | awk '{printf "%s x%s; ", $2, $1}')"
  echo "BACK CHANNEL, Keycloak's side — its own event list (type, client; oldest first): $(kcevents)"; }
# ---- the browser: the roadmap's "every redirect and parameter in the browser network tab" in sealed headless Chrome (S10.15), on o21 ------
capture_browser() { local CHR="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" CP i
  echo "BROWSER — sealed headless Chrome on the same JVM (the profile oauth2) and the same Keycloak: Asha clicks the provider link and signs in at Keycloak"
  if [ ! -x "$CHR" ] || ! node --version > /dev/null 2>&1; then echo "the browser: Chrome or node absent - carried"; return; fi
  rm -rf "$H/chrome"; mkdir -p "$H/chrome"; chmod 700 "$H/chrome"; [ "$(listeners 21607)" = 0 ] || die "21607 bound before Chrome"
  "$CHR" --headless=new --user-data-dir="$U/$H/chrome/profile" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-domain-reliability --use-mock-keychain --password-store=basic --lang=en-US --proxy-server=http://127.0.0.1:9 --proxy-bypass-list='localhost;127.0.0.1' --host-resolver-rules='MAP * ~NOTFOUND, EXCLUDE 127.0.0.1, EXCLUDE localhost' --remote-debugging-address=127.0.0.1 --remote-debugging-port=21607 about:blank > "$H/chrome/chrome.out" 2>&1 &
  CP=$!; PIDS="$PIDS $CP"
  echo "Chrome: $("$CHR" --version | sed -E 's/[0-9][0-9.]+/<version>/; s/ *$//') (headless; c10-unit17's flags - dead proxy 127.0.0.1:9, resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1, EXCLUDE localhost; its own profile; DevTools on 127.0.0.1:21607)"
  node harness/cdp21.mjs 21607 $T $K "$SEC/kc/asha-pw" 2>&1 | cut -c1-600
  kill $CP 2>/dev/null; i=0; while kill -0 $CP 2>/dev/null && [ $i -lt 200 ]; do i=$((i+1)); sleep 0.05; done; kill -9 $CP 2>/dev/null; wait $CP 2>/dev/null
  PIDS=$(echo " $PIDS " | sed "s/ $CP / /g")
  sleep 1; echo "Chrome processes left from this profile: $(pgrep -f "user-data-dir=$U/$H/chrome/profile" | wc -l | tr -d ' ') · 21607 listening: $(listeners 21607)"
  echo "BACK CHANNEL after Chrome's sign-in — Keycloak's event list again (oldest first): $(kcevents)"
  echo "TiffinBox's client log after Chrome's sign-in: HTTP POST …/token $($G -c "HTTP POST $K/realms/tiffinbox/protocol/openid-connect/token" "$H/run/o21/jvm.log") · HTTP GET …/userinfo $($G -c "HTTP GET $K/realms/tiffinbox/protocol/openid-connect/userinfo" "$H/run/o21/jvm.log")"
  rm -rf "$H/chrome"; tbstop o21; echo "o21 stopped"; }
capture_walk() { echo "WALK — U20's filed walk (harness/flow21.sh = c10-unit20/harness/flow20.sh, port 21602) on this run's Keycloak: curl plays the browser AND the client pkce-cli"
  HARNESS=$U/harness /bin/bash harness/flow21.sh u21 walk; }
capture_exercise() { local sh v f lbl
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's TiffinBoxSecurity.java in a copy of after/, OAuth2LoginTest + NoOAuth2ClientByDefaultTest run offline; PASS only when both run and pass), each variant under bash AND zsh -f"
  mkdir -p "$H/ex"
  for sh in bash zsh; do
    for v in broken solution refused; do
      case $v in broken) f=exercise/TiffinBoxSecurity.java;; solution) f=exercise/solution/TiffinBoxSecurity.java;; refused) f=exercise/refused/TiffinBoxSecurity.java;; esac
      if [ $sh = bash ]; then (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/bash exercise/check.sh "$U/$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") &
      else (EX_TREE=$U/after EX_M2=$M2 EX_WORK=$U/$H/ex/$sh-$v /bin/zsh -f exercise/check.sh "$U/$f" > "$H/ex/$sh-$v.txt" 2>&1; echo $? > "$H/ex/$sh-$v.rc") & fi
    done; wait
  done
  for sh in bash zsh; do for v in broken solution refused; do
    case $v in broken) lbl="exercise/TiffinBoxSecurity.java";; solution) lbl="exercise/solution/TiffinBoxSecurity.java";; refused) lbl="exercise/refused/TiffinBoxSecurity.java — oauth2Login() unconditional";; esac
    echo "$( [ $sh = zsh ] && echo 'zsh -f' || echo bash) $v ($lbl): $(cat "$H/ex/$sh-$v.txt") · exit $(cat "$H/ex/$sh-$v.rc")"; done; done; }
capture_sweep() { echo "SWEEP — the JVMs stopped, the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  echo "this run's JVMs still alive: $(n=0; for p in $(cat "$H/run/"*/pid 2>/dev/null); do kill -0 $p 2>/dev/null && n=$((n+1)); done; echo $n) · listeners 21600-21699: $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | awk '$1>=21600&&$1<=21699' | wc -l | tr -d ' ')"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox 2>/dev/null); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit21/after 2>/dev/null)
  echo "HEAD:c10-tiffinbox = HEAD:c10-unit21/after: $([ -n "$t1" ] && [ "$t1" = "$t2" ] && echo yes || echo "no (not committed yet)")"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask21.py out < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP · TiffinBox on $TP"
    "$PYV" -I -B harness/mask21.py run < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk21.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; die "chk21 refused $n"; }; NAMES="$NAMES $n"; }

gwait "the build" > /dev/null; capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; pub build $H/out/build-raw.txt
gwait "the default run" > /dev/null; capture_default > $H/out/default-raw.txt 2>&1 || { cat $H/out/default-raw.txt; die "default"; }; pub default $H/out/default-raw.txt
gwait "Keycloak" > /dev/null; KCUP=1; kcstart > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_signin > $H/out/signin-raw.txt 2>&1 || { cat $H/out/signin-raw.txt; die "signin"; }; pub signin $H/out/signin-raw.txt
capture_browser > $H/out/browser-raw.txt 2>&1 || { cat $H/out/browser-raw.txt; die "browser"; }; pub browser $H/out/browser-raw.txt
capture_walk > $H/out/walk-raw.txt 2>&1 || { cat $H/out/walk-raw.txt; die "walk"; }; pub walk $H/out/walk-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
{ echo "NUMBERS — every number the script may say, read off this run's masked captures by harness/chk21.py numbers (never typed)"
  "$PYV" -I -B harness/chk21.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk21's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk21.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -path ./before -prune -o -path ./after -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
# after/: the edit set's files (the new content this unit commits; read off the build capture's diff). The anchor's other files were committed
# before Section 4; a whole-tree trial scan met two known non-secrets there (README.md:1738's "password=…" prose, the shutdown-token placeholder).
$G '^+++ ' "$H/run/edit.diff" | awk '{print $2}' | sed "s#^#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan21.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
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
