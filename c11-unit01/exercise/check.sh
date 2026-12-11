#!/bin/bash
# exercise/check.sh DIR NAME — Course 11 unit 01's exercise: "Make ProbeEnvNoneTest load: give it a context that needs no web server."
# DIR/ProbeEnvNoneTest.java runs alone (package probe01, outside com.tiffinbox) on a fresh copy of ../c11-unit02/after + the census
# (offline, clean, the run's seed clone $P/m2 when receipts.sh calls it). PASS only if ALL hold: the class asks for webEnvironment NONE; its
# test ran and passed (Surefire's XML); the census saw its context load (beans, TiffinBox's beans printed); the context is not a web
# application context and has no web server. Refused by name: "MOCK" (loads, but in a web application context: it still needs the web).
# A failed load prints the deepest "No qualifying bean" type. NAME keeps parallel answers apart.
set -u; d=$1; n=${2:-x}; U=$(cd "$(dirname "$0")/.." && pwd); : "${P:?}" "${H:=$U/harness}"; export H
W=$P/ex-$n; rm -rf "$W"; cp -c -R "$P/after" "$W" 2>/dev/null || cp -R "$P/after" "$W"; rm -rf "$W"/*/target
t=$W/tiffinbox-web/src/test; mkdir -p "$t/java/census" "$t/java/probe01"; cp "$H/census/Census.java" "$t/java/census/"; cp "$d/ProbeEnvNoneTest.java" "$t/java/probe01/"
sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$t/resources/META-INF/spring.factories"; rm -f "$t/resources/META-INF/spring.factories.bak"
log=$P/logs/ex-$n.log
bash "$H/build01.sh" "$W" "$log" -pl tiffinbox-web -am clean test -Dtest=ProbeEnvNoneTest -Dsurefire.failIfNoSpecifiedTests=false > /dev/null 2>&1; rc=$?
env=$(/usr/bin/grep -oE 'webEnvironment = WebEnvironment\.[A-Z_]+' "$d/ProbeEnvNoneTest.java" | sed 's/.*\.//' | head -1)
r=$W/tiffinbox-web/target/surefire-reports
rep=$(python3 -I -c 'import sys,os,xml.etree.ElementTree as E
f=sys.argv[1]+"/TEST-probe01.ProbeEnvNoneTest.xml"
if not os.path.exists(f): print("none"); sys.exit()
r=E.parse(f).getroot(); print("tests %s errors %s failures %s" % (r.get("tests"), r.get("errors"), r.get("failures")))' "$r")
cen=$(/usr/bin/grep -E '^CENSUS class=probe01.ProbeEnvNoneTest ctx#[0-9]+ NEW' "$log" | sed -E 's/.* (beans=[0-9]+ tiffinbox=[0-9]+) .*/\1/')
cc=$(/usr/bin/grep -oE '^CENSUS web ctx#[0-9]+ .* contextClass=[A-Za-z]+' "$log" | sed 's/.*contextClass=//' | head -1)
ws=$(/usr/bin/grep -E '^CENSUS webserver ctx#' "$log" | sed -E 's/^CENSUS webserver ctx#[0-9]+ //' | head -1)
nq=$(/usr/bin/grep -h '^Caused by: .*No qualifying bean of type' "$r/probe01.ProbeEnvNoneTest.txt" 2>/dev/null | tail -1 | sed -E "s/.*No qualifying bean of type '([^']+)'.*/\1/")
verdict=FAIL
if [ "$rep" != "tests 1 errors 0 failures 0" ]; then why="the context did not load: ${nq:+No qualifying bean of type '$nq'}"
elif [ "$env" = MOCK ]; then why="REFUSED: MOCK - it loads ($cen), but in a $cc: a mock servlet environment still needs the web"
elif [ "$env" != NONE ]; then why="REFUSED: webEnvironment $env is not NONE"
elif [ -z "$cen" ]; then why="no census line for the class"
else case "$cc" in *Web*) why="REFUSED: a web context ($cc)";; *) case "$ws" in none*) verdict=PASS; why="NONE, loaded: $cen · $cc · web server: $ws";; *) why="a web server: $ws";; esac;; esac; fi
rm -rf "$W"
echo "maven exit $rc · webEnvironment ${env:-?} · report: $rep · $verdict: $why"
[ $verdict = PASS ]
