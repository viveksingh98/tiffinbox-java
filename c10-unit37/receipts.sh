#!/bin/bash
# c10-unit37/receipts.sh — Course 10 unit 37 "CSRF with SPAs": the unit's runs of record (bash 3.2 and 5.x). HARNESS unit: c10-tiffinbox is
# not edited; before/ and after/ both point at c10-unit36/after (= c10-tiffinbox). Run from anywhere:
#   bash c10-unit37/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, openssl, perl, git,
#   zsh, the venv python lib37.sh names)
# Captures (.r-<name>.out, md5 in receipts.md5): build (after/ = TiffinBox, and tp = the LABELLED HARNESS COPY = after/ + harness/ProbeS6.java
# + one hook line, harness/mktp37.py; what the copy adds, counted) · core (harness/u37.sh by curl, one JVM at a time: S = TiffinBox as shipped,
# K / KP / SPA / OFF = the labelled copy with one CSRF switch each, BR = the copy with a per-run RSA key, BR0 = TiffinBox with the same bearer
# token; CSRF DEBUG on every start, CsrfFilter lines counted per request) · exercise (exercise/check.sh: broken, solution and the two wrong
# answers, bash AND zsh -f) · scan (shapes no capture may hold) · chk (chk37.py: each check, each plant red on its own check). Timing and load
# go to .r-<name>.run, never into a capture. Ports 127.0.0.1:21760-21764 only. Every password (config-tree files written per start), Basic
# header, bearer token, RSA key, CSRF token and session cookie is a 600 file in the run's scratch folder, never printed; the scratch folder
# is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u37.XXXXXX); export P
trap 'for f in "$P"/run/*/pid "$P"/x*/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |GUARD |build [A-Za-z0-9-]+ (head|tail):|u37 [a-z0-9]+ (head|tail):)' "$1" | grep -v ' jar md5 ' \
  | sed -E 's/ up on 2176[0-9] \(Started read, readiness 200\)/ up on <port>/' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
# jail N TREE — a scratch folder of its own for a job that runs beside others (lib37.sh's req files are per folder); the tree is a link
jail() { local j=$P/$1; mkdir -p "$j"; ln -s "$P/$2" "$j/$2"; echo "$j"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: ta (after/ = c10-tiffinbox), tp (the LABELLED HARNESS COPY; never shipped as TiffinBox)
log build start
cp -c -R "$U/after/" "$P/ta"; find "$P/ta" -maxdepth 2 -type d -name target -exec rm -rf {} +
python3 -I "$H/mktp37.py" "$P/ta" "$P/tp" "$H/ProbeS6.java" > "$P/mktp.txt"
cp -c -R "$SEED" "$P/m2-run"
{ for t in ta:after tp:labelled-copy; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "the unit's trees: before/ -> $(readlink before) · after/ -> $(readlink after) · after/ = c10-tiffinbox byte for byte: $(diff -r "$U/../c10-tiffinbox" "$U/after/" > /dev/null 2>&1 && echo yes || echo no)"
  echo "THE LABELLED HARNESS COPY tp vs after/: files differing $(diff -rq "$P/ta" "$P/tp" -x target | wc -l | tr -d ' ') · files it adds: $(diff -rq "$P/ta" "$P/tp" -x target | grep '^Only in' | sed 's/.*: //' | paste -sd' ' -) · TiffinBoxSecurity lines added $(diff "$P/ta/$WEB/TiffinBoxSecurity.java" "$P/tp/$WEB/TiffinBoxSecurity.java" | grep -c '^> ') removed $(diff "$P/ta/$WEB/TiffinBoxSecurity.java" "$P/tp/$WEB/TiffinBoxSecurity.java" | grep -c '^< ') · the added line: $(diff "$P/ta/$WEB/TiffinBoxSecurity.java" "$P/tp/$WEB/TiffinBoxSecurity.java" | grep '^> ' | sed 's/^> *//; s/ *\/\/.*//')"
  echo "ProbeS6's switch values (case lines): $(grep -oE 'case "[a-z]+"' "$P/tp/$WEB/ProbeS6.java" | sed 's/case //; s/"//g' | paste -sd' ' -) · start properties it reads: $(grep -oE 'getProperty\("[a-z0-9.]+"' "$P/tp/$WEB/ProbeS6.java" | sed 's/getProperty("//; s/"//' | sort -u | paste -sd' ' -) · its first comment line: $(grep -m1 -E '^ \* ' "$P/tp/$WEB/ProbeS6.java" | sed 's/^ \* //' | cut -c1-60)"
  echo "web jar BOOT-INF/lib entries after/ $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') copy $(unzip -l "$P/tp/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/tp/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
  echo "the shipped tree's CSRF configuration (TiffinBoxSecurity, lines naming csrf, comments aside): $(grep -nE 'csrf' "$P/ta/$WEB/TiffinBoxSecurity.java" | grep -vE '^[0-9]+: *(//|\*|/\*)' | wc -l | tr -d ' ') · a CookieCsrfTokenRepository anywhere in after/'s main source: $(grep -rl 'CookieCsrfTokenRepository' "$P/ta"/*/src/main 2>/dev/null | wc -l | tr -d ' ') · the session cookie key in application.yaml: $(grep -E '^ +same-site:' "$P/ta/tiffinbox-web/src/main/resources/application.yaml" | sed 's/^ *//')"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (by curl), one JVM at a time
log core start
{ echo "== core u37"; RUN=rec PORT=21760 TA=ta TP=tp bash "$H/u37.sh"; } > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: four start lines at once per shell (each its own scratch folder and port), bash then zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural, by curl: the LABELLED HARNESS COPY started with DIR/args; the first write after sign-in echoes the XSRF-TOKEN cookie into X-XSRF-TOKEN, then a tokenless write; PASS only on 200 + stored 211 AND 403 + stored 211)"
  for sh in bash zsh; do
    i=0; for v in broken solution wrong-off wrong-plain; do i=$((i+1)); case $v in broken) d=exercise;; *) d=exercise/$v;; esac
      x=$(jail x$sh$i tp); p=$((21760 + i))
      if [ $sh = bash ]; then ( o=$(EX_H="$x" EX_HARNESS="$H" EX_PORT=$p /bin/bash exercise/check.sh "$d"); echo "rc $? · $o" > "$P/ex-$sh-$v.txt" ) &
      else ( o=$(EX_H="$x" EX_HARNESS="$H" EX_PORT=$p /bin/zsh -f exercise/check.sh "$d"); echo "rc $? · $o" > "$P/ex-$sh-$v.txt" ) & fi
    done; wait
    for v in broken solution wrong-off wrong-plain; do echo "$sh $v: $(cat "$P/ex-$sh-$v.txt")"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters that is not letters only, three dot-joined base64url parts = a JWT,
# key=value echoes of secrets, Basic / Bearer values, an XSRF-TOKEN or JSESSIONID value that is not <masked> / (empty))
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run, not letters only $(grep -oE '[A-Za-z0-9_-]{40,}' "$f" | grep -cE '[0-9_-]') · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp|_csrf|csrf-token|sig|remember-me)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · a cookie value unmasked $(grep -cE '(XSRF-TOKEN|JSESSIONID)=[A-Za-z0-9_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk37.py" "$U" > "$P/chk.txt" 2>&1; echo "chk37 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
