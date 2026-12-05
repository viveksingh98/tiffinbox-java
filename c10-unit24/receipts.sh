#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 24 "JWT, Fully Decoded" — the receipts. HARNESS unit, NO anchor change (⚑S4B-3):
# before/ and after/ point at ../c10-unit23/after (= c10-tiffinbox); no TiffinBox JVM, no Maven build. What runs: Keycloak 26.8.2 BY DIGEST
# (already on this Mac, --pull never, 127.0.0.1:21740 only, container c10s4b-u24-kc, rm -fv at the end), its realm "tiffinbox" with ONE client
# (tiffinbox-batch: service account only) and no user, curl asking it for client_credentials tokens, and a HARNESS decoder
# (harness/Decode24.java — Spring Security 7.1.3's NimbusJwtDecoder over the seed's jars, java's source launcher; never TiffinBox's).
#   ./receipts.sh            every capture, each checked by harness/chk24.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written AND the ONE slide's material (.r-24.show + 24-show.txt, ⚑S4B-1) built from
#                            THIS run's token after its Keycloak is removed (the first run of record only; later runs never rewrite them)
# Run values (the admin password, the client secret, the admin token, every batch token): 600 files in a fresh 700 folder under $TMPDIR,
# deleted at exit — captures carry names, statuses, lengths and shapes; S4-a v2 + s4b-show (harness/scan24.py, plants first, this run's
# values as substrings) over every file of the unit and every capture before anything is published. The ONLY token material ever written
# into the unit is 24-show.txt (publish run), allowed BY md5 (.r-24.show), never by a blanket skip.
# Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape (harness/mask24.py).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C24_RUN:-0}
GITD=${C24_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
SEED=${C24_SEED:-"$GITD/../../spring-security-complete/_research/m2-seed-c10-s4"}
KCUP=0
die() { echo "*** $*" >&2; exit 1; }
cleanup() { [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" rm -fv c10s4b-u24-kc > /dev/null 2>&1; KCUP=0; }; rm -rf "$H/run" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib24.sh || die "harness/lib24.sh"
SEC=$(mktemp -d -t c10u24s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit24 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own 21740 apart), the load ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4b-u24-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&$1!=21740' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  local l1; l1=$(sysctl -n vm.loadavg | awk '{print $2}'); awk -v l="$l1" 'BEGIN{exit !(l>=8)}' && hit="$hit load[$l1]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (1-minute load < 8)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run" "$H/out"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish"

# the harness decoder's class path: versions read off the pinned poms (harness/cp24.py), each jar cp -c cloned out of the seed (a missing jar = STOP)
mkdir -p "$SEC/cp"; "$PYV" -I -B harness/cp24.py "$SEED" > "$SEC/cp-seed.txt" || die "a jar is missing from the seed (no download: STOP)"
: > "$SEC/cp.txt"; while read -r j; do cp -c "$j" "$SEC/cp/" || die "cp -c $j"; echo "$SEC/cp/$(basename "$j")" >> "$SEC/cp.txt"; done < "$SEC/cp-seed.txt"
CP=$(tr '\n' ':' < "$SEC/cp.txt"); export CP

capture_s4bshow() { echo "S4B-SHOW — BLOCK 1: the rule s4b-show (⚑S4B-1, BLUE's five conditions) as harness/s4b_show.py, BY HAND (the tools lane has not landed it)"
  "$PYV" -I -B harness/s4b_show.py selftest harness/s4a_v2.py; }
capture_kc() { gwait "Keycloak" > /dev/null; KCUP=1; kcstart; }
capture_flags() { echo "FLAGS — BLOCK 1, second half: tiffinbox-batch's client flags read back from the realm (admin REST GET), before any token"; kcflags; }
capture_walk() { gwait "the walk (a JVM)" > /dev/null; HARNESS=$U/harness /bin/bash harness/walk24.sh walk > "$H/run/walk-full.txt" 2>&1
  awk '/^ALGORITHMS/{exit} {print}' "$H/run/walk-full.txt"; }
capture_algs() { echo "ALGS — BLOCK 3: the accepted JWS algorithm set of each harness decoder, read by reflection after the walk's decodes; the jars"
  echo "class path (harness/cp24.py — versions read off spring-boot-dependencies-4.1.3 and spring-security-oauth2-jose's pom; seed paths):"
  sed "s#^$SEED/#  m2-seed-c10-s4/#" "$SEC/cp-seed.txt"
  echo "nimbus-jose-jwt versions present in the seed: $(ls "$SEED/com/nimbusds/nimbus-jose-jwt" | paste -sd' ' -) · the one on the class path: $($G -o 'nimbus-jose-jwt-[0-9.]*jar' "$SEC/cp-seed.txt")"
  awk 'f{print} /^ALGORITHMS/{f=1; print}' "$H/run/walk-full.txt"
  echo "WHOSE words (each jar's .class entries searched for the phrase's bytes — harness/strings24.py; RED #476 re-done):"
  "$PYV" -I -B harness/strings24.py "$SEC/cp.txt" "Unsupported algorithm of " "Another algorithm expected, or no matching key(s) found" \
    "An error occurred while attempting to decode the Jwt: " "Signed JWT rejected: " "Invalid signature" " claim is not valid" | sed "s#$SEC/cp/##g"; }
capture_wrong() { gwait "the wrong solution (a JVM)" > /dev/null; HARNESS=$U/harness /bin/bash harness/walk24.sh wrong; }
capture_exercise() { local sh v f out rc lbl
  echo "EXERCISE — exercise/check.sh (behavioural: the learner's IssuerDecoder.java run against the run's genuine and other-address tokens), each variant under bash AND zsh -f"
  mkdir -p "$SEC/ex"; chmod 700 "$SEC/ex"
  for sh in bash "zsh -f"; do for v in broken solution refused; do
    case $v in broken) f=exercise/IssuerDecoder.java; lbl="exercise/IssuerDecoder.java";; solution) f=exercise/solution/IssuerDecoder.java; lbl="exercise/solution/IssuerDecoder.java";;
      refused) f=exercise/refused/IssuerDecoder.java; lbl="exercise/refused/IssuerDecoder.java — setJwtValidator(JwtValidators.createDefault())";; esac
    if [ "$sh" = bash ]; then out=$(EX_CP=$SEC/cp.txt EX_ISS=$K/realms/tiffinbox EX_JWKS=$K/realms/tiffinbox/protocol/openid-connect/certs EX_GEN=$SEC/walk/v/1-genuine EX_OTHER=$SEC/walk/v/6-other-iss EX_WORK=$SEC/ex /bin/bash exercise/check.sh "$U/$f" 2>&1); rc=$?
    else out=$(EX_CP=$SEC/cp.txt EX_ISS=$K/realms/tiffinbox EX_JWKS=$K/realms/tiffinbox/protocol/openid-connect/certs EX_GEN=$SEC/walk/v/1-genuine EX_OTHER=$SEC/walk/v/6-other-iss EX_WORK=$SEC/ex /bin/zsh -f exercise/check.sh "$U/$f" 2>&1); rc=$?; fi
    echo "$sh $v ($lbl): $out · exit $rc"; done; done; }
