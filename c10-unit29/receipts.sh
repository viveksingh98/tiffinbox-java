#!/bin/bash
# c10-unit29/receipts.sh — Course 10 unit 29 "Request-Level Authorization": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit29/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s4, ../c10-unit02/before)
# Captures (.r-<name>.out, md5 in receipts.md5): build · census (BLOCK (1): every route source) · core (A / C / Dc / W / loud / BLOCK (4) at
# DEBUG) · exercise (bash AND zsh -f) · chk (chk29.py: each check, each plant red on its own check) · scan (shapes no capture may hold).
# Timing and load lines go to .r-<name>.run, never into a capture. One JVM at a time on 127.0.0.1:21680-21689. Every password, TOTP secret,
# code and cookie is a 600 file in the run's scratch folder, generated per JVM, never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s4}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u29.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; PY=/Users/viveksingh/.venvs/slides2video/bin/python
pub() { grep -vE '^(GATE |== (census|core) |GUARD |build [a-z0-9]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), the harness tree (after/ + harness/tw.diff, never shipped), S1's tree (../c10-unit02/before)
log build start
cp -c -R "$U/after" "$P/ta"; rm -rf "$P"/ta/*/target
cp -c -R "$U/after" "$P/tw"; rm -rf "$P"/tw/*/target; (cd "$P/tw" && patch -s -p1 < "$H/tw.diff")
cp -c -R "$U/../c10-unit02/before" "$P/s1"; rm -rf "$P"/s1/*/target
cp -c -R "$SEED" "$P/m2-run"
{ for t in ta:after tw:harness s1:s1; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [a-z0-9]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "before -> after (diff -ruN): files $(diff -ruN before after | grep -c '^diff ') · removed lines (^-[^-]): $(diff -ruN before after | grep -cE '^-[^-]')"
  echo "the files: $(diff -ruN before after | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort | paste -sd' ' -) · added lines (^+[^+]): $(diff -ruN before after | grep -cE '^\+[^+]')"
  echo "tiffinbox-*/src/main in before/ and after/: $(for m in tiffinbox-core tiffinbox-web tiffinbox-client tiffinbox-issuer; do diff -rq -x test before/$m after/$m > /dev/null || echo DIFFERENT; done | grep -q DIFFERENT && echo DIFFERENT || echo same) (each module diffed with its test folders excluded)"
  echo "web jar BOOT-INF/lib entries (after/): $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/')"
  mkdir -p "$P/jx"; (cd "$P/jx" && unzip -o -q "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 'BOOT-INF/lib/spring-security-config-*.jar')
  echo "  read off the jar: $(unzip -p "$P"/jx/BOOT-INF/lib/spring-security-config-7.1.3.jar org/springframework/security/config/annotation/web/AbstractRequestMatcherRegistry.class | strings | grep -oE "Can't configure [A-Za-z ]+" | sort | paste -sd'|' - | sed 's/|/ | /g') (spring-security-config-7.1.3.jar, AbstractRequestMatcherRegistry.class)"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- census (BLOCK (1)) and core (BLOCK (3), (4), loud, quiet)
log census start; bash "$H/census29.sh" rec > "$P/census.txt" 2>&1; pub "$P/census.txt" census; log census end
log core start; bash "$H/core29.sh" rec > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's file applied, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's TiffinBoxSecurity.java built into after/'s web jar, started on 127.0.0.1:21688, Ravi and Asha asked; PASS only on Ravi 403 x3 and Asha 200)"
  for v in broken solution refused; do case $v in broken) f=exercise/TiffinBoxSecurity.java;; solution) f=exercise/solution/TiffinBoxSecurity.java;; refused) f=exercise/refused/TiffinBoxSecurity.java;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" /bin/bash exercise/check.sh "$f"); rc=$?
      else o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" /bin/zsh -f exercise/check.sh "$f"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-census.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run $(grep -cE '[A-Za-z0-9_-]{40,}' "$f") · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|password|totp)[=:] *[A-Za-z0-9+/]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk29.py" "$U" > "$P/chk.txt" 2>&1; echo "chk29 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build census core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
