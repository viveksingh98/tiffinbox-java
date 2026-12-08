#!/bin/bash
# c10-unit32/receipts.sh — Course 10 unit 32 "Ownership Checks": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit32/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s4, openssl, perl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (the trees, the diff of record, what the sources say) · core (Bx = the hook on the
# base tree · Aa = the shipped way 1, the O block · W = the four ways on the real route with the statement counter · RN = the rename ·
# S10.2) · exercise (bash AND zsh -f) · scan (shapes no capture may hold) · chk (chk32.py: each check, each plant red on its own check).
# Timing and load lines go to .r-<name>.run, never into a capture. One JVM at a time on 127.0.0.1:21710-21719. Every password, Basic
# header, CSRF token and session cookie is a 600 file in the run's scratch folder, never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s4}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u32.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |== core |GUARD |build [A-Za-z0-9-]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), before/ (= unit 31's after), the ways tree (after/ + harness/mkw.py; never shipped)
log build start
cp -c -R "$U/after" "$P/ta"; rm -rf "$P"/ta/*/target
cp -c -R "$U/before" "$P/tbe"; rm -rf "$P"/tbe/*/target
cp -c -R "$U/after" "$P/tw"; rm -rf "$P"/tw/*/target; python3 -I "$H/mkw.py" "$P/tw" "$H" > /dev/null
cp -c -R "$SEED" "$P/m2-run"
{ for t in ta:after tbe:before tw:ways; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "before -> after (diff -ruN): files $(diff -ruN before after | grep -c '^diff ') · removed lines (^-[^-]): $(diff -ruN before after | grep -cE '^-[^-]')"
  echo "the files: $(diff -ruN before after | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort | paste -sd' ' -) · added lines (^+[^+]): $(diff -ruN before after | grep -cE '^\+[^+]')"
  echo "TiffinBoxSecurity.java added lines that are code (not // or Javadoc): $(diff before/$WEB/TiffinBoxSecurity.java after/$WEB/TiffinBoxSecurity.java | grep -E '^> ' | sed 's/^> //' | grep -vE '^ *(//|\*|/\*\*)' | grep -cvE '^ *$')"
  echo "the rule line in after/: $(grep -n 'requestMatchers("/api/v1/customers/{name}/bill"' after/$WEB/TiffinBoxSecurity.java | sed -E 's/^([0-9]+): +/:\1 /')"
  echo "the rule line's place: $(grep -nE 'requestMatchers\("/revenue"|requestMatchers\("/api/v1/customers/\{name\}/bill"|anyRequest\(\)' after/$WEB/TiffinBoxSecurity.java | sed -E 's/^([0-9]+):.*(revenue|bill"|anyRequest).*/:\1 \2/' | paste -sd' ' -)"
  echo "rules naming the signed download in after/: $(grep -c 'bill/signed"' after/$WEB/TiffinBoxSecurity.java) · CustomerBills in after/: $(grep -nE '^final class CustomerBills' after/$WEB/CustomerBills.java | sed 's/^\([0-9]*\):/:\1 /') · CustomerBills before/ = after/: $(cmp -s before/$WEB/CustomerBills.java after/$WEB/CustomerBills.java && echo yes || echo no)"
  echo "the signed route's purpose, read in CustomerBills.java: :47 '$(sed -n '47p' after/$WEB/CustomerBills.java | sed 's/^ *\* *//' | cut -c1-60)…' · :60 '…$(sed -n '60p' after/$WEB/CustomerBills.java | sed 's/.*no store - //' | cut -c1-60)'"
  echo "the 404's writer: TiffinBoxErrors.java $(grep -nE 'CUSTOMER_NOT_FOUND = |@ExceptionHandler\(CustomerNotFound' after/$WEB/TiffinBoxErrors.java | sed -E 's/^([0-9]+): +/:\1 /' | cut -c1-90 | paste -sd'|' - | sed 's/|/ | /') · CustomerNotFound.java $(grep -n 'no customer named' after/$WEB/CustomerNotFound.java | sed -E 's/^([0-9]+): +/:\1 /')"
  echo "final classes among the web module's controllers (after/, 'final class' in a file with @RestController / @Controller): $(cd after/$WEB && grep -lE '@(Rest)?Controller' *.java | xargs grep -lE '^(public )?final class' | wc -l | tr -d ' ') · annotated among them: $(cd after/$WEB && grep -lE '@(Rest)?Controller' *.java | xargs grep -lE '^(public )?final class' | xargs grep -lE '^ *@(PreAuthorize|PostAuthorize|PreFilter|PostFilter|Secured|RolesAllowed)\(' | wc -l | tr -d ' ')"
  echo "the ways tree's declared service: $(grep -nE '^    static class BillAccess|@PreAuthorize\(' "$H/Ev32Ways.java" | sed -E 's/^([0-9]+): +/:\1 /' | paste -sd'|' - | sed 's/|/ | /g')"
  echo "web jar BOOT-INF/lib entries before/ $(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') after/ $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no) · spring-security-data in the web jar: $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'spring-security-data')"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (BLOCK (2) (3) (4), the O block, the hook on the base tree, S10.2)
log core start; bash "$H/core32.sh" rec > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's files applied over before/, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's .java files built into before/'s web jar, started on 127.0.0.1:21719; Ravi -> Meera's bill, Asha -> Meera's bill, Ravi -> his own; PASS only on 403 · 200 + the first line · 200 + the first line)"
  for v in broken solution refused; do case $v in broken) dd=exercise;; solution) dd=exercise/solution;; refused) dd=exercise/refused;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE="$P/tbe" EX_M2="$P/m2-run" /bin/bash exercise/check.sh "$dd"); rc=$?
      else o=$(EX_H="$P" EX_TREE="$P/tbe" EX_M2="$P/m2-run" /bin/zsh -f exercise/check.sh "$dd"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run $(grep -cE '[A-Za-z0-9_-]{40,}' "$f") · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp|_csrf|csrf-token|sig|jsessionid)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk32.py" "$U" > "$P/chk.txt" 2>&1; echo "chk32 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
