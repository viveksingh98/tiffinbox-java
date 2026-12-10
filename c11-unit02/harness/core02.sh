#!/bin/bash
# core02.sh — unit 02's core receipt: BLOCK items 1-5. P holds before/ after/ (copies), m2/ (the seed clone); H = this folder.
#   (1) `clean package` of before/, after/ and a LABELLED copy before+witness (before/ + ContextCacheReport + its spring.factories line, nothing
#       else): per class equal (Surefire's XML), the witness's lines, the executable jar's md5 (S11.9).
#   (2)-(5) the LABELLED twin rows (rows02.sh): baseline, the @Tag control, the contaminated twin, ten key plants, the natural mock beside the
#       same run without it, @DirtiesContext, maxSize 32 / 1, pause default / never / always, the failure threshold (= the failed-load plant).
#   (5b) the census over the whole web suite on the twin tree: contexts the census saw NEW vs the witness's count (S11.19); the fork's JVM
#       arguments against the POM's argLine (S11.20); each listening socket matched to a "Tomcat started on port" line BEFORE masking (S11.22).
set -u; : "${P:?}" "${H:?}"
W=tiffinbox-web/src/test/java/com/tiffinbox/web
lines() { /usr/bin/grep '^context cache:' "$1"; }
echo "== (1) clean package, offline: before/ (the set-up tree), after/ (the edited anchor), before+witness (LABELLED: before/ + the witness only)"
cp -c -R "$P/before" "$P/bw" 2>/dev/null || cp -R "$P/before" "$P/bw"
cp "$P/after/$W/ContextCacheReport.java" "$P/bw/$W/"; cp "$P/after/tiffinbox-web/src/test/resources/META-INF/spring.factories" "$P/bw/tiffinbox-web/src/test/resources/META-INF/"
echo "  before+witness vs before/ (target/ excluded): $(diff -r --exclude=target "$P/before" "$P/bw" | /usr/bin/grep -c '^[<>]') changed lines, $(diff -rq --exclude=target "$P/before" "$P/bw" | wc -l | tr -d ' ') files"
for t in before after bw; do ( bash "$H/build02.sh" "$P/$t" "$P/logs/pkg-$t.log" clean package > /dev/null 2>&1; echo $? > "$P/logs/pkg-$t.rc" ) & done; wait   # three trees side by side, each its own folder
for t in before after bw; do echo "  $t: maven exit $(cat "$P/logs/pkg-$t.rc") · jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar") · BOOT-INF/lib jars $(unzip -l "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 'BOOT-INF/lib/*' | /usr/bin/grep -c 'BOOT-INF/lib/.')"; done
echo "  -- tests per class, web module, default-test runner (Surefire XML): before/ vs after/"
python3 -I "$H/perclass02.py" "$P/before/tiffinbox-web/target/surefire-reports" "$P/after/tiffinbox-web/target/surefire-reports" | sed 's/^/  /'
echo "  -- the same compare, PLANT (one testcase dropped from after/ in memory): must DIFFER"
PLANT=1 python3 -I "$H/perclass02.py" "$P/before/tiffinbox-web/target/surefire-reports" "$P/after/tiffinbox-web/target/surefire-reports" | tail -2 | sed 's/^/  /'
for m in tiffinbox-client tiffinbox-issuer; do for t in before after; do echo "  $m $t: $(python3 -I -c 'import glob,sys,xml.etree.ElementTree as E
fs=glob.glob(sys.argv[1]+"/TEST-*.xml"); r=[E.parse(f).getroot() for f in fs]
print(len(fs),"classes ·",sum(int(x.get("tests")) for x in r),"tests ·",sum(int(x.get("failures"))+int(x.get("errors")) for x in r),"failures+errors")' "$P/$t/$m/target/surefire-reports")"; done; done
for t in before after bw; do echo "  -- the witness's lines, $t: $(lines "$P/logs/pkg-$t.log" | wc -l | tr -d ' ')"; lines "$P/logs/pkg-$t.log" | sed 's/^/    /'; done
echo "== (2)-(5) the LABELLED twin rows (each a fresh copy of the twin tree = after/ + the census + harness02/; FeedTest's configuration after step A)"
bash "$H/rows02.sh"
echo "== (5b) the census over the whole web suite, the twin tree (after/ + the census; no twin file)"
cp -c -R "$P/tw" "$P/tc" 2>/dev/null || cp -R "$P/tw" "$P/tc"
bash "$H/build02.sh" "$P/tc" "$P/logs/census.log" -pl tiffinbox-web -am clean test > /dev/null 2>&1; echo "  maven exit $?"
python3 -I - "$P/logs/census.log" "$P/tc/tiffinbox-web/pom.xml" "$H" <<'PY' | sed 's/^/  /'
import re, sys
sys.path.insert(0, sys.argv[3])
log = open(sys.argv[1], errors="replace").read()
new = re.findall(r"^CENSUS class=\S+ ctx#\d+ NEW", log, re.M); cls = re.findall(r"^CENSUS class=(\S+) ", log, re.M)
w = re.findall(r"^context cache: (\d+) contexts loaded in this test JVM, (\d+) held", log, re.M)
print(f"census: {len(set(cls))} Spring test classes seen, {len(new)} contexts NEW · the witness's last line: {w[-1][0]} loaded, {w[-1][1]} held · S11.19 equal: {'yes' if w and int(w[-1][0]) == len(new) else 'NO'}")
fork = re.search(r"^CENSUS fork .* argLine=(.*)$", log, re.M).group(1)
pom = re.search(r"<argLine>(.*?)</argLine>", open(sys.argv[2]).read(), re.S).group(1).split()
run = fork.split(); n = len(pom); ok = any(run[i:i+n] == pom for i in range(len(run) - n + 1))
print(f"S11.20: the POM's argLine {' '.join(pom)} · the fork's JVM arguments contain it as one run: {'yes' if ok else 'NO'}")
for plant, lab in (("-Duser.language=en", "PLANT country dropped"), ("-Duser.country=US -Duser.language=en", "PLANT re-ordered")):
    r2 = plant.split(); print(f"S11.20 {lab}: contains: {'yes' if any(r2[i:i+n] == pom for i in range(len(r2) - n + 1)) else 'no (MISSING)'}")
PY
echo "  -- listeners (S11.22): each port matched to a 'Tomcat started on port' line of this run BEFORE masking"
python3 -I "$H/listen02.py" "$P/logs/census.log" | sed 's/^/  /'
echo "  -- PLANT: the same match with the first Tomcat line dropped: one more UNMATCHED"
PLANT=1 python3 -I "$H/listen02.py" "$P/logs/census.log" | tail -1 | sed 's/^/  /'
rm -rf "$P/tc" "$P/bw"
