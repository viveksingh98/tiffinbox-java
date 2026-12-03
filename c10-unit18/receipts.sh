#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 18 "Stateless vs Stateful" — the receipts. NO anchor change (⚑S3-1):
# before/ and after/ point at ../c10-unit17/after (= c10-tiffinbox, git tree 1a0ee19d…); c10-tiffinbox is not touched (its tree checked).
# What runs: the anchor's own jar (what each request costs; TiffinBox's own token, the hash-based remember-me cookie) and a LABELLED COPY of the
# anchor (copy/: the anchor's TiffinBoxSecurity.java with one labelled block reading copy18.policy, and Copy18.java's /copy18/whoami), with
# and without --copy18.policy=STATELESS. CSRF stays on in every run (S10.22); the exercise's refused answer and its plants are the only
# CSRF-off code, and they run only inside exercise/check.sh, which they fail.
#   ./receipts.sh            every capture, each checked by harness/chk18.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (5 variants) under bash AND zsh -f (needs .harness/x/copy from a full run)
# Ports (unit 18 = 21570-21579): 21570 the anchor's jar · 21576 the labelled copy · 21578 the exercise · 21579 never bound. 127.0.0.1 only.
# Maven offline (-o) against .m2-demo, a `cp -c` clone of spring-security-complete/_research/m2-seed-c10-s3 (git-ignored); 0 downloads asserted.
# No container. TiffinBox and the copy run under env -i. curl is the only client (no browser): "a client that keeps cookies".
# Run values: Asha's and Ravi's passwords, the remember-me key and the shutdown token generated per start (600 files under .harness/run/),
# every session id and cookie the harness reads written to .harness/run/ids/secrets/ids (600); captures carry md5 prefixes, statuses and
# Locations only, masked by harness/mask18.py (check_unit10.mask_s3, S10.78) and scanned by harness/scan18.py (gate v4 + S10.78 + this run's
# values, with plants) before they are published; .harness/run deleted at exit. Per run: .r-NAME.run = the S10.65 header + the body;
# .r-NAME.out = the body with the per-run numbers masked (md5-equal across runs of record).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
C10=${C10_HOME:-"$D/../../spring-security-complete"}
SEED=${C10_SEED:-"$C10/_research/m2-seed-c10-s3"}; M2="$U/.m2-demo"
TOOLS=${C10_TOOLS:-"$HOME/Desktop/PromptVidya-Automation"}; PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}
BUILDERS=${C10_BUILDERS:-"$C10/_builders"}
RUNNO=${C18_RUN:-0}
GITD=${C18_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  rm -rf "$H/run" "$H/ex" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib18.sh || die "harness/lib18.sh"
[ -x "$PYV" ] || die "the factory's python ($PYV) is absent"
[ -f "$TOOLS/check_unit10.py" ] || die "check_unit10.py is absent from $TOOLS"

echo "== c10-unit18 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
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
SECF=tiffinbox-web/src/main/java/com/tiffinbox/web
SWRX='copy18|copy16|ProbeS3|probe\.(fixation|max-sessions|prevents-login|url-rewriting|allow-semicolon|publisher|policy|registry)'
capture_build() {
  echo "BUILD — the anchor's tree (after/ -> $(readlink after)) and the labelled copy (copy/ over a copy of after/), offline"
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s3, $(find "$M2" -type f | wc -l | tr -d ' ') files · git-ignored: .m2-demo $(git -C "$GITD" check-ignore -q "c10-unit18/.m2-demo/x" && echo yes || echo no) · .harness $(git -C "$GITD" check-ignore -q "c10-unit18/.harness/run/a/secrets/x" && echo yes || echo no) · .r-* $(git -C "$GITD" check-ignore -q "c10-unit18/.r-build.out" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit17/after)
  echo "anchor tree: HEAD:c10-tiffinbox $t1 · HEAD:c10-unit17/after $t2 · equal $([ "$t1" = "$t2" ] && echo yes || echo no) · status lines under c10-tiffinbox $(git -C "$GITD" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  echo "a copy's or the probe's switches in the anchor (git grep 'copy18|copy16|ProbeS3|probe.<a probe switch>' -- c10-tiffinbox): $(git -C "$GITD" grep -cE "$SWRX" -- c10-tiffinbox | awk -F: '{s+=$2} END {print s+0}') · control, the same grep over copy/: $(cat copy/*.java | $G -cE "$SWRX")"
  echo "the anchor's chain names a session-creation policy: $($G -c 'sessionCreationPolicy' after/$SECF/TiffinBoxSecurity.java) lines · disables CSRF: $($G -cE 'csrf\(' after/$SECF/TiffinBoxSecurity.java) lines (csrf( calls)"
  echo "copy/TiffinBoxSecurity.java vs the anchor's: $(diff after/$SECF/TiffinBoxSecurity.java copy/TiffinBoxSecurity.java | $G -c '^>') lines added, $(diff after/$SECF/TiffinBoxSecurity.java copy/TiffinBoxSecurity.java | $G -c '^<') removed (the parameter line rewritten) · copy/Copy18.java $(wc -l < copy/Copy18.java | tr -d ' ') lines (new) · csrf( in copy/: $(cat copy/*.java | $G -c 'csrf(')"
  rm -rf "$H/trees"; mkdir -p "$H/trees"; cp -R after/ "$H/trees/anchor"; cp -R after/ "$H/trees/copy"; rm -rf "$H"/trees/*/target "$H"/trees/*/*/target
  cp copy/TiffinBoxSecurity.java copy/Copy18.java "$H/trees/copy/$SECF/"
  local rc; gwait "the anchor's build" > /dev/null; mb anchor "$H/build-anchor.log" clean package -DskipTests; rc=$?
  echo "anchor build (mvn -o clean package -DskipTests): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-anchor.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-anchor.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "anchor build"
  gwait "the copy's build" > /dev/null; mb copy "$H/build-copy.log" clean package -DskipTests; rc=$?
  echo "copy build (mvn -o clean package -DskipTests): exit $rc · Downloading $($G -c 'Downloading from' "$H/build-copy.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-copy.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "copy build"
  rm -rf "$H/x"; mkdir -p "$H/x"
  java -Djarmode=tools -jar "$H/trees/anchor/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/anchor" > /dev/null || die "extract"
  java -Djarmode=tools -jar "$H/trees/copy/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/copy" > /dev/null || die "extract"
  echo "BOOT-INF/lib: anchor $(ls "$H/x/anchor/lib" | wc -l | tr -d ' ') jars, copy $(ls "$H/x/copy/lib" | wc -l | tr -d ' ') · the same jar names: $(diff <(ls "$H/x/anchor/lib") <(ls "$H/x/copy/lib") > /dev/null && echo yes || echo no) · Spring Security: $(ls "$H/x/anchor/lib" | $G -oE '^spring-security-(web|config)-[0-9.]+\.jar' | paste -sd' ' -) · Tomcat: $(ls "$H/x/anchor/lib" | $G -oE '^tomcat-embed-core-[0-9.]+\.jar')"; }

XA="$U/$H/x/anchor"; XC="$U/$H/x/copy"; PA=21570; PC=21576; BA=http://127.0.0.1:$PA; BC=http://127.0.0.1:$PC
SQLDBG=--logging.level.org.hibernate.SQL=debug

# ---- cost: what each request costs on the anchor's own jar — HTTP Basic vs the form's session (S10.87: counted from before the act) ----
capture_cost() { gwait "cost" > /dev/null; tb cost $PA "$XA" $SQLDBG; local R=$H/run/cost; mkdir -p $H/run/form/secrets
  local PW=$R/secrets/tiffinbox/users/asha J=$R/secrets/jar a="" s0 s1 i
  echo "COST — the anchor's own jar (after/), $SQLDBG: statements on app_user counted from the JVM's log; GET /customers (JSON) is the request"
  echo "control: GET /customers with no credential: $($CJ -o /dev/null -w '%{http_code}' $BA/customers)"
  s0=$(sq cost); for i in 1 2 3; do bcred Asha $PW | $CJ -K - -D $H/run/form/hb -o /dev/null $BA/customers; a="$a $(st $H/run/form/hb) +$(sc $H/run/form/hb '') Set-Cookie;"; done
  echo "Basic: GET /customers ×3, Asha's password in each request, no cookie jar: [$a ] · app_user statements for the 3: $(( $(sq cost)-s0 ))"
  s0=$(sq cost); local out; out=$(login cost Asha $J $PA); s1=$(sq cost)
  echo "form: $out · app_user statements from BEFORE the sign-in page to after the sign-in: $(( s1-s0 )) · the jar holds: $(jarnames $J)"
  a=""; for i in 1 2 3; do $CJ -b $J -c $J -D $H/run/form/hq -o /dev/null $BA/customers; a="$a $(st $H/run/form/hq) +$(sc $H/run/form/hq '') Set-Cookie;"; done
  echo "form session: GET /customers ×3 with the jar: [$a ] · app_user statements for the 3: $(( $(sq cost)-s1 ))"
  termstop cost $PA; }

# ---- stateless: the labelled copy with no switch (= the anchor's chain) vs --copy18.policy=STATELESS; CSRF on a real write route ------
srow() { local label=$1; shift; local R=$H/run/$label; gwait "$label" > /dev/null
  local fl="$*"; [ -z "$fl" ] && fl="none (no copy18 switch = the anchor's chain)"
  echo; echo "=== $label · flags: $fl"
  tb $label $PC "$XC" $SQLDBG "$@"; mkdir -p $H/run/form/secrets
  local J=$R/secrets/jar BJ=$R/secrets/bjar PW=$R/secrets/tiffinbox/users/asha s0 s1 a="" i out t pre=${label%%-*}
  s0=$(sq $label); out=$(login $label Asha $J $PC); s1=$(sq $label)
  echo "form: $out · app_user statements from BEFORE the sign-in page to after the sign-in: $(( s1-s0 )) · the jar holds: $(jarnames $J)"
  for i in 1 2 3; do a="$a [$(who $J $PC)]"; done
  echo "3 requests with the jar (GET /copy18/whoami):$a · app_user statements for the 3: $(( $(sq $label)-s1 ))"
  # the CSRF line on a REAL write route: the dashboard's "Add a customer" form, POST /customers (application/x-www-form-urlencoded)
  $CH -b $J -c $J -D $H/run/form/hn -o $R/secrets/new $BC/customers/new; t=$(csrf_from $R/secrets/new)
  $CH -b $J -c $J -D $H/run/form/w1 -o /dev/null --data "name=${pre}Form1&mealsPerDay=1&pricePerMeal=120&mealType=VEG" $BC/customers
  (umask 077; printf 'name=%sForm2&mealsPerDay=1&pricePerMeal=120&mealType=VEG&_csrf=%s' "$pre" "$t" > $R/secrets/wf)
  $CH -b $J -c $J -D $H/run/form/w2 -o /dev/null --data-binary @$R/secrets/wf $BC/customers
  echo "write, the form's jar: GET /customers/new $(st $H/run/form/hn)$( l=$(locn $H/run/form/hn); [ -n "$l" ] && echo " → $l") · POST /customers without the form's _csrf: $(st $H/run/form/w1)$( l=$(locn $H/run/form/w1); [ -n "$l" ] && echo " → $l") · with the page's _csrf: $(st $H/run/form/w2)$( l=$(locn $H/run/form/w2); [ -n "$l" ] && echo " → $l")"
  # a Basic client with its own jar: the form page's token, and where it lives
  bcred Asha $PW | $CH -K - -c $BJ -b $BJ -D $H/run/form/b0 -o $R/secrets/bnew $BC/customers/new; t=$(csrf_from $R/secrets/bnew); ck $BJ JSESSIONID > /dev/null
  bcred Asha $PW | $CH -K - -c $BJ -b $BJ -D $H/run/form/b1 -o /dev/null --data "name=${pre}Basic1&mealsPerDay=1&pricePerMeal=120&mealType=VEG" $BC/customers
  (umask 077; printf 'name=%sBasic2&mealsPerDay=1&pricePerMeal=120&mealType=VEG&_csrf=%s' "$pre" "$t" > $R/secrets/bf2; printf 'name=%sBasic3&mealsPerDay=1&pricePerMeal=120&mealType=VEG&_csrf=%s' "$pre" "$t" > $R/secrets/bf3)
  bcred Asha $PW | $CH -K - -c $BJ -b $BJ -D $H/run/form/b2 -o /dev/null --data-binary @$R/secrets/bf2 $BC/customers
  bcred Asha $PW | $CH -K - -D $H/run/form/b3 -o /dev/null --data-binary @$R/secrets/bf3 $BC/customers
  echo "write, a Basic client (Asha's password in each request, its own jar): GET /customers/new $(st $H/run/form/b0) (+$(sc $H/run/form/b0 JSESSIONID) Set-Cookie: JSESSIONID) · POST /customers without _csrf: $(st $H/run/form/b1) · with the page's _csrf and the jar: $(st $H/run/form/b2)$( l=$(locn $H/run/form/b2); [ -n "$l" ] && echo " → $l") · with the page's _csrf, NO jar: $(st $H/run/form/b3)"
  bcred Asha $PW | $CH -K - -o $R/secrets/dash $BC/dashboard
  echo "the dashboard (Basic GET /dashboard) lists: $(for n in Form1 Form2 Basic1 Basic2 Basic3; do printf '%s %s · ' "$pre$n" "$($G -c ">$pre$n<" $R/secrets/dash)"; done | sed 's/ · $//')"
  termstop $label $PC; }
capture_stateless() {
  echo "STATELESS — the labelled copy (copy/), Hibernate's SQL at DEBUG; curl is the client (a client that keeps cookies); CSRF on in both rows"
  srow control
  srow stateless --copy18.policy=STATELESS
  echo; echo "flags differing between the rows: $(diff <(sed 's/^[^>]*> //' $H/run/control/cmd | tr ' ' '\n' | $G -- '^--' | sort) <(sed 's/^[^>]*> //' $H/run/stateless/cmd | tr ' ' '\n' | $G -- '^--' | sort) | $G -E '^[<>]' | sed -E 's/^< /removed /; s/^> /added /' | paste -sd' ' -)"; }

# ---- own-token: TiffinBox's OWN token — U09's hash-based remember-me cookie, on the anchor's own jar (⚑S3-1 as BLUE ruled, RED #262) ------
capture_owntoken() { gwait "own-token" > /dev/null; tb own $PA "$XA" $SQLDBG --logging.level.org.hibernate.orm.jdbc.bind=TRACE
  local R=$H/run/own; mkdir -p $H/run/form/secrets; local J=$R/secrets/jar a="" s0 s1 l0 i rmv
  echo "OWN TOKEN — the anchor's own jar (after/), $SQLDBG + Hibernate's bind trace (the reader of the name each lookup asks for)"
  echo "Asha signs in with remember-me=on: $(RM=1 login own Asha $J $PA) · the jar holds: $(jarnames $J)"
  rmv=$(awk '$6=="remember-me"{print $7}' $J | tail -1); remember "$rmv"; (umask 077; printf 'Cookie: remember-me=%s\n' "$rmv" > $R/secrets/rmh)
  echo "the remember-me cookie: $( [ -n "$rmv" ] && echo "set, $(printf %s "$rmv" | wc -c | tr -d ' ') characters" || echo absent)"
  l0=$(wc -l < $R/jvm.log); s0=$(sq own)
  for i in 1 2 3; do $CJ -H @$R/secrets/rmh -D $H/run/form/hr -o /dev/null $BA/customers; a="$a $(st $H/run/form/hr) +$(sc $H/run/form/hr JSESSIONID) Set-Cookie: JSESSIONID;"; done
  s1=$(sq own)
  echo "the copied remember-me cookie ALONE (no session cookie, no jar), GET /customers ×3: [$a ] · app_user statements for the 3: $(( s1-s0 )) · the names those lookups bound: $(tail -n +$((l0+1)) $R/jvm.log | $G -i 'binding parameter' | $G -oE '\[(Asha|Ravi)\]' | sort | uniq -c | awk '{printf "%s ×%s ", $2, $1}')"
  echo "control: GET /customers with no cookie: $($CJ -o /dev/null -w '%{http_code}' $BA/customers)"
  echo "Asha logs out with her jar: $(logout $J $PA) · the jar's remember-me after: $(ck $J remember-me | sed -E 's/md5:[0-9a-f]+/present/') · the jar alone after: GET /customers $($CJ -b $J -o /dev/null -w '%{http_code}' $BA/customers)"
  s0=$(sq own); $CJ -H @$R/secrets/rmh -D $H/run/form/hr -o /dev/null $BA/customers
  echo "the copy taken BEFORE the logout, after it: GET /customers $(st $H/run/form/hr) +$(sc $H/run/form/hr JSESSIONID) Set-Cookie: JSESSIONID · app_user statements: $(( $(sq own)-s0 ))"
  termstop own $PA; }

VARIANTS="exercise solution refused plant-method-ref plant-ignoring-all"
capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "EXERCISE — the line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "broken vs solution: $(diff exercise/Exercise18.java exercise/solution/Exercise18.java | $G -c '^[<>]') lines different · refused vs solution: $(diff exercise/solution/Exercise18.java exercise/refused/Exercise18.java | $G -c '^[<>]') lines different"
    local sh v; for sh in bash "zsh -f"; do for v in $VARIANTS; do
      gwait "the exercise" > /dev/null
      echo "-- $sh exercise/check.sh <copy> 21578 <run> $v"; $sh exercise/check.sh "$XC" 21578 "$H/ex" $v 2>&1; echo "   exit $?"; rm -rf "$H/ex"; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""; LASTP=0; LASTK=0
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask18.py out "$TOOLS" < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  local pids keys; pids=$(tail -n +$((LASTP+1)) "$H/run/pids-seen" | paste -sd, -); LASTP=$(wc -l < "$H/run/pids-seen" | tr -d ' ')
  keys=$(tail -n +$((LASTK+1)) "$H/run/keys-seen" | head -1); LASTK=$(wc -l < "$H/run/keys-seen" | tr -d ' ')
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · ${BASH_VERSION:-?} · JVM PIDs ${pids:-none} · sha256 prefix of this capture's first remember-me key: ${keys:-none}"
    "$PYV" -I -B harness/mask18.py run "$TOOLS" < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  python3 -I -B harness/chk18.py check "$n" "$H/out/$n.m" || die "chk18 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XC" ] || die "run ./receipts.sh first (it builds .harness/x/copy)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

if [ "${C18_REUSE:-}" = 1 ] && [ -d "$XC" ] && [ -f $H/out/build-raw.txt ]; then echo "(trial only: C18_REUSE=1, the last build reused - never a run of record)"; else
  capture_build > $H/out/build-raw.txt 2>&1 || { cat $H/out/build-raw.txt; die "build"; }; fi; cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt
capture_cost > $H/out/cost-raw.txt 2>&1 || { cat $H/out/cost-raw.txt; die "cost"; }; pub cost $H/out/cost-raw.txt
capture_stateless > $H/out/stateless-raw.txt 2>&1 || { cat $H/out/stateless-raw.txt; die "stateless"; }; pub stateless $H/out/stateless-raw.txt
capture_owntoken > $H/out/own-token-raw.txt 2>&1 || { cat $H/out/own-token-raw.txt; die "own-token"; }; pub own-token $H/out/own-token-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "NUMBERS — every number the script may say, derived from this run's captures by harness/chk18.py numbers (never typed)"
  python3 -I -B harness/chk18.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk18's checks, each run on a planted copy of its capture (each must turn red):"; python3 -I -B harness/chk18.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk18.py plantself $H/out/plants.m || die "the plants check's own plant passed"
# the secrets scan over the unit's files and every capture about to be published, with this run's values still on disk (S10.6 / S10.78)
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -path ./.m2-demo -prune -o -name target -prune -o -path ./harness/scan18.py -prune -o -name '.r-*' -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$H/out/$n.m" >> $SCANLIST; echo "$H/out/$n.run" >> $SCANLIST; done
"$PYV" -I -B harness/scan18.py "$BUILDERS/secrets10v4.py" "$TOOLS" "$H/run" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
cat $H/scan.txt; [ $src = 0 ] || die "the secrets scan refused (or a plant did not hit)"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "anchor-tree $(git -C "$GITD" rev-parse HEAD:c10-tiffinbox)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
