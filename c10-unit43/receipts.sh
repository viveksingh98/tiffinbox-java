#!/bin/bash
# c10-unit43/receipts.sh — Course 10 unit 43 "Capstone: TiffinBox, Locked Down": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit43/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, Docker (OrbStack) with the
#   Keycloak image present BY DIGEST (no pull), perl, python3 (the slides2video venv's, as lib43.sh names it), git, zsh, openssl, curl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (before/ = unit 41's after and after/ = the edited anchor, byte-equality asserted; the
# diff of record before/ -> after/ counted by command; no Probe* file under after/ or ../c10-tiffinbox; the LABELLED plant copies, each ONE file
# changed, counted; the per-runner counts of the test trees (count43.sh) on after/ and before/, with its plant) · core (harness/r43.sh: ONE
# receipt — the issuer on 127.0.0.1:21840, Keycloak BY DIGEST as container c10u43-kc on 127.0.0.1:21825, TiffinBox on 127.0.0.1:21820 one JVM
# at a time: after/, the LABELLED copies ln43 and ph43, then before/ = TiffinBox as shipped (the hook); then the anchor's test classes offline;
# F1-F8 as CHECK want / got / PASS|FAIL rows, each with its PLANT row) · exercise (exercise/check.sh, bash AND zsh -f: broken, solution, the two
# wrong answers, a planted near-miss; the answer on 127.0.0.1:21828) · scan (harness/scan.sh with its plants, the named allow-lines) · chk
# (harness/chk43.py: each check, each check red on its own plant). Timing and load go to .r-<name>.run, never into a capture. Every list read
# prints status + entry count only; passwords, secrets, tokens, cookies, codes live in 600 files in the scratch folder, deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u43.XXXXXX); export P
trap 'docker rm -fv c10u43-kc > /dev/null 2>&1; rm -rf "$P"' EXIT
H="$U/harness"; WM=tiffinbox-web/src/main/java/com/tiffinbox/web; WT=tiffinbox-web/src/test/java/com/tiffinbox/web
pub() { grep -vE '^(GUARD |build [A-Za-z0-9-]+ (head|tail):|r43 [a-z0-9-]+ (head|tail):|m2-run cloned: )' "$1" \
  | sed -E 's#(/private)?/tmp/c10u43\.[A-Za-z0-9]+#<P>#g; s#/private/var/folders/[^ ]*#<tmp>#g; s#/var/folders/[^ ]*#<tmp>#g; s/,? -?-? ?Time elapsed: [0-9.]+ s//' \
  | sed -E "s#$HOME#<HOME>#g" > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard43.sh" > /dev/null || { bash "$H/guard43.sh"; echo "GUARD HIT - not run"; exit 3; }
cp -c -R "$SEED" "$P/m2-run"
for t in after before; do cp -c -R "$U/$t" "$P/$t"; find "$P/$t" -maxdepth 2 -type d -name target -exec rm -rf {} +; done
cp -c -R "$P/after" "$P/tn"
# the LABELLED plant copies: after/ with ONE file replaced by harness/plants/<copy>-<file>
mkp() { cp -c -R "$P/after" "$P/$1"; cp "$H/plants/$1-$(basename "$2")" "$P/$1/$2"; }
mkp ln43 $WM/TiffinBoxOAuth2Users.java; mkp ph43 $WM/TiffinBoxSecurity.java; mkp pms $WM/TiffinBoxSecurity.java
mkp p41 $WT/SecurityTestToolkitTest.java; mkp tp1 $WM/TiffinBoxSecurity.java
# ---- build: the trees, the diff of record, the plant copies, the counts; then the packages the core needs (offline)
log build start
dd() { diff -ruN before after; }
{ echo "after/ = c10-tiffinbox byte for byte: $(diff -r "$U/../c10-tiffinbox" "$U/after" > /dev/null 2>&1 && echo yes || echo no) · before/ = ../c10-unit41/after byte for byte: $(diff -r "$U/../c10-unit41/after" "$U/before" > /dev/null 2>&1 && echo yes || echo no)"
  echo "Probe* files under after/ and ../c10-tiffinbox (find): $(find "$U/after" "$U/../c10-tiffinbox" -name 'Probe*' | wc -l | tr -d ' ')"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $f: +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  migrations: before $(ls before/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') after $(ls after/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') · new files: $(dd | grep -c '^--- /dev/null')"
  echo "  the owner-only GET line, after/ $WM/TiffinBoxSecurity.java:$(grep -n 'requestMatchers(HttpMethod.GET, "/customers", "/api/v1/customers"' after/$WM/TiffinBoxSecurity.java | cut -d: -f1)"
  echo "  the closure test in after/: $(grep -c 'void signedInNonOwnerIsRefusedTheApiListAndTheOwnerReadsIt' after/$WT/SecurityTestToolkitTest.java) · in before/: $(grep -c 'void signedInNonOwnerIsRefusedTheApiListAndTheOwnerReadsIt' before/$WT/SecurityTestToolkitTest.java)"
  echo "== the LABELLED plant copies (each = after/ with ONE file replaced; lines changed vs after/, target/ excluded)"
  for c in ln43 ph43 pms p41 tp1; do echo "  $c: $(diff -r --exclude=target "$P/after" "$P/$c" | grep -c '^[<>]') changed lines · $(diff -r --exclude=target "$P/after" "$P/$c" | grep '^[<>]' | sed -E 's/^([<>]) +/\1 /' | paste -sd'|' - | cut -c1-220)"; done
  echo "== per runner, the test trees' source (count43.sh)"
  echo "  -- after/"; bash "$H/count43.sh" after | sed 's/^/  /'
  echo "  -- before/"; bash "$H/count43.sh" before | sed 's/^/  /'
  echo "  -- PLANT=1 on after/ (one FooPlantTest.java with one @Test added to the web list: must read +1 class / +1 @Test)"; PLANT=1 bash "$H/count43.sh" after | grep 'tiffinbox-web' | sed 's/^/  /'
  echo "== offline packages (exit, Downloading)"
  for t in tn before ln43 ph43; do case $t in tn) a="package -DskipTests";; *) a="package -DskipTests -pl tiffinbox-web -am";; esac
    TAG=$t bash "$H/build.sh" $t $a | grep -E '^build .* exit' | sed -E 's/^build ([^ ]+) \([^)]*\): /  \1: /'; done
  rm -rf "$P/after"; cp -c -R "$P/tn" "$P/after"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core: ONE receipt (harness/r43.sh) — F1-F8 CHECK rows with their PLANT rows, the hook on before/
