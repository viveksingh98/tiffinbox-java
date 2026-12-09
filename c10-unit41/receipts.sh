#!/bin/bash
# c10-unit41/receipts.sh — Course 10 unit 41 "Testing Security": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit41/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, perl, python3, git, zsh)
# Captures (.r-<name>.out, md5 in receipts.md5): build (before/ = unit 40's after and after/ = the edited anchor, byte-equality asserted; the
# diff of record before/ -> after/ counted by command; the SCOPE_ comment check and its plant; the per-runner counts of the test trees
# (count41.sh) and the security-test idioms (grep41.sh) on after/ and before/, each with its plant) · core (harness/run41.sh: the anchor's
# NEW class SecurityTestToolkitTest alone on after/, one line per test; then the LABELLED harness class Unit41HarnessTest on a copy of after/
# plus that one file - its H1 / H2 rows, the asserting H1 test without the chain and with -Dunit41.chain=on, jwt()'s default Authentication)
# · exercise (exercise/check.sh, bash AND zsh -f: broken, solution, the two wrong answers, a planted near-miss) · scan (shapes no capture may
# hold + the fixed scan.sh) · chk (chk41.py: each check, each plant red on its own check). Timing and load go to .r-<name>.run, never into a
# capture. MockMvc binds no port; this unit starts no server. The scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u41.XXXXXX); export P
trap 'rm -rf "$P"' EXIT
H="$U/harness"; W=tiffinbox-web/src/test/java/com/tiffinbox/web
pub() { grep -vE '^(GUARD |build [A-Za-z0-9-]+ (head|tail):|run41 [a-z0-9-]+ (head|tail):|grep41 on |m2-run cloned: )' "$1" \
  | sed -E 's#(/private)?/tmp/c10u41\.[A-Za-z0-9]+#<P>#g; s#/private/var/folders/[^ ]*#<tmp>#g; s#/var/folders/[^ ]*#<tmp>#g; s/,? -?-? ?Time elapsed: [0-9.]+ s//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
cp -c -R "$U/after" "$P/tn"; find "$P/tn" -maxdepth 2 -type d -name target -exec rm -rf {} +
cp -c -R "$SEED" "$P/m2-run"
# ---- build: the trees, the diff of record, the SCOPE_ check, the counts (no JVM)
log build start
dd() { diff -ruN before after; }
{ echo "after/ = c10-tiffinbox byte for byte: $(diff -r "$U/../c10-tiffinbox" "$U/after" > /dev/null 2>&1 && echo yes || echo no) · before/ = ../c10-unit40/after byte for byte: $(diff -r "$U/../c10-unit40/after" "$U/before" > /dev/null 2>&1 && echo yes || echo no)"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $f: +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  main source files changed (src/main/): $(dd | grep '^+++ ' | awk '{print $2}' | grep -c '/src/main/') · migrations: before $(ls before/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') after $(ls after/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ')"
  echo "  TESTS: new test files $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#.*/##' | paste -sd' ' -) · @Test lines added $(dd | grep -cE '^\+ *@Test\b') · test files changed that existed before $(for f in $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#^after/##'); do [ -f "before/$f" ] && echo $f; done | wc -l | tr -d ' ')"
  echo "  the new class's test methods (name, in file order): $(grep -A1 -E '^ *@Test\b' after/$W/SecurityTestToolkitTest.java | grep -oE 'void [A-Za-z0-9]+' | sed 's/void //' | paste -sd' ' -)"
  echo "== SCOPE_ in the new class's comments (scope41.sh)"; bash "$H/scope41.sh" after | sed 's/^/  /'
  echo "== per runner, the test trees' source (count41.sh = the S7 probe's derive44.sh section (3) on a tree's files)"
  echo "  -- after/"; bash "$H/count41.sh" after | sed 's/^/  /'
  echo "  -- before/"; bash "$H/count41.sh" before | sed 's/^/  /'
  echo "  -- PLANT=1 on after/ (one FooPlantTest.java with one @Test added to the web list: must read +1 class / +1 @Test)"; PLANT=1 bash "$H/count41.sh" after | grep 'tiffinbox-web' | sed 's/^/  /'
  echo "== the security-test idioms (grep41.sh, the S7 probe's, the false-hit plant added), tiffinbox-web"
  for t in after before; do echo "  -- $t/"; bash "$H/grep41.sh" $t | awk '/^== tiffinbox-web/{f=1} /^== tiffinbox-client/{f=0} f' | grep -E '^==|@WithMockUser|^  user\(|springSecurity\(|USE ' | sed 's/^/  /'; done
  echo "  -- PLANT=1 on after/ (@WithMockUser, x.with(jwt()), SignedIn.user() added: @WithMockUser files +1, USE jwt +1, bare user( lines +1, USE user +0)"
  PLANT=1 bash "$H/grep41.sh" after | awk '/^== tiffinbox-web/{f=1} /^== tiffinbox-client/{f=0} f' | grep -E '@WithMockUser|^  user\(|USE \.with\((user|jwt)\(' | sed 's/^/  /'
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core: the anchor's new class alone on after/; the LABELLED harness class on a copy of after/ + that one file
log core start
{ echo "== the anchor's new class, alone, on after/ (tn)"; bash "$H/run41.sh" rec
  cp -c -R "$P/tn" "$P/th"; cp "$H/Unit41HarnessTest.java" "$P/th/$W/"
  echo "== HARNESS — a test TiffinBox does not ship (Unit41HarnessTest on th = after/ + that one file; th vs tn, target/ aside: $(diff -rq -x target "$P/tn" "$P/th" | sed "s#$P/##g"))"
  echo "-- run A: the pom's argLine (no unit41.chain property): h1Asserting builds MockMvc WITHOUT springSecurity()"
  TREE=th CLASS=Unit41HarnessTest bash "$H/run41.sh" off
  echo "-- run B: argLine + -Dunit41.chain=on (the ONE thing changed): h1Asserting builds it WITH apply(springSecurity())"
  TREE=th CLASS=Unit41HarnessTest ARGLINE="-Duser.language=en -Duser.country=US -Dunit41.chain=on" bash "$H/run41.sh" on
} > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: bash then zsh -f; broken / solution / wrong-200 / wrong-mockuser / planted-broken
log exercise start
{ echo "EXERCISE — exercise/check.sh (reads the class, comments stripped, AND runs it alone on a copy of after/; PASS only on .apply(springSecurity()) in the code AND 401 asserted AND a green run)"
  for sh in bash zsh; do for v in broken solution wrong-200 wrong-mockuser planted-broken; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
    if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE=tn EX_HARNESS="$H" /bin/bash exercise/check.sh "$d"); rc=$?
    else o=$(EX_H="$P" EX_TREE=tn EX_HARNESS="$H" /bin/zsh -f exercise/check.sh "$d"); rc=$?; fi
    echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold + the S6B probe's fixed scan.sh (this unit generates no secret; the count of generated values is printed)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run, not letters only $(grep -oE '[A-Za-z0-9_-]{40,}' "$f" | grep -E '[0-9_-]' | grep -cvE '^[0-9a-f]{32}$') · three dot-joined base64url parts, not a dotted name $(grep -oE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f" | grep -cE '[0-9_-]') · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|password|jsessionid|remember-me)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f" | tr -d ' ') · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · PEM block $(grep -cE 'BEGIN [A-Z ]*(PRIVATE KEY|CERTIFICATE)' "$f")"; done
  echo "  generated-value scan (harness/scan.sh, the S6B probe's fixed copy): $(bash "$H/scan.sh" .r-build.out .r-core.out .r-exercise.out README.md 2>&1 | grep -E '^(generated|HIT|files scanned)' | sed -E 's#/tmp/c10u41\.[A-Za-z0-9]+#<P>#g' | tr '\n' ' ')"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk41.py" "$U" > "$P/chk.txt" 2>&1; echo "chk41 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
