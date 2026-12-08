#!/bin/bash
# core32.sh — ev32 BLOCK (2) (3) (4) + the O block + the hook on the base tree + S10.2, one JVM at a time on 127.0.0.1:21710-21715.
# usage: P=... bash core32.sh RUN      (trees under $P: tbe = before/ (= unit 31's after, method security ON), ta = after/, tw = after/ +
# harness/mkw.py: Ev32Ways.java + Ev32Sql.java + two one-line edits; never shipped)
#   Bx = before/'s web jar: the hook (Ravi -> Meera's bill) beside Ravi's own bill, the mint and the signed link, on THIS base tree
#   Aa = after/'s web jar (the shipped way 1): the O block — Ravi / Asha / no one on the bill, the mint, the signed link
#   W  = the ways tree, ONE JVM life: the request's X-Ev32-Way header picks the way (none = the anchor's line, no rule · 1 = the shipped
#        rule · 2a / 2b = @PreAuthorize on the declared non-final service · 3 = the owner-scoped query with the owner's branch · 3w = the
#        same query WITHOUT it, the exercise's wrong solution). One thing changed per row: the header. After every request: the counter
#        (harness/Ev32Sql.java: a datasource proxy counting each statement execution, read by its filter before and after the request)
#   RN = the ways tree, a fresh JVM: the rename (BLOCK (4)) — Ravi's PATCH of his own name with and without the session's CSRF token
#   S10.2: Bx vs Aa — filters, chain line, WARN / ERROR lines by text with full logger names
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib32.sh"
DBG=--logging.level.org.springframework.security.web.access=DEBUG
B=/api/v1/customers
echo "== core $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
denied() { echo "  $1's DEBUG lines from org.springframework.security.web.access.AccessDeniedHandlerImpl (full logger name; count, text):"
  $G -E '^DEBUG org\.springframework\.security\.web\.access\.AccessDeniedHandlerImpl : ' $P/run/$1/full.log | sed 's/^DEBUG //' | sort | uniq -c | sed -E 's/^ +/    /'; }