log core start
bash "$H/r43.sh" rec > "$P/core.txt" 2>&1; echo "r43 exit $?" >> "$P/core.txt"
pub "$P/core.txt" core; log core end
# ---- exercise: bash then zsh -f; broken / solution / the two wrong answers / planted near-miss
log exercise start
{ echo "EXERCISE — exercise/check.sh (runs the answer on a copy of after/ at 127.0.0.1:21828 beside the issuer on 21840, AND reads it; PASS only on all six rows PASS)"
  for sh in bash zsh; do for v in broken solution wrong-anyrequest-owner wrong-api-wildcard planted-broken; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
    if [ $sh = bash ]; then o=$(EX_H="$P" EX_HARNESS="$H" /bin/bash exercise/check.sh "$d"); rc=$?
    else o=$(EX_H="$P" EX_HARNESS="$H" /bin/zsh -f exercise/check.sh "$d"); rc=$?; fi
    echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: the named allow-lines' scan over the shipped text files of this unit + the 4-file edit set, then its plants
{ echo "SCAN (harness/scan.sh: generated values of this run, the scratch path, JWT and auth-header shapes, any 32+ hex or 24+ char base64-shaped run outside a NAMED allow-line)"
  fl=$(cd "$U" && { ls .r-build.out .r-core.out .r-exercise.out README.md receipts.sh; find harness exercise -type f | sort; } | tr '\n' ' ')
  ed="../c10-tiffinbox/README.md ../c10-tiffinbox/$WM/TiffinBoxSecurity.java ../c10-tiffinbox/$WT/ResourceServerOpaqueTest.java ../c10-tiffinbox/$WT/SecurityTestToolkitTest.java"
  ALLOWS=1 bash "$H/scan.sh" $fl $ed 2>&1 | sed -E 's#(/private)?/tmp/c10u43\.[A-Za-z0-9]+#<P>#g'
  echo "-- the scan's plants (each must HIT, exit 1; the empty control CLEAN, exit 0)"; bash "$H/scanplant.sh" 2>&1; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk43.py" "$U" > "$P/chk.txt" 2>&1; echo "chk43 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
