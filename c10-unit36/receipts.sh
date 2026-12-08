#!/bin/bash
# c10-unit36/receipts.sh — Course 10 unit 36 "CSRF: The Attack, Then the Defence": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit36/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (java, jwebserver), mvn, the C10 seed m2-seed-c10-s5b, openssl,
#   perl, node, Google Chrome at /Applications, the venv python lib36.sh names)
# Captures (.r-<name>.out, md5 in receipts.md5): build (after/ before/ and the labelled attack copy tp = before/ + attack/ProbeS6.java + one
# hook line; the diff of record before/ -> after/ counted by command) · core (by curl: u36 A = after/, B = the attack copy with its switch;
# u36c = the attack copy WITHOUT its switch (the one-switch control); u36x = the Set-Cookie bytes with remember-me, after/ and before/; u36e =
# unit 35's hook row and unit 32's rename on after/) · chrome (sealed headless Chrome, harness/u36b.sh + cdp36.mjs: after/, the attack copy,
# the attack copy without its switch - three trees at once, each its own ports -, then the attack copy + SameSite=Lax with the same-site page
# FIRST, and after/ cross-site then an authenticated GET) · exercise (the Chrome pair; bash AND zsh -f; broken, solution, refused) · scan
# (shapes no capture may hold) · chk (chk36.py: each check, each plant red on its own check). Timing, load and the NetLog's raw line go to
# .r-<name>.run, never into a capture. Ports 127.0.0.1:21750-21759 only. Every password (config-tree files written per start), Basic header,
# CSRF token and session cookie is a 600 file in the run's scratch folder, never printed; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u36.XXXXXX); export P
trap 'for f in "$P"/run/*/pid "$P"/j*/run/*/pid "$P"/x*/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; for f in "$P"/run/*/jweb.pid "$P"/j*/run/*/jweb.pid "$P"/x*/run/*/jweb.pid; do [ -f "$f" ] && kill $(cat "$f") 2>/dev/null; done; pkill -f "user-data-dir=$P/" 2>/dev/null; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |GUARD |build [A-Za-z0-9-]+ (head|tail):|u36[a-z]* [a-z0-9]+ ([A-Za-z0-9]+ )?(head|tail):)' "$1" \
  | grep -v ' jar md5 ' \
  | sed -E 's/ \(Started read, readiness 200\)//; s/tiffinbox-[0-9a-f]{32}\.css/tiffinbox-<hash>.css/g; s/URL requests to loopback [0-9]+ · to another host [0-9]+( \(hosts: [^)]*\))? · //; s/TCP connects on loopback [0-9]+ · //; s/ [0-9]+ "GET \/favicon\.ico HTTP\/1\.1" 200;//' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
