#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
# Course 10 (Spring Security — complete), unit 07 "Passwords: Hashing and PasswordEncoder" — the receipts. NO anchor change: before/ and
# after/ point at ../c10-unit06/after (unit 06's tree = c10-tiffinbox at 22b3e33); c10-tiffinbox is not touched (its git tree checked).
#   ./receipts.sh            every capture, each checked by harness/chk07.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, refused) under bash AND zsh -f
# Ports (§P, unit 07 = 21460-21469): 21460 the one TiffinBox (the `shown` beat's sign-ins) · 21468 reserved for the exercise, NOT bound (its
# sign-in runs inside the check's own JVM) · 21469 never bound. Maven offline (-o) against .m2-demo, a `cp -c` clone of
# spring-security-complete/_research/m2-seed-c10-s2 (git-ignored). No store, no container. TiffinBox runs under env -i.
# THE HARNESS (labelled, never TiffinBox's): harness/src/c10u07/Enc07.java on the anchor jar's own lib/ (Spring Security 7.1.3) — plus
# BouncyCastle bcprov-jdk18on 1.87 from the seed on the harness class path ONLY (never in the anchor; the `nobc` capture runs without it).
# HASHES ARE RUN VALUES: every capture prints a hash's SHAPE ({bcrypt}$2a$10$<53>, lengths, parameters) and comparisons, never its
# characters; the one full hash shown is the course's demo value (spring-security-complete/_builders/c10-demo-values.txt, md5-pinned),
# labelled "demo value, never valid" on its line, and the `shown` beat proves its password is REFUSED by a running TiffinBox.
# Credentials: per run the harness password, the shutdown token and Asha's and Ravi's passwords generated (600 files), handed to curl on
# standard input, never on a command line; every capture masked (harness/gate07.py = gate v4's masks + the run's own values) and scanned
# by gate v4 (unit 07) before it is published; the run's secrets deleted at exit. No clock is read for any number (cost is read off a hash).
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); D=$(cd .. && pwd); H=.harness; MODE=${1:-all}
SEED=${C10_SEED:-"$D/../../spring-security-complete/_research/m2-seed-c10-s2"}; M2="$U/.m2-demo"
export C10_BUILDERS=${C10_BUILDERS:-"$D/../../spring-security-complete/_builders"}
PIDS=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { local p; for p in $PIDS; do kill -TERM $p 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 $p 2>/dev/null; done
  rm -rf "$H"/run "$H"/tmp 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
mask07() { python3 -I -B harness/gate07.py mask "$H/run" | sed "s#$U#<unit>#g"; }
. harness/lib07.sh || die "harness/lib07.sh"
FIX=$(python3 -I -B harness/gate07.py fixture) || die "the gate v4 or its fixture is absent or not pinned"

echo "== c10-unit07 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"

# ---- S10.10's guard: the runner check in S9.28's form (self-tested), foreign containers, the bands -----------------------------------
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
selftest_guard() { echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && echo "/bin/sh /x/runrec.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX"; }
selftest_guard || die "the runner check's self-test failed"
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  local cn; cn=$(docker -H "unix://$HOME/.orbstack/run/docker.sock" ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  local ls; ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  if [ -z "$hit" ]; then echo "  guard before $1: clean (runner check self-tested; runners 0, foreign c9u*/c10* containers 0, foreign listeners 20400-21999 0)"; return 0; fi
  echo "  guard before $1: HIT$hit"; return 1; }
gwait() { local n=0; while ! guard "$1"; do n=$((n+1)); [ $n -le 30 ] || die "guard: 30 polls of hits before $1"; echo "  WAIT $n (60 s)"; sleep 60; done; }
mkdir -p "$H/out" "$H/tmp" "$H/run"

# ---- the seed clone, the tree, the build ---------------------------------------------------------------------------------------------
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
BCJ="$M2/org/bouncycastle/bcprov-jdk18on/1.87/bcprov-jdk18on-1.87.jar"
mb() { local tree=$1 log=$2; shift 2; local rc
  ( cd "$H/trees/$tree" && env "MAVEN_OPTS=-Dstdout.encoding=UTF-8" DOCKER_HOST=unix:///nonexistent/docker.sock \
      perl -e '$SIG{INT}="DEFAULT"; alarm 900; exec @ARGV' mvn -o -B "-Dmaven.repo.local=$M2" "$@" ) > "$log" 2>&1; rc=$?; return $rc; }
capture_build() {
  echo ".m2-demo: a cp -c clone of m2-seed-c10-s2, $(find "$M2" -type f | wc -l | tr -d ' ') files; git-ignored: $(git -C "$D" check-ignore -q "c10-unit07/.m2-demo/x" && echo yes || echo no) · .harness git-ignored: $(git -C "$D" check-ignore -q "c10-unit07/.harness/run/enc/secrets/pw" && echo yes || echo no)"
  echo "before -> $(readlink before) · after -> $(readlink after)"
  echo "unit 06's tree (before/ = after/ -> ../c10-unit06/after): $(python3 -I -B harness/chk07.py hash before) · ../c10-tiffinbox: $(python3 -I -B harness/chk07.py hash ../c10-tiffinbox)"
  echo "c10-tiffinbox's git tree $(git -C "$D" rev-parse HEAD:c10-tiffinbox) · HEAD:c10-unit06/after $(git -C "$D" rev-parse HEAD:c10-unit06/after) · its status lines $(git -C "$D" status --short -- c10-tiffinbox | wc -l | tr -d ' ')"
  rm -rf $H/trees; mkdir -p $H/trees; cp -R after/ $H/trees/u06after; rm -rf $H/trees/u06after/target $H/trees/u06after/*/target
  local rc; gwait "the build" > /dev/null; mb u06after "$H/build-u06after.log" clean package -DskipTests; rc=$?
  echo "-- u06after (mvn -o clean package -DskipTests): exit $rc · Downloading lines $($G -c 'Downloading from' "$H/build-u06after.log") · $($G -E 'BUILD (SUCCESS|FAILURE)' "$H/build-u06after.log" | sed 's/\[INFO\] //')"; [ $rc = 0 ] || die "build"
  rm -rf "$H/x"; mkdir -p "$H/x"; java -Djarmode=tools -jar "$H/trees/u06after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" extract --destination "$H/x/u06after" > /dev/null || die "extract"
  local ja=$H/trees/u06after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar
  echo "BOOT-INF/lib: $(unzip -l $ja | $G -c 'BOOT-INF/lib/.*\.jar$') · Spring Security jars: $(unzip -l $ja | $G -oE 'spring-security-[a-z]+-[0-9.]+\.jar' | sort | paste -sd' ' -) · BouncyCastle jars in the anchor: $(unzip -l $ja | $G -c 'bcprov\|bouncycastle')"
  echo "the anchor's encoder: TiffinBoxSecurity.java createDelegatingPasswordEncoder $($G -c 'createDelegatingPasswordEncoder' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java) · a UserDetailsPasswordService in main sources: $($G -rl 'UserDetailsPasswordService' after/tiffinbox-web/src/main/java after/tiffinbox-core/src/main/java | wc -l | tr -d ' ') files"
  echo "the harness's BouncyCastle: bcprov-jdk18on-1.87.jar in the seed clone $([ -f "$BCJ" ] && echo yes || echo no) · its sha1 = the seed's .sha1 file: $([ "$(shasum -a 1 "$BCJ" | cut -c1-40)" = "$(cut -c1-40 "$BCJ.sha1")" ] && echo yes || echo no)"; }

XA="$U/$H/x/u06after"; HB="$U/$H/harness-classes"
compile_harness() { rm -rf "$HB"; mkdir -p "$HB"; javac -nowarn -proc:none -d "$HB" -cp "$XA/lib/*" harness/src/c10u07/Enc07.java 2>&1 | head -5
  [ -f "$HB/c10u07/Enc07.class" ] || die "the harness did not compile"
  echo "  the harness compiled: Enc07 $(md5 -q harness/src/c10u07/Enc07.java) (never in the jar); a clock call in the harness and exercise sources: $(cat harness/src/c10u07/*.java exercise/*.java exercise/*/*.java | $G -cE 'nanoTime\(|currentTimeMillis\(|Instant\.now\(|Clock\.')"; }
PWF=""
newpw() { mkdir -p "$H/run/enc/secrets"; chmod 700 "$H/run/enc/secrets"; PWF="$H/run/enc/secrets/pw"; (umask 077; openssl rand -hex 16 > "$PWF"); }
enc() { local cp="$HB:$XA/lib/*"; [ "$1" = bc ] && cp="$cp:$BCJ"; shift; java -cp "$cp" c10u07.Enc07 "$PWF" "$@" 2>&1; }

capture_enc() { newpw
  { echo "THE DEFAULT (Enc07 on the anchor's jars, BouncyCastle 1.87 on the harness class path)"; enc bc default; } > $H/out/default-raw.txt
  { echo "THE SALT"; enc bc salt; } > $H/out/salt-raw.txt
  { echo "COMPARE (with bcprov-jdk18on 1.87)"; enc bc compare; } > $H/out/compare-raw.txt
  { echo "NO BOUNCYCASTLE (the same harness, the anchor's jars only)"; enc nobc nobc; echo "-- the same with bcprov-jdk18on 1.87 on the class path:"; enc bc nobc; } > $H/out/nobc-raw.txt
  { echo "NOOP"; enc bc noop; } > $H/out/noop-raw.txt
  { echo "UPGRADE"; enc bc upgrade; } > $H/out/upgrade-raw.txt
  { echo "COST"; enc bc cost; } > $H/out/cost-raw.txt; }

# ---- shown: the fixture's demo hash, and its password REFUSED by a running TiffinBox (unit 06's tree) ---------------------------------
capture_shown() { local O=$H/out/shown-raw.txt BB=http://127.0.0.1:21460
  { echo "THE ONE FULL HASH THE LESSON SHOWS — the course's demo value (fixture md5 $(md5 -q "$FIX"))"; enc bc shown "$FIX"
    gwait "shown" > /dev/null; tb shown 21460 "$XA" > /dev/null
    echo "a running TiffinBox (unit 06's tree, port 21460), GET /revenue as:"
    echo "  Asha with the fixture's demo password -> $(demo Asha | st $BB/revenue)"
    echo "  demo with the fixture's demo password -> $(demo demo | st $BB/revenue)"
    echo "  Asha with this run's own password (the config tree's) -> $(who Asha | st $BB/revenue)"
    echo "  (neither password printed: both handed to curl on standard input from 600 files)"
    termstop shown 21460; } > "$O" 2>&1; }

capture_exercise() { local O=$H/out/exercise-raw.txt
  { echo "the exercise line: $(sed -n 3p exercise/README.md) ($(sed -n 3p exercise/README.md | wc -w | tr -d ' ') words)"
    echo "broken vs solution: $(diff exercise/solution/Ex07Users.java exercise/Ex07Users.java | $G -c '^[<>]') lines different · refused vs solution: $(diff exercise/solution/Ex07Users.java exercise/refused/Ex07Users.java | $G -c '^[<>]')"
    local sh s; for sh in bash "zsh -f"; do for s in exercise/Ex07Users.java exercise/solution/Ex07Users.java exercise/refused/Ex07Users.java; do
      echo "-- $sh exercise/check.sh <lib> <run> $s"; $sh exercise/check.sh "$XA/lib" $H/run/ex $s 2>&1; echo "   exit ${PIPESTATUS[0]}"; rm -rf $H/run/ex; done; done; } > "$O"; }

# ---- mask, check, publish ---------------------------------------------------------------------------------------------------------
NAMES=""
pub() { local n=$1 src=$2; mask07 < "$src" > "$H/out/$n.m" || die "mask $n"; python3 -I -B harness/chk07.py check "$n" "$H/out/$n.m" || die "chk07 refused $n"; NAMES="$NAMES $n"; }

if [ "$MODE" = exercise ]; then [ -d "$XA" ] || die "run ./receipts.sh first (it builds .harness/x/u06after)"; capture_exercise; pub exercise $H/out/exercise-raw.txt; cp $H/out/exercise.m .r-exercise.out; cat .r-exercise.out; exit 0; fi

capture_build > $H/out/build-raw.txt 2>&1; cat $H/out/build-raw.txt; pub build $H/out/build-raw.txt
compile_harness
capture_enc; for n in default salt compare nobc noop upgrade cost; do pub $n $H/out/$n-raw.txt; done
capture_shown; pub shown $H/out/shown-raw.txt
capture_exercise; pub exercise $H/out/exercise-raw.txt
{ echo "the gate's plants:"; python3 -I -B harness/gate07.py plant "$H/run"; echo "chk07's plants (each check run on a planted copy of its capture):"; python3 -I -B harness/chk07.py selftest $H/out; } > $H/out/plants-raw.txt 2>&1 || { cat $H/out/plants-raw.txt; die "a plant passed"; }
pub plants $H/out/plants-raw.txt
python3 -I -B harness/chk07.py plantself $H/out/plants.m || die "a plant of the plants check passed"
# the secrets gate v4 over every capture about to be published, with the run's own values still on disk (S10.6 / S10.37)
python3 -I -B harness/gate07.py scan "$H/run" $(for n in $NAMES; do echo "$H/out/$n.m"; done) || die "the secrets gate refused a capture"
for n in $NAMES; do cp "$H/out/$n.m" ".r-$n.out"; done
echo "== the captures (md5):"; for n in $NAMES; do echo "$n $(md5 -q .r-$n.out)"; done | tee $H/out/md5s.txt
echo "unit06-after-tree $(python3 -I -B harness/chk07.py hash after)" > $H/out/trees.txt
cat $H/out/trees.txt $H/out/md5s.txt > $H/out/receipts.now
if [ "$MODE" = publish ]; then cp $H/out/receipts.now receipts.md5; echo "receipts.md5 written ($(wc -l < receipts.md5 | tr -d ' ') lines)"; fi
[ -f receipts.md5 ] || die "no receipts.md5 (run ./receipts.sh publish once)"
if diff receipts.md5 $H/out/receipts.now > $H/tmp/rdiff; then echo "== every capture = published ($(wc -l < receipts.md5 | tr -d ' ') lines)"; else echo "== DIFFERENT from receipts.md5:"; cat $H/tmp/rdiff; exit 1; fi
echo "== done $(date '+%H:%M:%S') · the run's secrets deleted at exit"
