#!/bin/bash
# c10-unit30/receipts.sh — Course 10 unit 30 "Roles vs Authorities vs Scopes": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit30/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s4, openssl, perl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (the trees, the diff of record, strings read off the jar) · core (Ac / F / G / F2 / the
# issuer's token / S10.2) · exercise (bash AND zsh -f) · chk (chk30.py: each check, each plant red on its own check) · scan (shapes no capture
# may hold). Timing and load lines go to .r-<name>.run, never into a capture. One JVM at a time on 127.0.0.1:21690-21699 (the issuer and the
# app it serves: two). Every password, client secret, token and Basic header is a 600 file in the run's scratch folder, generated per JVM,
# never printed (a token: its shape and claim NAMES only); the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s4}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u30.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"
pub() { grep -vE '^(GATE |== core |GUARD |build [a-z0-9]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), before/ (= unit 29's after), the harness tree (after/ + harness/tw.diff, never shipped)
log build start
cp -c -R "$U/after" "$P/ta"; rm -rf "$P"/ta/*/target
cp -c -R "$U/before" "$P/tbe"; rm -rf "$P"/tbe/*/target
cp -c -R "$U/after" "$P/tw"; rm -rf "$P"/tw/*/target; (cd "$P/tw" && patch -s -p1 < "$H/tw.diff")
cp -c -R "$SEED" "$P/m2-run"
{ for t in ta:after tbe:before tw:harness; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [a-z0-9]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "before -> after (diff -ruN): files $(diff -ruN before after | grep -c '^diff ') · removed lines (^-[^-]): $(diff -ruN before after | grep -cE '^-[^-]')"
  echo "the files: $(diff -ruN before after | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort | paste -sd' ' -) · added lines (^+[^+]): $(diff -ruN before after | grep -cE '^\+[^+]')"
  echo "tiffinbox-*/src/main in before/ and after/: $(for m in tiffinbox-core tiffinbox-web tiffinbox-client tiffinbox-issuer; do diff -rq -x test before/$m after/$m > /dev/null || echo DIFFERENT; done | grep -q DIFFERENT && echo DIFFERENT || echo same) (each module diffed with its test folders excluded)"
  echo "web jar md5 before/ = after/: $([ "$(md5 -q "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" = "$(md5 -q "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" ] && echo yes || echo no) · BOOT-INF/lib entries (after/): $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/')"
  echo "the owner line in after/ (TiffinBoxSecurity.java): $(grep -n 'requestMatchers("/revenue", "/kitchen", "/dashboard")' after/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java | sed 's/^\([0-9]*\): */:\1 /')"
  mkdir -p "$P/jx"; (cd "$P/jx" && unzip -o -q "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 'BOOT-INF/lib/spring-security-core-*.jar')
  for c in AuthorityAuthorizationManager AllAuthoritiesAuthorizationManager; do
    echo "  read off the jar (spring-security-core-7.1.3.jar, org/springframework/security/authorization/$c.class), strings with 'ROLE_' or 'hasAnyRole':"
    unzip -p "$P"/jx/BOOT-INF/lib/spring-security-core-7.1.3.jar org/springframework/security/authorization/$c.class | strings | grep -E 'ROLE_|hasAnyRole|hasRole' | sort -u | sed 's/^/    /'; done
  (cd "$P/jx" && unzip -o -q "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 'BOOT-INF/lib/spring-security-oauth2-resource-server-*.jar')
  echo "  read off the jar (spring-security-oauth2-resource-server-7.1.3.jar, org/springframework/security/oauth2/server/resource/web/access/BearerTokenAccessDeniedHandler.class), strings with 'insufficient_scope' or 'higher privileges':"
  unzip -p "$P"/jx/BOOT-INF/lib/spring-security-oauth2-resource-server-7.1.3.jar org/springframework/security/oauth2/server/resource/web/access/BearerTokenAccessDeniedHandler.class | strings | grep -E 'insufficient_scope|higher privileges' | sort -u | sed 's/^/    /'
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (BLOCK (2), S10.2)
log core start; bash "$H/core30.sh" rec > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's file applied, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's TiffinBoxSecurity.java built into after/'s web jar, started on 127.0.0.1:21699, Asha and Ravi asked; PASS only on Asha 200 and Ravi 403)"
  for v in broken solution refused; do case $v in broken) f=exercise/TiffinBoxSecurity.java;; solution) f=exercise/solution/TiffinBoxSecurity.java;; refused) f=exercise/refused/TiffinBoxSecurity.java;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" /bin/bash exercise/check.sh "$f"); rc=$?
      else o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" /bin/zsh -f exercise/check.sh "$f"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run $(grep -cE '[A-Za-z0-9_-]{40,}' "$f") · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk30.py" "$U" > "$P/chk.txt" 2>&1; echo "chk30 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
