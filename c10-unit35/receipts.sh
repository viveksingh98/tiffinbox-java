#!/bin/bash
# c10-unit35/receipts.sh — Course 10 unit 35 "Authorization Bugs: The Top Failure Modes": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit35/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, openssl, perl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (before/ after/ and the four harness trees; the diff of record before/ -> after/ counted
# by command: rule lines, the price rule, the fingerprint line, test files apart) · core (core35.sh three times, r1 r2 r3: Bx / Aa S10.2 ·
# S = unit 34's after · C = after/ (SHIPPED) · O = the PATCH line owner-only · N = the key without its caller; BLUE S5B's R1-R7 + the kitchen
# login + the list route) · exercise (bash AND zsh -f; broken, solution, refused, nearmiss) · scan (shapes no capture may hold) · chk
# (chk35.py: each check, each plant red on its own check). Timing and load lines go to .r-<name>.run, never into a capture. One JVM at a time
# on 127.0.0.1:21740-21749. Every password (Asha, Ravi, Meera, Kiran: config-tree files written per start), Basic header, CSRF token and
# session cookie is a 600 file in the run's scratch folder, never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u35.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |== core |GUARD |build [A-Za-z0-9-]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), before/ (= unit 34's after), the harness trees (harness/mk35.py; never shipped)
log build start
cp -c -R "$U/after" "$P/ta"; cp -c -R "$U/before" "$P/tbe"; find "$P/ta" "$P/tbe" -maxdepth 2 -type d -name target -exec rm -rf {} +
python3 -I "$H/mk35.py" "$P" "$H" > /dev/null
cp -c -R "$SEED" "$P/m2-run"
dd() { diff -ruN before after; }
S=$WEB/TiffinBoxSecurity.java
{ for t in ta:after tbe:before hS:hS hC:hC hO:hO hN:hN; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  echo "  the files: $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sed 's#.*/##' | sort | paste -sd' ' -)"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $(basename $f): +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  RULE LINES (TiffinBoxSecurity, lines holding requestMatchers): removed $(diff before/$S after/$S | grep -E '^< ' | grep -c 'requestMatchers(') · added $(diff before/$S after/$S | grep -E '^> ' | grep -c 'requestMatchers(') · rule lines in the chain before $(grep -c '^ *\.requestMatchers(\|^ *\.dispatcherTypeMatchers(\|^ *\.anyRequest(' before/$S) after $(grep -c '^ *\.requestMatchers(\|^ *\.dispatcherTypeMatchers(\|^ *\.anyRequest(' after/$S)"
  diff before/$S after/$S | grep -E '^[<>] ' | grep 'requestMatchers(' | sed -E 's/^([<>]) +/    \1 /'
  echo "  GET-only read line (F0): the record line carries HttpMethod.GET: $(grep -c 'requestMatchers(HttpMethod.GET, "/api/v1/customers/{name}", ' after/$S) · a unit-35 rule line without a method: $(diff before/$S after/$S | grep -E '^> ' | grep 'requestMatchers(' | grep -vc 'HttpMethod\.')"
  echo "  THE PRICE RULE (CustomerPatches): added code lines (not // or Javadoc, not blank) $(diff before/$WEB/CustomerPatches.java after/$WEB/CustomerPatches.java | grep -E '^> ' | sed 's/^> //' | grep -vE '^ *(//|\*|/\*\*)' | grep -cvE '^ *$') · removed $(diff before/$WEB/CustomerPatches.java after/$WEB/CustomerPatches.java | grep -cE '^< ') · its refusal words: $(grep -o '"only the owner sets a price"' after/$WEB/CustomerPatches.java)"
  echo "  THE KEY'S CALLER (IdempotencyKeyFilter): code lines added in fingerprint() $(sed -n '/private static String fingerprint/,/^    }/p' after/$WEB/IdempotencyKeyFilter.java | grep -c 'who') · the Javadoc's fingerprint sentence names the signed-in name: $(grep -c '^ \* signed-in name (Course 10, unit 35' after/$WEB/IdempotencyKeyFilter.java)"
  echo "  TEST FILES (apart): $(dd | grep '^+++ ' | awk '{print $2}' | grep -c '/src/test/') files · @Test methods added $(dd | grep -cE '^\+ *@Test') · rewritten test: ashaAddsRaviChanges asserts 403 on Asha's customer $(grep -c 'assertThat(refused.statusCode()).isEqualTo(403)' after/tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerAuditByTest.java)"
  echo "  migrations: before $(ls before/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') after $(ls after/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') · the hand-built managers unchanged: $([ "$(sed -n '/static .*ownerWithTwoFactors()/,/^    }/p' before/$S)" = "$(sed -n '/static .*ownerWithTwoFactors()/,/^    }/p' after/$S)" ] && [ "$(sed -n '/static .*billOwner()/,/^    }/p' before/$S)" = "$(sed -n '/static .*billOwner()/,/^    }/p' after/$S)" ] && echo yes || echo no)"
  echo "  harness trees vs after/: hC lines changed in TiffinBoxSecurity $(diff "$P/ta/$S" "$P/hC/$S" | grep -c '^[<>]') · hO vs hC $(diff "$P/hC/$S" "$P/hO/$S" | grep -c '^[<>]') line(s) · hN vs hC $(diff "$P/hC/$WEB/IdempotencyKeyFilter.java" "$P/hN/$WEB/IdempotencyKeyFilter.java" | grep -c '^[<>]') line(s)"
  echo "web jar BOOT-INF/lib entries before/ $(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') after/ $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core ×3 (BLOCK (2) (3) (4) (5), the earlier units' rows, S10.2)
log core start; for r in r1 r2 r3; do bash "$H/core35.sh" $r; done > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's files applied over after/, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's CustomerPatches.java (+ TiffinBoxSecurity.java if given) built into after/'s web jar, started on 127.0.0.1:21749; Ravi's own price, its stored value, Ravi's own meal type, its stored value, Ravi on Meera's row, Asha sets Meera's price; PASS only on 403 · 120 · 200 · VEGAN · 403 · 200)"
  for v in broken solution refused nearmiss; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" /bin/bash exercise/check.sh "$d"); rc=$?
      else o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" /bin/zsh -f exercise/check.sh "$d"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run $(grep -cE '[A-Za-z0-9_-]{40,}' "$f") · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp|_csrf|csrf-token|sig|jsessionid)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk35.py" "$U" > "$P/chk.txt" 2>&1; echo "chk35 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
