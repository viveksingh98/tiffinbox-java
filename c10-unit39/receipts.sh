#!/bin/bash
# c10-unit39/receipts.sh — Course 10 unit 39 "Security Headers": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit39/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (java, jwebserver), mvn, the C10 seed m2-seed-c10-s5b, openssl,
#   perl, node, Google Chrome at /Applications, the venv python lib39.sh names)
# Captures (.r-<name>.out, md5 in receipts.md5): build (the two LABELLED HARNESS COPIES tp = before/ + harness/ProbeS6B.java + one hook line
# and tpx = after/ + the same two; the diff of record before/ -> after/ counted by command) · core (by curl, harness/u39h.sh: six answers'
# header lines and body bytes on before/'s chain vs after/'s, and C10-17's two round trips on after/) · chrome (sealed headless Chrome,
# harness/u39.sh + cdp39.mjs, three JVMs at a time, each its own three ports: A = before/'s defaults, B = the harness copy with X-Frame-Options
# off, F = B + frame-ancestors 'none'; then X = the NEW anchor (after/), SO = the harness copy with frameOptions sameOrigin, PP = the harness copy
# with a Permissions-Policy list without publickey-credentials-get) - each with its EXPECT asserted per run · exercise (exercise/check.sh,
# bash AND zsh -f; broken, solution, the two wrong answers) · scan (shapes no capture may hold) · chk (chk39.py: each check, each plant red on
# its own check). Timing, load and the NetLog's raw line go to .r-<name>.run, never into a capture. Ports 127.0.0.1:21780-21789 only. Every
# password (config-tree files written per start), Basic header and session cookie is a 600 file in the run's scratch folder, never printed;
# the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u39.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; for f in "$P"/run/*/jweb.pid; do [ -f "$f" ] && kill $(cat "$f") 2>/dev/null; done; pkill -f "user-data-dir=$P/" 2>/dev/null; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web; SEC=$WEB/TiffinBoxSecurity.java
pub() { grep -vE '^(GATE |GUARD |build [A-Za-z0-9-]+ (head|tail):|u39[a-z]* [a-z0-9]+ ([A-Za-z0-9]+ )?(head|tail):)' "$1" \
  | grep -v ' jar md5 ' \
  | sed -E 's/ \(Started read, readiness 200\)//; s/tiffinbox-[0-9a-f]{32}\.css/tiffinbox-<hash>.css/g; s/URL requests to loopback [0-9]+ · to another host [0-9]+( \(hosts: [^)]*\))? · //; s/TCP connects on loopback [0-9]+ · //' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: tp (before/ + the harness) and tpx (after/ + the harness), harness/mktp39.py; neither is ever shipped as TiffinBox
log build start
cp -c -R "$U/after" "$P/ta"; cp -c -R "$U/before" "$P/tbe"; find "$P/ta" "$P/tbe" -maxdepth 2 -type d -name target -exec rm -rf {} +
python3 -I "$H/mktp39.py" "$P/tbe" "$P/tp" "$H/ProbeS6B.java" > "$P/mktp.txt"; python3 -I "$H/mktp39.py" "$P/ta" "$P/tpx" "$H/ProbeS6B.java" >> "$P/mktp.txt"
cp -c -R "$SEED" "$P/m2-run"
dd() { diff -ruN before after; }
{ for t in tp:harness-copy-before tpx:harness-copy-after; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "after/ = c10-tiffinbox byte for byte: $(diff -r "$U/../c10-tiffinbox" "$U/after" > /dev/null 2>&1 && echo yes || echo no) · before/ = ../c10-unit36/after byte for byte: $(diff -r "$U/../c10-unit36/after" "$U/before" > /dev/null 2>&1 && echo yes || echo no)"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $(basename $f): +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  THE CHAIN (TiffinBoxSecurity): code lines added (not comment / Javadoc) $(diff before/$SEC after/$SEC | grep -E '^> ' | sed 's/^> //' | grep -vE '^ *(\*|/\*\*|//)' | grep -cvE '^ *$') · removed $(diff before/$SEC after/$SEC | grep -E '^< ' | sed 's/^< //' | grep -vE '^ *(\*|/\*\*|//)' | grep -cvE '^ *$') · they read: $(diff before/$SEC after/$SEC | grep -E '^> ' | sed 's/^> //' | grep -vE '^ *(\*|/\*\*|//)' | grep -vE '^ *$' | sed 's/^ *//; s/org\.springframework\.security\.web\.header\.writers\.ReferrerPolicyHeaderWriter\.//' | paste -sd' ' -)"
  echo "  headers(...) calls in the chain: before $(grep -c '\.headers(' before/$SEC) after $(grep -c '\.headers(' after/$SEC) · policyDirectives: $(grep -oE 'policyDirectives\("[^"]*"\)' after/$SEC) · ReferrerPolicy: $(grep -oE 'ReferrerPolicy\.[A-Z_]+' after/$SEC | sort -u)"
  echo "  TESTS: new test files $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#.*/##' | paste -sd' ' -) · @Test methods added $(dd | grep -cE '^\+ *@Test') · test files changed that existed before $(for f in $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#^after/##'); do [ -f "before/$f" ] && echo $f; done | wc -l | tr -d ' ')"
  echo "  migrations: before $(ls before/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') after $(ls after/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') · application.yaml unchanged: $(cmp -s before/tiffinbox-web/src/main/resources/application.yaml after/tiffinbox-web/src/main/resources/application.yaml && echo yes || echo no)"
  for c in tbe:tp ta:tpx; do a=${c%%:*}; b=${c#*:}
    echo "THE HARNESS COPY $b vs its tree ($a): files differing $(diff -rq "$P/$a" "$P/$b" -x target | wc -l | tr -d ' ') · TiffinBoxSecurity lines added $(diff "$P/$a/$SEC" "$P/$b/$SEC" | grep -c '^> ') removed $(diff "$P/$a/$SEC" "$P/$b/$SEC" | grep -c '^< ') · the added line: $(diff "$P/$a/$SEC" "$P/$b/$SEC" | grep '^> ' | sed 's/^> *//; s/ *\/\/.*//')"; done
  echo "  ProbeS6B's switches (a probe property read): $(grep -oE 'getProperty\("probe\.[a-z0-9.]+"\)' "$P/tp/$WEB/ProbeS6B.java" | sort -u | sed 's/getProperty("//; s/")//' | paste -sd' ' -) · its first comment line: $(grep -m1 -E '^ \* ' "$P/tp/$WEB/ProbeS6B.java" | sed 's/^ \* //' | cut -c1-40)"
  echo "harness/README.md first line: $(head -1 harness/README.md)"
  echo "web jar BOOT-INF/lib entries tp $(unzip -l "$P/tp/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') tpx $(unzip -l "$P/tpx/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tp/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/tpx/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (by curl): before/'s chain vs after/'s, header lines and body bytes per answer; C10-17 on after/
log core start
{ echo "== core u39h (tp = before/ + the harness, no switch · tpx = after/ + the harness, no switch)"; RUN=rec bash "$H/u39h.sh"; } > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- chrome: three JVMs at a time, each its own three ports in 21780-21789
log chrome start
( RUN=rec LABEL=A TREE=tp PORT=21780 EXPECT="xfo=yes csp=no inside=no passkey=1 referer=origin" bash "$H/u39.sh" > "$P/cA.txt" 2>&1 ) &
( RUN=rec LABEL=B TREE=tp PORT=21783 EXPECT="xfo=no csp=no inside=yes passkey=1 referer=origin" bash "$H/u39.sh" --probe.s6.frame=off > "$P/cB.txt" 2>&1 ) &
( RUN=rec LABEL=F TREE=tp PORT=21786 EXPECT="xfo=no csp=yes inside=no passkey=1 referer=origin" bash "$H/u39.sh" --probe.s6.frame=off "--probe.s6.csp=frame-ancestors 'none'" > "$P/cF.txt" 2>&1 ) &
wait
( RUN=rec LABEL=X TREE=tpx PORT=21780 EXPECT="csp=yes xfo=no inside=no passkey=1 referer=none" bash "$H/u39.sh" > "$P/cX.txt" 2>&1 ) &
( RUN=rec LABEL=SO TREE=tp PORT=21783 EXPECT="so=yes xfo=no csp=no inside=no" bash "$H/u39.sh" --probe.s6.frame=sameorigin > "$P/cSO.txt" 2>&1 ) &
( RUN=rec LABEL=PP TREE=tp PORT=21786 EXPECT="xfo=yes inside=no" bash "$H/u39.sh" "--probe.s6.permissions=camera=(), microphone=(), geolocation=()" > "$P/cPP.txt" 2>&1 ) &
wait
{ for c in "A: tp, no switch - TiffinBox BEFORE this unit (before/'s chain: the pin's defaults) + the labelled page" \
           "B: tp + frame=off - a LABELLED HARNESS COPY: X-Frame-Options switched off" \
           "F: tp + frame=off + csp=frame-ancestors 'none' - a LABELLED HARNESS COPY: B plus the policy (the exercise's solution)" \
           "X: tpx, no switch - TiffinBox AFTER this unit (after/'s chain: the two new header lines) + the labelled page" \
           "SO: tp + frame=sameorigin - a LABELLED HARNESS COPY: frameOptions sameOrigin (the exercise's wrong answer)" \
           "PP: tp + permissions=camera=(), microphone=(), geolocation=() - a LABELLED HARNESS COPY: a Permissions-Policy list without publickey-credentials-get"; do
    n=${c%%:*}; echo "== chrome $c"; cat "$P/c$n.txt"; done; } > "$P/chrome.txt" 2>&1
grep -h 'NetLog' "$P"/c*.txt | sed 's/^/  raw: /' >> "$U/.r-chrome.run"
pub "$P/chrome.txt" chrome; log chrome end
# ---- exercise: bash then zsh -f, each: broken / solution / refused-default-src at once (each its own ports), then refused-sameorigin
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: the labelled harness copy tp started with DIR/args, Asha signs in, the same-site framer in sealed Chrome; PASS only on Chrome's kURLViolation directive=frame-ancestors AND no X-Frame-Options line in curl's header list on /dashboard)"
  for sh in bash zsh; do
    i=0; for v in broken solution refused-default-src; do i=$((i+1)); case $v in broken) d=exercise;; *) d=exercise/$v;; esac; b=$((21777 + 3 * i))
      if [ $sh = bash ]; then ( o=$(EX_H="$P" EX_HARNESS="$H" EX_PORTS="$b $((b+1)) $((b+2))" /bin/bash exercise/check.sh "$d"); echo "rc $? · $o" > "$P/ex-$sh-$v.txt" ) &
      else ( o=$(EX_H="$P" EX_HARNESS="$H" EX_PORTS="$b $((b+1)) $((b+2))" /bin/zsh -f exercise/check.sh "$d"); echo "rc $? · $o" > "$P/ex-$sh-$v.txt" ) & fi
    done; wait
    if [ $sh = bash ]; then o=$(EX_H="$P" EX_HARNESS="$H" EX_PORTS="21780 21781 21782" /bin/bash exercise/check.sh exercise/refused-sameorigin); echo "rc $? · $o" > "$P/ex-$sh-refused-sameorigin.txt"
    else o=$(EX_H="$P" EX_HARNESS="$H" EX_PORTS="21780 21781 21782" /bin/zsh -f exercise/check.sh exercise/refused-sameorigin); echo "rc $? · $o" > "$P/ex-$sh-refused-sameorigin.txt"; fi
    for v in broken solution refused-default-src refused-sameorigin; do echo "$sh $v: $(cat "$P/ex-$sh-$v.txt")"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan: shapes no capture may hold (a run of 40+ URL-safe characters that is not letters only, three dot-joined base64url parts, key=value
# echoes of secrets, Basic / Bearer values, a CSP hash longer than the 12 characters cdp39.mjs keeps) + the S6B probe's fixed scan.sh (every
# value this run generated, read from the run's 600 files, must appear 0 times)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-chrome.out .r-exercise.out README.md; do
    echo "  $f: 40+ URL-safe run, not letters only $(grep -oE '[A-Za-z0-9_-]{40,}' "$f" | grep -cE '[0-9_-]') · three dot-joined base64url parts $(grep -cE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f") · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|client_secret|password|access_token|totp|_csrf|csrf-token|sig|jsessionid|remember-me)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · Bearer value $(grep -cE 'Bearer [A-Za-z0-9_-]{12,}' "$f") · sha256 hash longer than 12 $(grep -cE 'sha256-[A-Za-z0-9+/=]{13,}' "$f")"; done
  echo "  generated-value scan (harness/scan.sh, the S6B probe's fixed copy): $(bash "$H/scan.sh" .r-build.out .r-core.out .r-chrome.out .r-exercise.out README.md 2>&1 | grep -E '^(HIT|files scanned)' | sed -E 's#/tmp/c10u39\.[A-Za-z0-9]+#<P>#g' | tr '\n' ' ')"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk39.py" "$U" > "$P/chk.txt" 2>&1; echo "chk39 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core chrome exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
