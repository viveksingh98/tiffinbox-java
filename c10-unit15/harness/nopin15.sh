#!/bin/bash
# nopin15.sh WORK — Course 10 unit 15, "said with" the exercise (RED #211, ruling (q)): what a build ONLINE gets when it asks for an OpenSAML
# version that has NO pin (the analogue of removing the two override lines: the module then asks for 5.2.3, which the 37 pins do not name) —
# on LOOPBACK stand-ins only (127.0.0.1:21548; the real host is never contacted). The made-up org.opensaml:opensaml-standin, 1.0 (pinned)
# and 2.0 (unpinned). Pins = saml-sp's 37 + the stand-in 1.0 jar and POM (originAware=false, failIfMissing off: saml-sp's settings). Each
# run on a FRESH copy of M2_SEED; then harness/pincount.sh over it. N1 asks 2.0 · C1 asks 1.0, right bytes · C2 asks 1.0, different bytes.
set -u
H=$(cd "$(dirname "$0")/.." && pwd); T=$1; mkdir -p "$T/rrf" "$T/cks"; T=$(cd "$T" && pwd)
cp "$H/saml-sp/.mvn/rrf/groupId-shibboleth-releases.txt" "$T/rrf/"
python3 -I "$H/harness/standin.py" make "$T/right" right
python3 -I "$H/harness/standin.py" make "$T/other" different
{ cat "$H/saml-sp/.mvn/checksums/checksums.sha256"; cat "$H/exercise/project/.mvn/checksums/checksums.sha256"; } > "$T/cks/checksums.sha256"
printf '<settings><mirrors><mirror><id>central</id><mirrorOf>*,!shibboleth-releases</mirrorOf><url>http://127.0.0.1:21548/central/</url></mirror></mirrors></settings>\n' > "$T/settings.xml"
run() {  # $1 name, $2 version asked, $3 shib root
  rm -rf "$T/proj-$1" "$T/m2-$1"; mkdir -p "$T/proj-$1"
  printf '<project xmlns="http://maven.apache.org/POM/4.0.0"><modelVersion>4.0.0</modelVersion><groupId>probe</groupId><artifactId>nopin</artifactId><version>1</version><repositories><repository><id>shibboleth-releases</id><url>http://127.0.0.1:21548/shib/</url><releases><enabled>true</enabled></releases><snapshots><enabled>false</enabled></snapshots></repository></repositories><dependencies><dependency><groupId>org.opensaml</groupId><artifactId>opensaml-standin</artifactId><version>%s</version></dependency></dependencies></project>\n' "$2" > "$T/proj-$1/pom.xml"
  cp -c -R "$M2_SEED" "$T/m2-$1" || exit 9
  : > "$T/req-$1.log"
  python3 -I "$H/harness/standin.py" serve "$T/req-$1.log" "$3" NONE 120 > /dev/null 2>&1 &
  local sp=$! i=0
  while [ $i -lt 40 ] && ! lsof -nP -iTCP:21548 -sTCP:LISTEN > /dev/null 2>&1; do sleep 0.25; i=$((i+1)); done
  (cd "$T/proj-$1" && env HOME="$T" mvn -B -s "$T/settings.xml" "-Dmaven.repo.local=$T/m2-$1" -Duser.language=en \
    -Daether.remoteRepositoryFilter.groupId=true "-Daether.remoteRepositoryFilter.groupId.basedir=$T/rrf" \
    -Daether.artifactResolver.postProcessor.trustedChecksums=true -Daether.artifactResolver.postProcessor.trustedChecksums.checksumAlgorithms=SHA-256 \
    -Daether.trustedChecksumsSource.summaryFile=true "-Daether.trustedChecksumsSource.summaryFile.basedir=$T/cks" \
    -Daether.trustedChecksumsSource.summaryFile.originAware=false dependency:resolve > "$T/mvn-$1.log" 2>&1); local rc=$?
  kill $sp 2>/dev/null; wait $sp 2>/dev/null
  echo "  $1: asks opensaml-standin:$2 · mvn exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$T/mvn-$1.log" | head -1) · $(grep -o 'Loaded [0-9]* trusted checksums' "$T/mvn-$1.log" | head -1) · trusted checksum mismatch $(grep -c 'trusted checksum mismatch' "$T/mvn-$1.log") · stand-in files served $(grep -v maven-metadata "$T/req-$1.log" | grep -c ' 200$') · downloads off the stand-in $(grep 'Downloading from' "$T/mvn-$1.log" | grep -vc '127\.0\.0\.1:21548')"
  echo "    pincount over the resolved copy: $(bash "$H/harness/pincount.sh" "$T/m2-$1" "$T/cks/checksums.sha256" | tr '\n' ' ' | sed 's/  */ /g')"
  rm -rf "$T/m2-$1"
}
run N1-unpinned-2.0 2.0 "$T/right"
run C1-pinned-1.0-right 1.0 "$T/right"
run C2-pinned-1.0-different 1.0 "$T/other"
