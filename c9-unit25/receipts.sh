#!/bin/bash
XPATH=$PATH                                           # the PATH you started this with: the exercise's own shells get it
export JAVA_HOME=/opt/homebrew/opt/openjdk@25        # JDK 25 on the author's Mac: point it at your JDK 25
export PATH="$JAVA_HOME/bin:$PATH"
# Course 9 · Unit 25 "Capstone: The TiffinBox Public API" - this unit's receipts. AN ANCHOR CHANGE, Section 5's first: the parent pins
# OpenTelemetry 1.68.0 (GHSA-ccrj-gw8r-854m), the contract names the pause route's Idempotency-Key header (the generated add1 gains it),
# three statuses are documented with explicit content (201, 304, 412), two route tests are added. before is a link whose text is
# ../c9-unit24/after (one hop); after/ is the frozen copy of the changed anchor. "The middle tree" = before + harness/mirror/repin.diff.
# Two runs of the capstone: "the default run" (H2, Caffeine, in-JVM buckets, no container) and "dev" (PostgreSQL, Redis, MongoDB and
# Elasticsearch by digest, --pull never, 127.0.0.1 only). Scratch copies, labelled on every capture that uses one (R.397, N3): "step (a)"
# (the middle tree + after's CustomerPauses.java), "the need-measure" (after's main sources + before's tests and spec), "the bare copy"
# (after with the 304 and the 412 documented bare - R.583's plant), "the route break" (after + harness/mirror/break.diff).
# Captures (once per run of record; their 3/3 is across the three runs, hashed in receipts.md5; lines starting "  ~" are run-variant
# and left out of the hash): advisory before repin statuses key compat capstone client keyed limited document routes dev tests spec
# census api seven surface moved keys change stale frozen exercise title (see each function).
# Ports (U25's band, 21140-21149, §P: 20900 + 10·24): 21140 after (run A; dev's JVM A; the scratch copies' regeneration) · 21141-21144
# the four dev stores · 21145 dev's JVM B · 21146 before · 21147 the middle tree · 21148 the exercise · 21149 never bound; 21280-21284 the
# anchor's five ITs (verify, run 1). Every curl --noproxy '*'.
shopt -u patsub_replacement 2> /dev/null || true
export LC_ALL=C
cd "$(dirname "$0")"
mkdir .r-lock 2> /dev/null || { echo "  *** another receipts.sh is running in this folder (.r-lock exists) - if none is, rmdir .r-lock ***"; exit 1; }
U="$PWD"; UP="$(cd .. && pwd)"; ME="$(id -un)"; G=/usr/bin/grep
C9R=${C9R:-"/Users/$ME/Downloads/Youtube Content/LearnProgrammingWithVivek/rest-apis-done-right"}   # the course's folder (briefs, research)
SEED=${SEED:-"$C9R/_research/m2-seed-c9-s4"}   # the course's Section 4 seed (it holds OpenTelemetry 1.68.0)
export C9R
RUNNO=${RUNNO:-0}                                     # the run of record's number (1, 2, 3); 0 = development
H24=61fa6ee                                           # unit 24's commit: the last that changed the anchor; every "untouched" diff is against it
DH="unix://$HOME/.orbstack/run/docker.sock"           # the docker socket, pinned (R.344): counted, the dev stores, and the ITs in verify
dk() { docker -H "$DH" "$@"; }
export DOCKER_HOST="$DH"
PIDS=""; INTR=""; mpid=""; CTRS=""
desc() { ps -axo pid=,ppid= 2> /dev/null | awk -v r="$1" '{ p[$1] = $2 } END { n = 1; q[1] = r; for (i = 1; i <= n; i++) for (c in p) if (p[c] == q[i]) { q[++n] = c; print c } }'; }
killtree() { local d; d=$(desc "$1"); kill "$1" $d 2> /dev/null || true; }
trap 'trap "" INT TERM; for p in $mpid $PIDS; do [ -z "$p" ] || killtree "$p"; done; for p in $mpid $PIDS; do if kill "$p" 2> /dev/null; then wait "$p" 2> /dev/null || true; fi; done; for c in $CTRS; do dk rm -fv "$c" > /dev/null 2>&1; done; for f in exercise/.work/*/check.run/jvm.log; do :; done; rm -rf exercise/.servers exercise/.work exercise/check.run exercise/check.build.log exercise/apply.run; [ -z "$INTR" ] || rm -f .r-*.new; rmdir .r-lock 2> /dev/null || rm -rf .r-lock; true' EXIT
trap 'INTR=1; exit 130' INT TERM
exec 3>&1
die() { echo "  *** $* ***" >&3; exit 1; }
java -version 2>&1 | $G -q 'version "25' || die "JDK 25 needed; JAVA_HOME gives: $(java -version 2>&1 | head -1)"
for t in python3 perl rsync lsof mvn md5 cmp diff find curl openssl docker git unzip patch /bin/zsh; do command -v $t > /dev/null || die "$t is needed"; done
for v in $(env | sed -n -E 's/^(TIFFINBOX_[A-Za-z0-9_]*|SPRING_[A-Za-z0-9_]*|SPRINGDOC_[A-Za-z0-9_]*|MANAGEMENT_[A-Za-z0-9_]*|SERVER_[A-Za-z0-9_]*|LOGGING_[A-Za-z0-9_]*|TESTCONTAINERS_[A-Za-z0-9_]*|AWS_[A-Za-z0-9_]*|PG[A-Z]*|DEBUG|JAVA_TOOL_OPTIONS|JDK_JAVA_OPTIONS|_JAVA_OPTIONS|MAVEN_ARGS|MAVEN_OPTS|DOCKER_CONTEXT)=.*/\1/p'); do unset "$v"; done
export no_proxy="127.0.0.1,localhost${no_proxy:+,$no_proxy}" NO_PROXY="127.0.0.1,localhost${NO_PROXY:+,$NO_PROXY}"
curlq() { curl --noproxy '*' "$@"; }
CURL=curlq
echo "c9-unit25 receipts · bash $BASH_VERSION · $(java -version 2>&1 | head -1) · $(curl --version | head -1 | cut -d' ' -f1-2) · load $(sysctl -n vm.loadavg | awk '{ print $2, $3, $4 }') · run $RUNNO"
echo "  ~ run date $(date '+%Y-%m-%d %H:%M %Z') · uptime: $(uptime | sed 's/^ *//')"

# ---- the day rule (C1, flag 1): USTART is read from a file the first act of the day wrote, never typed here ---------------------------
mkdir -p .harness
[ -s .harness/ustart ] || date +%Y-%m-%d > .harness/ustart
USTART=$(head -1 .harness/ustart)
echo "$USTART" | $G -qE '^20[0-9]{2}-[0-9]{2}-[0-9]{2}$' || die "the start day in .harness/ustart is not a date"
TODAY=$(date +%Y-%m-%d); NEXT=$(date -j -v+1d -f %Y-%m-%d "$USTART" +%Y-%m-%d)
[ "$TODAY" = "$USTART" ] || [ "$TODAY" = "$NEXT" ] || die "the day rule: this run's date $TODAY is neither the evidence's start day $USTART nor the next ($NEXT)"
ADVU="$C9R/_research/docs-$USTART/advisories-u25"
[ -s "$ADVU/fetched-at.txt" ] || die "no advisory read filed for the start day ($ADVU)"
[ "$(head -1 "$ADVU/fetched-at.txt" | cut -c1-10)" = "$USTART" ] || die "the advisory read's day ($(head -1 "$ADVU/fetched-at.txt" | cut -c1-10)) is not the start day $USTART"
echo "  ~ the day rule: USTART $USTART (read off .harness/ustart) · this run $TODAY · allowed $USTART or $NEXT"

