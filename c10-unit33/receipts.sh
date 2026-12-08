#!/bin/bash
# c10-unit33/receipts.sh — Course 10 unit 33 "ACLs, and When You Actually Need Them": the unit's runs of record (bash 3.2 and 5.x). HARNESS
# unit: c10-tiffinbox is not edited; before/ and after/ both point at c10-unit32/after. Run from anywhere:
#   bash c10-unit33/receipts.sh        (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, openssl, perl, git)
# Captures (.r-<name>.out, md5 in receipts.md5): build (the harness tree th = after/ + harness/mk33.py, and after/, built offline; what the
# harness adds, counted) · core (harness/core33.sh: J = the ACL share beside the real route, S = the shares table on the real route, X = the
# module's start failures, W = the exercise's wrong solution, each ×3; S10.2) · exercise (bash AND zsh -f) · scan (shapes no capture may
# hold) · chk (chk33.py: each check, each plant red on its own check). Timing and load lines go to .r-<name>.run, never into a capture.
# One JVM at a time on 127.0.0.1:21720-21729. Every password, Basic header and session cookie is a 600 file in the run's scratch folder,
# never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u33.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; H32="$U/../c10-unit32/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |GUARD |build [A-Za-z0-9-]+ (head|tail):)' "$1" | sed -E 's/ \(Started read, readiness 200\)//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: th (after/ + the harness; never shipped), ta (after/ = c10-unit32/after = c10-tiffinbox)
log build start
cp -c -R "$U/after/" "$P/ta"; rm -rf "$P"/ta/*/target
cp -c -R "$U/after/" "$P/thsrc"; rm -rf "$P"/thsrc/*/target; python3 -I "$H/mk33.py" "$P/thsrc" "$H" "$H32" > /dev/null
cp -c -R "$P/thsrc" "$P/th"
cp -c -R "$SEED" "$P/m2-run"
{ for t in th ta; do bash "$H/build.sh" $t -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "the unit's trees: before/ -> $(readlink before) · after/ -> $(readlink after) · HEAD:c10-tiffinbox $(git rev-parse HEAD:c10-tiffinbox | cut -c1-12) · HEAD:c10-unit32/after $(git rev-parse HEAD:c10-unit32/after | cut -c1-12)"
  echo "files the harness adds to th's web source: $(diff <(cd "$P/ta" && find tiffinbox-web/src -type f | sort) <(cd "$P/thsrc" && find tiffinbox-web/src -type f | sort) | grep '^>' | sed 's#.*/##' | sort | paste -sd' ' -) · files it changes: $(cd "$P" && diff -rq ta thsrc | grep -c '^Files ')"
  echo "lines th changes in TiffinBoxSecurity.java (diff, lines starting < or >): $(cd "$P" && diff ta/$WEB/TiffinBoxSecurity.java thsrc/$WEB/TiffinBoxSecurity.java | grep -cE '^[<>]')"
  echo "the ACL tables in harness/V900__probe_acl.sql: $(grep -c '^CREATE TABLE' "$H/V900__probe_acl.sql") ($(grep -oE '^CREATE TABLE [a-z_]+' "$H/V900__probe_acl.sql" | awk '{print $3}' | paste -sd' ' -))"
  echo "the harness's ACL wiring, ProbeS5B.java's Acl class (its 'static class Acl' line to its closing brace): lines $(awk '/^    static class Acl \{/{f=1} f{n++} f&&/^    \}$/{print n; exit}' "$H/ProbeS5B.java") · @Bean methods in it $(awk '/^    static class Acl \{/{f=1} f&&/@Bean/{n++} f&&/^    \}$/{print n; exit}' "$H/ProbeS5B.java") · the declared expression handler outside it: $(grep -c 'static MethodSecurityExpressionHandler probeExpressionHandler' "$H/ProbeS5B.java")"
  echo "the classes the Acl class constructs (new X):$(sed -n '/^    static class Acl {/,/^    }$/p' "$H/ProbeS5B.java" | grep -oE 'new [A-Z][A-Za-z]+\(' | sed 's/new //; s/(//' | sort -u | paste -sd' ' -)"
  echo "the labelled harness route and its check: $(grep -nE '@GetMapping\(value = "/probe/s5b/acl/\{name\}"|@PreAuthorize\("hasPermission' "$H/ProbeS5B.java" | sed -E 's/^([0-9]+): +/:\1 /' | paste -sd'|' - | sed 's/|/ | /')"
  echo "web jar BOOT-INF/lib entries ta $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') th $(unzip -l "$P/th/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · in th only: $(diff <(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort) <(unzip -l "$P/th/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort) | grep '^>' | sed 's#^> BOOT-INF/lib/##' | paste -sd' ' -) · in ta only: $(diff <(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort) <(unzip -l "$P/th/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort) | grep -c '^<')"
  echo "DenyAllPermissionEvaluator's WARN text, read off the jar (spring-security-core, unzip -p | strings): $(unzip -p "$P/th/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" BOOT-INF/lib/spring-security-core-7.1.3.jar > "$P/ssc.jar" && unzip -p "$P/ssc.jar" org/springframework/security/access/expression/DenyAllPermissionEvaluator.class | strings | grep -E 'Denying user' | head -1 | sed 's/^[^A-Z]*//')"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (BLOCK (2)-(5), each ×3; S10.2)
log core start; bash "$H/core33.sh" > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: the learner's file applied over the harness tree, bash AND zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the learner's Ev33Wiring.java built into the harness tree's web jar, started with the evaluator as a bean only on 127.0.0.1:21729; Ravi -> his own record, Ravi -> Sunil's, Meera -> her own; PASS only on 200 · 403 · 200)"
  for v in broken solution refused; do case $v in broken) dd=exercise;; solution) dd=exercise/solution;; refused) dd=exercise/refused;; esac
    for sh in bash zsh; do
      if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE="$P/thsrc" EX_M2="$P/m2-run" /bin/bash exercise/check.sh "$dd"); rc=$?
      else o=$(EX_H="$P" EX_TREE="$P/thsrc" EX_M2="$P/m2-run" /bin/zsh -f exercise/check.sh "$dd"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run $(grep -cE '[A-Za-z0-9_-]{40,}' "$f") · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp|_csrf|csrf-token|sig|jsessionid)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk33.py" "$U" > "$P/chk.txt" 2>&1; echo "chk33 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
