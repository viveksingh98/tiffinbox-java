#!/bin/bash
# check.sh [MAVEN_CONFIG_DIR] — Course 10 unit 15's exercise check. With no argument it checks project/.mvn/maven.config as you left it;
# with a folder (solution/, refused/<name>/) it checks the maven.config in that folder (plus any extra checksums-*.sha256 beside it).
# Two builds of a copy of project/, each on a FRESH copy of the local repository, against LOOPBACK stand-ins on 127.0.0.1:21548:
#   RIGHT      the publisher's stand-in serves the bytes the pins name                                  → must SUCCEED
#   DIFFERENT  the publisher's stand-in has nothing, "Central" serves the same coordinate, other bytes  → must FAIL "trusted checksum mismatch"
# PASS = both of those AND the RIGHT build's log says "Loaded <N> trusted checksums" (N = the pin lines in project/.mvn/checksums).
# Needs: M2_SEED (a local repository holding Maven's own tools — the course's seed), JAVA_HOME; nothing is fetched from any real host
# (Maven's mirror for everything but the stand-in points at the loopback "Central"). Prints outcomes only; exit 0 PASS, 1 FAIL, 2 cannot run.
set -u
X=$(cd "$(dirname "$0")" && pwd); H=$(cd "$X/.." && pwd)
CFG=${1:-$X/project/.mvn}; CFG=$(cd "$CFG" && pwd) || exit 2
[ -n "${M2_SEED:-}" ] && [ -d "$M2_SEED" ] || { echo "check: M2_SEED must name the course's seed repository"; exit 2; }
W=${EX_WORK:-$H/.harness/ex}; mkdir -p "$W"; W=$(cd "$W" && pwd)
lsof -nP -iTCP:21548 -sTCP:LISTEN > /dev/null 2>&1 && { echo "check: 127.0.0.1:21548 is in use"; exit 2; }
N=$(grep -c . "$X/project/.mvn/checksums/checksums.sha256")
python3 -I "$H/harness/standin.py" make "$W/right" right
python3 -I "$H/harness/standin.py" make "$W/other" different
printf '<settings><mirrors><mirror><id>central</id><mirrorOf>*,!shibboleth-releases</mirrorOf><url>http://127.0.0.1:21548/central/</url></mirror></mirrors></settings>\n' > "$W/settings.xml"
build() {  # $1 name, $2 shib root, $3 central root
  rm -rf "$W/p-$1" "$W/m2-$1"; cp -R "$X/project" "$W/p-$1"
  cp "$CFG/maven.config" "$W/p-$1/.mvn/maven.config"
  for f in "$CFG"/checksums-*.sha256; do [ -f "$f" ] && cp "$f" "$W/p-$1/.mvn/checksums/"; done
  cp -c -R "$M2_SEED" "$W/m2-$1" 2>/dev/null || cp -R "$M2_SEED" "$W/m2-$1"
  : > "$W/req-$1.log"
  python3 -I "$H/harness/standin.py" serve "$W/req-$1.log" "$2" "$3" 120 > /dev/null 2>&1 &
  local sp=$! i=0
  while [ $i -lt 40 ] && ! lsof -nP -iTCP:21548 -sTCP:LISTEN > /dev/null 2>&1; do sleep 0.25; i=$((i+1)); done
  (cd "$W/p-$1" && env HOME="$W" mvn -B -s "$W/settings.xml" "-Dmaven.repo.local=$W/m2-$1" -Duser.language=en dependency:resolve > "$W/mvn-$1.log" 2>&1)
  local rc=$?
  kill $sp 2>/dev/null; wait $sp 2>/dev/null
  local dl=$(grep -c 'Downloading from' "$W/mvn-$1.log"); local off=$(grep 'Downloading from' "$W/mvn-$1.log" | grep -vc '127\.0\.0\.1:21548')
  local loaded=$(grep -o 'Loaded [0-9]* trusted checksums' "$W/mvn-$1.log" | head -1)
  echo "  $1: mvn exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$W/mvn-$1.log" | head -1) · trusted checksum mismatch $(grep -c 'trusted checksum mismatch' "$W/mvn-$1.log") · Missing from summaryFile $(grep -c 'Missing from summaryFile' "$W/mvn-$1.log") · ${loaded:-no Loaded line} · stand-in requests $(grep -vc maven-metadata "$W/req-$1.log") (shib $(grep -v maven-metadata "$W/req-$1.log" | grep -c ' /shib/'), central $(grep -v maven-metadata "$W/req-$1.log" | grep -c ' /central/')) · downloads $dl, off the stand-in $off"
  eval "RC_$1=$rc; LOADED_$1=\"\$loaded\"; MM_$1=$(grep -c 'trusted checksum mismatch' "$W/mvn-$1.log"); OFF_$1=$off"
}
build RIGHT "$W/right" NONE
build DIFFERENT NONE "$W/other"
v=FAIL
[ "$RC_RIGHT" = 0 ] && [ "$LOADED_RIGHT" = "Loaded $N trusted checksums" ] && [ "$RC_DIFFERENT" != 0 ] && [ "$MM_DIFFERENT" -ge 1 ] && v=PASS
[ "$OFF_RIGHT" = 0 ] && [ "$OFF_DIFFERENT" = 0 ] || { echo "  a download named a host other than the stand-in"; v=FAIL; }
echo "  check ($(basename "$(dirname "$CFG")")/$(basename "$CFG")): $v — RIGHT must succeed with \"Loaded $N trusted checksums\"; DIFFERENT must fail with \"trusted checksum mismatch\""
rm -rf "$W/m2-RIGHT" "$W/m2-DIFFERENT" "$W/p-RIGHT" "$W/p-DIFFERENT" "$W/right" "$W/other"
[ $v = PASS ]