# ---- gates before anything is built: the folder, the link, the pins, the anchor note, the static check, the prose, the exercise ----------
[ "$(ls -A | $G -vxE '\.m2-demo|\.harness|\.r-lock|\.r-.*' | paste -sd' ' -)" = 'README.md after before exercise harness receipts.md5 receipts.sh' ] || die "this folder holds another file, or misses one: $(ls -A | paste -sd' ' -)"
[ "$(ls harness | paste -sd' ' -)" = 'Gen25.java answers.tsv chk25.py dur9.py mirror norm.py ops9s3.py s925.py scrape.py tree25.py' ] || die "harness/ holds another file, or misses one: $(ls harness | paste -sd' ' -)"
[ "$(ls harness/mirror | paste -sd' ' -)" = 'break.diff compat0.diff repin.diff' ] || die "harness/mirror holds another file, or misses one"
NOTUSED="Bind.java Rec.java Limits.java Boom.java Stub.java Caller21.java bind.py rec.py reach.py seal9.py cdp.mjs cdp9.mjs chrome20.py loc9.py walk.py announce.diff remove.diff"
for f in $NOTUSED; do [ -z "$(find harness -name "$f")" ] || die "harness/: $f is an instrument this unit does not carry"; done
[ "$(ls exercise | $G -vxE '\.servers|\.work|check\.run|check\.build\.log|apply\.run' | paste -sd' ' -)" = 'README.md SOLUTION.md apply.sh break.sh check.sh' ] || die "exercise/ holds another file, or misses one: $(ls exercise | paste -sd' ' -)"
[ -L before ] && [ "$(readlink before)" = ../c9-unit24/after ] || die "before must be a link whose text is exactly ../c9-unit24/after (one hop)"
[ -d ../c9-unit24/after ] && [ ! -L ../c9-unit24/after ] || die "../c9-unit24/after must be a real folder (one hop, no chain)"
[ -d after ] && [ ! -L after ] || die "after must be a folder (the frozen copy of the changed anchor), not a link"
for t in before after; do [ -e "$t/secrets" ] || [ -e "$t/tiffinbox-web/target" ] || [ -e "$t/tiffinbox-core/target" ] || [ -e "$t/tiffinbox-client/target" ] || [ -e "$t/.m2-demo" ] || [ -e "$t/.harness" ] && die "$t holds a secrets/, a target/, a .m2-demo/ or a .harness/"; true; done
echo "  before -> $(readlink before) (one hop; pwd -P: …/$(cd before && pwd -P | sed 's#.*/\(c9-unit[0-9]*/after\)$#\1#')) · after/ a folder · no secrets/, target/, .m2-demo/ or .harness/ in either · none of: $NOTUSED"
for f in ops9s3.py norm.py scrape.py dur9.py; do [ "$(md5 -q harness/$f)" = "$(md5 -q ../c9-unit24/harness/$f)" ] || die "harness/$f is not unit 24's copy, byte for byte"; done
[ "$(sed -n '5,$p' harness/tree25.py | md5 -q)" = "$(sed -n '5,$p' ../c9-unit24/harness/tree24.py | md5 -q)" ] || die "harness/tree25.py's code is not tree24.py's"
for u in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do [ "$(md5 -q harness/dur9.py)" = "$(md5 -q ../c9-unit$u/harness/dur9.py)" ] || die "harness/dur9.py is not ../c9-unit$u's copy"; done
J9="$HOME/Desktop/PromptVidya-Automation/java9_series.py"; D9=$(md5 -q harness/dur9.py)
if [ -f "$J9" ]; then R9=$(sed -n 's/^DUR9_MD5 = "\([0-9a-f]*\)".*/\1/p' "$J9"); [ "$R9" = "$D9" ] || die "harness/dur9.py ($D9) is not java9_series.DUR9_MD5 ($R9)"; D9N="= java9_series.DUR9_MD5, read off the registry"
else D9N="(the registry is not on this machine: U01-U24's copies are the pin)"; fi
[ ! -f "$C9R/_builders/dur9_allow.py" ] || [ "$(python3 -I -c 'import ast, sys; m = ast.parse(open(sys.argv[1]).read()); a = [n for n in m.body if isinstance(n, ast.Assign)]; print("empty" if len(a) == 1 and a[0].targets[0].id == "ALLOW" and isinstance(a[0].value, ast.Dict) and not a[0].value.keys else "NOT")' "$C9R/_builders/dur9_allow.py")" = empty ] || die "C9/_builders/dur9_allow.py does not carry ALLOW = {}"
echo "  harness/dur9.py md5 $D9 = ../c9-unit01-24's copies $D9N · dur9_allow.py: ALLOW = {} · tree25.py's code = tree24.py's · ops9s3.py, norm.py, scrape.py = unit 24's"
S24=$(md5 -q ../c9-unit24/harness/s924.py); [ "$S24" = "$(awk '$1 == "file" && $2 == "harness/s924.py" { print $3 }' ../c9-unit24/receipts.md5)" ] || die "U24's s924.py is not its receipts.md5 file line"
NS=$(diff ../c9-unit24/harness/s924.py harness/s925.py | $G -c '^<' || true)
echo "  s925.py: U24's evidence s924.py ($(echo $S24 | cut -c1-8), = ../c9-unit24/receipts.md5's file line) with XU25C9 added - lines of s924.py's not in s925.py: $NS (the glue lines) · lines added $(diff ../c9-unit24/harness/s924.py harness/s925.py | $G -c '^>') · the diff's md5 $(diff ../c9-unit24/harness/s924.py harness/s925.py | md5 -q) (no equality against any _builders/ file but dur9.py and dur9_allow.py - D9)"
UA=$(awk '$1 == "after-tree" { print $2, $3 }' ../c9-unit24/receipts.md5)
[ -n "$UA" ] || die "../c9-unit24/receipts.md5 has no after-tree line"
pin() { local nm=$1 dir=$2 got want; got=$(python3 -I harness/tree25.py "$dir/") || die "$dir's tree could not be hashed"
  want=$(awk -v n="$nm" '$1 == n { print $2, $3 }' receipts.md5)
  [ -n "$want" ] || { [ -n "${NOPIN:-}" ] && { echo "  $dir/: $got (NOPIN: no $nm line yet)"; return 0; }; die "receipts.md5 has no $nm line"; }
  if [ "$nm" = before-tree ]; then [ "$want" = "$UA" ] || die "receipts.md5's $nm line ($want) is not ../c9-unit24/receipts.md5's after-tree line ($UA)"; fi
  [ "$got" = "$want" ] || die "R.211: $dir/'s tree is $got, the pin in receipts.md5 is $want - the tree moved"
  echo "  $dir/: python3 -I harness/tree25.py $dir/ -> $got = receipts.md5's $nm line$( [ "$nm" = before-tree ] && echo " = ../c9-unit24/receipts.md5's after-tree line")"; }
pin before-tree before; pin after-tree after
AD=$(diff -rq -x .m2-demo -x target -x secrets -x .harness after ../c9-tiffinbox 2>&1 || true)
echo "  after/ against the live anchor (the start note): $( [ -z "$AD" ] && echo 'diff -rq empty - the anchor today' || echo 'they differ, or the anchor is not beside this folder - this unit pins its own frozen trees' )"
HF="harness/chk25.py harness/s925.py harness/tree25.py harness/dur9.py harness/ops9s3.py harness/norm.py harness/scrape.py harness/answers.tsv harness/Gen25.java harness/mirror/repin.diff harness/mirror/break.diff harness/mirror/compat0.diff exercise/break.sh exercise/check.sh exercise/apply.sh"
for f in $HF; do w=$(awk -v n="$f" '$1 == "file" && $2 == n { print $3 }' receipts.md5); [ -n "$w" ] || { [ -n "${NOPIN:-}" ] && continue; die "receipts.md5 has no file line for $f"; }
  [ "$(md5 -q "$f")" = "$w" ] || { [ -n "${NOPIN:-}" ] && { echo "  $f: md5 $(md5 -q "$f") differs from the published $w (NOPIN: development)"; continue; }; die "$f is not the published file (md5 $(md5 -q "$f"), receipts.md5 $w)"; }; done
echo "  the harness and the exercise's files: $(echo $HF | wc -w | tr -d ' ') files, each md5 = its receipts.md5 file line"
ST=$(python3 -I -B harness/chk25.py static after before) || die "static: $(printf '%s\n' "$ST" | $G '^FAIL' | head -3 | paste -sd';' -)"
STMD5=$(printf '%s\n' "$ST" | md5 -q)
echo "  static (harness/chk25.py static after before; reads before/, after/, this folder and git objects of $H24 only - flag 18): $(printf '%s\n' "$ST" | $G -c '^ok ') checks, FAIL 0 · its output md5 $STMD5"
SPT=$(python3 -I -B harness/scrape.py selftest) || die "scrape.py's self-test: $SPT"
echo "  $SPT"
PROSE='README.md exercise/README.md exercise/SOLUTION.md'
DW=$(python3 -I -B harness/s925.py harness/dur9.py $PROSE) || die "the prose gate did not run (or its self-test failed): $(printf '%s\n' "$DW" | tail -3 | paste -sd';' -)"
printf '%s\n' "$DW" | tail -1 | $G -qE '^self-test: [0-9]+ cases · XFAM_S9S1 [0-9]+ families · U19 [0-9]+ families · U20 [0-9]+ families · U21 [0-9]+ families · U22 [0-9]+ families · U23 [0-9]+ families · U24 [0-9]+ families · U25 [0-9]+ families · refused: 0$' || die "a refused word or reading in this unit's prose: $(printf '%s\n' "$DW" | $G ' line ' | head -4 | paste -sd';' -)"
printf '%s\n' "$DW" | tail -2 | sed 's/^/  prose (s925, per sentence): /'
PH=$($G -rnE 'PLACEHOLDER|\{\{[a-z]+\}\}|\bTODO\b|\bTBD\b|\bFIXME\b|<measure>' README.md exercise/README.md exercise/SOLUTION.md | cut -c1-100 | head -2 | paste -sd';' -)
[ -z "$PH" ] || die "a placeholder in this unit's prose or exercise: $PH"
GL=$(python3 -I -B harness/chk25.py gloss README.md) || die "the gloss: $(printf '%s\n' "$GL" | $G '^FAIL' | head -3 | paste -sd';' -)"
echo "  the gloss: $(printf '%s\n' "$GL" | $G -c '^ok ') checks, FAIL 0 ($(printf '%s\n' "$GL" | $G '^GLOSS ' | sed 's/^GLOSS //'))"
HOOK=$(python3 -I -B harness/chk25.py hook) || die "the hook could not be extracted"; EXQ=$(python3 -I -B harness/chk25.py exq) || die "the exercise line could not be extracted"
[ "$($G -cF -- "$HOOK" README.md)" -ge 1 ] || die "README.md: the hook (S5B's Unit 25 Hook line), byte for byte"
$G -qxF -- "**Your turn:** ${EXQ#Your turn: }" exercise/README.md || die "exercise/README.md: the spoken exercise line"
HW=$(printf '%s\n' "$HOOK" | wc -w | tr -d ' '); EW=$(printf '%s\n' "${EXQ#Your turn: }" | wc -w | tr -d ' ')
[ "$EW" -le 25 ] && [ "$HW" -le 25 ] || die "a spoken line over 25 words (exercise $EW, the hook $HW)"
echo "  the hook ($HW words) and the exercise's line ($EW words after 'Your turn:', $(printf '%s\n' "$EXQ" | wc -w | tr -d ' ') with it), byte for byte; both extracted from S5B's Unit 25"
printf '%s\n\n%s\n' "$HOOK" "$EXQ" > .r-lock/spoken.md
SW=$(python3 -I -B harness/s925.py harness/dur9.py .r-lock/spoken.md) || die "the prose gate on the spoken lines did not run"
SWR=$(printf '%s\n' "$SW" | $G ' line ' | sed 's#.*spoken.md ##' | sort -u | paste -sd';' -)
echo "  the hook and the exercise's line through s925.py: $(printf '%s\n' "$SW" | tail -1 | sed 's/.* refused: /refused /')$( [ -n "$SWR" ] && echo " - $SWR (handed to RED: the hook and the exercise are the brief's, never edited)")"; rm -f .r-lock/spoken.md
wib() { awk '/^What it prints/ { w = 1; next } w == 1 && /^```$/ { w = 2; next } w == 2 && /^```$/ { exit } w == 2 { print }' "$1"; }
for f in exercise/README.md exercise/SOLUTION.md; do [ "$($G -c '^What it prints' "$f")" = 1 ] && [ -n "$(wib "$f")" ] || die "$f must hold one \"What it prints\" line and a block under it"; done
[ "$(wib exercise/README.md | md5 -q)" != "$(wib exercise/SOLUTION.md | md5 -q)" ] || die "R.196: the exercise's broken and solved blocks print the same"
! $G -qE '(^|[^A-Za-z0-9_.-])path=|[$][{]?path([^A-Za-z0-9_]|$)' exercise/break.sh exercise/check.sh exercise/apply.sh || die "an exercise script names a variable path (zsh): rpath"
K1='pki''ll'; K2='kill''all'; ! $G -v '^ *#' receipts.sh exercise/break.sh exercise/check.sh exercise/apply.sh | $G -qwE "$K1|$K2" || die "a script names $K1 or $K2 - every process is stopped by its pid"
$G -qxF 'dk() { docker -H "$DH" "$@"; }' receipts.sh || die "R.344: dk() must name the pinned socket"
DRL=$($G -v '^ *#' receipts.sh | $G -E 'dk (run|pull|create|start) ' | $G -vF 'DRLFORM' | $G -cvE -- '--pull never .*-p 127\.0\.0\.1:' || true)   # DRLFORM
[ "$DRL" = 0 ] || die "a docker run without --pull never and -p 127.0.0.1:, or a pull/create/start line ($DRL lines)"   # DRLFORM
NDR=$($G -v '^ *#' receipts.sh | $G -cE '^ *bg "dk run -d --pull never --name \$(CN|RN|MN|EN) ' || true); [ "$NDR" = 4 ] || die "the four dev stores' docker run lines ($NDR)"   # DRLFORM
MVL=$($G -v '^ *#' receipts.sh | $G -vF '$G -' | $G -F '$MV ')
MVA=$(printf '%s\n' "$MVL" | $G -vE -- '-pl tiffinbox-(web|client) -am' | $G -cF -- '-pl ' || true)
[ "$MVA" = 0 ] || die "R.391: a Maven build in receipts.sh with a -pl form other than '-pl tiffinbox-web -am' or '-pl tiffinbox-client -am'"
MVS=$(printf '%s\n%s\n%s\n' "$MVL" "$($G -F 'mvn ' exercise/check.sh)" "$($G -F 'mvn ' exercise/apply.sh)" | $G -cE -- ' -s | --settings ' || true); [ "$MVS" = 0 ] || die "a Maven line with -s (the central-only settings fail offline)"
GNU=$($G -v '^ *#' receipts.sh exercise/break.sh exercise/check.sh exercise/apply.sh | $G -vF 'GNUFORM' | $G -cE "sed [^|]*[0-9]~[0-9]|sed -i( |$)|sed -i ''" || true)   # GNUFORM: this line and the plant's name the forms
[ "$GNU" = 0 ] || die "R.564: a GNU-only sed form or a bare sed -i ($GNU lines)"   # GNUFORM
HID=$($G -v '^ *#' receipts.sh | $G -E '> "?\$J/[A-Za-z0-9_.-]+\.txt' | $G -cE '\|\| true|2> /dev/null' || true)
[ "$HID" = 0 ] || die "R.564: a capture-writing line hides its failure ($HID lines)"
LA=$($G -nF 'c9-tiffinbox' receipts.sh exercise/break.sh exercise/check.sh exercise/apply.sh harness/tree25.py harness/chk25.py harness/scrape.py harness/norm.py | $G -v ':[0-9]*: *#' | $G -vF 'AD=$(diff -rq' | $G -vF 'AD1=$(diff -rq' | $G -vF 'MDB=$(find' | $G -vF "\$G -nF 'c9-tiffinbox'" | $G -vF 'LIVE_ANCHOR_PLANT' | $G -vF 'GITDIFF' | $G -vF 'ENDCHECK' | wc -l | tr -d ' ')
[ "$LA" = 0 ] || die "flag 18: a line of the receipts, the exercise or the harness reads the live anchor outside the start note, the end check, the git diff and the H2-file sweep"
BLD=$($G -v '^ *#' receipts.sh | $G -F '_builders/' | $G -vF 'dur9_allow.py' | wc -l | tr -d ' '); [ "$BLD" = 0 ] || die "D9: receipts.sh names a _builders/ file other than dur9_allow.py"
echo "  static: no kill by name; every docker call on the pinned socket, every docker run --pull never and 127.0.0.1 only (the four stores); R.391's Maven forms only, no -s; R.564: no GNU sed form, no hidden capture step; the live anchor read only by the start note, the end check, the git diff and the H2-file sweep; no _builders/ file but dur9_allow.py (D9)"
mask() { awk -v u="$U" -v up="$UP" -v hm="$HOME" -v me="$ME" '
  function lit(x) { gsub(/[][\\.^$*+?(){}|\/]/, "\\\\&", x); return x }
  function enc(x) { gsub(/ /, "%20", x); return x }
  BEGIN { P = lit(u); Q = lit(up); H = lit(hm); PE = lit(enc(u)); QE = lit(enc(up)); M = "(^|[^A-Za-z0-9_])" lit(me) "([^A-Za-z0-9_]|$)" }
  { gsub(PE, "…"); gsub(P, "…"); gsub(QE, "…/.."); gsub(Q, "…/.."); gsub(H, "~")
    gsub(/ in [0-9.]+ seconds \(process running for [0-9.]+\)/, " in <t> (process running for <t>)")
    gsub(/\(execution time [0-9:.]+s\)/, "(execution time <t>)")
    gsub(/Total time: +[0-9.:]+ [a-z]+/, "Total time: <t>")
    gsub(/Time elapsed: [0-9.]+ s/, "Time elapsed: <t>")
    gsub(/\[ *[0-9.:]+ (s|min)\]/, "[<t>]")
    gsub(/[0-9]+ ms/, "<t>")
    gsub(/pid [0-9]+/, "pid <n>")
    gsub(/[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}(:[0-9]{2}(\.[0-9]+)?)?( ?[A-Z]{3,4}|Z|[+-][0-9:]+)?(\[[A-Za-z_\/]+\])?/, "<time>")
    gsub(/c9u25-[a-z-]*[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/, "<key>")
    gsub(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/, "<uuid>")
    gsub(/127\.0\.0\.1:21[0-9][0-9][0-9]/, "127.0.0.1:<port>")
    gsub(/\$\$SpringCGLIB\$\$[0-9]+/, "$$SpringCGLIB$$N")
    gsub(/refill period [0-9]+[a-z]+/, "refill period <p>")
    gsub(/[A-Z][a-z][a-z], [0-9][0-9] [A-Z][a-z][a-z] [0-9][0-9][0-9][0-9] [0-9][0-9]:[0-9][0-9]:[0-9][0-9] GMT/, "<date>")
    gsub(/[Rr]etry-[Aa]fter: [0-9]+/, "Retry-After: <s>")
    gsub(/[Rr]etry-[Aa]fter [0-9]+/, "Retry-After <s>")
    while (match($0, M)) { pre = substr($0, 1, RSTART - 1); s = substr($0, RSTART, RLENGTH); post = substr($0, RSTART + RLENGTH)
      sub(lit(me), "<user>", s); $0 = pre s post }
    print }'; }
MP=$(printf '%s\n' 'Started TiffinBoxServer in 3.1 seconds (process running for 4.2)' 'took 812 ms' '"timestamp":"2026-11-01T08:09:00.123Z"' "$U/x $HOME/y" 'Retry-After: 42' 'Date: Fri, 27 Nov 2026 10:00:00 GMT · key c9u25-retry-62cd547a-8da7-4f2c-ac9b-e4db970ce097 · 62cd547a-8da7-4f2c-ac9b-e4db970ce097' 'rate limit: capacity 1000 per refill period 1m' | mask)
[ "$(printf '%s\n' "$MP" | paste -sd'|' -)" = 'Started TiffinBoxServer in <t> (process running for <t>)|took <t>|"timestamp":"<time>"|…/x ~/y|Retry-After: <s>|Date: <date> · key <key> · <uuid>|rate limit: capacity 1000 per refill period <p>' ] || die "the mask's self-test: $(printf '%s\n' "$MP" | paste -sd'|' -)"
echo "  masks: the log mask masked a Started line's times, a millisecond count, a timestamp, the folders, the home, a Retry-After value, an HTTP date, a minted key, a uuid and the refill period (self-test)"
CURLSET=../c5-unit11/curlset.sh
[ "$(md5 -q $CURLSET)" = bfa34552cb762f099b6a389386324468 ] || die "$CURLSET is not c5-unit11's comparison set"
S466=$(sed -n "s/^S466=\([0-9a-f]*\).*/\1/p" ../c7-unit31/receipts.sh); [ ${#S466} = 32 ] || die "the seven's md5 could not be read off ../c7-unit31/receipts.sh"
U24V=$(sed -n '/<!-- values: begin -->/,/<!-- values: end -->/p' ../c9-unit24/README.md)
U24SURF=$(printf '%s\n' "$U24V" | $G -E '^surface: ' | $G -oE 'after=[0-9a-f]{8}' | cut -d= -f2)
[ "$(printf '%s\n' "$U24V" | $G -E '^seven: ' | $G -oE 'seven=[0-9a-f]{8}' | cut -d= -f2)" = "$(echo $S466 | cut -c1-8)" ] && [ ${#U24SURF} = 8 ] || die "U24's README values block does not carry the seven and the old surface's after value"
echo "  the seven: expected $S466 (../c7-unit31/receipts.sh's S466= line, = U24's values block) · the old surface by count: expected U24's after=$U24SURF (U24's values block; its before value is U24's own baseline, not this unit's - D8)"

# ---- docker, ports, the guard: the baselines ---------------------------------------------------------------------------------------------
dk info > /dev/null 2>&1 || die "docker -H $DH info failed (R.344)"
NI0=$(dk images -q --no-trunc 2> /dev/null | sort -u | wc -l | tr -d ' '); VOL0=$(dk volume ls -q 2> /dev/null | wc -l | tr -d ' '); CT0=$(dk ps -a --format '{{.Names}}' 2> /dev/null | sort | paste -sd, -)
[ -z "$(dk ps -aq --filter label=org.testcontainers=true 2> /dev/null)" ] || die "a Testcontainers container exists before the run"
[ -z "$(dk ps -aq --filter name=c9u25- 2> /dev/null)" ] || die "a c9u25-* container exists before the run"
listeners() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2> /dev/null | wc -l | tr -d ' '; }
BAND="21140 21141 21142 21143 21144 21145 21146 21147 21148 21149"
NEVER="21149 21110 21111 21112 21113 21114 21115 21116 21117 21118 21120 21121 21122 21123 21124 21125 21126 21127 21128 21129 21130 21131 21132 21133 21134 21135 21136 21137 21138 21139"
ITP="21280 21281 21282 21283 21284"
PORTS="18881 18882 18883 18884 $BAND $NEVER $ITP"
for p in $PORTS; do [ "$(listeners $p)" = 0 ] || die "something already listens on $p - this unit's ports must be free"; done
for p in $BAND $ITP; do [ -z "$(lsof -nP -iUDP:$p 2> /dev/null)" ] || die "UDP $p is bound"; done
guard() { local r; r=$(pgrep -fl "^/bin/(ba)?sh (\./|.*/)(receipts|runrec)[.]sh" 2> /dev/null | $G -v "^$$ " || true)
  [ -z "$(pgrep -fl "^/opt/homebrew/bin/bash (\./|.*/)?receipts[.]sh" 2> /dev/null | $G -v "^$$ " || true)" ] || r="$r a bash 5 receipt"
  local l1; l1=$(sysctl -n vm.loadavg | awk '{ print $2 }')
  [ -z "$r" ] || die "S9.17: another receipt runs ($r) before $1 - this run stops; wait for it, never kill it"
  local w=0; while ! awk -v l="$l1" 'BEGIN { exit !(l < 20) }'; do
    [ -n "${GUARD0:-}" ] || die "R.480: load1 $l1 is not below 20 at the launch"
    w=$((w + 1)); [ $w -lt 900 ] || die "R.480: load1 stayed at or above 20 before $1"; sleep 1; l1=$(sysctl -n vm.loadavg | awk '{ print $2 }'); done
  [ -n "${GUARD0:-}" ] || echo "  the launch: load1 $l1 (below 20, R.480)" >&3
  GUARD0=1
  for p in $BAND; do if echo " ${MINE:-} " | $G -qF " $p "; then continue; fi; [ "$(listeners $p)" = 0 ] || die "guard before $1: something listens on $p that this run did not start"; done
  [ -z "${QG:-}" ] && echo "  guard before $1: no other receipt · load1 below 20$( [ $w = 0 ] || echo " after $w checks at or above 20 (waited, never killed)") · the band free" >&3; true; }
guard "the run"
echo "  docker: -H $(printf '%s' "$DH" | sed "s#$HOME#~#") (pinned) · images $NI0 · volumes $VOL0 · containers [$CT0] · no Testcontainers or c9u25-* container · ports free (21149, 21110-21139 and 21280-21284 included)"
ANCP=""; ANX=":(exclude)c9-tiffinbox"; [ -d ../c9-tiffinbox ] && { ANCP=c9-tiffinbox; ANX=""; }   # GITDIFF: run 3 moves the clone's anchor aside; then the pathspec leaves it out
GD0=$(git -C "$UP" diff --stat $H24 -- c9-unit01 c9-unit02 c9-unit03 c9-unit04 c9-unit05 c9-unit06 c9-unit07 c9-unit08 c9-unit09 c9-unit10 c9-unit11 c9-unit12 c9-unit13 c9-unit14 c9-unit15 c9-unit16 c9-unit17 c9-unit18 c9-unit19 c9-unit20 c9-unit21 c9-unit22 c9-unit23 c9-unit24 | wc -l | tr -d ' ')   # GITDIFF
[ "$GD0" = 0 ] || die "git diff --stat $H24 over c9-unit01..24 is not empty ($GD0 lines)"
echo "  git diff --stat $H24 -- c9-unit01..24: empty (the start; ${ANCP:-the anchor moved aside})"

# ---- the trees copied and built offline: before, the middle tree, after WITH their tests; the scratch copies -----------------------------
M2="$PWD/.m2-demo"
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is missing"; cp -cR "$SEED" "$M2" 2> /dev/null || cp -R "$SEED" "$M2" || die "the seed could not be copied"; fi
NF0=$(find "$M2" -type f -not -path '*/com/tiffinbox/*' | wc -l | tr -d ' '); NB0=$(find "$M2" -type f -not -path '*/com/tiffinbox/*' -print0 | xargs -0 stat -f %z | awk '{ s += $1 } END { printf "%d", s }')
CO=$(find "$M2" -name _remote.repositories -print0 | xargs -0 $G -l 'central-only' | wc -l | tr -d ' ')
[ "$CO" = 0 ] || die "$CO _remote.repositories files in the seed copy still name central-only"
echo "  .m2-demo (a copy of the seed m2-seed-c9-s4): files $NF0 · bytes $NB0 (TiffinBox's own installed jars left out) · _remote.repositories naming central-only: $CO"
for d in before mid after stepa need bare brk brk0 cspec tests vmid run work home static-copy dev; do rm -rf .harness/$d; done
mkdir -p .harness/home .harness/run .harness/work .harness/dev
printf '%s\n' 'checks.disable=true' > .harness/home/.testcontainers.properties
copy() { rsync -a --exclude target --exclude secrets --exclude .m2-demo "$1/" "$2/"; }
JL=(-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8)
RE=0
bg() { RE=0; (eval "$1") > "$2" 2>&1 < /dev/null & mpid=$!; wait "$mpid" || RE=$?; mpid=""; }
offl() { [ "$($G -cE 'Download(ing|ed) from ' "$1" || true)" = 0 ] || die "$1: Maven's log says it downloaded (offline: no)"; }
XD=tiffinbox-web/target/extracted
MV="env \"MAVEN_OPTS=-Duser.home=../home -Dstdout.encoding=UTF-8\" HOME=\"$U/.harness/home\" perl -e '\$SIG{INT}=\"DEFAULT\"; alarm 1200; exec @ARGV' mvn -o -B -Dmaven.repo.local=\"\$M2\""
AL="-DargLine=-Duser.language=en -Duser.country=US -Dstdout.encoding=UTF-8 -Duser.home=../../home"
WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
WT=tiffinbox-web/src/test/java/com/tiffinbox/web
CT=tiffinbox-client/src/test/java/com/tiffinbox/client
SPEC=tiffinbox-web/src/test/resources/openapi/tiffinbox.json
GEN=tiffinbox-client/target/generated-sources/openapi
printf '%s\n' 'dependency:build-classpath' 'dependency:tree' > .harness/goals.txt   # the goals, through a file (the install guard's words stay off command lines)
GCP=$(sed -n 1p .harness/goals.txt); GTR=$(sed -n 2p .harness/goals.txt)
extract() { bg "cd .harness/$1 && perl -e '\$SIG{INT}=\"DEFAULT\"; alarm 120; exec @ARGV' java -Djarmode=tools -jar tiffinbox-web/target/tiffinbox-web-1.0.0.jar extract --destination $XD" .harness/extract-$1.log
  [ "$RE" = 0 ] || die ".harness/$1: the jar's extract failed"; }
copy before .harness/before; copy before .harness/mid; copy after .harness/after
patch -s -p1 -d .harness/mid < harness/mirror/repin.diff || die "harness/mirror/repin.diff did not apply to a copy of before"
for t in before mid after; do guard "the build of $t"
  bg "cd .harness/$t && DOCKER_HOST=unix:///nonexistent/docker.sock $MV \"$AL\" clean package" .harness/build-$t.log
  [ "$RE" = 0 ] || { tail -30 .harness/build-$t.log | mask >&3; [ $t = mid ] && die "THE HOLD RULE (second branch): the middle tree does not build green offline - no anchor write"; die ".harness/$t did not build offline (exit $RE)"; }; offl .harness/build-$t.log; extract $t
  bg "cd .harness/$t && $MV $GCP -pl tiffinbox-client -am -Dmdep.includeScope=test -Dmdep.outputFile=\"$U/.harness/cp-$t.txt\"" .harness/cp-$t.log
  [ "$RE" = 0 ] && [ -s .harness/cp-$t.txt ] || die "the client module's test class path of $t"; done
echo "  built before, the middle tree and after offline WITH their tests, Docker-free (mvn -o clean package, the whole reactor, exit 0 each, Downloading/Downloaded from: 0) - the JVMs run these builds' jars; the generated client's caller runs on each tree's client test class path"
copy .harness/mid .harness/stepa; cp after/$WEB/CustomerPauses.java .harness/stepa/$WEB/CustomerPauses.java
copy after .harness/need; rm -rf .harness/need/tiffinbox-web/src/test .harness/need/tiffinbox-client/src/test; cp -R before/tiffinbox-web/src/test .harness/need/tiffinbox-web/src/test; cp -R before/tiffinbox-client/src/test .harness/need/tiffinbox-client/src/test
copy after .harness/bare
python3 -I - .harness/bare/$WEB/CustomerReads.java .harness/bare/$WEB/CustomerPatches.java <<'PY' || die "the bare copy could not be written"
import sys, re
r = open(sys.argv[1], encoding="utf-8").read(); a = ', description = "Not Modified: If-None-Match names the current tag; no body", content = @Content())'
assert r.count(a) == 1; open(sys.argv[1], "w", encoding="utf-8").write(r.replace(a, ', description = "Not Modified: If-None-Match names the current tag; no body")'))
p = open(sys.argv[2], encoding="utf-8").read(); n = len(re.findall(r'@ApiResponse\(responseCode = "412", description = "Precondition failed: If-Match does not name the current tag", content = @Content\(mediaType = "application/problem\+json",\n.*?\)\)\)\n', p, re.S))
assert n == 2; p = re.sub(r'(@ApiResponse\(responseCode = "412", description = "Precondition failed: If-Match does not name the current tag"), content = @Content\(mediaType = "application/problem\+json",\n.*?\)\)\)\n', r'\1)\n', p, flags=re.S)
open(sys.argv[2], "w", encoding="utf-8").write(p)
PY
copy after .harness/brk; patch -s -p1 -d .harness/brk < harness/mirror/break.diff || die "harness/mirror/break.diff did not apply to a copy of after"
copy after .harness/cspec; cp before/$SPEC .harness/cspec/$SPEC
for s in stepa bare; do guard "the scratch jar $s"
  bg "cd .harness/$s && DOCKER_HOST=unix:///nonexistent/docker.sock $MV -DskipTests clean package -pl tiffinbox-web -am" .harness/build-$s.log
  [ "$RE" = 0 ] || { tail -20 .harness/build-$s.log | mask >&3; die "the scratch copy $s did not build"; }; offl .harness/build-$s.log; extract $s; done
echo "  the scratch jars: step (a) (the middle tree + after's CustomerPauses.java) and the bare copy (after with the 304 and the 412 documented bare), -DskipTests clean package -pl tiffinbox-web -am, exit 0 each"
B() { echo "http://127.0.0.1:$1"; }
J=.harness/work
ALP='%m %U%q %s %b key=%{Idempotency-Key}i'
CAP5=--tiffinbox.rate-limit.capacity=5   # the harness's short capacity (the cap5 starts and the two-JVM leg only, labelled)
LOGK=--logging.level.tiffinbox.idempotency=debug
# tb LABEL PORT TREE [args]: TiffinBox from TREE's extracted jar, from its own run folder with a generated token (0600, never printed),
# H2 in memory unless "dev" is named; waited for by its Started line; Tomcat's access log on (the key column: the header's value).
tb() { local label=$1 port=$2 tree=$3 run=.harness/run/$1 i=0; shift 3
  QG=1 guard "TiffinBox $label"
  for q in $NEVER; do [ "$(listeners $q)" = 0 ] || die "$q must stay free (TCP)"; done
  [ "$(listeners $port)" = 0 ] && [ -z "$(lsof -nP -iUDP:$port 2> /dev/null)" ] || die "$port is bound before $label"
  rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox"
  (umask 077 && printf '%s\n' "$(openssl rand -hex 16)" > "$run/secrets/tiffinbox/shutdown-token") || die "the token was not written"
  [ -z "${DEVRUN:-}" ] || (umask 077 && printf 'jdbc:postgresql://127.0.0.1:21141/tiffinbox?user=tiffinbox&password=%s\n' "$PW" > "$run/secrets/tiffinbox/jdbc-url") || die "the URL was not written"
  local x="$U/.harness/$tree/$XD"
  local ax=(--server.tomcat.accesslog.enabled=true "--server.tomcat.accesslog.directory=$U/$run" --server.tomcat.accesslog.prefix=access --server.tomcat.accesslog.suffix=.log --server.tomcat.accesslog.rotate=false --server.tomcat.accesslog.buffered=false "--server.tomcat.accesslog.pattern=$ALP")
  local main=com.tiffinbox.web.TiffinBoxServer
  echo "java -cp <$tree's jar> $main --tiffinbox.port=$port <the access log> $*" > "$run/cmd"
  (cd "$run" && exec perl -e '$SIG{INT}="DEFAULT"; alarm 1200; exec @ARGV' java "${JL[@]}" -cp "$x/tiffinbox-web-1.0.0.jar:$x/lib/*" $main --tiffinbox.port="$port" "${ax[@]}" "$@" > jvm.log 2>&1) &
  local p=$!; echo $p > "$run/pid"; PIDS="$PIDS $p"; MINE="${MINE:-} $port"
  while ! $G -q -E 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2> /dev/null; do kill -0 $p 2> /dev/null || { tail -25 "$run/jvm.log" | mask >&3; die "$label exited before its Started line"; }; i=$((i + 1)); [ $i -lt 1800 ] || die "$label: no Started line"; sleep 0.1; done
  local lab="harness-free"; case "$tree" in stepa) lab="step (a), a scratch jar" ;; bare) lab="the bare copy, a scratch jar" ;; mid) lab="the middle tree, harness-free" ;; esac
  echo "  $label up on $port ($( [ -n "${DEVRUN:-}" ] && echo '"dev"' || echo H2), $tree's jar, $lab, the access log on) · $($G -oE 'rate limit: capacity [0-9]+ per refill period [A-Za-z0-9]+.*' "$run/jvm.log" | head -1 | cut -c1-150)"; }
tbstop() { local label=$1 port=$2 run=.harness/run/$1 p i=0 how="POST /shutdown"; p=$(cat "$run/pid")
  if kill -0 "$p" 2> /dev/null; then printf 'X-Shutdown-Token: %s\n' "$(head -1 "$run/secrets/tiffinbox/shutdown-token")" | $CURL -s -o /dev/null --max-time 5 -H @- -X POST "$(B $port)/shutdown" || true; fi
  while kill -0 "$p" 2> /dev/null; do i=$((i + 1)); [ $i = 120 ] && { kill "$p" 2> /dev/null; how="its recorded pid (SIGTERM)"; }; [ $i -lt 500 ] || { kill -9 "$p" 2> /dev/null; break; }; sleep 0.05; done
  wait "$p" 2> /dev/null || true; PIDS=$(echo " $PIDS " | sed "s/ $p / /g"); MINE=$(echo " ${MINE:-} " | sed "s/ $port / /g")
  [ "$(listeners $port)" = 0 ] || die "$label: something still listens on $port"
  echo "  budget | $label: requests under /api/v1/ (its access log): $(cat $run/access*.log | $G -cE '^[A-Z]+ /api/v1/' || true) · the highest in one minute $(python3 -I -B harness/chk25.py perminute $run/access.log $run/jvm.log) · refusal lines: $($G -c 'rate limit: refused' $run/jvm.log || true) · $($G -oE 'rate limit: capacity [0-9]+' $run/jvm.log | head -1)"
  [ -z "${QUIET:-}" ] && echo "  $label stopped by $how"; true; }
NCAPS=0; unpub=""; VALS=""
must() { local f; for f in "$@"; do test -s "$f" || die "R.564: $f is empty or missing"; done; }
cap() { local nm=$1; shift
  if [ -n "${DEVCAPS:-}" ] && ! echo " $DEVCAPS " | $G -qF " $nm "; then return 0; fi   # development only: a run of record sets no DEVCAPS
  "$@" > .harness/cap-$nm.raw 2>&1 || true
  $G -q '^  \*\*\* ' .harness/cap-$nm.raw && { cat .harness/cap-$nm.raw >&3; die "$nm stopped (above)"; }
  mask < .harness/cap-$nm.raw > .r-$nm.new
  sed 's/^/  | /' .r-$nm.new | cut -c1-260
  local o e=0; o=$(python3 -I -B harness/chk25.py "$nm" .r-$nm.new) || e=$?
  printf '%s\n' "$o" | $G -v '^VALUES ' > .harness/chk-$nm.out || true
  printf '  chk25 %s: %s checks, FAIL %s\n' "$nm" "$($G -c '^ok ' .harness/chk-$nm.out || true)" "$($G -c '^FAIL ' .harness/chk-$nm.out || true)"
  if [ $e != 0 ] && $G -q '^FAIL HOLD' .harness/chk-$nm.out; then $G '^FAIL' .harness/chk-$nm.out | head -8 >&3; die "THE HOLD RULE: a moved line (expected zero) or a red middle tree - no anchor write; captures to C9/_held/"; fi
  [ $e = 0 ] || { $G '^FAIL' .harness/chk-$nm.out | head -8 >&3; [ -n "${DEVCAPS:-}${NOPIN:-}" ] && { echo "  (development: $nm's check failed, the run goes on)"; unpub="$unpub $nm"; } || die "$nm: its check failed (harness/chk25.py)"; }
  VALS="$VALS${VALS:+
}$nm: $(printf '%s\n' "$o" | sed -n 's/^VALUES //p')"
  local h p; h=$(python3 -I -B harness/chk25.py hashable "$nm" .r-$nm.new | md5 -q); p=$(awk -v n="$nm" '$1 == n { print $2 }' receipts.md5)
  if [ -z "$p" ]; then printf '  %-12s md5 %s  (no published hash)\n' "$nm" "$h"; unpub="$unpub $nm"
  elif [ "$p" = "$h" ]; then printf '  %-12s md5 %s  = published\n' "$nm" "$h"
  else printf '  %-12s md5 %s  DIFFERS from the published %s\n' "$nm" "$h" "$p"; [ -n "${NOPIN:-}" ] || die "$nm is not the published capture - diff .r-$nm.new against .r-$nm.out"; unpub="$unpub $nm"; fi
  NCAPS=$((NCAPS + 1)); }
surefire() { python3 -I - "$1" "$2" <<'PY'
import sys, glob, xml.etree.ElementTree as E
t = [0, 0, 0, 0]
fs = glob.glob(sys.argv[1] + "/TEST-*.xml")
if not fs: print("  %s | REFUSED: no Surefire XML in %s" % (sys.argv[2], sys.argv[1])); sys.exit(1)
for f in fs:
    r = E.parse(f).getroot()
    for i, k in enumerate(("tests", "failures", "errors", "skipped")):
        t[i] += int(r.get(k) or 0)
print("  %s | tests %d failures %d errors %d skipped %d" % ((sys.argv[2],) + tuple(t)))
for f in sorted(fs):
    r = E.parse(f).getroot()
    print("  %s | class %s | tests %s failures %s errors %s skipped %s" % (sys.argv[2], r.get("name").split(".")[-1], r.get("tests"), r.get("failures"), r.get("errors"), r.get("skipped")))
PY
}
redlist() { python3 -I - "$1" "$2" <<'PY'
import sys, glob, xml.etree.ElementTree as E
red = []; fs = glob.glob(sys.argv[1] + "/TEST-*.xml")
if not fs: print("  %s | REFUSED: no Surefire XML" % sys.argv[2]); sys.exit(1)
t = 0
for f in fs:
    r = E.parse(f).getroot(); t += int(r.get("tests") or 0)
    for tc in r.iter("testcase"):
        if tc.find("failure") is not None or tc.find("error") is not None: red.append("%s.%s" % (r.get("name").split(".")[-1], tc.get("name")))
classes = sorted(set(x.split(".")[0] for x in red))
print("  %s | tests %d · red %d in %d classes: %s" % (sys.argv[2], t, len(red), len(classes), " ".join(classes) or "none"))
for x in sorted(red): print("  %s | red %s" % (sys.argv[2], x))
PY
}
itsum() { python3 -I -c 'import sys, glob, xml.etree.ElementTree as E
fs = glob.glob(sys.argv[1] + "/*/target/surefire-reports-it/TEST-*.xml") + glob.glob(sys.argv[1] + "/*/target/failsafe-reports/TEST-*.xml"); t = [0, 0, 0]
for f in fs:
    r = E.parse(f).getroot()
    for i, k in enumerate(("tests", "failures", "errors")): t[i] += int(r.get(k) or 0)
print("Tests run: %d, Failures: %d, Errors: %d in %d IT classes" % (t[0], t[1], t[2], len(fs)))' "$1"; }
reactor() { $G -E '^\[INFO\] TiffinBox[A-Za-z ]* \.+ (SUCCESS|FAILURE|SKIPPED)' "$1" | sed -E 's/ \.+ / ... /; s/\[ *[0-9.:]+ (s|min)\]//; s/^\[INFO\] /  reactor: /; s/ *$//'; }
send() { python3 -I -B harness/chk25.py send "$2" "$3" "$J/sent-$1.txt" ".harness/keys"; }
gen() { local tree=$1 port=$2 mode=$3 run=$4; java "${JL[@]}" "-Dgen.run=$run" -cp "$(cat .harness/cp-$tree.txt):$U/.harness/$tree/tiffinbox-client/target/classes" harness/Gen25.java "$(B $port)" $mode 2>&1 | $G -E '^GEN ' || die "the caller printed no GEN line ($tree, $mode)"; }
scrapeto() { local port=$2 out=$3 a=$J/sc-$1-a.txt b=$J/sc-$1-b.txt i=0 st
  st=$($CURL --http1.1 -s -o $a -w '%{http_code}' "$(B $port)/actuator/prometheus")
  while :; do sleep 0.5; $CURL --http1.1 -s -o $b "$(B $port)/actuator/prometheus"
    if [ "$(python3 -I harness/scrape.py rows $a | $G -v ' /actuator/' | md5 -q)" = "$(python3 -I harness/scrape.py rows $b | $G -v ' /actuator/' | md5 -q)" ]; then break; fi
    i=$((i + 1)); [ $i -lt 20 ] || die "the scrape of $1 did not settle"; cp $b $a; done
  cp $a $out; must $out
  echo "  scrape $1 | GET /actuator/prometheus -> $st · read until two reads half a second apart agreed on the rows outside /actuator/ ($((i + 2)) reads); only _count rows are read here, no _sum, _max or bucket value"; }
census() { python3 -I - "$1/tiffinbox-web/src/main/java/com/tiffinbox/web" "$2" <<'PY'
import os, re, sys
d, side = sys.argv[1], sys.argv[2]
rows = []
for f in sorted(os.listdir(d)):
    ls = open(os.path.join(d, f), encoding="utf-8").read().splitlines()
    for i, l in enumerate(ls):
        m = re.match(r"^(public )?(final )?(abstract )?class (\w+)", l)
        if not m: continue
        ann, j = [], i - 1
        while j >= 0 and ls[j].strip().startswith("@"):
            ann.append(ls[j].strip()); j -= 1
        names = {re.match(r"@(\w+)", a).group(1) for a in ann}
        if names & {"RestController", "Controller"}: rows.append((m.group(4), bool(m.group(2)), '@Profile("dev")' in ann))
        break
if not rows: print("  census %s | REFUSED: no controller found (an empty input)" % side); sys.exit(1)
fd = sum(1 for r in rows if r[1] and not r[2]); nd = sum(1 for r in rows if not r[1] and r[2]); nf = sum(1 for r in rows if not r[1] and not r[2])
print("  census %s | controllers %d · final, default-run %d · not final, default-run %d · not final, dev-only %d" % (side, len(rows), fd, nf, nd))
PY
}
eval "$(sed -n '/^oldsurface2() {/,/^  rm -f "\$t".\*; }$/p' ../c9-unit21/receipts.sh)"
type oldsurface2 > /dev/null 2>&1 || die "oldsurface2 could not be read off ../c9-unit21/receipts.sh"
cat > .harness/reach-list.txt <<'EOF'
r01 GET /api/v1/customers/Ravi
r02 GET /api/v1/customers/Ravi H:If-None-Match={ETAG@r01}
r03 PATCH /api/v1/customers/Ravi H:If-Match={STALE} B:application/merge-patch+json={"mealsPerDay":3}
r04 PATCH /api/v1/customers/Ravi H:If-Match={STALE} B:application/json-patch+json=[{"op":"replace","path":"/mealsPerDay","value":3}]
r05 PATCH /api/v1/customers/Ravi H:If-Match={ETAG@r01} B:application/merge-patch+json={"mealsPerDay":3}
r06 GET /api/v1/customers/Ravi
r07 PATCH /api/v1/customers/Ravi H:If-Match={ETAG@r06} B:application/json-patch+json=[{"op":"replace","path":"/mealsPerDay","value":2}]
r08 PATCH /api/v1/customers/Ravi H:If-Match={ETAG@r01} B:application/merge-patch+json={"mealsPerDay":3}
r09 POST /api/v1/customers/Meera/pauses?days=1
r10 POST /api/v1/customers/Meera/pauses?days=1 H:Idempotency-Key="{K1}"
r11 POST /api/v1/customers/Meera/pauses?days=1 H:Idempotency-Key="{K1}"
r12 POST /api/v1/customers/Meera/pauses?days=2 H:Idempotency-Key="{K1}"
r13 POST /api/v1/customers/Meera/pauses?days=1 H:Idempotency-Key={K2}
r14 GET {LOC@r10}
r15 GET /api/v1/customers/Nobody/pauses/1
r16 GET /kitchen
EOF
cat > .harness/provoke-list.txt <<'EOF'
x01 GET /api/v1/customers/Ravi
p02 GET /api/v1/customers/Ravi H:If-None-Match={ETAG@x01}
x02 GET /api/v1/orders?size=2
p03 GET /api/v1/orders?size=2 H:If-None-Match={ETAG@x02}
p04 PATCH /api/v1/customers/Ravi B:application/merge-patch+json={
p05 PATCH /api/v1/customers/Ravi B:application/json-patch+json=[{"op":"test","path":"/mealsPerDay","value":99}]
p06 PATCH /api/v1/customers/Ravi H:If-Match={STALE} B:application/merge-patch+json={"mealsPerDay":3}
p07 PATCH /api/v1/customers/Ravi B:text/plain=mealsPerDay=3
p08 PATCH /api/v1/customers/Ravi B:application/merge-patch+json={"loyaltyPoints":5}
p01 POST /api/v1/customers/Meera/pauses?days=1 H:Idempotency-Key="{K1}"
EOF
apicensus() { python3 -I - "$1" before/$SPEC > "$2" <<'PY'
import sys, json, re, hashlib, http.client
port, spec = sys.argv[1], sys.argv[2]
d = json.load(open(spec))
fill = {"name": "Ravi", "id": "1"}
urls = []
for p, v in sorted(d["paths"].items()):
    if not p.startswith("/api/v1/") or "get" not in v: continue
    u = re.sub(r"\{(\w+)\}", lambda m: fill.get(m.group(1), "1"), p)
    if p == "/api/v1/billing-runs/{id}": u = "/api/v1/billing-runs/00000000-0000-0000-0000-000000000000"
    if p.endswith("/bill/signed"): u += "?expires=1&sig=x"
    urls.append(u)
urls += ["/api/v1/customers/Nobody", "/api/v1/customers?nosuch=1"]
def mask(b):
    s = b.decode("utf-8", "replace")
    s = re.sub(r'"timestamp":"[^"]*"', '"timestamp":"<masked>"', s); s = re.sub(r'"next":"[^"]*"', '"next":"<cursor>"', s)
    s = re.sub(r"(127\.0\.0\.1|localhost):\d{4,5}", r"\1:<port>", s); s = re.sub(r"expires=\d+", "expires=<masked>", s); s = re.sub(r"sig=[A-Za-z0-9_-]+", "sig=<masked>", s)
    return s
for u in urls:
    c = http.client.HTTPConnection("127.0.0.1", int(port), timeout=10); c.request("GET", u); r = c.getresponse(); b = r.read(); st = r.status
    h = {k.lower(): v for k, v in r.getheaders()}; c.close()
    et = h.get("etag"); et = "none" if et is None else (et if re.fullmatch(r'"v\d+"', et) else "<shallow tag>")
    hs = ",".join(sorted(k for k in h if k not in ("date", "keep-alive", "connection", "content-length", "transfer-encoding")))
    print("  api | GET %s -> %s %s · headers {%s} · etag %s · body %s" % (u, st, h.get("content-type"), hs, et, hashlib.md5(mask(b).encode()).hexdigest()[:12]))
PY
must "$2"; }

# ---- the JVMs whose answers several captures read (one at a time, in this order) ---------------------------------------------------------
compatside() { local side=$1 port=$2
  tb seven-$side $port $side > /dev/null
  sh $CURLSET $port .harness/run/seven-$side/secrets/tiffinbox/shutdown-token > $J/seven-$side.txt 2>&1
  must $J/seven-$side.txt
  local i=0; while kill -0 "$(cat .harness/run/seven-$side/pid)" 2> /dev/null; do i=$((i + 1)); [ $i -lt 60 ] || break; sleep 0.05; done
  QUIET=1 tbstop seven-$side $port > $J/budget-seven-$side.txt
  tb compat-$side $port $side > /dev/null
  oldsurface2 $port $J/surface-$side.txt; must $J/surface-$side.txt
  [ $side = mid ] || apicensus $port $J/api-$side.txt
  QUIET=1 tbstop compat-$side $port > $J/budget-compat-$side.txt
  [ $side = mid ] && return 0
  tb reach-$side $port $side $LOGK > /dev/null
  send reach-$side $port .harness/reach-list.txt > $J/reach-$side.txt; must $J/reach-$side.txt
  $CURL -s -o $J/412-$side.json -H 'If-Match: "v99"' -H 'Content-Type: application/merge-patch+json' --data-binary '{"mealsPerDay":3}' -X PATCH "$(B $port)/api/v1/customers/Ravi"; must $J/412-$side.json
  QUIET=1 tbstop reach-$side $port > $J/budget-reach-$side.txt
  tb cap5-$side $port $side "$CAP5" > /dev/null
  printf 'c%02d GET /api/v1/customers/Ravi\n' 1 2 3 4 5 6 > $J/cap5.txt; printf 'c07 GET /customers/Ravi\n' >> $J/cap5.txt
  send cap5-$side $port $J/cap5.txt > $J/cap5-$side.txt; must $J/cap5-$side.txt
  QUIET=1 tbstop cap5-$side $port > $J/budget-cap5-$side.txt
  tb prov-$side $port $side $LOGK > /dev/null
  send prov-$side $port .harness/provoke-list.txt > $J/prov-$side.txt; must $J/prov-$side.txt
  QUIET=1 tbstop prov-$side $port > $J/budget-prov-$side.txt; }
compatrun() { compatside before 21146; compatside mid 21147; compatside after 21140; }
# run A, the default run: ONE JVM of after on 21140, every leg in this order, the burst LAST (C12)
runA() { tb A 21140 after $LOGK > $J/A-start.txt
  local R=.harness/run/A
  { for u in /api/v1/customers/Ravi /api/v2/customers/Ravi /api/1.0/customers/Ravi /api/v1.1/customers/Ravi /customers; do
      echo "  versioned | GET $u -> $($CURL -s -o $J/A-v.b -w '%{http_code} %{content_type}' "$(B 21140)$u") · body md5 $(md5 -q $J/A-v.b | cut -c1-12) · type $(python3 -I -c 'import json,sys
try: print(json.load(open(sys.argv[1])).get("type", "-"))
except Exception: print("-")' $J/A-v.b)"; done; } > $J/A-versioned.txt
  $CURL -s -o $J/served.json "$(B 21140)/v3/api-docs"; must $J/served.json
  echo "  documented | GET /swagger-ui/index.html -> $($CURL -s -o /dev/null -w '%{http_code} %{content_type}' "$(B 21140)/swagger-ui/index.html")" > $J/A-documented.txt
  { local nx; echo "  paged | GET /api/v1/orders?size=2 -> $($CURL -s -o $J/A-p1.json -w '%{http_code}' "$(B 21140)/api/v1/orders?size=2") · items $(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(len(d["items"]), "· next present", bool(d.get("next")))' $J/A-p1.json)"
    nx=$(python3 -I -c 'import json,sys,urllib.parse; print(urllib.parse.quote(json.load(open(sys.argv[1]))["next"], safe=""))' $J/A-p1.json)
    echo "  paged | GET /api/v1/orders?size=2&cursor=<next> -> $($CURL -s -o $J/A-p2.json -w '%{http_code}' "$(B 21140)/api/v1/orders?size=2&cursor=$nx") · items $(python3 -I -c 'import json,sys; a=json.load(open(sys.argv[1])); b=json.load(open(sys.argv[2])); print(len(b["items"]), "· differ from page 1:", a["items"] != b["items"])' $J/A-p1.json $J/A-p2.json)"
    echo "  paged | GET /api/v1/orders?size=2&sort=oldest&cursor=<next> -> $($CURL -s -o $J/A-p3.json -w '%{http_code} %{content_type}' "$(B 21140)/api/v1/orders?size=2&sort=oldest&cursor=$nx") · type $(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("type"))' $J/A-p3.json)"; } > $J/A-paged.txt
  send A-etag 21140 .harness/reach-list.txt > $J/A-etag.txt; must $J/A-etag.txt
  echo "  retired | GET /customers/Ravi -> $($CURL -s -D $J/A-r.h -o $J/A-r.b -w '%{http_code} %{content_type}' "$(B 21140)/customers/Ravi") · Link $(tr -d '\r' < $J/A-r.h | sed -n 's/^[Ll]ink: //p') · type $(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("type"))' $J/A-r.b)" > $J/A-retired.txt
  gen after 21140 client "the default run" > $J/A-client.txt
  gen after 21140 keyed "the default run" > $J/A-keyed.txt
  echo "  keyed | POST /api/v1/customers/Meera/pauses?days=1 with the key UNQUOTED (curl, the refusal filed - never a call a sentence endorses) -> $($CURL -s -o $J/A-uq.b -w '%{http_code}' -X POST -H "Idempotency-Key: c9u25-$(uuidgen | tr 'A-Z' 'a-z')" "$(B 21140)/api/v1/customers/Meera/pauses?days=1") · type $(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("type"))' $J/A-uq.b)" > $J/A-unquoted.txt
  cp $R/jvm.log $J/A-jvm-before-burst.log
  scrapeto A-1 21140 $J/A-scrape-1.raw > $J/A-scrape-1.txt
  cp $R/access.log $J/A-access-before-burst.log
  # the burst: GET /api/v1/customers/Ravi until the first 429 (or 1,100 requests), LAST on this JVM (C12); read back from the access log
  python3 -I -c '
import http.client, sys
port = int(sys.argv[1]); n = 0; first = 0
for i in range(1100):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10); c.request("GET", "/api/v1/customers/Ravi"); r = c.getresponse(); r.read(); c.close(); n += 1
    if r.status == 429:
        first = n; ra = r.getheader("Retry-After"); break
print("  limited | the burst sent %d GET /api/v1/customers/Ravi requests; the first 429 at its request %d · Retry-After present: %s" % (n, first, "yes" if first and ra else "no"))
' 21140 > $J/A-burst.txt
  scrapeto A-2 21140 $J/A-scrape-2.raw > $J/A-scrape-2.txt
  QUIET=1 tbstop A 21140 > $J/A-budget.txt
  cp $R/access.log $J/A-access.log; cp $R/jvm.log $J/A-jvm.log; }

# ---- the captures ----------------------------------------------------------------------------------------------------------------------
c_advisory() {
  echo "== S9.36: the read of the evidence's start day (ADVU = _research/docs-$USTART/advisories-u25, the evidence agent's first act - C1 (a), bound by the orchestrator), before any capture"
  echo "  fetched-at $(head -1 "$ADVU/fetched-at.txt" | cut -c1-10) (the hour masked) · USTART $USTART (.harness/ustart) · read day = start day: $( [ "$(head -1 "$ADVU/fetched-at.txt" | cut -c1-10)" = "$USTART" ] && echo yes || echo NO)"
  echo "  ~ run date $TODAY (the day rule: a run of record on $USTART or the next day; a later day stops)"
  local n=0 v=0 f h; while read -r h f; do n=$((n + 1)); [ "$(md5 -q "$ADVU/$f")" = "$h" ] && v=$((v + 1)); done < <($G -vE '^\s*$' "$ADVU/MD5SUMS.txt" | awk '$2 != "MD5SUMS.txt" { print $1, $2 }')
  echo "  advisories-u25/MD5SUMS.txt: $n lines, $v verified (its own line left out)"
  echo "  tomcat page md5 $(md5 -q "$ADVU/tomcat-security-11.html") (the 11-24, 11-26, 11-27 and 11-28 reads: a1a756d985225fb5143eefd9aae3183c)"
  python3 -I - "$ADVU/spring-security-index.html" "$C9R/_research/docs-2026-11-28/advisories-s5probe/spring-security-index.html" <<'PY'
import re, sys
f = lambda p: list(dict.fromkeys(re.findall(r"CVE-\d{4}-\d+", open(p, encoding="utf-8", errors="replace").read())))
a, b = f(sys.argv[1]), f(sys.argv[2])
d = re.findall(r"((?:January|February|March|April|May|June|July|August|September|October|November|December) \d{1,2}, 20\d\d)", open(sys.argv[1], encoding="utf-8", errors="replace").read())
print("  spring.io/security | %d ids on the first page · its dates: %s · against the 2026-11-28 S5-probe read: new %d, gone %d" % (len(a), ", ".join(sorted(set(d))), len([x for x in a if x not in b]), len([x for x in b if x not in a])))
PY
  for t in before middle; do python3 -I - "$ADVU/coords-$t.txt" "$ADVU/osv-query-$t.json" "$ADVU/osv-result-$t.json" "$t" <<'PY'
import json, sys
lines = [l for l in open(sys.argv[1]).read().splitlines() if l.strip()]
q = json.load(open(sys.argv[2]))["queries"]; r = json.load(open(sys.argv[3])).get("results", [])
hit = [(x["package"]["name"], x["version"], [v["id"] for v in y["vulns"]]) for x, y in zip(q, r) if y.get("vulns")]
same = [("%s:%s" % (l.split(":")[0], l.split(":")[1]), l.split(":")[-2]) for l in lines] == [(x["package"]["name"], x["version"]) for x in q]
print("  osv %s | the filed dependency:list %d lines · queries %d · results %d · the queries = the list, line by line: %s · with vulns %d: %s" % (sys.argv[4], len(lines), len(q), len(r), "yes" if same else "NO", len(hit), "; ".join("%s %s %s" % (a, b, ",".join(c)) for a, b, c in hit) or "none"))
PY
  done
  echo "  osv | the two lists differ in: $(diff "$ADVU/coords-before.txt" "$ADVU/coords-middle.txt" | $G -E '^[<>]' | sed 's/:jar:/ /; s/:runtime$//' | paste -sd' ' -)"
  echo "  osv | the advisory, read: $(python3 -I -c 'import json,sys; v=json.load(open(sys.argv[1])); print(v["id"], v.get("database_specific",{}).get("severity"), v.get("summary"), "· affected", [a["package"]["name"] for a in v["affected"]], "· fixed", [e.get("fixed") for a in v["affected"] for r in a["ranges"] for e in r["events"] if "fixed" in e])' "$ADVU/osv-GHSA-ccrj-gw8r-854m.json")"
  echo "  this run's own dependency:list is not re-queried (no network in a receipt): the lists filed beside the read are the lists the read queried"
  local r; for r in "$ADVU/rfc9651.txt" "$C9R/_research/docs-2026-11-23/rfc9110.txt" "$C9R/_research/docs-2026-11-23/rfc9457.txt"; do echo "  rfc | $(basename "$r") $(wc -c < "$r" | tr -d ' ') B md5 $(md5 -q "$r") · filed in $(basename "$(dirname "$r")") · its title line: $(sed -n '1,30p' "$r" | $G -E '^ +[A-Z][A-Za-z ():-]+$' | $G -vE 'Abstract|Status|Copyright|Category|ISSN|Request|Internet|Obsoletes|Updates' | head -1 | sed 's/^ *//')"; done
  echo "  rfc | RFC 9651 section 3.3.3 (Strings) present in the filed text: $($G -c '^3\.3\.3\.  Strings' "$ADVU/rfc9651.txt")"
  python3 -I - "$M2" "$(sed -n 's#.*<opentelemetry.version>\(.*\)</opentelemetry.version>.*#\1#p' after/pom.xml)" <<'PY'
import os, re, sys
m2, prop = sys.argv[1], sys.argv[2]
d = os.path.join(m2, "org/springframework/boot/spring-boot-dependencies"); rows = []
for v in sorted(os.listdir(d)):
    p = os.path.join(d, v, "spring-boot-dependencies-%s.pom" % v)
    if os.path.exists(p):
        m = re.search(r"<opentelemetry.version>([^<]+)</opentelemetry.version>", open(p, encoding="utf-8").read())
        if m: rows.append((v, m.group(1)))
key = lambda s: tuple(int(x) for x in re.findall(r"\d+", s))
above = sorted({o for v, o in rows if key(o) >= key("1.67.0")}, key=key)
print("  repin | the seed's Boot BOMs: %s" % " · ".join("%s -> %s" % r for r in rows))
print("  repin | the lowest OpenTelemetry a released Boot manages at or above the fix 1.67.0: %s · after's <opentelemetry.version>: %s · equal: %s" % (above[0] if above else "none", prop, "yes" if above and above[0] == prop else "NO"))
PY
  echo "  the unit adds no artifact: BOOT-INF/lib names $(ls "$XB/lib" | wc -l | tr -d ' ') on before = $(ls "$XA/lib" | wc -l | tr -d ' ') on after"
  echo "  verdict (VERDICT.txt's Verdict line, read): $($G '^Verdict:' "$ADVU/VERDICT.txt" | cut -c1-120)"; }
c_before() {
  echo "== before (a link: ../c9-unit24/after, one hop): the counters re-derived on it (R.527), each beside U24's value"
  echo "  before | readlink before: $(readlink before) · the tree $(python3 -I harness/tree25.py before/)"
  echo "  before | BOOT-INF/lib names $(ls "$XB/lib" | wc -l | tr -d ' ') · modules $(sed -n 's#.*<module>\(.*\)</module>.*#\1#p' before/pom.xml | paste -sd' ' -)"
  echo "  before | the committed spec: $(python3 -I harness/ops9s3.py ops before/$SPEC | tail -1) · $(wc -c < before/$SPEC | tr -d ' ') B md5 $(md5 -q before/$SPEC)"
  census before before
  for p in web client; do surefire .harness/before/tiffinbox-$p/target/surefire-reports "before | tiffinbox-$p" | head -1; done
  echo "  before | the IT classes (*IT.java, by source, every module): $(find before/ -name '*IT.java' | wc -l | tr -d ' ') ($(find before/ -name '*IT.java' | sed 's#.*/##; s#\.java$##' | sort | paste -sd' ' -))"
  echo "  before | the shipped stack, read: $(for a in spring-boot spring-web tomcat-embed-core jackson-databind micrometer-core springdoc-openapi-starter-webmvc-api bucket4j_jdk17-core h2 parsson opentelemetry-api; do printf '%s ' "$(ls "$XB/lib" | $G -E "^$a-[0-9]" | sed 's/\.jar$//' | head -1)"; done)· openapi-generator $(sed -n 's#.*<openapi-generator.version>\(.*\)</openapi-generator.version>.*#\1#p' before/pom.xml)"
  echo "  before | U24's values block (read, the expectation): $(printf '%s\n' "$U24V" | $G -oE '^(before|tests|spec|surface|seven|api): .*' | $G -oE '(web=[0-9]+->[0-9]+|client=[0-9]+|lib=[0-9]+|bytes=[0-9]+->[0-9]+|census=[0-9/]+|api=[0-9]+|after=[0-9a-f]{8}|seven=[0-9a-f]{8})' | paste -sd' ' -)"; }
c_repin() {
  echo "== repin: THE MIDDLE TREE (before + harness/mirror/repin.diff: the property alone), measured first - the HOLD rule's second branch"
  echo "  repin | harness/mirror/repin.diff: $(wc -l < harness/mirror/repin.diff | tr -d ' ') lines md5 $(md5 -q harness/mirror/repin.diff) · the lines it adds:"
  $G -E '^\+ ' harness/mirror/repin.diff | sed 's/^/  repin |   /' | cut -c1-200
  echo "  repin | = the parent pom's own change (after/pom.xml against before/pom.xml, the added lines): $(cmp -s <($G -E '^\+ ' harness/mirror/repin.diff) <(diff before/pom.xml after/pom.xml | $G -E '^> ' | sed 's/^> /+/') && echo yes || echo NO)"
  reactor .harness/build-mid.log | sed 's/^  reactor:/  repin | reactor:/'
  for p in web client; do surefire .harness/mid/tiffinbox-$p/target/surefire-reports "repin | middle tree tiffinbox-$p" | head -1; done
  echo "  repin | per class, the middle tree against before: web $(cmp -s <(surefire .harness/before/tiffinbox-web/target/surefire-reports x) <(surefire .harness/mid/tiffinbox-web/target/surefire-reports x) && echo equal || echo DIFFER) · client $(cmp -s <(surefire .harness/before/tiffinbox-client/target/surefire-reports x) <(surefire .harness/mid/tiffinbox-client/target/surefire-reports x) && echo equal || echo DIFFER)"
  echo "  repin | refusal lines of the limiter in the build log, outside RateLimitFilterTest: $(awk '/\[INFO\] Running com\./ { c = $NF } /rate limit: refused/ && c !~ /RateLimitFilterTest/ { n++ } END { print n + 0 }' .harness/build-mid.log) · Downloading from: $($G -cE 'Download(ing|ed) from ' .harness/build-mid.log || true)"
  local XM="$U/.harness/mid/$XD"
  echo "  repin | BOOT-INF/lib names before $(ls "$XB/lib" | wc -l | tr -d ' ') · the middle tree $(ls "$XM/lib" | wc -l | tr -d ' ') · only before: $(comm -23 <(ls "$XB/lib") <(ls "$XM/lib") | paste -sd' ' -) · only the middle tree: $(comm -13 <(ls "$XB/lib") <(ls "$XM/lib") | paste -sd' ' -) · renamed $(comm -23 <(ls "$XB/lib" | sed -E 's/-[0-9][^-]*\.jar$//' | sort -u) <(ls "$XM/lib" | sed -E 's/-[0-9][^-]*\.jar$//' | sort -u) | wc -l | tr -d ' ') names gone"
  bg "cd .harness/mid && $MV $GTR -pl tiffinbox-web -am -Dincludes=io.opentelemetry" .harness/tree-mid.log
  echo "  repin | $GTR -pl tiffinbox-web -am -Dincludes=io.opentelemetry (exit $RE), the path:"
  $G -E '^\[INFO\] [ |+\\-]+' .harness/tree-mid.log | $G -E 'opentelemetry|elasticsearch|spring-data' | sed 's/^\[INFO\] /  repin |   /'
  echo "  repin | the seven on the middle tree (21147, its own JVM): $(md5 -q $J/seven-mid.txt) · on before (21146): $(md5 -q $J/seven-before.txt) · expected $S466 - not a witness for a re-pin of a transitive jar (R.511)"
  echo "  repin | the old surface by count on the middle tree (21147): $(md5 -q $J/surface-mid.txt) ($($G -c '^== ' $J/surface-mid.txt) requests) · on before: $(md5 -q $J/surface-before.txt) · U24's after: $U24SURF"
  cat $J/budget-seven-mid.txt $J/budget-compat-mid.txt
  echo "  repin | the middle tree's three moved coordinates in the advisory read (the second witness): $(python3 -I -c 'import json,sys; q=json.load(open(sys.argv[1]))["queries"]; r=json.load(open(sys.argv[2]))["results"]; print("; ".join("%s %s vulns %d" % (x["package"]["name"], x["version"], len(y.get("vulns", []))) for x, y in zip(q, r) if x["package"]["name"].startswith("io.opentelemetry:") and x["version"] == "1.68.0"))' "$ADVU/osv-query-middle.json" "$ADVU/osv-result-middle.json")"
  if [ "$RUNNO" = 1 ] || [ -n "${VERIFY:-}" ]; then
    echo "  ~ repin verify: mvn -o clean verify on a copy of the middle tree (.harness/vmid): Surefire on H2, then the five ITs in Testcontainers containers (21280-21284)"
    copy .harness/mid .harness/vmid
    for p in $ITP 18881 18882 18883 18884; do [ "$(listeners $p)" = 0 ] || die "$p is bound before verify"; done
    [ -z "$(dk ps -aq --filter name=c9u25-)" ] || die "a c9u25-* container is up when verify starts"
    guard "mvn verify (the middle tree)"
    bg "cd .harness/vmid && DOCKER_HOST=\"$DH\" TESTCONTAINERS_RYUK_DISABLED=true $MV \"$AL\" clean verify" .harness/verify-mid.log; local vre=$RE
    [ "$vre" = 0 ] || { tail -30 .harness/verify-mid.log | mask >&3; die "THE HOLD RULE (second branch): verify is red on the middle tree (exit $vre) - no anchor write"; }
    reactor .harness/verify-mid.log | sed 's/^  reactor:/  ~ repin verify reactor:/'
    echo "  ~ repin verify: exit $vre · $(itsum .harness/vmid) (the ITs, from their XML reports) · ElasticsearchIT (its client carries OpenTelemetry): $($G -E 'Tests run:.*in com\.tiffinbox\.web\.ElasticsearchIT' .harness/verify-mid.log | sed -E 's/.*(Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+).*/\1/')"
    echo "  ~ repin verify: IT BINDINGS lines $($G -cE '^IT BINDINGS ' .harness/verify-mid.log) · not 127.0.0.1: $($G -E '^IT BINDINGS ' .harness/verify-mid.log | $G -oE -- '-> [0-9.]+:' | $G -vc -- '-> 127\.0\.0\.1:' || true) · Testcontainers containers after: $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · images pulled: $($G -ciE 'Pulling image|pull(ed|ing) ' .harness/verify-mid.log || true) · Downloading from: $($G -cE 'Download(ing|ed) from ' .harness/verify-mid.log || true)"
  else echo "  ~ repin verify: run 1 only (this run $RUNNO)"; fi; }
c_statuses() {
  echo "== statuses: the status census (R.574, C8 (a)) - the /api/v1/ operations of each spec, their documented responses, harness/answers.tsv's answers by provenance, the pairs left out"
  echo "  statuses | the provocations, a fresh JVM each: before (21146) and after (21140), harness-free:"
  sed 's/^  req |/  statuses before |/' $J/prov-before.txt; sed 's/^  req |/  statuses after |/' $J/prov-after.txt
  python3 -I -B harness/chk25.py census-compute harness/answers.tsv before/$SPEC before $J/prov-before.txt before
  python3 -I -B harness/chk25.py census-compute harness/answers.tsv after/$SPEC after $J/prov-after.txt after
  echo "  statuses | the 429 of the limiter, provoked once: the burst on GET /api/v1/customers/{name} (the limited capture); the other eleven by the filter's scope"
  echo "  statuses | the documented side, never answered: before's pause route documents 200; the route's answer to a keyed write, provoked: $($G -E '^  req \| p01 ' $J/prov-before.txt | $G -oE -- '-> [0-9]{3}')"
  echo "  statuses | outside the census (framework answers no handler or filter names; not provoked here): Spring MVC's 405, 406 and 500"
  : > $J/empty.tsv; echo "  statuses plant | the census on an empty table: $(python3 -I -B harness/chk25.py census-compute $J/empty.tsv before/$SPEC before $J/prov-before.txt x > /dev/null 2>&1; echo "exit $?") (1 = refused)"; }
c_key() {
  echo "== key: the failure receipt - before on 21146 (harness-free, H2, $LOGK on its start line), the SHIPPED client (before's spec) through the generated ApiApi"
  echo "  key | the route requires the key: $($G -nE 'new Guarded\("POST", PathPatternParser\.defaultInstance\.parse\("/api/v1/customers/\{name\}/pauses"\), true' before/$WEB/IdempotencyKeyFilter.java | sed -E 's/^([0-9]+):.*/IdempotencyKeyFilter.java:\1 GUARDED: POST \/api\/v1\/customers\/{name}\/pauses required=true/')"
  tb key 21146 before $LOGK
  gen before 21146 keyed "before, the shipped client" | sed 's/^/  /'
  QUIET=1 tbstop key 21146
  echo "  key | the server's log: KEY CLAIMED $($G -c 'KEY CLAIMED' .harness/run/key/jvm.log || true) · KEY REPLAY $($G -c 'KEY REPLAY' .harness/run/key/jvm.log || true) (the logging flag on the start line: $($G -c -- "$LOGK" .harness/run/key/cmd))"
  awk '{ print $1, $2, $3, ($4 == "key=-" ? "no key" : "a key") }' .harness/run/key/access.log | sed -E 's/\?[^ ]*//' | sort | uniq -c | awk '{ printf "  key | access | %s %s %s %s %s ×%d\n", $2, $3, $4, $5, $6, $1 }'
  cp .harness/run/key/access.log $J/access-key.log; }
c_compat() {
  echo "== compat: THE COMPAT GUARD - before (21146) against after (21140), harness-free, H2, one JVM at a time; ZERO moved lines expected (D11; the HOLD rule)"
  echo "  the reader of the old surface: U18's, sourced off ../c9-unit21/receipts.sh byte for byte (md5 $(sed -n '/^oldsurface2() {/,/^  rm -f "\$t".\*; }$/p' ../c9-unit21/receipts.sh | md5 -q | cut -c1-12)); by count only (C11 (a))"
  echo "  (i) the seven - not a witness for a documentation change (R.511): before $(md5 -q $J/seven-before.txt) · after $(md5 -q $J/seven-after.txt) · expected $S466"
  echo "  (ii) the old surface (13 requests): before $(md5 -q $J/surface-before.txt) · after $(md5 -q $J/surface-after.txt) · U24's after $U24SURF"
  python3 -I -B harness/chk25.py blocks $J/surface-before.txt $J/surface-after.txt surface
  echo "  (iii) the /api/v1/ census (every GET of before's spec's /api/v1/ paths): before -> after $(cmp -s $J/api-before.txt $J/api-after.txt && echo identical || echo DIFFER) ($(wc -l < $J/api-before.txt | tr -d ' ') requests each)"
  echo "  (iv) THE REACH: the capstone's own requests to the four changed routes, a fresh JVM each, before -> after:"
  python3 -I -B harness/chk25.py pairs $J/reach-before.txt $J/reach-after.txt reach
  echo "  (v) the layers (cap=5: the harness's short capacity, a run flag): six /api/v1/ reads, then the old route:"
  python3 -I -B harness/chk25.py pairs $J/cap5-before.txt $J/cap5-after.txt cap5
  echo "  compat | the 412's body, read off the wire: before $(cat $J/412-before.json) · after $(cat $J/412-after.json)"
  cat $J/budget-*-before.txt $J/budget-*-after.txt
  echo "  compat | the one artifact that moves by design: the served document /v3/api-docs (named in the spec capture; in none of the compared requests)"; }
c_capstone() {
  echo "== capstone: run A, \"the default run\" - after on 21140 (harness-free, H2 in memory, Caffeine, the buckets in this JVM, no container), ONE JVM, the legs in this order, the burst LAST"
  echo "  the default run | the start line: $($G -oE 'rate limit: capacity [0-9]+ per refill period [A-Za-z0-9]+, the buckets [^·]*' $J/A-jvm.log | head -1) · profile: $($G -oE 'No active profile set[^"]*|The following [0-9] profiles? (is|are) active: .*' $J/A-jvm.log | head -1 | cut -c1-80) · the logging flag: $($G -c -- "$LOGK" .harness/run/A/cmd)"
  sed 's/^  versioned |/  the default run | versioned |/' $J/A-versioned.txt
  python3 -I - $J/served.json after/$SPEC <<'PY'
import json, sys
s = json.load(open(sys.argv[1], encoding="utf-8")); s.pop("servers", None)
g = json.dumps(s, indent=2, ensure_ascii=False) + "\n"; c = open(sys.argv[2], encoding="utf-8").read()
ops = sum(len(v) for v in s["paths"].values())
print("  the default run | documented | GET /v3/api-docs = after's committed file after the recipe: %s · paths %d operations %d · securitySchemes %s · security %s" % ("yes" if g == c else "NO", len(s["paths"]), ops, "present" if "securitySchemes" in s.get("components", {}) else "absent", "present" if "security" in s else "absent"))
PY
  sed 's/^  documented |/  the default run | documented |/' $J/A-documented.txt
  sed 's/^  paged |/  the default run | paged |/' $J/A-paged.txt
  echo "  the default run | etag + the changed routes (the reach's request list, on this JVM):"
  sed 's/^  req |/  the default run | etag |/' $J/A-etag.txt
  sed 's/^  retired |/  the default run | retired |/' $J/A-retired.txt
  echo "  the default run | observed | the scrape's _count rows against the access log, before the burst (python, per method, template and status):"
  python3 -I -B harness/chk25.py observed $J/A-scrape-1.raw $J/A-access-before-burst.log "the default run"
  cat $J/A-scrape-1.txt
  echo "  the default run | footprint | the JVM's resident size by ps -o rss= at its stop: a reading, masked: <rss>"
  cat $J/A-budget.txt | sed 's/the highest in one minute [0-9]*/the highest in one minute <the burst>/'; }
c_client() {
  echo "== client: the generated client (tiffinbox-client's ApiApi and CustomersApi, spring-http-interface) calling run A's JVM - \"the default run\" - from its module's own test class path"
  sed 's/^GEN /  client | /' $J/A-client.txt | $G -vE '^  client \|   (GET|POST|PATCH) ' | $G -vF '  client | sent '
  echo "  client | the caller sent $($G -cE "^GEN   " $J/A-client.txt) requests (its own list, printed by Gen25)"
  python3 -I -B harness/chk25.py coverage after/$SPEC $J/A-client.txt $J/A-keyed.txt
  echo "  client | the generated paths: $(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); p=list(d["paths"]); print(len(p), "· under /api/v1/:", sum(1 for x in p if x.startswith("/api/v1/")))' after/$SPEC) · ApiVersionInserter in after's sources: $($G -rc 'ApiVersionInserter' after/tiffinbox-web/src after/tiffinbox-core/src after/tiffinbox-client/src | awk -F: '{ s += $2 } END { print s + 0 }') · in the generated sources: $($G -rc 'ApiVersionInserter' .harness/after/$GEN | awk -F: '{ s += $2 } END { print s + 0 }') · the same grep on a planted control line: $(printf 'ApiVersionInserter.useHeader("API-Version");\n' > $J/ins-control.java; $G -c 'ApiVersionInserter' $J/ins-control.java) (R.566)"
  echo "  client | ApiApi.add1 in the generated sources of before and after:"
  for t in before after; do echo "  client |   $t: $(python3 -I -B harness/chk25.py sig .harness/$t/$GEN/src/main/java/com/tiffinbox/client/api/ApiApi.java add1)"; done; }
c_keyed() {
  echo "== keyed and retry: run A's JVM (\"the default run\", after on 21140, $LOGK): the regenerated add1(name, days, key), the quoted key as the parameter; Framework 7's core @Retryable"
  sed 's/^GEN /  keyed | /' $J/A-keyed.txt | $G -vE '^  keyed \|   (GET|POST|PATCH) ' | $G -vF '  keyed | sent '
  cat $J/A-unquoted.txt
  echo "  keyed | the server's log (the run's start line names the logging flag): KEY CLAIMED $($G -c 'KEY CLAIMED' $J/A-jvm.log || true) · KEY REPLAY $($G -c 'KEY REPLAY' $J/A-jvm.log || true)"
  python3 -I -B harness/chk25.py retry $J/A-keyed.txt $J/A-access.log $J/A-jvm.log; }
c_limited() {
  echo "== limited: the burst, LAST on run A's JVM (\"the default run\", after on 21140, the buckets in this JVM) - every number computed from the access log (R.584, S5.12)"
  cat $J/A-burst.txt
  python3 -I -B harness/chk25.py burst $J/A-access.log $J/A-access-before-burst.log $J/A-jvm.log
  echo "  limited | the scrape after the burst, the rows of the template the burst hit (the filter's 429 answers before any route, so no row of the template counts it):"
  python3 -I harness/scrape.py rows $J/A-scrape-2.raw | $G -E ' /api/v1/customers/\{name\} ' | sed -E 's/ keys=.*//' | sed 's/^/  limited |   /'; }
c_document() {
  echo "== document: the change in the order the unit shows it (0) the need-measure (1) step (a) alone (2) the final (3) R.583's plant (4) the client on both specs"
  guard "the need-measure"
  bg "cd .harness/need && DOCKER_HOST=unix:///nonexistent/docker.sock $MV \"$AL\" -Dmaven.test.failure.ignore=true clean package -pl tiffinbox-web -am" .harness/need.log; offl .harness/need.log
  echo "  (0) need | after's main sources (and pom) with before's tests and spec, no test and no spec edited: mvn exit $RE"
  redlist .harness/need/tiffinbox-web/target/surefire-reports "need"
  copy .harness/stepa .harness/stepa-t; rm -rf .harness/stepa-t/tiffinbox-web/target
  guard "step (a)'s tests"
  bg "cd .harness/stepa-t && DOCKER_HOST=unix:///nonexistent/docker.sock $MV \"$AL\" -Dmaven.test.failure.ignore=true clean package -pl tiffinbox-web -am" .harness/stepa-t.log; offl .harness/stepa-t.log
  echo "  (1) step (a) | the middle tree + after's CustomerPauses.java (the @Parameter and the 201), its spec unedited: mvn exit $RE"
  redlist .harness/stepa-t/tiffinbox-web/target/surefire-reports "step (a)"
  tb stepa 21140 stepa > /dev/null; $CURL -s -o $J/served-stepa.json "$(B 21140)/v3/api-docs"; QUIET=1 tbstop stepa 21140 > /dev/null
  python3 -I -B harness/chk25.py regen $J/served-stepa.json $J/spec-stepa.json
  python3 -I -B harness/chk25.py specdiff .harness/mid/$SPEC $J/spec-stepa.json "(1) step (a)"
  echo "  (1) step (a) | the regenerated file = after's committed file: $(cmp -s $J/spec-stepa.json after/$SPEC && echo yes || echo 'no (the three statuses of (2) are not in it)')"
  python3 -I -B harness/chk25.py specdiff $J/spec-stepa.json after/$SPEC "(2) final"
  python3 -I -B harness/chk25.py specdiff before/$SPEC after/$SPEC "(2) before -> after"
  python3 -I -B harness/chk25.py statuses3 after/$SPEC $J/reach-after.txt $J/412-after.json
  tb bare 21140 bare > /dev/null; $CURL -s -o $J/served-bare.json "$(B 21140)/v3/api-docs"; QUIET=1 tbstop bare 21140 > /dev/null
  python3 -I -B harness/chk25.py bare $J/served-bare.json
  guard "the client on before's spec"
  bg "cd .harness/cspec && DOCKER_HOST=unix:///nonexistent/docker.sock $MV \"$AL\" clean package -pl tiffinbox-client -am" .harness/build-cspec.log; offl .harness/build-cspec.log
  echo "  (4) client | after's tree with before's committed spec (KeyedWriteTest included): mvn -o clean package -pl tiffinbox-client -am exit $RE (non-zero = the plant: the new test does not compile against the shipped add1) · $($G -oE 'KeyedWriteTest\.java:\[[0-9]+,[0-9]+\] [a-z ]+' .harness/build-cspec.log | head -1)"
  echo "  (4) client | on after's spec: the whole reactor's build exit 0 (the tests capture); the generated FILES list: before $(wc -l < .harness/before/$GEN/.openapi-generator/FILES | tr -d ' ') lines · after $(wc -l < .harness/after/$GEN/.openapi-generator/FILES | tr -d ' ') · equal: $(cmp -s .harness/before/$GEN/.openapi-generator/FILES .harness/after/$GEN/.openapi-generator/FILES && echo yes || echo NO)"
  echo "  (4) client | generated sources that differ, before's spec -> step (a)'s regenerated -> after's (their @Generated date lines left out): $(python3 -I -B harness/chk25.py gendiff .harness/before/$GEN .harness/after/$GEN)"
  echo "  (4) client | ApiApi.java, before -> after, the lines (the @Generated date line left out):"
  diff -I '@Generated' .harness/before/$GEN/src/main/java/com/tiffinbox/client/api/ApiApi.java .harness/after/$GEN/src/main/java/com/tiffinbox/client/api/ApiApi.java | $G -E '^[<>]' | sed 's/^/  (4) client |   /' | cut -c1-200; }
c_routes() {
  echo "== routes: a test for every route, by a deliberate break with a control (R.588, C6 (a)) - after's tree; the break = harness/mirror/break.diff (md5 $(md5 -q harness/mirror/break.diff))"
  surefire .harness/after/tiffinbox-web/target/surefire-reports "routes | after tiffinbox-web" | $G -E '\| tests |class RouteCoverageTest '
  echo "  routes | the break: CustomerPauses.one and TiffinBoxServer.kitchen throw; the CONTROL: BillingRuns.billingRun throws"
  $G -E '^\+ ' harness/mirror/break.diff | sed 's/^/  routes |   /'
  guard "the route break"
  bg "cd .harness/brk && DOCKER_HOST=unix:///nonexistent/docker.sock $MV \"$AL\" -Dmaven.test.failure.ignore=true clean package -pl tiffinbox-web -am" .harness/brk.log; offl .harness/brk.log
  echo "  routes | (b) the break with the new class: mvn exit $RE"
  redlist .harness/brk/tiffinbox-web/target/surefire-reports "the break"
  copy .harness/brk .harness/brk0; rm -rf .harness/brk0/tiffinbox-web/target; rm -f .harness/brk0/$WT/RouteCoverageTest.java
  guard "the route break without the new class"
  bg "cd .harness/brk0 && DOCKER_HOST=unix:///nonexistent/docker.sock $MV \"$AL\" -Dmaven.test.failure.ignore=true clean package -pl tiffinbox-web -am" .harness/brk0.log; offl .harness/brk0.log
  echo "  routes | (c) the same break, the new class removed (before's web tests): mvn exit $RE"
  redlist .harness/brk0/tiffinbox-web/target/surefire-reports "without the class"
  echo "  routes | (d) restored = after's own build: $(surefire .harness/after/tiffinbox-web/target/surefire-reports x | head -1 | sed 's/^  x | //')"; }
c_dev() {
  echo "== dev: run B, \"dev\" - the four stores by digest (--pull never, 127.0.0.1 only), after's jar with the profile \"dev\" (JVM A on 21140), the two-JVM leg (JVM B on 21145)"
  PW=$(openssl rand -hex 12); (umask 077 && printf 'POSTGRES_USER=tiffinbox\nPOSTGRES_PASSWORD=%s\nPOSTGRES_DB=tiffinbox\n' "$PW" > .harness/dev/pg.env)
  for p in 21141 21142 21143 21144 21145; do [ "$(listeners $p)" = 0 ] || die "$p is bound before the stores start"; done
  CTRS="$CN $RN $MN $EN"; MINE="${MINE:-} 21141 21142 21143 21144"
  bg "dk run -d --pull never --name $CN -p 127.0.0.1:21141:5432 --env-file .harness/dev/pg.env $PIMG" .harness/dev/run-pg.log; [ "$RE" = 0 ] || die "PostgreSQL did not start"
  bg "dk run -d --pull never --name $RN -p 127.0.0.1:21142:6379 $RIMG" .harness/dev/run-redis.log; [ "$RE" = 0 ] || die "Redis did not start"
  bg "dk run -d --pull never --name $MN -p 127.0.0.1:21143:27017 -e GLIBC_TUNABLES=$GT $MIMG --unixSocketPrefix /data/db" .harness/dev/run-mongo.log; [ "$RE" = 0 ] || die "MongoDB did not start"
  bg "dk run -d --pull never --name $EN --hostname $EN -p 127.0.0.1:21144:9200 $ESSET -e ES_JAVA_OPTS=-Xms512m\ -Xmx512m $EIMG" .harness/dev/run-es.log; [ "$RE" = 0 ] || die "Elasticsearch did not start"
  local i=0 c; while :; do c=$($CURL -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:21144/_cluster/health" 2> /dev/null || true); [ "$c" = 200 ] && break; i=$((i + 1)); [ $i -lt 600 ] || die "Elasticsearch did not answer _cluster/health 200"; sleep 0.25; done
  i=0; while ! dk exec $CN pg_isready -U tiffinbox -h 127.0.0.1 -q > /dev/null 2>&1; do i=$((i + 1)); [ $i -lt 120 ] || die "PostgreSQL did not accept connections"; sleep 0.5; done
  i=0; while [ "$(dk exec $RN redis-cli PING 2> /dev/null | tr -d '\r')" != PONG ]; do i=$((i + 1)); [ $i -lt 200 ] || die "Redis did not answer PING"; sleep 0.1; done
  i=0; while [ "$(dk logs $MN 2>&1 | $G -c 'Waiting for connections' || true)" = 0 ]; do i=$((i + 1)); [ $i -lt 240 ] || die "MongoDB never said Waiting for connections"; sleep 0.25; done
  echo "  dev | stores | $(for c in $CN $RN $MN $EN; do printf '%s %s · ' "$c" "$(dk port $c | paste -sd'|' -)"; done)"
  echo "  dev | stores | the host ports: $(for c in $CN $RN $MN $EN; do dk port $c | sed 's/.*://'; done | paste -sd' ' -)"
  echo "  dev | stores | the images by digest: $(for c in $CN $RN $MN $EN; do dk inspect -f '{{.Config.Image}}' $c | sed -E 's/@sha256:(.{12}).*/@\1/'; done | paste -sd' ' -)"
  echo "  dev | stores | the images' size as Docker's inspect reports it: $(for m in $PIMG $RIMG $MIMG $EIMG; do printf '%s ' "$(dk image inspect --format '{{.Size}}' $m)"; done)"
  echo "  dev | stores | PostgreSQL $(psq 'show server_version') · Redis $(dk exec $RN redis-cli INFO server | tr -d '\r' | sed -n 's/^redis_version://p') · Elasticsearch $($CURL -s http://127.0.0.1:21144/ | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["version"]["number"])')"
  echo "  ~ dev | footprint, the first moment (before TiffinBox, the stores idle; docker stats --no-stream, a reading): $(dk stats --no-stream --format '{{.Name}} {{.MemUsage}}' $CN $RN $MN $EN | sed -E 's/ \/ .*//' | paste -sd' ' -)"
  echo "  dev | footprint | two readings, at two moments, printed as readings in the ~ lines and never summed (D19)"
  local DEV=(--spring.profiles.active=dev --spring.docker.compose.enabled=false --spring.data.redis.host=127.0.0.1 --spring.data.redis.port=21142 --spring.mongodb.uri=mongodb://127.0.0.1:21143/tiffinbox --spring.elasticsearch.uris=http://127.0.0.1:21144 $LOGK)
  DEVRUN=1 tb devA 21140 after "${DEV[@]}"
  local R=.harness/run/devA
  echo "  dev | the start line: $($G -oE 'The following 1 profile is active: "dev"' $R/jvm.log) · $($G -oE 'rate limit: capacity [0-9]+ per refill period [A-Za-z0-9]+, the buckets in Redis[^·]*' $R/jvm.log | head -1 | cut -c1-140)"
  for u in /api/v1/customers/Ravi /api/v2/customers/Ravi /customers; do echo "  dev | versioned | GET $u -> $($CURL -s -o $J/dv.b -w '%{http_code} %{content_type}' "$(B 21140)$u") · body md5 $(md5 -q $J/dv.b | cut -c1-12) - the same answer as the default run: $( [ "$($G -F "GET $u -> " $J/A-versioned.txt | sed -E 's/.*-> //')" = "$($CURL -s -o $J/dv2.b -w '%{http_code} %{content_type}' "$(B 21140)$u") · body md5 $(md5 -q $J/dv2.b | cut -c1-12) · type $(python3 -I -c 'import json,sys
try: print(json.load(open(sys.argv[1])).get("type", "-"))
except Exception: print("-")' $J/dv2.b)" ] && echo yes || echo no)"; done
  $CURL -s -o $J/served-dev.json "$(B 21140)/v3/api-docs"
  python3 -I -B harness/chk25.py devdoc $J/served-dev.json after/$SPEC
  echo "  dev | retired | GET /customers/Ravi -> $($CURL -s -o /dev/null -w '%{http_code} %{content_type}' "$(B 21140)/customers/Ravi") - the same answer (HTTP shows behaviour, not which store served it)"
  local s0 p0; s0=$(psq "select count(*) from pause p join customer c on c.id = p.customer_id where c.name = 'Sunil'"); p0=$(psq "select count(*) from pause p join customer c on c.id = p.customer_id where c.name = 'Priya'")
  echo "  dev | postgres | idempotency_key rows before the keyed legs: $(psq 'select count(*) from idempotency_key') · pause rows: $(psq 'select count(*) from pause') (Sunil's $s0, Priya's $p0)"
  gen after 21140 client "dev" | sed 's/^GEN /  dev | /' | $G -vE '^  dev \|   (GET|POST|PATCH) ' | $G -vE '^  dev \| sent [0-9]+ requests'
  gen after 21140 keyed "dev" > $J/dev-keyed.txt
  sed 's/^GEN /  dev | /' $J/dev-keyed.txt | $G -vE '^  dev \|   (GET|POST|PATCH) ' | $G -vE '^  dev \| sent [0-9]+ requests'
  echo "  dev | postgres | the store witness of keyed and retry: idempotency_key rows after $(psq 'select count(*) from idempotency_key') · pause rows $(psq 'select count(*) from pause') · new pause rows for Sunil (the one-key retry) $(( $(psq "select count(*) from pause p join customer c on c.id = p.customer_id where c.name = 'Sunil'") - s0 )) · for Priya (the control) $(( $(psq "select count(*) from pause p join customer c on c.id = p.customer_id where c.name = 'Priya'") - p0 ))"
  echo "  dev | the server's log: KEY CLAIMED $($G -c 'KEY CLAIMED' $R/jvm.log || true) · KEY REPLAY $($G -c 'KEY REPLAY' $R/jvm.log || true)"
  local k=tiffinbox:api-rate:127.0.0.1
  echo "  dev | limited | the store witness: Redis $k: TYPE $(dk exec $RN redis-cli TYPE $k | tr -d '\r') · STRLEN $(dk exec $RN redis-cli STRLEN $k | tr -d '\r') · PTTL positive: $(dk exec $RN redis-cli PTTL $k | tr -d '\r' | python3 -I -c 'import sys; print("yes" if int(sys.stdin.read()) > 0 else "no")')"
  cp $R/access.log $J/devA-access-before-burst.log
  python3 -I -c '
import http.client, sys
port = int(sys.argv[1]); n = 0; first = 0
for i in range(1100):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10); c.request("GET", "/api/v1/customers/Ravi"); r = c.getresponse(); r.read(); c.close(); n += 1
    if r.status == 429: first = n; break
print("  dev | limited | the burst sent %d GET /api/v1/customers/Ravi requests; the first 429 at its request %d" % (n, first))
' 21140
  QUIET=1 tbstop devA 21140 > $J/devA-budget.txt
  python3 -I -B harness/chk25.py burst $R/access.log $J/devA-access-before-burst.log $R/jvm.log | sed 's/^  limited |/  dev | limited |/'
  echo "  ~ dev | footprint, the second moment (after the capstone; docker stats --no-stream, a reading): $(dk stats --no-stream --format '{{.Name}} {{.MemUsage}}' $CN $RN $MN $EN | sed -E 's/ \/ .*//' | paste -sd' ' -)"
  echo "  dev | the two-JVM leg (capacity five by flag): FLUSHALL $(dk exec $RN redis-cli FLUSHALL | tr -d '\r') · keys $(dk exec $RN redis-cli DBSIZE | tr -d '\r')"
  DEVRUN=1 tb devA2 21140 after "${DEV[@]}" "$CAP5" > /dev/null
  DEVRUN=1 tb devB 21145 after "${DEV[@]}" "$CAP5" > /dev/null
  local l; for l in devA2 devB; do echo "  dev | the two-JVM leg (capacity five by flag) | $l: $($G -oE 'The following 1 profile is active: "dev"' .harness/run/$l/jvm.log) · $($G -oE 'rate limit: capacity [0-9]+ per refill period [A-Za-z0-9]+, the buckets in Redis' .harness/run/$l/jvm.log | head -1)"; done
  local seq="" p; for p in 21140 21140 21140 21145 21145 21145 21140; do seq="$seq $( [ $p = 21140 ] && echo A || echo B)$($CURL -s -o /dev/null -w '%{http_code}' "$(B $p)/api/v1/customers/Ravi")"; done
  echo "  dev | the two-JVM leg (capacity five by flag) | the sequence (A = 21140, B = 21145):$seq"
  echo "  dev | the two-JVM leg (capacity five by flag) | the keys under tiffinbox:api-rate:* (--scan, inside the container): $(dk exec $RN redis-cli --scan --pattern 'tiffinbox:api-rate:*' | tr -d '\r' | paste -sd' ' -)"
  QUIET=1 tbstop devA2 21140 > /dev/null; QUIET=1 tbstop devB 21145 > /dev/null
  for c in $CN $RN $MN $EN; do dk rm -fv $c > /dev/null 2>&1 || die "$c could not be removed"; done; CTRS=""
  for p in 21141 21142 21143 21144; do MINE=$(echo " ${MINE:-} " | sed "s/ $p / /g"); [ "$(listeners $p)" = 0 ] || die "$p still listens after the stores were removed"; done
  echo "  dev | teardown: the JVMs by their recorded pids, the four containers removed (rm -fv) · c9u25-* containers left $(dk ps -aq --filter name=c9u25- | wc -l | tr -d ' ') · volumes now $(dk volume ls -q | wc -l | tr -d ' ') (the start's $VOL0) · images $(dk images -q --no-trunc | sort -u | wc -l | tr -d ' ') (the start's $NI0)"; }
PIMG=postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873
RIMG=redis@sha256:7958cfbb9d152f87dadfbc89f1b0b15938f0b81ff8982feb327476f4911935c3
MIMG=mongo@sha256:05b334b0a7a78fe913caac0cd2e1ecccf4da515d9a3a44be911b6ea3734c17cd
EIMG=docker.elastic.co/elasticsearch/elasticsearch@sha256:fb7f2d0df199b3ea14a700e88a0b701d502cb44409ece3e1540b1dc1c5d5c403
GT=glibc.pthread.rseq=1                               # MongoDB's container setting (c8-unit22's)
ESSET="-e discovery.type=single-node -e xpack.security.enabled=false -e xpack.ml.enabled=false -e ingest.geoip.downloader.enabled=false -e xpack.inference.elastic.authorization.enabled=false"
CN=c9u25-pg; RN=c9u25-redis; MN=c9u25-mongo; EN=c9u25-es
psq() { dk exec "$CN" psql -U tiffinbox -d tiffinbox -qAt -v ON_ERROR_STOP=1 -c "$1" 2>&1; }
c_tests() {
  echo "== tests (a) after's own build (mvn -o clean package, the whole reactor, its tests on, Docker-free)"
  reactor .harness/build-after.log
  for p in web client; do surefire .harness/after/tiffinbox-$p/target/surefire-reports "package | tiffinbox-$p"; done
  echo "  per class, before -> after (the classes both trees hold): $(python3 -I -B harness/chk25.py classeq .harness/before .harness/after)"
  echo "  refusal lines of the limiter in the build log, outside RateLimitFilterTest (its own context refuses by design): $(awk '/\[INFO\] Running com\./ { c = $NF } /rate limit: refused/ && c !~ /RateLimitFilterTest/ { n++ } END { print n + 0 }' .harness/build-after.log)"
  echo "  the test methods edited, before -> after (python over both trees' test sources, by method body):"
  python3 -I -B harness/chk25.py methods before after
  echo "  test files moved before -> after: $(for p in $(cd before && find tiffinbox-web/src/test tiffinbox-client/src/test -type f | sort); do cmp -s before/$p after/$p || basename $p; done | paste -sd, -) · new: $(cd after && for p in $(find tiffinbox-web/src/test tiffinbox-client/src/test -type f | sort); do [ -e ../before/$p ] || basename $p; done | paste -sd, -)"
  local T nps; for T in $WT/RouteCoverageTest.java $CT/KeyedWriteTest.java; do
    nps=$(sed -E 's/"[^"]*"/""/g' after/$T | $G -cE 'RANDOM_PORT|DEFINED_PORT|LocalServerPort|Socket|Thread\.sleep|[^0-9.A-Za-z_][0-9]{4,5}[^0-9.]' || true)
    echo "  $(basename $T .java): @Test lines $($G -cE '^ +@Test$' after/$T) · disabling annotations $($G -cE '@(Disabled|EnabledIf|DisabledIf)' after/$T || true) · ports, sockets, sleeps or 4-5 digit literals (strings removed) $nps · header-name literals $($G -cE '"(Idempotency-Key|If-Match|If-None-Match|Content-Type)"' after/$T || true)"; done
  echo "  (b) the build is the Docker-free twin (DOCKER_HOST=unix:///nonexistent/docker.sock): the counts above"
  if [ "$RUNNO" = 1 ] || [ -n "${VERIFY:-}" ]; then
    echo "  ~ tests (c) mvn -o clean verify on a copy of after/ (.harness/tests): Surefire on H2 in memory, then the five ITs in Testcontainers containers (21280-21284)"
    copy after .harness/tests
    for p in $ITP 18881 18882 18883 18884; do [ "$(listeners $p)" = 0 ] || die "$p is bound before verify"; done
    [ -z "$(dk ps -aq --filter name=c9u25-)" ] || die "a c9u25-* container is up when verify starts"
    guard "mvn verify (after)"
    bg "cd .harness/tests && DOCKER_HOST=\"$DH\" TESTCONTAINERS_RYUK_DISABLED=true $MV \"$AL\" clean verify" .harness/verify.log; local vre=$RE
    reactor .harness/verify.log | sed 's/^  reactor:/  ~ verify reactor:/'
    echo "  ~ verify exit $vre · $(itsum .harness/tests) (the ITs, from their XML reports) · ElasticsearchIT: $($G -E 'Tests run:.*in com\.tiffinbox\.web\.ElasticsearchIT' .harness/verify.log | sed -E 's/.*(Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+).*/\1/')"
    echo "  ~ IT bindings: $($G -cE '^IT BINDINGS ' .harness/verify.log) lines · not 127.0.0.1: $($G -E '^IT BINDINGS ' .harness/verify.log | $G -oE -- '-> [0-9.]+:' | $G -vc -- '-> 127\.0\.0\.1:' || true) · Testcontainers containers after: $(dk ps -aq --filter label=org.testcontainers=true | wc -l | tr -d ' ') · images pulled: $($G -ciE 'Pulling image|pull(ed|ing) ' .harness/verify.log || true) · Downloading from: $($G -cE 'Download(ing|ed) from ' .harness/verify.log || true)"
  else echo "  ~ verify: run 1 only (this run $RUNNO)"; fi
  echo "  downloads across the builds: $(cat .harness/build-*.log .harness/need.log .harness/stepa-t.log .harness/brk.log .harness/brk0.log | $G -cE 'Download(ing|ed) from ' || true)"; }
c_spec() {
  echo "== spec: the document after/ serves (GET /v3/api-docs on run A's JVM, 21140) against the regenerated committed file, and before's"
  python3 -I -B harness/chk25.py regen $J/served.json $J/regen.json
  echo "  spec | the served document by the recipe: $(wc -c < $J/regen.json | tr -d ' ') B md5 $(md5 -q $J/regen.json) · after's committed file $(wc -c < after/$SPEC | tr -d ' ') B md5 $(md5 -q after/$SPEC) · equal byte for byte: $(cmp -s $J/regen.json after/$SPEC && echo yes || echo NO)"
  echo "  spec | before's committed file $(wc -c < before/$SPEC | tr -d ' ') B md5 $(md5 -q before/$SPEC) · the size moved by $(( $(wc -c < after/$SPEC) - $(wc -c < before/$SPEC) )) B"
  echo "  spec | ops9s3.py: before $(python3 -I harness/ops9s3.py ops before/$SPEC | tail -1) · after $(python3 -I harness/ops9s3.py ops after/$SPEC | tail -1)"
  python3 -I -B harness/chk25.py specdiff before/$SPEC after/$SPEC "spec"
  echo "  spec vs wire (R.528) for the three statuses, each entry against run A's answer:"
  python3 -I -B harness/chk25.py statuses3 after/$SPEC $J/A-etag.txt $J/412-after.json | sed 's/^  (2) statuses |/  wire |/'
  echo "  wire | the 201's documented content against the wire: the spec $(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); r=d["paths"]["/api/v1/customers/{name}/pauses"]["post"]["responses"]["201"]; print(",".join(r.get("content", {})) or "none", "· headers", ",".join(r.get("headers", {})) or "none")' after/$SPEC) · the wire $($G -E '^  req \| r10 ' $J/A-etag.txt | $G -oE -- '-> 201 [^ ]+ · headers \{[^}]*\}') - a named gap (C5 (a)): the untyped 2xx the spec holds: $(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(sum(1 for p,v in d["paths"].items() for m,o in v.items() for s,r in o.get("responses",{}).items() if s.startswith("2") and list(r.get("content",{}))==["*/*"]))' after/$SPEC) operations"
  : > $J/empty.json; echo "  spec plant | ops9s3.py on an empty spec: $(python3 -I harness/ops9s3.py ops $J/empty.json > /dev/null 2>&1; echo "exit $?") (non-zero = refused)"; }
c_census() { echo "== census: the controllers on before, the middle tree and after (unit 15's rule) - an annotation adds no controller"
  census before before; census .harness/mid mid; census after after
  mkdir -p $J/empty/tiffinbox-web/src/main/java/com/tiffinbox/web
  echo "  census plant | the counter on an empty source folder: $(census $J/empty plant > /dev/null 2>&1; echo "exit $?") (1 = REFUSED)"; }
c_api() { echo "== api: the /api/v1/ census (every GET of before's spec's /api/v1/ paths, filled: name Ravi, id 1) on before (21146) and after (21140), from the compat JVMs"
  sed 's/^  api |/  api before |/' $J/api-before.txt
  echo "  api | before -> after: $(cmp -s $J/api-before.txt $J/api-after.txt && echo identical || echo DIFFER) ($(wc -l < $J/api-before.txt | tr -d ' ') requests each) · U24's: $(printf '%s\n' "$U24V" | $G -oE '^api: .*')"; }
c_seven() { echo "== the seven (c5-unit11/curlset.sh) on before, the middle tree and after, each its own JVM - not a witness for the documentation change; the witness of 'no answer moves' is the compat capture's reach"
  echo "  expected $S466"
  echo "  before: $(md5 -q $J/seven-before.txt) ($(wc -l < $J/seven-before.txt | tr -d ' ') lines) · the middle tree: $(md5 -q $J/seven-mid.txt) · after: $(md5 -q $J/seven-after.txt)"; }
c_surface() { echo "== the old surface by count (U18's reader) on before, the middle tree and after - not a witness for the documentation change"
  echo "  expected U24's after $U24SURF"
  echo "  before: $(md5 -q $J/surface-before.txt) ($($G -c '^== ' $J/surface-before.txt) requests) · the middle tree: $(md5 -q $J/surface-mid.txt) · after: $(md5 -q $J/surface-after.txt)"
  echo "  the timed reader (the probe's one run on its copy, 0b5f8f04…): not run here - the reader the contract stopped comparing at U04 (C11 (a))"; }
jarcmp() { python3 -I -B harness/chk25.py jarcmp "$1" "$2" "$3"; }
c_moved() { echo "== moved: the jars the two builds make, before -> after (entry by entry, CRC), and BOOT-INF/lib by name"
  jarcmp .harness/before/tiffinbox-web/target/tiffinbox-web-1.0.0.jar .harness/after/tiffinbox-web/target/tiffinbox-web-1.0.0.jar "the web jar"
  jarcmp .harness/before/tiffinbox-core/target/tiffinbox-core-1.0.0.jar .harness/after/tiffinbox-core/target/tiffinbox-core-1.0.0.jar "the core jar"
  jarcmp .harness/before/tiffinbox-client/target/tiffinbox-client-1.0.0.jar .harness/after/tiffinbox-client/target/tiffinbox-client-1.0.0.jar "the client jar"
  echo "  build | BOOT-INF/lib names before $(ls "$XB/lib" | wc -l | tr -d ' ') after $(ls "$XA/lib" | wc -l | tr -d ' ') · only before: $(comm -23 <(ls "$XB/lib") <(ls "$XA/lib") | paste -sd' ' -) · only after: $(comm -13 <(ls "$XB/lib") <(ls "$XA/lib") | paste -sd' ' -)"
  echo "  build | the client module's test class path, before -> after: only before $(comm -23 <(tr ':' '\n' < .harness/cp-before.txt | sed 's#.*/##' | sort) <(tr ':' '\n' < .harness/cp-after.txt | sed 's#.*/##' | sort) | wc -l | tr -d ' ') · only after $(comm -13 <(tr ':' '\n' < .harness/cp-before.txt | sed 's#.*/##' | sort) <(tr ':' '\n' < .harness/cp-after.txt | sed 's#.*/##' | sort) | wc -l | tr -d ' ') · jars $(tr ':' '\n' < .harness/cp-after.txt | $G -c '\.jar$') · httpclient5 $(tr ':' '\n' < .harness/cp-after.txt | $G -c 'httpclient5' || true)"
  echo "  build | the web jar's lib by name: $(ls "$XA/lib" | $G -E '^(spring-web|spring-webmvc|jackson-databind|micrometer-core|springdoc-openapi-starter-webmvc-api|tomcat-embed-core|opentelemetry-api)-[0-9]' | sed 's/\.jar$//' | paste -sd' ' -)"; }
c_keys() { echo "== keys: the exact list of requests that carried an Idempotency-Key to a TiffinBox JVM in this run (its access log's key column), by JVM"
  python3 -I -B harness/chk25.py keylist .harness/run; }
c_change() { echo "== change: the paths this unit moves, derived (after/ against before/, file by file - never typed), and the guards"
  python3 -I -B harness/chk25.py changed before after
  echo "  change | modules before $(sed -n 's#.*<module>\(.*\)</module>.*#\1#p' before/pom.xml | paste -sd' ' -) · after $(sed -n 's#.*<module>\(.*\)</module>.*#\1#p' after/pom.xml | paste -sd' ' -)"
  echo "  change | the parent pom, before -> after:"; diff before/pom.xml after/pom.xml | sed 's/^/    /' | cut -c1-220
  local f; for f in CustomerPauses CustomerReads CustomerPatches; do echo "  change | $f.java, before -> after:"; diff before/$WEB/$f.java after/$WEB/$f.java | sed 's/^/    /' | cut -c1-220; done
  echo "  change | Idempotency-Key as a literal in after's src/main, per file: $(cd after && $G -rlF '"Idempotency-Key"' tiffinbox-web/src/main | sort | while read -r f; do echo "$(basename $f)=$($G -cF '"Idempotency-Key"' "$f")"; done | paste -sd' ' -) · opentelemetry in the parent pom: $($G -c 'opentelemetry' after/pom.xml)"
  echo "  change | probe, blue, harness or scratch on the lines this unit adds to the anchor's paths: $(diff -r before after | $G -E '^> ' | $G -ciE 'probe|\bblue\b|harness|scratch' || true)"; }
c_stale() { echo "== stale: the sentences the change makes false, in after/ (README, the Javadoc of the files this unit touches), each with its disposition"
  local gr=0; (cd after && $G -n -i -E 'documents none of the new answers|undocumented answers|no key parameter|header itself is not named|1\.62\.0|answers 200 in the document' README.md $WEB/CustomerPauses.java $WEB/CustomerReads.java $WEB/CustomerPatches.java pom.xml) > $J/stale.txt || gr=$?; [ $gr -le 1 ] || die "the stale grep could not run (exit $gr)"
  must $J/stale.txt
  python3 -I -B harness/chk25.py stale-disp $J/stale.txt after
  echo "  stale | the frozen folders' stale lines, named, never edited: ../c9-unit10/README.md 'add1' lines $($G -c 'add1' ../c9-unit10/README.md) · ../c9-unit21/README.md 'no key parameter' lines $($G -c 'no key parameter' ../c9-unit21/README.md)"; }
c_frozen() { echo "== frozen: the receipts of older units that read the live anchor (flag 31's class, D13) - printed, never re-run"
  local f n; for f in ../c9-unit10/receipts.sh:611 ../c9-unit13/receipts.sh:334 ../c9-unit15/receipts.sh:396; do n=${f##*:}; echo "  frozen | ${f#../}: $(sed -n "${n}p" "${f%%:*}" | cut -c1-160)"; done
  echo "  frozen | c9-unit15/harness/chk15.py:398-399: $(sed -n '398,399p' ../c9-unit15/harness/chk15.py | cut -c1-140 | paste -sd'|' -)"
  echo "  frozen | poms this unit moves (after/ against before/): $(cd after && for p in $(find . -name pom.xml | sort); do cmp -s "$p" "../before/$p" || echo "$p"; done | paste -sd' ' -) · its added lines $(diff before/pom.xml after/pom.xml | $G -c '^>') · the committed spec moved: $(cmp -s before/$SPEC after/$SPEC && echo no || echo yes)"
  echo "  frozen | F-31: BLUE's B5 (quoted, not re-measured - it would name the live anchor, R.582): U13's and U15's printed line counts 3 / 36 hold, their stat summaries move (26 -> 28 insertions; 5,868 -> 5,870)"
  echo "  frozen | this unit's own files naming the live anchor outside the start note, the end check, the git diff and the H2 sweep: $LA (the static gate above)"; }
c_exercise() { local sh o
  rm -rf exercise/.servers exercise/.work; mkdir -p exercise/.work
  for sh in bash zsh; do
    guard "the exercise, $sh"
    local envs=(env -i PATH="$XPATH" HOME="$U/.harness/home" PORT=21148 MAVEN_REPO="$M2" JAVA_HOME="$JAVA_HOME" DOCKER_HOST=unix:///nonexistent/docker.sock)
    copy before exercise/.work/$sh
    if [ $sh = bash ]; then o=$(cd exercise && "${envs[@]}" bash -c 'sh break.sh .work/bash; sh check.sh .work/bash; echo "broken: check exit $?"; sh apply.sh .work/bash; sh check.sh .work/bash; echo "solved: check exit $?"' 2>&1)
    else o=$(cd exercise && "${envs[@]}" /bin/zsh -f -c 'sh break.sh .work/zsh; sh check.sh .work/zsh; echo "broken: check exit $?"; sh apply.sh .work/zsh; sh check.sh .work/zsh; echo "solved: check exit $?"' 2>&1); fi
    printf '%s\n' "$o" | sed "s/^/  $sh | /"
    [ "$(listeners 21148)" = 0 ] || die "the exercise left something listening on 21148"; done
  local v vs="noregen handspec bare"; if [ "$RUNNO" = 1 ] || [ "$RUNNO" = 0 ]; then vs="noregen handspec bare othername optional"; fi
  for v in $vs; do copy before exercise/.work/$v; local how=$v kf=quoted; [ $v = bare ] && { how=solved; kf=bare; }; [ $v = optional ] && kf=bare
    o=$(cd exercise && env -i PATH="$XPATH" HOME="$U/.harness/home" PORT=21148 MAVEN_REPO="$M2" JAVA_HOME="$JAVA_HOME" DOCKER_HOST=unix:///nonexistent/docker.sock KEYFORM=$kf bash -c "HOW=$how sh apply.sh .work/$v > /dev/null; sh check.sh .work/$v; echo \"check exit \$?\"" 2>&1); local pre="  variant"; case $v in othername|optional) pre="  ~ variant" ;; esac; printf '%s\n' "$o" | sed "s/^/$pre $v bash | /"; done
  [ "$RUNNO" = 1 ] || [ "$RUNNO" = 0 ] || echo "  ~ the refused variants othername and optional: run 1 only"
  echo "== What it prints, as the two files say"
  wib exercise/README.md | sed 's/^/  README: /'; wib exercise/SOLUTION.md | sed 's/^/  SOLUTION: /'
  rm -rf exercise/.servers exercise/.work; }
c_title() {
  local TS; TS=$(python3 -I -B harness/chk25.py title-line)
  echo "== the title for search (S5B's Unit 25, printed, not edited - the copy step's): \"$TS\" ($(python3 -I -c 'import sys; print(len(sys.argv[1]))' "$TS") characters by len())"
  echo "  the registry: TITLES[\"25\"] = $(sed -n 's/^ *"25": *"\([^"]*\)".*/\1/p' "$J9" | head -1) · SEARCH_TITLES rows equal to the title in java*_series.py: $(cat "$HOME"/Desktop/PromptVidya-Automation/java*_series.py | $G -cF "$TS" || true)"; }

# ---- the run ---------------------------------------------------------------------------------------------------------------------------
XB="$U/.harness/before/$XD"; XA="$U/.harness/after/$XD"
echo "### the captures${DEVCAPS:+ (DEVELOPMENT: only $DEVCAPS - not a run of record)}"
cap advisory c_advisory
cap before c_before
if [ -z "${DEVCAPS:-}" ] || echo " $DEVCAPS " | $G -qE ' (repin|statuses|compat|api|seven|surface|spec|document|keys) '; then compatrun > $J/compat-run.txt 2>&1 || die "the compat JVMs: $(tail -3 $J/compat-run.txt)"; fi
cap repin c_repin
cap statuses c_statuses
cap key c_key
cap compat c_compat
if [ -z "${DEVCAPS:-}" ] || echo " $DEVCAPS " | $G -qE ' (capstone|client|keyed|limited|spec|keys) '; then runA > $J/runA.txt 2>&1 || die "run A: $(tail -3 $J/runA.txt)"; fi
cap capstone c_capstone
cap client c_client
cap keyed c_keyed
cap limited c_limited
cap document c_document
cap routes c_routes
cap dev c_dev
cap tests c_tests
cap spec c_spec
cap census c_census
cap api c_api
cap seven c_seven
cap surface c_surface
cap moved c_moved
cap keys c_keys
cap change c_change
cap stale c_stale
cap frozen c_frozen
cap exercise c_exercise
cap title c_title
echo "== plants (each made to FAIL first on a copy of this run's capture; harness/chk25.py plants)"
if [ -z "${DEVCAPS:-}" ]; then
PL=$(python3 -I -B harness/chk25.py plants .) || die "a plant was not caught: $(printf '%s\n' "$PL" | $G '^FAIL' | head -3 | paste -sd';' -)"
printf '%s\n' "$PL" | $G '^ok ' | sed 's/^ok /  /'
PLV=$(printf '%s\n' "$PL" | sed -n 's/^VALUES //p')
fi
echo "  static (i), as written: output md5 $STMD5"
SC=.harness/static-copy; rm -rf $SC; mkdir -p $SC/u $SC/c9-unit24; cp -R harness exercise README.md receipts.sh receipts.md5 $SC/u/; cp -R after $SC/u/after; ln -s "$UP/c9-unit24/after" $SC/c9-unit24/after; ln -s ../c9-unit24/after $SC/u/before
copy after $SC/c9-""tiffinbox; printf 'x' >> $SC/c9-""tiffinbox/compose.yaml
S2=$(cd $SC/u && REPO="$UP" C9R="$C9R" python3 -I -B harness/chk25.py static after before 2>&1 | md5 -q)
echo "  static (ii) beside a scratch copy of the anchor with a byte appended to its compose.yaml (the real anchor untouched): output md5 = (i): $( [ "$S2" = "$STMD5" ] && echo yes || echo NO)"
[ "$S2" = "$STMD5" ] || die "static (ii) differs from (i)"
echo "  ~ static (iii) of this run: the anchor folder beside this unit's folder: $( [ -d "../c9-""tiffinbox" ] && echo 'present (runs 1, 2: static (i) is the as-written run)' || echo 'MOVED ASIDE (the sealed clone, run 3: static (i) of this run is (iii))')"
echo "  static plants (flag 18): a static assertion reading the live anchor -> $(python3 -I -B harness/chk25.py static-plant live > /dev/null 2>&1; echo "exit $?") · the same path from two pieces -> $(python3 -I -B harness/chk25.py static-plant pieces > /dev/null 2>&1; echo "exit $?") (1 = caught)"
printf '%s\n' 'paste a b | sed -E '"'"'1~2s/^/x/'"'"' > $J/side.txt' > $J/gnu-plant.sh   # GNUFORM (the plant)
echo "  R.564 plant: a GNU-only sed line counted by the receipts' own GNU-form grep: $($G -cE "sed [^|]*[0-9]~[0-9]|sed -i( |$)|sed -i ''" $J/gnu-plant.sh || true) (1 = caught)"   # GNUFORM
printf '%s\n' 'dk run -d --name x -p 127.0.0.1:1:1 img' > $J/drl-plant.sh   # DRLFORM (the plant)
echo "  plant: a docker run without --pull never, counted by the receipts' own grep: $($G -E 'dk (run|pull|create|start) ' $J/drl-plant.sh | $G -cvE -- '--pull never .*-p 127\.0\.0\.1:' || true) (1 = caught)"   # DRLFORM

# ---- the end: the sweep, the values, the published hashes -------------------------------------------------------------------------------
[ -z "$(echo $PIDS)" ] || die "a JVM of this run is still running: $PIDS"
for p in $PORTS; do [ "$(listeners $p)" = 0 ] || die "something still listens on $p"; done
[ -z "$(dk ps -aq --filter label=org.testcontainers=true)" ] || die "a Testcontainers container is left"
[ -z "$(dk ps -aq --filter name=c9u25-)" ] || die "a c9u25-* container is left"
NI1=$(dk images -q --no-trunc 2> /dev/null | sort -u | wc -l | tr -d ' '); VOL1=$(dk volume ls -q 2> /dev/null | wc -l | tr -d ' '); CT1=$(dk ps -a --format '{{.Names}}' 2> /dev/null | sort | paste -sd, -)
[ "$NI1" = "$NI0" ] && [ "$VOL1" = "$VOL0" ] && [ "$CT1" = "$CT0" ] || die "R.322: images $NI0 -> $NI1, volumes $VOL0 -> $VOL1, containers [$CT0] -> [$CT1]"
AD1=$(diff -rq -x .m2-demo -x target -x secrets -x .harness after ../c9-tiffinbox 2>&1 || true); [ "$AD1" = "$AD" ] || die "the anchor moved during the run"
if [ -d ../c9-tiffinbox ] && [ -n "${ENDCHECK:-}" ]; then [ -z "$AD1" ] || die "the end check: after/ is not the changed anchor ($AD1)"; fi   # ENDCHECK
GD1=$(git -C "$UP" diff --stat $H24 -- c9-unit01 c9-unit02 c9-unit03 c9-unit04 c9-unit05 c9-unit06 c9-unit07 c9-unit08 c9-unit09 c9-unit10 c9-unit11 c9-unit12 c9-unit13 c9-unit14 c9-unit15 c9-unit16 c9-unit17 c9-unit18 c9-unit19 c9-unit20 c9-unit21 c9-unit22 c9-unit23 c9-unit24 | wc -l | tr -d ' ')   # GITDIFF
[ "$GD1" = 0 ] || die "git diff --stat against $H24 moved during the run ($GD1 lines)"
pin before-tree before; pin after-tree after
MDB=$(find . ../c9-tiffinbox -name '*.mv.db' -not -path './.harness/*' 2> /dev/null | wc -l | tr -d ' ')
[ "$MDB" = 0 ] || die "an H2 file outside .harness/"
[ -z "$(ls -A exercise | $G -v -xE 'README.md|SOLUTION.md|apply.sh|break.sh|check.sh')" ] || die "the exercise left a file in exercise/"
VALS="$VALS
plants: $PLV
build: seed_files=$NF0 seed_bytes=$NB0 central_only=$CO"
printf '%s\n' "$VALS" | sed 's/^/  values (this run) /'
[ -n "${DEVCAPS:-}" ] && { echo "c9-unit25: DEVELOPMENT run ($DEVCAPS) - nothing published"; exit 2; }
VO=$(python3 -I -B harness/chk25.py values README.md "$VALS") || { printf '%s\n' "$VO" | sed 's/^/  /'; [ -n "${NOPIN:-}" ] || die "README.md's values block is not this run's"; }
printf '%s\n' "$VO" | tail -1 | sed 's/^/  /'
echo "  sweep: no JVM of this run, ports free, no container left (images $NI0 -> $NI1, volumes $VOL0 -> $VOL1, containers as at the start) · the anchor against after/ as at the start · git diff --stat empty · the tree pins · *.mv.db outside .harness 0"
for f in .r-*.new; do mv "$f" "${f%.new}.out"; done   # the captures replace the last run's only when the whole run got here
if [ -n "$unpub" ]; then echo "c9-unit25: $NCAPS captures checked; NOT published:$unpub"; exit 2; fi
echo "c9-unit25: $NCAPS captures checked; every capture = published ($NCAPS)"
