#!/bin/bash
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 20 "OAuth2 in Plain English" — the receipts. HARNESS unit, NO anchor change (⚑S4-1):
# before/ and after/ point at ../c10-unit19/after (= c10-tiffinbox); no TiffinBox JVM, no Maven build, no Java. What runs: Keycloak 26.8.2
# BY DIGEST (already on this Mac, --pull never, 127.0.0.1:21692 only, container c10s4-u20-kc, rm -fv at the end), its realm "tiffinbox"
# by one admin POST (run-generated values), and curl walking the authorization-code flow + PKCE against it — curl plays the browser AND
# the client (S10.89: say "curl", never "the browser").
#   ./receipts.sh            every capture, each checked by harness/chk20.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
# Ports (unit 20, moved by the lane into 21600-21699 — see README): 21692 Keycloak · 21699 the callback (never bound) · 21698 the
# "unregistered redirect" target (never bound).
# Run values (the admin and Asha's passwords, every code, verifier, challenge, state, nonce, token): 600 files under .harness/run/
# (git-ignored), never printed — captures carry names, statuses, lengths and shapes; S4-a v2 (harness/scan20.py, plants first, plus
# this run's values as substrings) over every file of the unit and every capture before anything is published; .harness/run deleted
# at exit. Per run: .r-NAME.run = the S10.65 header + the body; .r-NAME.out = the body with per-run numbers masked by shape
# (harness/mask20.py; md5-equal across runs of record).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
PYV=${C10_PY:-"$HOME/.venvs/slides2video/bin/python"}; [ -x "$PYV" ] || PYV=/usr/bin/python3
RUNNO=${C20_RUN:-0}
GITD=${C20_REPO:-$D}   # the git repository whose HEAD holds c10-tiffinbox (a sealed copy outside D names D here)
KCUP=0
die() { echo "*** $*" >&2; exit 1; }
cleanup() { [ $KCUP = 1 ] && { docker -H "$DOCKER_HOST" rm -fv c10s4-u20-kc > /dev/null 2>&1; KCUP=0; }; rm -rf "$H/run" 2>/dev/null; [ -n "${SEC:-}" ] && [ -d "$SEC" ] && rm -rf "$SEC"; }
trap 'echo "*** interrupted - cleaned up (container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib20.sh || die "harness/lib20.sh"
# the run's secrets live in a fresh 700 folder under $TMPDIR (a path with no space: the probe's walk does not quote its paths), deleted at exit
SEC=$(mktemp -d -t c10u20s) || die "mktemp"; chmod 700 "$SEC"; export SEC PYV

echo "== c10-unit20 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands (this unit's own 21692 apart) ----
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' | $G -v '^c10s4-u20-kc$' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999&&$1!=21692' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
rm -rf "$H/run" "$H/out"; mkdir -p "$H/out" "$H/run"; chmod 700 "$H/run"
gwait "the receipts" | tail -1
[ "$MODE" = all ] || [ "$MODE" = publish ] || die "modes: all | publish (the exercise needs the run's Keycloak; it runs inside every run)"

capture_kc() { gwait "Keycloak" > /dev/null; KCUP=1; kcstart; }
capture_flow() { echo "FLOW — the authorization-code flow + PKCE walked by curl (harness/flow20.sh walk), the realm's public client pkce-cli"
  HARNESS=$U/harness /bin/bash harness/flow20.sh u20 walk; }
capture_age() { echo "AGE — one code exchanged under 60 s beside one exchanged at 61 s or more (harness/flow20.sh age; S10.97, BLUE #395)"
  HARNESS=$U/harness /bin/bash harness/flow20.sh u20 age; }
capture_exercise() { local sh v f out rc lbl
  echo "EXERCISE — exercise/check.sh (behavioural: a fresh sign-in, the learner's exchange, PASS only on 200 with a 3-part access token), each variant under bash AND zsh -f"
  mkdir -p "$SEC/ex"; chmod 700 "$SEC/ex"; cp "$SEC/kc/asha-pw" "$SEC/ex/asha-pw"
  for sh in bash "zsh -f"; do for v in broken solution refused; do
    case $v in broken) f=exercise/exchange.sh; lbl="exercise/exchange.sh";; solution) f=exercise/solution/exchange.sh; lbl="exercise/solution/exchange.sh";;
      refused) f=exercise/refused/exchange.sh; lbl="exercise/refused/exchange.sh — retrying the same code with the right verifier";; esac
    if [ "$sh" = bash ]; then out=$(EX_SEC=$SEC/ex PYV=$PYV /bin/bash exercise/check.sh "$U/$f" 2>&1); rc=$?
    else out=$(EX_SEC=$SEC/ex PYV=$PYV /bin/zsh -f exercise/check.sh "$U/$f" 2>&1); rc=$?; fi
    echo "$sh $v ($lbl): $out · exit $rc"; done; done; }
