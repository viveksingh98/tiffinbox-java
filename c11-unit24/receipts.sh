#!/bin/bash
# receipts.sh — Course 11 unit 24 "The Test Suite as a Product" (an ANCHOR CHANGE: the web POM's `nightly` profile, Surefire's fork limit
# surefire.timeout; EV24b 2026-12-15). bash c11-unit24/receipts.sh   (needs: JDK 25 at /opt/homebrew/opt/openjdk@25, mvn, the Course 11 seed
# m2-seed-c11-s1 (SEED=… to move it), Docker (OrbStack) for verify, python3, the Course 11 builders folder for the gates (C11_BUILDERS=…); no
# network, no pull.)
# Parts: tree (tree.pin re-derived + its two plants; the diff of record before/ -> after/) · records (the RECORDED batches re-read: the planted
# hangs at the shipped limit, the two fork batches that set it, the Failsafe / tags runs) · live (package and verify on a copy of after/, the
# profile proof, ONE held plant at a LOWERED limit — said as lowered) · exercise (both halves) · chk24 · scan + secrets.
# It never reads the live ../c11-tiffinbox (lesson 46): every tree it uses is its own, pinned in tree.pin.
set -u
U="$(cd "$(dirname "$0")" && pwd)"; H="$U/harness"
P="$(mktemp -d /tmp/c11u24.XXXXXX)"; export P; . "$H/lib24.sh"; seed24
cd "$U"
echo "== tree"
{ bash harness/pin.sh check; bash harness/pin.sh plants
  echo "before/ -> $(readlink before) · after/ a folder of its own"
  d=$(cd "$U" && diff -ruN --exclude=target before/ after/ | sed -E 's/^((---|\+\+\+) [^	]+)	.*/\1/')
  echo "the diff of record before/ -> after/: the same bytes as harness/edit/u24-edit-set.diff: $(echo "$d" | cmp -s - harness/edit/u24-edit-set.diff && echo yes || echo no)"
  echo "  files: $(echo "$d" | grep -c '^diff ') · added lines: $(echo "$d" | grep -E '^\+' | grep -cvE '^\+\+\+ ') · removed lines: $(echo "$d" | grep -E '^-' | grep -cvE '^--- ') · src/main or src/test files in the diff: $(echo "$d" | grep '^diff ' | grep -c 'src/')"
  echo "  <activation> in after/'s five POMs: $(cat after/pom.xml after/*/pom.xml | grep -c '<activation')"; } > .r-tree.out
cat .r-tree.out
echo "== records"
python3 -I harness/records24.py "$U" > .r-records.out 2>&1; cat .r-records.out
echo "== live (a copy of after/; package, verify, the profile proof, one held plant at a LOWERED limit)"
W="$P/work after"; mkdir -p "$W"; cp -R "$U/after/" "$W/c11-tiffinbox"; T="$W/c11-tiffinbox"
{ m24 "$T" package clean package; echo "package:"; sf "$T"
  m24 "$T" verify clean verify; echo "verify:"; sf "$T"
  m24 "$T" act0 -pl tiffinbox-web help:active-profiles > /dev/null; m24 "$T" actP -pl tiffinbox-web help:active-profiles -Pnightly > /dev/null
  echo "active profiles without -P: [$(grep -A3 'profiles are active' "$P/logs/act0.log" | grep -o 'nightly' | head -1)] · with -Pnightly: [$(grep -A3 'profiles are active' "$P/logs/actP.log" | grep -o 'nightly' | head -1)]"
  mkdir -p "$T/tiffinbox-web/src/test/java/harness24"; cp "$H/src/harness24/PlantedHangTest.java" "$T/tiffinbox-web/src/test/java/harness24/"
  held "$T" heldplant 180 -pl tiffinbox-web -am test -Dsurefire.failIfNoSpecifiedTests=false -Pnightly -Dsurefire.timeout=20 -Dtest=PlantedHangTest
  echo "held plant (a test waiting on a latch, -Pnightly with the limit LOWERED to 20 on the command line for this demonstration): $(grep -c 'There was a timeout in the fork' "$P/logs/heldplant.log") 'There was a timeout in the fork' line(s) · watchdog stop: $(grep -c WATCHDOG "$P/logs/heldplant.log")"
  rm -rf "$T/tiffinbox-web/src/test/java/harness24"
  echo "Docker-free package: $(DOCKER_HOST_24=tcp://127.0.0.1:1; . "$H/lib24.sh"; m24 "$T" pkg-nodocker clean package > /dev/null; sf "$T" | tail -1) (DOCKER_HOST unreachable for this run only)"
  echo "jar md5 (after/, the copy's package): $(md5 -q "$T/tiffinbox-web/target/tiffinbox-web-1.0.0.jar")"; } > .r-live.out 2>&1
cat .r-live.out
echo "== exercise (both halves)"
{ for a in QUESTION SOLUTION-A SOLUTION-B REFUSED-outside REFUSED-activeByDefault REFUSED-junit; do CHK_LABEL=$a bash exercise/check.sh "$U/exercise/answers/$a.pom.xml"; done; } > .r-exercise.out 2>&1
cat .r-exercise.out
echo "== README + chk24"
python3 -I harness/readme24.py "$U" > /dev/null
python3 -I harness/chk24.py "$U" > .r-chk.out 2>&1; tail -1 .r-chk.out
echo "== scan + secrets"
SH=$(find "$U" -type f ! -name '.DS_Store' ! -name 'receipts.md5' ! -name 'tree.pin' ! -name '.r-scan.out' ! -path "$U/after/*" | LC_ALL=C sort)
{ echo "$SH" | tr '\n' '\0' | xargs -0 env P="$P" bash harness/scan.sh | sed "s#$U/##g"
  echo "$SH" | tr '\n' '\0' | xargs -0 python3 -I harness/secrets24.py | sed "s#$U/##g"; } > .r-scan.out 2>&1
grep -E 'files scanned|secrets gate (v3|v4|pg)' .r-scan.out | head -4
dl=$(cat "$P"/logs/*.log | grep -c 'Downloading from'); echo "Downloading from: $dl"
( echo "tree.pin $(md5 -q tree.pin)"
  for f in .r-tree.out .r-records.out .r-live.out .r-exercise.out .r-chk.out .r-scan.out README.md harness/say24.tsv exercise/QUESTION.txt exercise/SOLUTION.txt; do echo "$f $(md5 -q "$f")"; done
  for f in $(cd harness/record && ls); do echo "harness/record/$f $(md5 -q "harness/record/$f")"; done ) > receipts.md5
echo "receipts.md5 $(md5 -q receipts.md5)"
G=yes; grep -q 'CHK24 ALL GREEN' .r-chk.out || G=no; grep -q 'CLEAN' .r-scan.out || G=no; [ "$dl" = 0 ] || G=no
echo "RECEIPT $( [ $G = yes ] && echo GREEN || echo RED )"
rm -rf "${P:?}"
[ $G = yes ]
