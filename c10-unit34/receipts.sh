#!/bin/bash
# c10-unit34/receipts.sh — Course 10 unit 34 "Role Hierarchies and Permission Models": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit34/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, openssl, perl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (the three trees; the diff of record before/ -> after/ counted by command: rule lines,
# the hierarchy bean, migration rows, test files apart) · core (core34.sh three times, r1 r2 r3: Bx before/ · Aa after/ = SHIPPED: H3 on the
# kitchen user Kiran, what Kiran still reads, the earlier units' hand-built managers · Hs H0 H1 H2 K H4 H5 W on the labelled harness tree ·
# S10.2) · exercise (bash AND zsh -f; broken, solution, refused, nearmiss) · scan (shapes no capture may hold) · chk (chk34.py: each check,
# each plant red on its own check). Timing and load lines go to .r-<name>.run, never into a capture. One JVM at a time on 127.0.0.1:21730-21739.
# Every password (Asha, Ravi, Meera, Kiran: config-tree files written per start), Basic header, CSRF token, TOTP code and session cookie is a 600
# file in the run's scratch folder, never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u34.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web; MIG=tiffinbox-core/src/main/resources/db/migration
pub() { grep -vE '^(GATE |== core |GUARD |build [A-Za-z0-9-]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), before/ (= unit 32's after), the harness tree (after/ + harness/mk34.py; never shipped)
log build start
cp -c -R "$U/after" "$P/ta"; rm -rf "$P"/ta/*/target
cp -c -R "$U/before" "$P/tbe"; rm -rf "$P"/tbe/*/target
cp -c -R "$U/after" "$P/th"; rm -rf "$P"/th/*/target; python3 -I "$H/mk34.py" "$P/th" "$H" > /dev/null
cp -c -R "$SEED" "$P/m2-run"
dd() { diff -ruN before after; }
code() { grep -vE '^ *(//|\*|/\*\*)' | grep -cvE '^ *$'; }
{ for t in ta:after tbe:before th:harness; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  echo "  the files: $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort | paste -sd' ' -)"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $f: +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  S=$WEB/TiffinBoxSecurity.java
  echo "  RULE LINES (TiffinBoxSecurity.java, lines holding requestMatchers): removed $(diff before/$S after/$S | grep -E '^< ' | grep -c 'requestMatchers(') · added $(diff before/$S after/$S | grep -E '^> ' | grep -c 'requestMatchers(') · rule lines in the chain before $(grep -c '^ *\.requestMatchers(\|^ *\.dispatcherTypeMatchers(\|^ *\.anyRequest(' before/$S) after $(grep -c '^ *\.requestMatchers(\|^ *\.dispatcherTypeMatchers(\|^ *\.anyRequest(' after/$S)"
  diff before/$S after/$S | grep -E '^[<>] ' | grep 'requestMatchers(' | sed -E 's/^([<>]) +/    \1 /'
  echo "  THE HIERARCHY BEAN (TiffinBoxSecurity.java): added code lines (not // or Javadoc, not blank) $(diff before/$S after/$S | grep -E '^> ' | sed 's/^> //' | grep -v 'requestMatchers(' | code) · of them the hierarchy itself (fromHierarchy): $(diff before/$S after/$S | grep -E '^> ' | grep -c 'fromHierarchy(')"
  diff before/$S after/$S | grep -E '^> ' | sed 's/^> //' | grep -v 'requestMatchers(' | grep -vE '^ *(//|\*|/\*\*)' | grep -vE '^ *$' | sed 's/^ */    + /; s/org\.springframework\.security\.access\.hierarchicalroles\.//g'
  echo "  MIGRATION ROWS: V9 files $(ls after/$MIG | grep -c '^V9__') · INSERT statements in V9 $(grep -c '^INSERT INTO app_user' after/$MIG/V9__kitchen_user.sql) · its row: $(grep '^INSERT' after/$MIG/V9__kitchen_user.sql) · lines naming a password: $(grep -ci 'password' after/$MIG/V9__kitchen_user.sql), comment lines among them $(grep -i 'password' after/$MIG/V9__kitchen_user.sql | grep -c '^--') · password_hash in its column list $(grep -c '^INSERT INTO app_user ([^)]*password_hash' after/$MIG/V9__kitchen_user.sql)"
  echo "  TEST FILES (apart): $(dd | grep '^+++ ' | awk '{print $2}' | grep -c '/src/test/') files · added lines in them $(for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | grep '/src/test/'); do diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]'; done | paste -sd+ - | bc) · @Test methods added $(dd | grep -cE '^\+ *@Test')"
  echo "  the ITs' history lines in after/: $(grep -c '"9 kitchen user true"' after/tiffinbox-web/src/test/java/com/tiffinbox/CustomerEntityRepositoryIT.java) CustomerEntityRepositoryIT · $(grep -c '"8 true", "9 true"' after/tiffinbox-web/src/test/java/com/tiffinbox/jdbc/CustomerAggregatesIT.java) CustomerAggregatesIT"
  echo "  the hand-built managers in after/ unchanged from before/: ownerWithTwoFactors() + billOwner() bodies equal: $([ "$(sed -n '/static .*ownerWithTwoFactors()/,/^    }/p' before/$S)" = "$(sed -n '/static .*ownerWithTwoFactors()/,/^    }/p' after/$S)" ] && [ "$(sed -n '/static .*billOwner()/,/^    }/p' before/$S)" = "$(sed -n '/static .*billOwner()/,/^    }/p' after/$S)" ] && echo yes || echo no)"
  echo "  kitchen user's password in the repo: config-tree file read at start (passwordsFromConfigTree, unchanged: $(cmp -s <(sed -n '/passwordsFromConfigTree/,/^    }/p' before/$S) <(sed -n '/passwordsFromConfigTree/,/^    }/p' after/$S) && echo yes || echo no)); 'kiran' in after/'s main sources: $(grep -rli 'kiran' after/*/src/main | sed 's#^after/##' | sort | paste -sd' ' -)"
  echo "the harness tree th = after/ + harness/mk34.py: files added $(diff -rq "$P/ta" "$P/th" 2>/dev/null | grep -c '^Only in') ($(diff -rq "$P/ta" "$P/th" 2>/dev/null | grep '^Only in' | sed 's/.*: //' | grep -v '^target$' | paste -sd' ' -)) · TiffinBoxSecurity lines changed $(diff "$P/ta/$S" "$P/th/$S" | grep -c '^[<>]')"
  echo "web jar BOOT-INF/lib entries before/ $(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') after/ $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core ×3 (BLOCK (2) (3) (5), the earlier units' rows, S10.2)
log core start; for r in r1 r2 r3; do bash "$H/core34.sh" $r; done > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's TiffinBoxSecurity.java applied over after/, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's TiffinBoxSecurity.java built into after/'s web jar, started on 127.0.0.1:21739; Kiran /kitchen, Asha /kitchen, Kiran /revenue, Ravi /kitchen; PASS only on 200 · 200 · 403 · 403 with the /kitchen rule untouched)"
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
python3 -I -B "$H/chk34.py" "$U" > "$P/chk.txt" 2>&1; echo "chk34 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
