#!/bin/bash
# open44.sh REPO — Course 10 unit 44: the three OPEN rows as unit 44 leaves them (⚑S7-6) and the anchor README's dated paragraph (BLOCK (7)).
# (1) each row still unpaid on the anchor (a grep with its PLANT that must hit); (2) where each goes: the roadmap lines (Course 16 unit 14 for
# the limiter's key; `tls` and `security scheme` lines for the other two); (3) every anchor-README sentence that says this course pays one of
# the three, and the dated paragraph at the end that supersedes them; (4) the anchor README's readers BY SHAPE: shipped scripts at HEAD that
# name c10-tiffinbox/README (or a variable that holds the anchor path + /README), with a PLANT line that must count; (5) the modules not on the
# class path (rsocket, messaging - CVE-2026-59331's artifact) read off the committed dependency tree of the web module's pom.
set -u; R=$(cd "$1" && pwd); L="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"; A="$R/c10-tiffinbox"; RM="$L/_briefs/TRACK-ROADMAP.md"
echo "== (1) the rows on the anchor (c10-tiffinbox, the working tree)"
# C10-14 (fixed at the Course 11 set-up, 2026-12-10, RED #1183): the YAML is FLATTENED to dotted keys first (nested blocks count), main Java
# is read too; the PLANT is the same check on a scratch copy of the anchor with a nested client-TLS block and a main-Java SslBundle line added.
flat() { awk '/^---/{ n = 0; next } { sub(/[[:space:]]#.*$/, ""); sub(/^#.*$/, "") } /^[[:space:]]*$/ || /^[[:space:]]*-/ { next } { match($0, /^ */); d = RLENGTH; t = substr($0, d + 1); if (t !~ /^[^:]+:/) next; k = t; sub(/:.*$/, "", k); while (n > 0 && I[n] >= d) n--; n++; I[n] = d; K[n] = k; q = K[1]; for (i = 2; i <= n; i++) q = q "." K[i]; print q }' "$@"; }
KX='(^|\.)(reactive)?(clients?|webclient|restclient|http-?client)(\.|$)(.*\.)?[a-z-]*ssl'; JX='SslBundle|SSLContext|SslContext|TrustManager|ClientHttpRequestFactorySettings|HttpClientSettings|SslOptions|SSLSocketFactory|sslSocketFactory'
ctls() { y=$(find "$1" -path '*/src/main/resources/*' -type f -name '*.y*ml' -print0 | xargs -0 cat | flat | grep -v '^server\.' | grep -ciE "$KX"); j=$(find "$1" -path '*/src/main/java/*' -type f -name '*.java' -print0 | xargs -0 cat | grep -cE "$JX"); echo "yaml $y + java $j, total: $((y + j))"; }
CP=$(mktemp -d "${TMPDIR:-/tmp}/open44c.XXXXXX"); cp -R "$A" "$CP/t"; NM="$CP/t/tiffinbox-web/src/main/resources/application-nearmiss.yaml"; printf 'server:\n  ssl:\n    client-auth: need\n    bundle: tiffinbox\nspring:\n  ssl:\n    bundle:\n      pem:\n        partner:\n          truststore:\n            certificate: classpath:partner.crt\n' > "$NM"
NMR=$(ctls "$CP/t"); rm -f "$NM"; mkdir -p "$CP/t/tiffinbox-web/src/main/java/com/tiffinbox/web/plant"
printf 'spring:\n  http:\n    clients:\n      ssl:\n        bundle: partner\n' > "$CP/t/tiffinbox-web/src/main/resources/application-partner.yaml"
printf 'package com.tiffinbox.web.plant;\nclass PartnerClient { Object f(org.springframework.boot.ssl.SslBundles b) { return b.getBundle("partner"); } }\n' > "$CP/t/tiffinbox-web/src/main/java/com/tiffinbox/web/plant/PartnerClient.java"
echo "  C10-14 client TLS: nested YAML keys flattened (main resources, server.* left out) + main Java, $(ctls "$A") · PLANT the same check on a scratch copy + a nested spring.http.clients.ssl block + a main-Java SslBundles line, $(ctls "$CP/t")"
echo "  C10-16e the spec's scheme: committed spec 'securitySchemes': $(grep -c 'securitySchemes' "$A/tiffinbox-web/src/test/resources/openapi/tiffinbox.json") · PLANT '\"/api/v1/customers\"' (>= 1): $(grep -c '"/api/v1/customers"' "$A/tiffinbox-web/src/test/resources/openapi/tiffinbox.json")"
RL=$(find "$A" -name RateLimitFilter.java -path '*/main/*')
echo "  C10-23 the limiter's key: RateLimitFilter.java 'getSubject|Jwt|Authentication': $(grep -cE 'getSubject|Jwt|Authentication' "$RL") · PLANT 'getRemoteAddr' (>= 1): $(grep -c 'getRemoteAddr' "$RL")"
echo "  C10-14's near miss (the scratch copy + a nested server.ssl.client-auth / spring.ssl.bundle.pem block, server-side TLS): $NMR · server.ssl.* keys the flattener sees on the anchor (nested): $(find "$A" -path '*/src/main/resources/*' -type f -name '*.y*ml' -print0 | xargs -0 cat | flat | grep -c '^server\.ssl\.')"; rm -rf "$CP"
echo "== (2) the roadmap ($(basename "$RM"))"
echo "  :684 $(sed -n 684p "$RM" | cut -c1-120) · its course: $(awk 'NR <= 684 && /^### COURSE /{ h = $0 } END { print h }' "$RM" | cut -c1-80)"
echo "  lines naming tls (grep -n -i tls): $(grep -n -i tls "$RM" | cut -d: -f1 | paste -sd' ' -) · each line's course: $(for n in $(grep -n -i tls "$RM" | cut -d: -f1); do awk -v n=$n 'NR <= n && /^### COURSE /{ h = $0 } END { print h }' "$RM" | grep -oE 'COURSE [0-9]+'; done | sort -u | paste -sd' ' -)"
echo "  lines naming a security scheme (grep -n -i 'security scheme|securityScheme'): $(grep -n -i -E 'security scheme|securityscheme' "$RM" | cut -d: -f1 | paste -sd' ' - ) $( [ -z "$(grep -i -E 'security scheme|securityscheme' "$RM")" ] && echo none)"
echo "== (3) anchor README sentences that hand a row to THIS course (above the dated paragraph), and the dated paragraph"
DP=$(grep -n '^\*Course 10, unit 44 (2026-12-10): ' "$A/README.md" | cut -d: -f1); [ -n "$DP" ] || DP=$(( $(wc -l < "$A/README.md") + 1 )); head -n $((DP - 1)) "$A/README.md" > "${TMPDIR:-/tmp}/open44.$$"; AB="${TMPDIR:-/tmp}/open44.$$"
grep -nF 'no security scheme (*The Threat Model First*, Course 10)' "$AB" | cut -d: -f1 | sed 's/^/  C10-16e "no security scheme (*The Threat Model First*, Course 10)" at :/'
grep -nF 'by nothing else (*Spring Security — complete*)' "$AB" | cut -d: -f1 | sed 's/^/  C10-23 "by nothing else (*Spring Security — complete*)" at :/'
echo "  C10-14 a client-TLS sentence naming this course ('client' and 'TLS' or 'https' and 'Course 10' or 'Spring Security' on one line): $(grep -i -E 'client' "$AB" | grep -i -E 'tls|https' | grep -c -E 'Course 10|Spring Security')"
echo "  the dated paragraph: $(grep -c '^\*Course 10, unit 44 (2026-12-10): ' "$A/README.md") · its line :$(grep -n '^\*Course 10, unit 44 (2026-12-10): ' "$A/README.md" | cut -d: -f1) of $(wc -l < "$A/README.md" | tr -d ' ') (the last paragraph: $( [ "$(tail -5 "$A/README.md" | head -1 | cut -c1-28)" = '*Course 10, unit 44 (2026-12' ] && echo yes || echo no)) · it names: Microservices & Spring Cloud $(tail -5 "$A/README.md" | grep -c 'Microservices & Spring Cloud') · Gateway in Depth $(tail -5 "$A/README.md" | grep -c 'Gateway in Depth') · 'not paid by Course 10' $(tail -5 "$A/README.md" | grep -c 'not paid by Course 10')"
rm -f "$AB"
echo "== (4) the anchor README's readers by shape (shipped *.sh / *.py / *.java at HEAD, c10-unit44/ excluded)"
RX='c10-tiffinbox/README|C10/README|\$A/README|ANCHOR/README|\$\{?A(NCHOR)?\}?/README'
n=$(git -C "$R" grep -n -E "$RX" HEAD -- '*.sh' '*.py' '*.java' ':!c10-unit44' | wc -l | tr -d ' ')
echo "  lines: $n"; git -C "$R" grep -n -E "$RX" HEAD -- '*.sh' '*.py' '*.java' ':!c10-unit44' | sed 's/^HEAD://' | cut -c1-150 | sed 's/^/    /'
echo "  PLANT (a line 'diff ../c10-tiffinbox/README.md x' added to the same grep's input): $( { git -C "$R" grep -h -E "$RX" HEAD -- '*.sh' '*.py' '*.java' ':!c10-unit44'; echo 'diff ../c10-tiffinbox/README.md x'; } | grep -cE "$RX")"
echo "== (5) modules not on TiffinBox's class path (the web module's dependency declarations, c10-tiffinbox/*/pom.xml)"
echo "  'spring-security-rsocket': $(cat "$A"/pom.xml "$A"/*/pom.xml | grep -c 'spring-security-rsocket') · 'spring-security-messaging': $(cat "$A"/pom.xml "$A"/*/pom.xml | grep -c 'spring-security-messaging') · PLANT 'spring-boot-starter-security|spring-security-' (>= 1): $(cat "$A"/pom.xml "$A"/*/pom.xml | grep -cE 'spring-boot-starter-security|spring-security-')"