echo "-- Bx before/'s web jar (= unit 31's after, method security ON, no ownership rule): the hook on the base tree"
tb Bx tbe 21714 $DBG || exit 1; chain Bx
req Bx 21714 GET $B/Meera/bill Ravi; req Bx 21714 GET $B/Ravi/bill Ravi; req Bx 21714 GET $B/Meera/bill-link Ravi
href Bx 21714 Meera Ravi; req Bx 21714 GET "$(cat $P/run/href)" Ravi
chainline Bx > $P/run/chain-Bx.txt; stoptb Bx
echo "-- Aa after/'s web jar (the shipped way 1: billOwner() on /bill and /bill-link): the O block"
tb Aa ta 21715 $DBG || exit 1; chain Aa
req Aa 21715 GET $B/Meera/bill Ravi; req Aa 21715 GET $B/Ravi/bill Ravi; req Aa 21715 GET $B/Meera/bill Asha
req Aa 21715 GET $B/Meera/bill-link Ravi; req Aa 21715 GET $B/Ravi/bill-link Ravi; req Aa 21715 GET $B/Meera/bill-link Asha
href Aa 21715 Meera Asha; echo " the link Asha minted for Meera, opened by Ravi (the signed download is not ruled per name):"; req Aa 21715 GET "$(cat $P/run/href)" Ravi
href Aa 21715 Ravi Ravi; echo " Ravi's own link, its name changed to Meera's (the signature covers the path):"; req Aa 21715 GET "$(sed 's#/Ravi/#/Meera/#' $P/run/href)" Ravi
req Aa 21715 GET $B/Zed/bill Ravi; req Aa 21715 GET $B/Zed/bill Asha; req Aa 21715 GET $B/Meera/bill -
denied Aa
chainline Aa > $P/run/chain-Aa.txt; stoptb Aa
echo "-- W the ways tree (after/ + harness/mkw.py), ONE JVM life; X-Ev32-Way picks the way; the counter after every request"
tb W tw 21710 $DBG || exit 1; chain W
echo "  counter: a datasource proxy (harness/Ev32Sql.java, java.lang.reflect.Proxy over every DataSource bean) counting each execute /"
echo "  executeQuery / executeUpdate a statement receives; read before and after each request by its servlet filter (ahead of Spring Security's"
echo "  chain), so a count holds the sign-in's statements too; owns() = way 2b's bean, its calls"
echo " warm (no header: the anchor's line), one pass:"
for r in Ravi:Meera Ravi:Ravi Asha:Meera; do req W 21710 GET $B/${r#*:}/bill ${r%%:*}; last W 21710; done
for way in none 1 2a 2b 3 3w; do echo " way $way:"
  for r in Ravi:Meera Ravi:Ravi Asha:Meera Ravi:Zed Asha:Zed; do
    if [ $way = none ]; then req W 21710 GET $B/${r#*:}/bill ${r%%:*}; else req W 21710 GET $B/${r#*:}/bill ${r%%:*} -H "X-Ev32-Way: $way"; fi; last W 21710; done; done
denied W
echo "  W's log, exception lines (class + message, sorted unique):"; $G -oE '[A-Za-z.]+(Exception|Error): .*' $P/run/W/jvm.log | sed -E 's/\$\$[A-Za-z0-9$]+//g; s/\] with root cause$//' | cut -c1-200 | sort -u | head -6 | sed 's/^/    /'
stoptb W
echo "-- RN the rename (BLOCK (4)): the ways tree, a fresh JVM; Ravi PATCHes his own name (merge patch, name Ravindra)"
tb RN tw 21711 $DBG || exit 1
echo " before, as Ravi (Basic):"
for way in none 1 2a 2b 3; do printf ' way %s: ' $way; if [ $way = none ]; then req RN 21711 GET $B/Ravi/bill Ravi; else req RN 21711 GET $B/Ravi/bill Ravi -H "X-Ev32-Way: $way"; fi; done
jar=$P/run/RN/jar; run=$P/run/RN; BU=http://127.0.0.1:21711
(umask 077; : > $jar; tr -d '\n' < $run/secrets/tiffinbox/users/ravi > $run/secrets/pwform)
$CK -c $jar -b $jar -o $run/login.html $BU/login; csrf $run/login.html $run/secrets/tok
s1=$($CK -c $jar -b $jar -o /dev/null -w '%{http_code} %{redirect_url}' --data-urlencode username=Ravi --data-urlencode password@$run/secrets/pwform --data-urlencode _csrf@$run/secrets/tok $BU/login | sed -E "s#127\.0\.0\.1:21711#<host>#g")
rm -f $run/secrets/pwform $run/secrets/tok
echo " Ravi signs in on the form (a session): POST /login -> $s1"
s2=$($CK -c $jar -b $jar -o $run/logout.html -w '%{http_code}' $BU/logout); csrf $run/logout.html $run/secrets/tok
(umask 077; printf 'X-CSRF-TOKEN: %s\n' "$(cat $run/secrets/tok)" > $run/hdr/csrf)
echo " a signed-in GET that carries the token: GET /logout (Spring Security's page) -> $s2 · a _csrf field on it: $([ -s $run/secrets/tok ] && echo yes || echo no) (the value goes to a 600 file, never printed)"
echo " the PATCH without the token (the same session):"
req RN 21711 PATCH $B/Ravi jar:$jar -H 'Content-Type: application/merge-patch+json' --data '{"name":"Ravindra"}'
echo " the PATCH with the token in X-CSRF-TOKEN (the same session; one thing changed):"
req RN 21711 PATCH $B/Ravi jar:$jar -H 'Content-Type: application/merge-patch+json' -H @$run/hdr/csrf --data '{"name":"Ravindra"}'
rm -f $run/secrets/tok $run/hdr/csrf
echo " after, as Ravi (Basic; his user name is still Ravi):"
for n in Ravi Ravindra; do for way in none 1 2a 2b 3; do printf ' way %s: ' $way; if [ $way = none ]; then req RN 21711 GET $B/$n/bill Ravi; else req RN 21711 GET $B/$n/bill Ravi -H "X-Ev32-Way: $way"; fi; done; done
stoptb RN
echo "-- S10.2: Bx = before/'s web jar, Aa = after/'s web jar, no profile (the starts above)"
echo "  chain line byte-equal before / after: $(cmp -s $P/run/chain-Bx.txt $P/run/chain-Aa.txt && echo yes || echo NO)"
echo "  Bx vs Aa WARN / ERROR lines by text (full logger names): lines $(warns Bx | wc -l | tr -d ' ') vs $(warns Aa | wc -l | tr -d ' ') · differing lines $(diff <(warns Bx) <(warns Aa) | $G -c '^[<>]')"
echo "  Aa's WARN / ERROR lines (level logger : message, sorted):"; warns Aa | sed 's/^/    /'
echo "  of them from a logger under org.springframework.security (full name): $(secwarns Aa) (Bx: $(secwarns Bx))"
echo "== core $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
