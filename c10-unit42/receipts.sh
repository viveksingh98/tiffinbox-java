#!/bin/bash
# c10-unit42/receipts.sh — Course 10 unit 42 "Information Leaks": the unit's runs of record (bash 3.2 and 5.x). HARNESS unit: c10-tiffinbox is
# NOT edited (tree 46ea239e); there is no before/ / after/ pair. Run from anywhere:
#   bash c10-unit42/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the C10 seed m2-seed-c10-s5b, openssl, perl, git, zsh,
#   the venv python lib42.sh names)
# Captures (.r-<name>.out, md5 in receipts.md5): build (ta = c10-tiffinbox, and tp = the LABELLED HARNESS COPY = ta + harness/ProbeS7Env.java,
# harness/mktp42.py; what the copy adds) · core (harness/u42.sh by curl, one JVM at a time: J1 / J2 = TiffinBox as shipped (J2 with env exposed
# at run time), J3 / J4 = the labelled copy with probe.s7.env=authenticated (J4 + roles=OWNER), J5-J7 = the copy with probe.s7.boom=on (the
# anchor's jar plus ONE probe route) and Boot's error keys, Boot 3's names (J6, with its start log grepped and a planted line) and the pin's
# names (J7); P = which AuthenticationProvider handles the FORM sign-in) · exercise (exercise/check.sh: broken, solution, two wrong answers and
# a planted near-miss, bash AND zsh -f) · scan (harness/scan42.sh: generated values, token digests, an /actuator/env document - with plants)
# · chk (chk42.py: each check, each plant red on its own check). Timing and load go to .r-<name>.run, never into a capture. The timing beat
# (harness/t42.sh) is NOT in the receipts: it depends on the machine's load (rule S7.d). Ports 127.0.0.1:21810-21819 only, one JVM at a time.
# Every password (config-tree files written per start), Basic header, TOTP secret and code, session cookie and the shutdown token is a 600 file
# in the run's scratch folder, never printed; /actuator/env answers are read as status + source (path masked) + the value's CLASS only (S7.c);
# the scratch folder is deleted at the end.
set -u
U=$(cd "$(dirname "$0")" && pwd); cd "$U"
SEED="${SEED:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/m2-seed-c10-s5b}"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
P=$(cd "$(mktemp -d /tmp/c10u42.XXXXXX)" && pwd -P); export P   # the PHYSICAL path (/private/tmp/...): the JVM reports it so, and the masks match it whole (ev42 run 1: "/private<P>" seen)
trap 'for f in "$P"/run/*/pid; do [ -f "$f" ] && kill -9 $(cat "$f") 2>/dev/null; done; rm -rf "$P"' EXIT
H="$U/harness"; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
pub() { grep -vE '^(GATE |GUARD |build [A-Za-z0-9-]+ (head|tail):|u42 [a-z0-9]+ (head|tail):)' "$1" | grep -v ' jar md5 ' \
  | sed -E 's/ up on 218[01][0-9] \(Started read, readiness 200\)/ up on <port>/' > "$U/.r-$2.out"; }