capture_sweep() { echo "SWEEP — the container removed with its volumes; images and volumes counted against the start"; kcstop; KCUP=0
  local t1 t2; t1=$(git -C "$GITD" rev-parse HEAD:c10-tiffinbox); t2=$(git -C "$GITD" rev-parse HEAD:c10-unit19/after)
  echo "the anchor untouched: HEAD:c10-tiffinbox = HEAD:c10-unit19/after: $([ "$t1" = "$t2" ] && echo yes || echo no) · status lines under c10-tiffinbox: $(git -C "$GITD" status --short -- c10-tiffinbox | wc -l | tr -d ' ') · before -> $(readlink before) · after -> $(readlink after)"; }

NAMES=""
pub() { local n=$1 src=$2
  "$PYV" -I -B harness/mask20.py out < "$src" | sed "s#$U#<unit>#g" > "$H/out/$n.m" || die "mask $n"
  { echo "# run $RUNNO · $(date -u +%FT%TZ) · bash ${BASH_VERSION:-?} · Keycloak $KCN by digest on 127.0.0.1:$KP"
    "$PYV" -I -B harness/mask20.py run < "$src" | sed "s#$U#<unit>#g"; } > "$H/out/$n.run" || die "mask $n (run)"
  "$PYV" -I -B harness/chk20.py check "$n" "$H/out/$n.m" || { cat "$H/out/$n.m"; die "chk20 refused $n"; }; NAMES="$NAMES $n"; }

capture_kc > $H/out/kc-raw.txt 2>&1 || { cat $H/out/kc-raw.txt; die "kc"; }; pub kc $H/out/kc-raw.txt
gwait "the walk" > /dev/null; capture_flow > $H/out/flow-raw.txt 2>&1 || { cat $H/out/flow-raw.txt; die "flow"; }; pub flow $H/out/flow-raw.txt
gwait "the 60 / 61 s pair" > /dev/null; capture_age > $H/out/age-raw.txt 2>&1 || { cat $H/out/age-raw.txt; die "age"; }; pub age $H/out/age-raw.txt
gwait "the exercise" > /dev/null; capture_exercise > $H/out/exercise-raw.txt 2>&1; pub exercise $H/out/exercise-raw.txt
capture_sweep > $H/out/sweep-raw.txt 2>&1; pub sweep $H/out/sweep-raw.txt
{ echo "NUMBERS — every number the script may say, read off this run's masked captures by harness/chk20.py numbers (never typed)"
  "$PYV" -I -B harness/chk20.py numbers "$H/out"; } > $H/out/numbers-raw.txt 2>&1 || { cat $H/out/numbers-raw.txt; die "numbers"; }
pub numbers $H/out/numbers-raw.txt
{ echo "PLANTS — chk20's checks, each run on a planted copy of its capture (each must turn red):"; "$PYV" -I -B harness/chk20.py selftest "$H/out"; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
# S4-a v2 over the unit's files and every capture about to be published, with this run's values still on disk (S10.104)
SCANLIST=$H/scanlist; : > $SCANLIST
( cd "$U" && find . -path ./.harness -prune -o -name '.r-*' -prune -o -type f -print ) | sed "s#^\./#$U/#" >> $SCANLIST
for n in $NAMES; do echo "$U/$H/out/$n.m" >> $SCANLIST; echo "$U/$H/out/$n.run" >> $SCANLIST; done
ls "$U"/$H/out/*-raw.txt >> $SCANLIST
"$PYV" -I -B harness/scan20.py harness/s4a_v2.py "$SEC" "$SCANLIST" > $H/scan.txt 2>&1; src=$?
sed -e "s#$U#<unit>#g" -e "s#$SEC#<secrets>#g" $H/scan.txt; [ $src = 0 ] || die "the S4-a v2 scan refused (or a plant did not hit)"
cleanup
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; cp "$H/out/$n.run" ".r-$n.run"; done
sed "s#$U#<unit>#g" $H/scan.txt > .r-scan.txt
echo "== the captures (md5 of each published body):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "anchor-tree $(git -C "$GITD" rev-parse HEAD:c10-tiffinbox)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/out/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/out/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted, the container removed"