capture_sweep() { echo "SWEEP — the container removed with its volumes (its realm key with it); images and volumes counted against the start; the issuer gone"; kcstop; KCUP=0
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit23/after)
  echo "the anchor untouched: HEAD:c10-tiffinbox = HEAD:c10-unit23/after: $([ "$t1" = "$t2" ] && echo yes || echo no) · status lines under c10-tiffinbox: $(git -C "$GITD" status --short -- c10-tiffinbox | wc -l | tr -d ' ') · before -> $(readlink before) · after -> $(readlink after)"
  echo "JVMs left by this run (pgrep -x java, children of this shell): $(for p in $(pgrep -x java); do mine $p && echo $p; done | wc -l | tr -d ' ')"; }
capture_show() {
  if [ "$MODE" = publish ]; then "$PYV" -I -B harness/show24.py "$SEC/walk" "$KP" "$U"; else "$PYV" -I -B harness/show24.py --summary "$U"; fi
  echo "s4b-show over the slide's material and .r-24.show: $("$PYV" -I -B harness/s4b_show.py check .r-24.show <(echo "$U/24-show.txt") | tail -1)"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask24.py out < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP"
    "$PYV" -I -B harness/mask24.py run < "$src" | sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk24.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; die "chk24 refused $n"; }; NAMES="$NAMES $n"; }

capture_s4bshow > $H/out/s4bshow-raw.txt 2>&1 || { cat $H/out/s4bshow-raw.txt; die "BLOCK 1: s4b-show's selftest is not green — nothing below runs"; }; pub s4bshow $H/out/s4bshow-raw.txt
capture_kc > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
capture_flags > $H/out/flags-raw.txt 2>&1; pub flags $H/out/flags-raw.txt
capture_walk > $H/out/walk-raw.txt 2>&1; pub walk $H/out/walk-raw.txt
capture_algs > $H/out/algs-raw.txt 2>&1; pub algs $H/out/algs-raw.txt
capture_wrong > $H/out/wrong-raw.txt 2>&1; pub wrong $H/out/wrong-raw.txt
gwait "the exercise (JVMs)" > /dev/null; capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
capture_show > $H/out/show-raw.txt 2>&1; pub show $H/out/show-raw.txt
{ echo "NUMBERS — every number the script may say, read off this run's masked captures by harness/chk24.py numbers (never typed)"
  "$PYV" -I -B harness/chk24.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk24's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk24.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# S4-a v2 + s4b-show over the unit's files and every capture about to be published, with this run's values still on disk (S10.104)
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*.out' -prune -o -name '.r-*.run' -prune -o -name '.r-scan.txt' -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan24.py harness/s4a_v2.py harness/s4b_show.py "$SEC" "$SCANLIST" "$U/.r-24.show" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 / s4b-show scan refused (or a plant did not hit)"
cleanup
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt > .r-scan.txt
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "anchor-tree $(git -C "$GITD" rev-parse HEAD:c10-tiffinbox)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the container removed"