log() { echo "$(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/') · $*" >> "$U/.r-$1.run"; }
rm -f "$U"/.r-*.run
bash "$H/guard.sh" > /dev/null || { bash "$H/guard.sh"; echo "GUARD HIT - not run"; exit 3; }
# ---- build: ta (= c10-tiffinbox), tp (the LABELLED HARNESS COPY; never shipped as TiffinBox)
log build start
cp -c -R "$U/../c10-tiffinbox/" "$P/ta" 2>/dev/null || cp -R "$U/../c10-tiffinbox/" "$P/ta"; find "$P/ta" -maxdepth 2 -type d -name target -exec rm -rf {} +
python3 -I "$H/mktp42.py" "$P/ta" "$P/tp" "$H/ProbeS7Env.java" > "$P/mktp.txt"
cp -c -R "$SEED" "$P/m2-run" 2>/dev/null || cp -R "$SEED" "$P/m2-run"
{ for t in ta:tiffinbox tp:labelled-copy; do TAG=${t#*:} bash "$H/build.sh" ${t%%:*} -DskipTests package | grep -E '^build [A-Za-z0-9-]+ \(' | sed -E 's/ \(-DskipTests package\)//'; done
  echo "the anchor: HEAD:c10-tiffinbox $(git -C "$U" rev-parse HEAD:c10-tiffinbox 2>/dev/null | cut -c1-8) (unit 42 does not edit it) · ta = c10-tiffinbox byte for byte (target/ aside): $(diff -rq -x target "$U/../c10-tiffinbox" "$P/ta" > /dev/null 2>&1 && echo yes || echo no)"
  echo "THE LABELLED HARNESS COPY tp vs ta: files differing $(diff -rq "$P/ta" "$P/tp" -x target | wc -l | tr -d ' ') · files it adds: $(diff -rq "$P/ta" "$P/tp" -x target | grep '^Only in' | sed 's/.*: //' | paste -sd' ' -) · ProbeS7Env.java = harness/ProbeS7Env.java byte for byte: $(cmp -s "$H/ProbeS7Env.java" "$P/tp/$WEB/ProbeS7Env.java" && echo yes || echo no) · $(cat "$P/mktp.txt")"
  echo "ProbeS7Env's switches (start properties, each off by default): $(grep -oE 'name = "[a-z0-9.]+", havingValue = "[a-z]+"' "$P/tp/$WEB/ProbeS7Env.java" | sed -E 's/name = "([^"]+)", havingValue = "([^"]+)"/\1=\2/' | paste -sd' ' -) · its only route: $(grep -oE '@GetMapping\("[^"]+"\)' "$P/tp/$WEB/ProbeS7Env.java" | sed 's/@GetMapping("//; s/")//') · the anchor's main source holds that route: $(grep -rl 'probe42' "$P/ta"/*/src/main 2>/dev/null | wc -l | tr -d ' ') files"
  echo "web jar BOOT-INF/lib entries ta $(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') tp $(unzip -l "$P/tp/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -c 'BOOT-INF/lib/') · lib names equal: $([ "$(unzip -l "$P/ta/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" = "$(unzip -l "$P/tp/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -o 'BOOT-INF/lib/.*' | sort)" ] && echo yes || echo no)"
  echo "the shipped exposure (application.yaml, management.endpoints.web.exposure.include): $(grep -A3 -E '^ *exposure:' "$P/ta/tiffinbox-web/src/main/resources/application.yaml" | grep -E 'include' | sed 's/^ *//')"
} > "$P/build.txt" 2>&1; pub "$P/build.txt" build; log build end
# ---- core (by curl), one JVM at a time
log core start
{ echo "== core u42"; TA=ta TP=tp bash "$H/u42.sh" rec; } > "$P/core.txt" 2>&1; pub "$P/core.txt" core; log core end
# ---- exercise: one JVM at a time, port 21819; bash then zsh -f
log exercise start
{ echo "EXERCISE — exercise/check.sh (behavioural, by curl: the LABELLED HARNESS COPY started with DIR/args; GET /actuator/env/tiffinbox.shutdown-token as Ravi AND as Asha, the value's CLASS only; PASS only on Ravi 200 \"******\" AND Asha 200 equal to this run's token file; wrong answers REFUSED BY NAME; ONE JVM per start line: the zsh -f pass re-reads the bash pass's answers for the same start line)"
  for sh in bash zsh; do
    for v in broken solution wrong-oldkeys wrong-noexposure plant-nearmiss; do case $v in broken) d=exercise;; *) d=exercise/$v;; esac
      if [ $sh = bash ]; then o=$(EX_CACHE="$P/excache" EX_H="$P" EX_HARNESS="$H" EX_PORT=21819 /bin/bash exercise/check.sh "$d"); rc=$?
      else o=$(EX_CACHE="$P/excache" EX_H="$P" EX_HARNESS="$H" EX_PORT=21819 /bin/zsh -f exercise/check.sh "$d"); rc=$?; fi
      echo "$sh $v: rc $rc · $o"; done; done; } > "$P/exercise.txt" 2>&1; pub "$P/exercise.txt" exercise; log exercise end
# ---- scan (before the scratch folder goes: it reads this run's generated values)
{ echo "SCAN (harness/scan42.sh, PLANT=1) over the captures and the README:"; PLANT=1 bash "$H/scan42.sh" .r-build.out .r-core.out .r-exercise.out README.md harness/README.md; echo "scan42 exit $?"; } > "$P/scan.txt" 2>&1; pub "$P/scan.txt" scan
# ---- chk
python3 -I -B "$H/chk42.py" "$U" > "$P/chk.txt" 2>&1; echo "chk42 exit $?" >> "$P/chk.txt"; pub "$P/chk.txt" chk
(cd "$U" && for n in build core exercise scan chk; do echo "$n $(md5 -q .r-$n.out)"; done) > "$U/receipts.md5"
log all end; cat "$U/receipts.md5"