# jail N TREE... — a scratch folder of its own for a job that runs beside others (lib36.sh's req files are per folder); the trees are links
jail() { local j=$P/$1; shift; mkdir -p "$j"; for t in "$@"; do ln -s "$P/$t" "$j/$t"; done; echo "$j"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: after/ (the anchor change), before/ (= unit 35's after), tp (the labelled attack copy; harness/mktp36.py; never shipped as TiffinBox)
log build start
cp -c -R "$U/after" "$P/ta"; cp -c -R "$U/before" "$P/tbe"; find "$P/ta" "$P/tbe" -maxdepth 2 -type d -name target -exec rm -rf {} +
python3 -I "$H/mktp36.py" "$P/tbe" "$P/tp" "$U/attack/ProbeS6.java" > "$P/mktp.txt"
cp -c -R "$SEED" "$P/m2-run"
dd() { diff -ruN before after; }
Y=tiffinbox-web/src/main/resources/application.yaml
{ for t in ta:after tbe:before tp:attack-copy; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "after/ = c10-tiffinbox byte for byte: $(diff -r "$U/../c10-tiffinbox" "$U/after" > /dev/null 2>&1 && echo yes || echo no)"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $(basename $f): +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  THE KEY (application.yaml): non-comment lines added $(diff before/$Y after/$Y | grep -E '^> ' | sed 's/^> //' | grep -vE '^ *#' | grep -cvE '^ *$') · they read: $(diff before/$Y after/$Y | grep -E '^> ' | sed 's/^> //' | grep -vE '^ *#' | grep -vE '^ *$' | sed 's/^ *//' | paste -sd' ' -) · under server.servlet.session: $(awk '/^server:/{s=1} s&&/^  servlet:/{v=1} v&&/^    session:/{n=1} n&&/^        same-site: lax/{print "yes"; exit}' after/$Y)"
  echo "  THE JAVADOC (DashboardPage): the old line \"The form carries no CSRF token\" before $(grep -c 'The form carries no CSRF token' before/$WEB/DashboardPage.java) after $(grep -c 'The form carries no CSRF token' after/$WEB/DashboardPage.java) · after names _csrf: $(grep -c '_csrf' after/$WEB/DashboardPage.java) · code lines changed (not Javadoc/comment) $(diff before/$WEB/DashboardPage.java after/$WEB/DashboardPage.java | grep -E '^[<>] ' | sed -E 's/^[<>] //' | grep -vE '^ *(\*|/\*\*|//)' | grep -cvE '^ *$')"
  echo "  TESTS: new test files $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#.*/##' | paste -sd' ' -) · @Test methods added $(dd | grep -cE '^\+ *@Test') · test files changed that existed before $(for f in $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#^after/##'); do [ -f "before/$f" ] && echo $f; done | wc -l | tr -d ' ')"
  echo "  TiffinBoxSecurity unchanged: $(cmp -s before/$WEB/TiffinBoxSecurity.java after/$WEB/TiffinBoxSecurity.java && echo yes || echo no) · migrations: before $(ls before/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') after $(ls after/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ')"
  echo "THE ATTACK COPY tp vs before/: files differing $(diff -rq "$P/tbe" "$P/tp" -x target | wc -l | tr -d ' ') · TiffinBoxSecurity lines added $(diff "$P/tbe/$WEB/TiffinBoxSecurity.java" "$P/tp/$WEB/TiffinBoxSecurity.java" | grep -c '^> ') removed $(diff "$P/tbe/$WEB/TiffinBoxSecurity.java" "$P/tp/$WEB/TiffinBoxSecurity.java" | grep -c '^< ') · the added line: $(diff "$P/tbe/$WEB/TiffinBoxSecurity.java" "$P/tp/$WEB/TiffinBoxSecurity.java" | grep '^> ' | sed 's/^> *//; s/ *\/\/.*//') · ProbeS6's switches (case / if on a probe property): $(grep -cE 'getProperty\("probe\.' "$P/tp/$WEB/ProbeS6.java") · its first comment line: $(grep -m1 -E '^ \* ' "$P/tp/$WEB/ProbeS6.java" | sed 's/^ \* //' | cut -c1-49)"
  echo "attack/README.md first line: $(head -1 attack/README.md)"
  echo "web jar BOOT-INF/lib entries before/ $(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') after/ $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tbe/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (by curl), one JVM at a time
log core start
{ for s in u36 u36c u36x u36e; do echo "== core $s"; RUN=rec bash "$H/$s.sh"; done; } > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- chrome: three trees at once (each its own scratch folder and ports), then two more at once
log chrome start
X1=x1.html; S1=s1.html
j1=$(jail j1 ta); j2=$(jail j2 tp); j3=$(jail j3 tp)
( P=$j1 RUN=rec LABEL=BA TREE=ta PORT=21750 AP=21751 DP=21752 bash "$H/u36b.sh" > "$P/c1.txt" 2>&1 ) &
( P=$j2 RUN=rec LABEL=BB TREE=tp PORT=21753 AP=21754 DP=21755 bash "$H/u36b.sh" --probe.s6.csrf=off > "$P/c2.txt" 2>&1 ) &
( P=$j3 RUN=rec LABEL=BC TREE=tp PORT=21756 AP=21757 DP=21758 bash "$H/u36b.sh" > "$P/c3.txt" 2>&1 ) &
wait
j4=$(jail j4 tp); j5=$(jail j5 ta)
( P=$j4 STEPS="same=http://localhost:21751/$S1 cross=http://127.0.0.1:21751/$X1" RUN=rec LABEL=BD TREE=tp PORT=21750 AP=21751 DP=21752 bash "$H/u36b.sh" --probe.s6.csrf=off --server.servlet.session.cookie.same-site=lax > "$P/c4.txt" 2>&1 ) &
( P=$j5 STEPS="cross=http://127.0.0.1:21754/$X1" AFTERGET=1 RUN=rec LABEL=BE TREE=ta PORT=21753 AP=21754 DP=21755 bash "$H/u36b.sh" > "$P/c5.txt" 2>&1 ) &
wait
{ n=0; for c in "anchor: after/ (the NEW anchor)" "attack: the labelled attack copy, --probe.s6.csrf=off" "noswitch: the attack copy WITHOUT its switch (unit 35's chain)" "attack-lax-same-first: the attack copy + same-site=lax, the same-site page FIRST (the exercise's wrong solution)" "anchor-cross-then-get: after/, the cross-site page, then an authenticated GET /dashboard"; do
    n=$((n+1)); echo "== chrome c$n $c"; cat "$P/c$n.txt"; done; } > "$P/chrome.txt" 2>&1
grep -h 'NetLog' "$P"/c[1-5].txt | sed 's/^/  raw: /' >> "$U/.r-chrome.run"
pub "$P/chrome.txt" chrome; log chrome end
# ---- exercise: the Chrome pair, three start lines at once per shell (each its own scratch folder and ports), bash then zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural, the Chrome PAIR: the labelled attack copy started with DIR/args; the same-site page FIRST (Yusuf), then the page on another site (Xavier), both soon after the sign-in; PASS only on Yusuf 404 AND Xavier 404 with both posts seen by Chrome)"
  for sh in bash zsh; do
    i=0; for v in broken solution refused; do i=$((i+1)); case $v in broken) d=exercise;; *) d=exercise/$v;; esac
      x=$(jail x$sh$i tp); b=$((21747 + 3 * i))
      if [ $sh = bash ]; then ( o=$(EX_H="$x" EX_HARNESS="$H" EX_PORTS="$b $((b+1)) $((b+2))" /bin/bash exercise/check.sh "$d"); echo "rc $? · $o" > "$P/ex-$sh-$v.txt" ) &
      else ( o=$(EX_H="$x" EX_HARNESS="$H" EX_PORTS="$b $((b+1)) $((b+2))" /bin/zsh -f exercise/check.sh "$d"); echo "rc $? · $o" > "$P/ex-$sh-$v.txt" ) & fi
    done; wait
    for v in broken solution refused; do echo "$sh $v: $(cat "$P/ex-$sh-$v.txt")"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters that is not letters only - Chrome's reason word
# SchemefulSameSiteUnspecifiedTreatedAsLax is 40 letters -, three dot-joined base64url parts, key=value echoes of secrets)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-chrome.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run, not letters only $(grep -oE '[A-Za-z0-9_-]{40,}' "$f" | grep -cE '[0-9_-]') · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp|_csrf|csrf-token|sig|jsessionid|remember-me)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f")"; done; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk36.py" "$U" > "$P/chk.txt" 2>&1; echo "chk36 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core chrome exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
