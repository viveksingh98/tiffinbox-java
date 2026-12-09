#!/bin/bash
# c10-unit40/receipts.sh — Course 10 unit 40 "TLS and Transport": the unit's runs of record (bash 3.2 and 5.x). Run from anywhere:
#   bash c10-unit40/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25 (java, keytool), mvn, the C10 seed m2-seed-c10-s5b, openssl,
#   perl, node, Google Chrome at /Applications, the venv python lib40.sh names, /usr/bin/curl, git, zsh)
# Captures (.r-<name>.out, md5 in receipts.md5): build (after/ = the NEW anchor and before/ = unit 39's after, both built offline; the diff of
# record before/ -> after/ counted by command) · core (harness/u40.sh on after/: T0 no profile with ./tls/ and the password present, + the same
# start on before/ and the two chain lines diffed; T0S one key; T1 the profile without the password file, its cause lines in the log's own
# order; T1C the password at the classic key's path; T2 the profile with the password file: trust, protocol, HSTS on both hosts read, Asha's
# Set-Cookie with NO secure key, the JDK client, plain http to the TLS port, then sealed headless Chrome three times, a fresh profile each:
# FWD, REV (the visiting order reversed), untrusted) · exercise (exercise/check.sh, bash AND zsh -f: broken, solution, the two wrong answers,
# a planted broken route) · files (gi40.sh: the tls/ line and its plant; ts40.py's "no file" / "reader failed" plants; tom40.sh: the carried
# Tomcat entry re-read offline by artifact) · scan (shapes no capture may hold + the fixed scan.sh over every value this run generated) · chk
# (chk40.py: each check, each plant red on its own check). Timing, load and the NetLog's raw line go to .r-<name>.run, never into a capture.
# Ports 127.0.0.1:21790-21799 only. The keystore, its private key and its password are made per run (keytool) in 600 files under the run's
# scratch folder, never printed; every password, Basic header and session cookie likewise; the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(mktemp -d /tmp/c10u40.XXXXXX); export P
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; pkill -f "user-data-dir=$P/" 2>/dev/null; rm -rf "$P"' EXIT
H="$U/harness"; R=tiffinbox-web/src/main/resources
pub() { grep -vE '^(GATE |GUARD |build [A-Za-z0-9-]+ (head|tail):|u40 [a-z0-9]+ (head|tail):|tom40 (head|tail):)' "$1" \
  | grep -v ' jar md5 ' | sed -E 's/ \(Started read, readiness 200\)//; s#/tmp/c10u40\.[A-Za-z0-9]+#<P>#g' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: tn = after/ (the new anchor), ta = before/ (unit 39's after); never a harness copy: this unit changes no Java line
log build start
cp -c -R "$U/after" "$P/tn"; cp -c -R "$U/before" "$P/ta"; find "$P/tn" "$P/ta" -maxdepth 2 -type d -name target -exec rm -rf {} +
cp -c -R "$SEED" "$P/m2-run"
dd() { diff -ruN before after; }
{ for t in tn:after ta:before; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "after/ = c10-tiffinbox byte for byte: $(diff -r "$U/../c10-tiffinbox" "$U/after" > /dev/null 2>&1 && echo yes || echo no) · before/ = ../c10-unit39/after byte for byte: $(diff -r "$U/../c10-unit39/after" "$U/before" > /dev/null 2>&1 && echo yes || echo no)"
  echo "THE DIFF OF RECORD before/ -> after/ (diff -ruN, counted here):"
  echo "  files: $(dd | grep -c '^diff ') · added lines (^+[^+]): $(dd | grep -cE '^\+[^+]') · removed lines (^-[^-]): $(dd | grep -cE '^-[^-]')"
  for f in $(dd | grep '^+++ ' | awk '{print $2}' | sed 's#^after/##' | sort); do
    echo "    $(basename $f): +$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^\+[^+]') -$(diff -uN "before/$f" "after/$f" 2>/dev/null | grep -cE '^-[^-]')$([ -f "before/$f" ] || echo ' (new file)')"; done
  echo "  main Java files changed: $(dd | grep '^+++ ' | awk '{print $2}' | grep -c '/src/main/java/') · application.yaml unchanged: $(cmp -s before/$R/application.yaml after/$R/application.yaml && echo yes || echo no) · migrations: before $(ls before/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ') after $(ls after/tiffinbox-core/src/main/resources/db/migration | wc -l | tr -d ' ')"
  echo "  application-tls.yaml keys (not comments): $(python3 -I -c 'import re,sys
st=[]
for l in open(sys.argv[1]):
    if re.match(r"\s*(#|$)", l): continue
    m=re.match(r"( *)([A-Za-z0-9-]+):\s*(.*)$", l.rstrip("\n")); d=len(m.group(1))//2; st=st[:d]+[m.group(2)]
    if m.group(3): print(".".join(st))' after/$R/application-tls.yaml | paste -sd' ' -)"
  echo "  application-tls.yaml values: $(grep -vE '^ *#' after/$R/application-tls.yaml | grep -oE ': [^ ].*$' | sed 's/^: //' | paste -sd' ' -) · lines naming 'secure:' in any YAML of after/: $(cat after/$R/*.yaml | grep -cE '^ *secure:') · lines naming a password in application-tls.yaml (not comments): $(grep -vE '^ *#' after/$R/application-tls.yaml | grep -ci password)"
  echo "  .gitignore lines added: $(diff before/.gitignore after/.gitignore | grep '^> ' | sed 's/^> //' | grep -v '^#' | paste -sd' ' -)"
  echo "  TESTS: new test files $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#.*/##' | paste -sd' ' -) · @Test methods added $(dd | grep -cE '^\+ *@Test') · test files changed that existed before $(for f in $(dd | grep '^+++ ' | awk '{print $2}' | grep '/src/test/' | sed 's#^after/##'); do [ -f "before/$f" ] && echo $f; done | wc -l | tr -d ' ')"
  echo "  files under after/ named *.p12 / *.jks / *.pem / *.key, or a password file: $(find after -type f \( -name '*.p12' -o -name '*.jks' -o -name '*.pem' -o -name '*.key' -o -path '*/keystore/password' -o -name 'key-store-password' \) | wc -l | tr -d ' ')"
  echo "web jar BOOT-INF/lib entries after $(unzip -l "$P/tn/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') before $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/tn/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no) · BOOT-INF/classes entries only in after: $(diff <(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/classes/.*' | sort) <(unzip -l "$P/tn/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/classes/.*' | sort) | grep '^>' | sed 's/^> //' | paste -sd' ' -)"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core: harness/u40.sh on after/ (and before/ for the chain line)
log core start
{ echo "== core u40 (tn = after/, the new anchor; ta = before/, for T0's chain line)"; RUN=rec TREE=tn BTREE=ta bash "$H/u40.sh"; } > "$P/core.txt" 2>&1
for f in "$P"/run/netlog-rec-*.txt; do echo "  raw $(basename $f): $(cat $f)" >> "$U/.r-core.run"; done
pub "$P/core.txt" core; log core end
# ---- exercise: bash then zsh -f; broken / solution / wrong-classic / wrong-yaml / planted-broken, one JVM at a time on 21799
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural: after/ started with --spring.profiles.active=tls under env -i after DIR/answer.sh placed its files; PASS only on the Started line (https) AND curl --cacert 200 AND the password's value in no file under $R/ nor README.md AND no start argument naming a password)"
  for sh in bash zsh; do for v in broken solution wrong-classic wrong-yaml planted-broken; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
    if [ $sh = bash ]; then o=$(EX_H="$P" EX_TREE=tn EX_HARNESS="$H" EX_PORT=21799 /bin/bash exercise/check.sh "$d"); rc=$?
    else o=$(EX_H="$P" EX_TREE=tn EX_HARNESS="$H" EX_PORT=21799 /bin/zsh -f exercise/check.sh "$d"); rc=$?; fi
    echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- files: the .gitignore line (gi40.sh), the TransportSecurity reader's two failure words, the carried Tomcat entry (tom40.sh)
log files start
{ echo "== gitignore (gi40.sh; the repository's root .gitignore = this commit's own)"; git -C "$U/.." show HEAD:.gitignore > "$P/rootignore" 2>/dev/null || cp "$U/../.gitignore" "$P/rootignore"
  ROOTIGNORE="$P/rootignore" AFTER=tn BEFORE=ta bash "$H/gi40.sh"
  echo "== ts40.py plants (RED #981: \"no file\" and \"reader failed\" are different words)"
  mkdir -p "$P/tsp/empty/Default" "$P/tsp/bad/Default"; printf '{"sts": [' > "$P/tsp/bad/Default/TransportSecurity"
  echo "  a profile with no TransportSecurity file -> $(python3 -I "$H/ts40.py" "$P/tsp/empty")"
  echo "  a profile whose TransportSecurity file is cut short -> $(python3 -I "$H/ts40.py" "$P/tsp/bad")"
  echo "== tom40.sh (offline, by artifact)"; TREE=tn bash "$H/tom40.sh"; } > "$P/files.txt" 2>&1; pub "$P/files.txt" files; log files end
# ---- scan: shapes no capture may hold (a dotted Java / YAML name such as security.provider.certpath is letters and dots only: not a token) + the S6B probe's fixed scan.sh (every value this run generated, read from the run's 600 files - the
# keystore passwords of every u40 run included - must appear 0 times)
{ echo "SCAN over the captures and the README (counts of lines; each must read 0):"
  for f in .r-build.out .r-core.out .r-exercise.out .r-files.out README.md; do
    echo "  $f: 40+ URL-safe run, not letters only $(grep -oE '[A-Za-z0-9_-]{40,}' "$f" | grep -E '[0-9_-]' | grep -cvE '^[0-9a-f]{32}$') · three dot-joined base64url parts, not a dotted name $(grep -oE '[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}' "$f" | grep -cE '[0-9_-]') · a secret key=value echo $(grep -ciE '(shutdown-token|client-secret|password|storepass|keypass|jsessionid|remember-me)["]?[=:] *["]?[A-Za-z0-9+/_-]{8,}' "$f") · Basic header value $(grep -cE 'Basic [A-Za-z0-9+/=]{12,}' "$f") · PEM block $(grep -cE 'BEGIN [A-Z ]*(PRIVATE KEY|CERTIFICATE)' "$f") · a 44-char base64 hash (the SPKI shape) $(grep -cE '[A-Za-z0-9+/]{43}=' "$f")"; done
  echo "  generated-value scan (harness/scan.sh, the S6B probe's fixed copy): $(bash "$H/scan.sh" .r-build.out .r-core.out .r-exercise.out .r-files.out README.md 2>&1 | grep -E '^(HIT|files scanned)' | sed -E 's#/tmp/c10u40\.[A-Za-z0-9]+#<P>#g' | tr '\n' ' ')"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk40.py" "$U" > "$P/chk.txt" 2>&1; echo "chk40 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise files scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
