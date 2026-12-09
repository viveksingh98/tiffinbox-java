#!/bin/bash
# tom40.sh — ev40 2026-12-09 = the S6B probe's tom40.sh with: the tree = $P/${TREE:-tn} (after/, the new anchor) instead of t40; the reader
# copy compared in place (harness/tomcat_reader.py, shipped cmp-equal) instead of copied over. (The probe's header:) S6B probe 2026-12-09, unit 40 owed (6): the carried Tomcat entry re-read OFFLINE BY ARTIFACT (no fetch, no new dated gate file):
# the standing 2026-12-08 read's own page file (tomcat-security-11.html, md5 a1a756d9…) and a cmp-equal copy of its tomcat_reader.py; the
# tree's Tomcat version read off the tree's pom; a control version (11.0.27, must cover more); a PLANT (a copy of the page with one extra
# "Affects: 11.0.29 to 11.0.29" entry under a made-up id - must raise the pin's count by one). Then the entry's severity and title and
# the TLS tree read for what the entry is about (cluster / tribes / PSK). usage: P=... bash tom40.sh
set -u; : "${P:?}"
PY=/Users/viveksingh/.venvs/slides2video/bin/python
A="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/spring-security-complete/_research/advisory-2026-12-08/advisory"
here="$(cd "$(dirname "$0")" && pwd)"
echo "tom40 head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · network act: none (files only)"
T=${TREE:-tn}
echo "reader copy cmp-equal to the standing read's: $(cmp -s "$A/tomcat_reader.py" "$here/tomcat_reader.py" && echo yes || echo NO) · md5 $(md5 -q "$here/tomcat_reader.py")"
echo "page: $(md5 -q "$A/tomcat-security-11.html") ($(wc -c < "$A/tomcat-security-11.html" | tr -d ' ') bytes; the standing read names md5 a1a756d985225fb5143eefd9aae3183c) · fetched-at $(cat "$A/fetched-at.txt")"
v=$(grep -oE '<tomcat.version>[^<]+' "$P/$T/pom.xml" | sed 's/.*>//'); echo "the tree's pom: tomcat.version ${v:-<none>} · parent $(grep -A3 "<parent>" "$P/$T/pom.xml" | grep -oE "<version>[^<]+" | head -1 | sed "s/.*>//")"
echo "== the pin (${v}) and the control (11.0.27)"
$PY -I "$here/tomcat_reader.py" "$A/tomcat-security-11.html" "$v" 11.0.27 | sed 's/^/   /'
echo "== PLANT: one extra entry 'CVE-2099-000001 ... Affects: 11.0.29 to 11.0.29' inserted before the first 'Fixed in' heading's list"
$PY -I -c '
import sys,re
t=open(sys.argv[1],encoding="utf-8",errors="replace").read()
m=re.search(r"<h3[^>]*id=\"Fixed_in_Apache_Tomcat_[^\"]*\"[^>]*>.*?</h3>", t, re.S)
plant="<p><strong>Important: PLANT CVE-2099-000001</strong></p><p>Affects: 11.0.29 to 11.0.29</p>"
open(sys.argv[2],"w").write(t[:m.end()]+plant+t[m.end():])' "$A/tomcat-security-11.html" "$P/tomcat-plant.html"
$PY -I "$here/tomcat_reader.py" "$P/tomcat-plant.html" "$v" | sed 's/^/   /'
rm -f "$P/tomcat-plant.html"
echo "== the carried entry's own words (CVE-2026-133325: its severity and title only, tags stripped)"
$PY -I -c '
import sys,re,html
t=html.unescape(re.sub(r"<[^>]+>"," ",open(sys.argv[1],encoding="utf-8",errors="replace").read())); t=re.sub(r"\s+"," ",t)
i=t.find("CVE-2026-133325"); j=t.rfind("Important",0,i); j=max(j,t.rfind("Critical",0,i),t.rfind("Moderate",0,i),t.rfind("Low:",0,i))
print("   " + t[j:i+15])' "$A/tomcat-security-11.html"
echo "== the TLS tree ($T) read for what the entry needs: cluster / tribes / PSK in sources, YAML, compose"
grep -rniE 'cluster|tribes|psk' "$P/$T" --include='*.java' --include='*.yaml' --include='*.yml' --include='*.xml' --include='*.properties' 2>/dev/null | grep -v '/target/' | sed "s#$P/$T/##" | cut -c1-160 | sed 's/^/   /'
echo "   (hits: $(grep -rliE 'cluster|tribes|psk' "$P/$T" --include='*.java' --include='*.yaml' --include='*.yml' --include='*.xml' --include='*.properties' 2>/dev/null | grep -vc '/target/'))"
echo "   jar entries naming catalina/ha or tribes in the tree's web jar: $(unzip -l "$P/$T/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" | grep -ciE 'catalina-ha|tribes')"
echo "tom40 tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
