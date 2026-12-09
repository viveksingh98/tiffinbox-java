#!/bin/bash
# rep41.sh — S7 probe 2026-12-09: the anchor's surefire reports (default-test execution, from build.sh TAG=ta-test) per module: tests /
# failures / errors / skipped summed from TEST-*.xml; then, per security-test idiom, the classes that use it (grep of the test tree) and
# the tests those classes ran (their report's tests= count). The *IT classes' reports would sit in surefire-reports-it (the second
# surefire execution, container-tests, at integration-test - not run by a test-phase build). usage: P=... bash rep41.sh TREE
set -u; : "${P:?}"; t=$P/$1
for m in tiffinbox-web tiffinbox-client tiffinbox-issuer; do d=$t/$m/target/surefire-reports
  [ -d $d ] || { echo "$m: no surefire-reports"; continue; }
  echo "$m default-test: $(ls $d/TEST-*.xml | wc -l | tr -d ' ') classes · $(grep -hoE '<testsuite [^>]*' $d/TEST-*.xml | grep -oE ' tests="[0-9]+"' | grep -oE '[0-9]+' | awk '{s+=$1} END{print s}') tests · failures $(grep -hoE '<testsuite [^>]*' $d/TEST-*.xml | grep -oE ' failures="[0-9]+"' | grep -oE '[0-9]+' | awk '{s+=$1} END{print s}') · errors $(grep -hoE '<testsuite [^>]*' $d/TEST-*.xml | grep -oE ' errors="[0-9]+"' | grep -oE '[0-9]+' | awk '{s+=$1} END{print s}') · skipped $(grep -hoE '<testsuite [^>]*' $d/TEST-*.xml | grep -oE ' skipped="[0-9]+"' | grep -oE '[0-9]+' | awk '{s+=$1} END{print s}') · surefire-reports-it: $([ -d $t/$m/target/surefire-reports-it ] && echo present || echo absent)"
done
d=$t/tiffinbox-web/target/surefire-reports; src=$t/tiffinbox-web/src/test/java
for k in '@WithMockUser' '.with(user(' '.with(httpBasic(' '.with(csrf(' '.with(authentication(' '.with(jwt(' '.with(oidcLogin(' 'apply(springSecurity())' 'MockMvcTester' 'HttpClient' 'RestTestClient'; do
  cls=$(grep -rlF -- "$k" $src | sed -E 's#.*/java/##; s#\.java$##; s#/#.#g' | sort)
  n=0; names=""; for c in $cls; do x=$d/TEST-$c.xml; [ -f $x ] || continue; tc=$(grep -oE '<testsuite [^>]*' $x | grep -oE ' tests="[0-9]+"' | grep -oE '[0-9]+'); n=$((n+tc)); names="$names ${c##*.}($tc)"; done
  printf '%-26s classes with a report: %-3s tests they ran: %-4s %s\n' "$k" "$(echo "$names" | wc -w | tr -d ' ')" "$n" "$names"
done
