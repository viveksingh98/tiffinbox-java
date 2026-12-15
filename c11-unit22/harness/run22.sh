#!/bin/bash
# run22.sh — EV22b's run wrapper AS RUN for the recorded parts (order batch, plants), with the scratch folder read from $S instead of typed
# (the same commands). usage: S=<scratch> run22.sh "<lane dir>" LABEL [mvn args...]; GOALS=... overrides "test ...". Never run by receipts.sh.
M="${S:?the scratch folder}"
LANE="$1"; LAB="$2"; shift 2; T="$M/$LANE/c11-tiffinbox"; L="$M/logs/$LAB.log"
export JAVA_HOME=/opt/homebrew/opt/openjdk@25 PATH="/opt/homebrew/opt/openjdk@25/bin:$PATH" TESTCONTAINERS_RYUK_DISABLED=true
export DOCKER_HOST=unix:///nonexistent/docker.sock MAVEN_OPTS="-Duser.home=$M/home -Duser.language=en -Duser.country=US"
rm -rf "$T"/tiffinbox-*/target/surefire-reports
l0=$(uptime | sed 's/.*averages: //'); t0=$(date +%s)
echo "== START $LAB lane=$LANE args=$* $(date '+%F %T')" > "$L"
(cd "$T" && mvn -o -B "-Dmaven.repo.local=$M/m2" -pl tiffinbox-web -am ${GOALS:-test -DfailIfNoTests=false -Dsurefire.failIfNoSpecifiedTests=false -Dmaven.test.failure.ignore=true} "$@" >> "$L" 2>&1 < /dev/null); rc=$?
echo "MAVEN-EXIT $rc $(date '+%F %T')" >> "$L"
jar="$T/tiffinbox-web/target/tiffinbox-web-1.0.0.jar"; [ -n "$GOALS" ] && [ -f "$jar" ] && echo "JAR-MD5 $(md5 -q "$jar")" >> "$L"
mkdir -p "$M/xml/$LAB"; cp "$T"/tiffinbox-web/target/surefire-reports/TEST-*.xml "$M/xml/$LAB/" 2>/dev/null
sum=$(python3 -I "$M/sfparse.py" "$T" surefire-reports); echo "$sum" > "$M/logs/$LAB.sum"
/usr/bin/grep -E '^\[INFO\] Running com' "$L" | awk '{print $3}' > "$M/logs/$LAB.order"
fe=$(/usr/bin/grep -nx 'com.tiffinbox.web.FeedTest' "$M/logs/$LAB.order" | head -1 | cut -d: -f1); fi=$(/usr/bin/grep -nx 'com.tiffinbox.web.CustomerFieldsTest' "$M/logs/$LAB.order" | head -1 | cut -d: -f1)
ff=$([ -n "$fe" ] && [ -n "$fi" ] && { [ "$fe" -lt "$fi" ] && echo feedFirst || echo fieldsFirst; } || echo n/a)
seed=$(/usr/bin/grep -o 'runOrder.random.seed=[0-9]*' "$L" | head -1)
ctx=$(/usr/bin/grep -oE 'context cache: [0-9]+ contexts loaded' "$L" | tail -1 | /usr/bin/grep -oE '[0-9]+')
printf '%s\t%s\trc=%s\t%s\t%ss\tload0=%s\t%s\tfeed@%s fields@%s %s\tctx=%s\tdl=%s\t%s\t%s\n' "$LAB" "$LANE" "$rc" "$(/usr/bin/grep -o 'JAR-MD5 [0-9a-f]*' "$L")" "$(( $(date +%s)-t0 ))" "$l0" "${seed:-seed=none}" "$fe" "$fi" "$ff" "$ctx" "$(/usr/bin/grep -c 'Downloading from' "$L")" "$(echo "$sum" | /usr/bin/grep TOTAL)" "$(echo "$sum" | /usr/bin/grep -E 'FAILURE|ERROR' | sed 's/^ *//' | cut -c1-160 | tr '\n' '|')" >> "$M/logs/runs.tsv"
