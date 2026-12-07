#!/bin/bash
# c10-unit31/receipts.sh — Course 10 unit 31 "Method Security": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit31/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s4, openssl, perl)
# Captures (.r-<name>.out, md5 in receipts.md5): build (the trees, the diff of record, what the sources say, strings read off the jar) ·
# core (GG = the probe's G / G2 rows in one JVM life · S / Sb / Sw = the shipped bean, the hook's plant, the wrong solution · S10.2) ·
# exercise (bash AND zsh -f) · scan (shapes no capture may hold) · chk (chk31.py: each check, each plant red on its own check).
# Timing and load lines go to .r-<name>.run, never into a capture. One JVM at a time on 127.0.0.1:21700-21709. Every password and Basic
# header is a 600 file in the run's scratch folder, generated per JVM, never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s4}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u31.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |== core |GUARD |build [A-Za-z0-9-]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), before/ (= unit 30's after), the harness trees (never shipped)
log build start
cp -c -R "$U/after" "$P/ta"; rm -rf "$P"/ta/*/target
cp -c -R "$U/before" "$P/tbe"; rm -rf "$P"/tbe/*/target
cp -c -R "$U/before" "$P/tw"; rm -rf "$P"/tw/*/target; (cd "$P/tw" && patch -s -p1 < "$H/tw.diff")
for v in S:solution/CustomerDirectory.java Sb:CustomerDirectory.java Sw:refused/CustomerDirectory.java; do t="$P/tr-${v%%:*}"
  cp -c -R "$P/ta" "$t"; cp "$H/ProbeS31.java" "$t/$WEB/ProbeS31.java"; cp "$U/exercise/${v#*:}" "$t/$WEB/CustomerDirectory.java"; done
cp -c -R "$SEED" "$P/m2-run"
{ for t in ta:after tbe:before tw:harness tr-S:route-shipped tr-Sb:route-plant tr-Sw:route-wrong; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "before -> after (diff -ruN): files $(diff -ruN before after | grep -c '^diff ') · removed lines (^-[^-]): $(diff -ruN before after | grep -cE '^-[^-]')"
  echo "the files: $(diff -ruN before after | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort | paste -sd' ' -) · added lines (^+[^+]): $(diff -ruN before after | grep -cE '^\+[^+]')"
  echo "@EnableMethodSecurity in after/'s main sources: $(grep -rn 'EnableMethodSecurity$' after/tiffinbox-*/src/main | sed 's#^after/tiffinbox-web/src/main/java/com/tiffinbox/web/##; s/:\([0-9]*\):.*/:\1/' | paste -sd' ' -) · in before/'s: $(grep -rl 'EnableMethodSecurity' before/tiffinbox-*/src/main | wc -l | tr -d ' ')"
  echo "method-security annotations in after/'s main sources (@PreAuthorize @PostAuthorize @PreFilter @PostFilter @Secured @RolesAllowed): $(grep -rnE '^ *@(PreAuthorize|PostAuthorize|PreFilter|PostFilter|Secured|RolesAllowed)\(' after/tiffinbox-*/src/main | sed 's#^after/tiffinbox-web/src/main/java/com/tiffinbox/web/##; s/:\([0-9]*\): */:\1 /' | paste -sd'|' -) · in before/'s: $(grep -rnE '^ *@(PreAuthorize|PostAuthorize|PreFilter|PostFilter|Secured|RolesAllowed)\(' before/tiffinbox-*/src/main | wc -l | tr -d ' ')"
  echo "the annotated method's class declaration: $(grep -nE '^(public |final |abstract )*class CustomerDirectory' after/$WEB/CustomerDirectory.java | sed 's/^\([0-9]*\):/:\1 /') · its return line: $(grep -n 'return ' after/$WEB/CustomerDirectory.java | sed 's/^\([0-9]*\): */:\1 /')"
  echo "final classes among the web module's controllers (after/, 'final class' in a file with @RestController / @Controller): $(cd after/$WEB && grep -lE '@(Rest)?Controller' *.java | xargs grep -lE '^(public )?final class' | wc -l | tr -d ' ') · annotated among them: $(cd after/$WEB && grep -lE '@(Rest)?Controller' *.java | xargs grep -lE '^(public )?final class' | xargs grep -lE '^ *@(PreAuthorize|PostAuthorize|PreFilter|PostFilter|Secured|RolesAllowed)\(' | wc -l | tr -d ' ')"
  echo "the shared cache: CustomerRepository.findAll() in after/: $(grep -n -B1 'public List<Customer> findAll()' after/tiffinbox-core/src/main/java/com/tiffinbox/CustomerRepository.java | tr -d '\n' | sed -E 's/  +/ /g; s/^([0-9]+)-/:\1 /; s/([0-9]+):/ :\1/')"
  echo "web jar md5 before/ = after/: $([ "$(md5 -q "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" = "$(md5 -q "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")" ] && echo yes || echo no) · BOOT-INF/lib entries before/ $(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') after/ $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
  mkdir -p "$P/jx"; (cd "$P/jx" && unzip -o -q "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 'BOOT-INF/lib/spring-security-core-*.jar')
  c=org/springframework/security/authorization/method/PreFilterAuthorizationMethodInterceptor.class
  echo "  read off the jar (spring-security-core-7.1.3.jar, $c), strings with 'filter' or 'argument' (case-insensitive):"
  unzip -p "$P"/jx/BOOT-INF/lib/spring-security-core-7.1.3.jar $c | strings | grep -iE 'filter|argument' | grep -vE '^[[:space:]]*L?org/|^\(|^L' | sort -u | sed 's/^/    /'
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (BLOCK (2), (3)'s wrong solution, S10.2)
log core start; bash "$H/core31.sh" rec > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's file applied, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's CustomerDirectory.java + harness/ProbeS31.java built into after/'s web jar, started on 127.0.0.1:21709; Ravi's list, then Asha's list, then Asha's dashboard; PASS only on [Ravi] · all four · customers 4)"
  for v in broken solution refused; do case $v in broken) f=exercise/CustomerDirectory.java;; solution) f=exercise/solution/CustomerDirectory.java;; refused) f=exercise/refused/CustomerDirectory.java;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" EX_ROUTE="$H/ProbeS31.java" /bin/bash exercise/check.sh "$f"); rc=$?
      else o=$(EX_H="$P" EX_TREE="$P/ta" EX_M2="$P/m2-run" EX_ROUTE="$H/ProbeS31.java" /bin/zsh -f exercise/check.sh "$f"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run $(grep -cE '[A-Za-z0-9_-]{40,}' "$f") · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk31.py" "$U" > "$P/chk.txt" 2>&1; echo "chk31 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
