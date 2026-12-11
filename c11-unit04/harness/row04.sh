#!/bin/bash
# row04.sh ROW — one of unit 04's LABELLED harness rows on a fresh copy of the CHANGED anchor ($P/after): CtxProbe (package harness04, OUTSIDE
# com.tiffinbox, S11.21) on the listeners' key; the row's probe classes / plants added (named in the header line); offline; the row's summary by
# sum04.py. P, H set by the caller. Ported from the EV04 draft's runs04.sh (scratch paths -> $P / $H).
set -u; row=$1; : "${P:?}" "${H:?}"; C=$P/r-$row
W=tiffinbox-web/src/test/java/com/tiffinbox/web; R=tiffinbox-web/src/test/resources
rm -rf "$C"; cp -c -R "$P/after" "$C" 2>/dev/null || cp -R "$P/after" "$C"; rm -rf "$C"/*/target
mkdir -p "$C/tiffinbox-web/src/test/java/harness04"; cp "$H/harness04/CtxProbe.java" "$C/tiffinbox-web/src/test/java/harness04/"
sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,harness04.CtxProbe/' "$C/$R/META-INF/spring.factories"; rm -f "$C/$R/META-INF/spring.factories.bak"
ADDED=""
add() { for f in "$@"; do cp "$H/probe04/$f" "$C/$W/"; ADDED="$ADDED $f"; done; }
run() { lab=$1; shift; bash "$H/build04.sh" "$C" "$P/logs/row-$lab.log" "$@" > /dev/null 2>&1; rc=$?
  echo "== row $lab · adds:${ADDED:- nothing} · mvn args: $* · maven exit $rc"
  python3 -I "$H/sum04.py" "$P/logs/row-$lab.log"; }
case $row in
  table) add ProbeU04OverridesTest.java ProbeU04EnvTest.java ProbeU04ProfileTest.java ProbeU04RunnerTest.java ProbeU04DefaultTest.java ProbeU04FilterCountTest.java
         cp "$H/probe04/application-test.yaml" "$C/$R/"; ADDED="$ADDED application-test.yaml"
         run table clean test -pl tiffinbox-web -am '-Dtest=ProbeU04*,OwnershipTest' -Dsurefire.failIfNoSpecifiedTests=false ;;
  mask) add ProbeU04MaskTest.java ProbeU04EnvTest.java; cp "$H/probe04/application-test.yaml" "$C/$R/"; ADDED="$ADDED application-test.yaml"
        run mask clean test -pl tiffinbox-web -am -Dtest=ProbeU04MaskTest -Dsurefire.failIfNoSpecifiedTests=false ;;
  enforce) add ProbeU04EnforceTest.java; run enforce clean test -pl tiffinbox-web -am -Dtest=ProbeU04EnforceTest -Dsurefire.failIfNoSpecifiedTests=false ;;
  twobeans) add ProbeU04TwoBeansTest.java; run twobeans clean test -pl tiffinbox-web -am -Dtest=ProbeU04TwoBeansTest -Dsurefire.failIfNoSpecifiedTests=false ;;
  nested) add ProbeTopTC.java ProbeU04ConfigTest.java; run nested clean test -pl tiffinbox-web -am ;;
  base) add ProbeU04EnvTest.java; run base clean test -pl tiffinbox-web -am ;;
  leak) add ProbeU04EnvTest.java; cp "$H/plants/tiffinbox-local.yaml" "$C/tiffinbox-web/"; ADDED="$ADDED tiffinbox-web/tiffinbox-local.yaml(plant)"; run leak clean test -pl tiffinbox-web -am ;;
  testyaml) add ProbeU04EnvTest.java; cp "$H/plants/application.yaml" "$C/$R/"; ADDED="$ADDED src/test/resources/application.yaml(plant)"; run testyaml1 clean test -pl tiffinbox-web -am
            rm "$C/$R/application.yaml"; echo "ROW testyaml: the planted src/test/resources/application.yaml deleted; target/test-classes/application.yaml present: $([ -f "$C/tiffinbox-web/target/test-classes/application.yaml" ] && echo yes || echo no)"
            ADDED=" (the same copy, plant deleted from src/test, NO clean)"; run testyaml2 test -pl tiffinbox-web -am ;;
esac
rm -rf "$C"
