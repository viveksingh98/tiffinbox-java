#!/bin/bash
# core34.sh — ev34 BLOCK (2) (3) (5) + the earlier units' rows + S10.2, one JVM at a time on 127.0.0.1:21730-21739.
# usage: P=... bash core34.sh RUN      (trees under $P: tbe = before/ (= unit 32's after), ta = after/ (the anchor change), th = after/ +
# harness/mk34.py: Ev34Probe.java + three TiffinBoxSecurity edits; never shipped)
#   Bx = before/'s web jar: /kitchen on the owner line (Asha 200, Ravi 403); Kiran has no row there
#   Aa = after/'s web jar (SHIPPED): H3 on the shipped kitchen user Kiran · BLOCK (3): Kiran on Meera's record, Course 9's list and a run Asha
#        started · the earlier units' hand-built managers: unit 32's billOwner() and unit 12's ownerWithTwoFactors() (Asha 200, Ravi 403)
#   Hs = th with no switch (after/'s own bean): whoami, H3 again, the labelled h routes
#   H0 = th, ev34.h=none (the bean gone; ONE thing changed vs Hs): whoami, the h routes, and H3b (the kitchen rows without the bean)
#   H1 = th, ev34.h=bare (OWNER > CUSTOMER) · H2 = th, ev34.h=prefix (the docs' builder for CUSTOMER)
#   K  = th, ev34.h=none + ev34.k=on (/kitchen hasAnyAuthority("OWNER", "KITCHEN") above the kitchen line, no bean; vs H0 one line)
#   H4 = th, ev34.h=bare + ev34.handler=on (a declared DefaultMethodSecurityExpressionHandler) · H5 = H4 with the bean set on the handler
#   W  = th, ev34.h=kprefix (the docs' builder for KITCHEN: the exercise's wrong solution; vs Hs one bean)
#   S10.2: Bx vs Aa — filters, chain line, WARN / ERROR lines by text with full logger names
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib34.sh"
DBG=--logging.level.org.springframework.security.web.access=DEBUG
C=/api/v1/customers
mask() { sed -E 's#/api/v1/billing-runs/[0-9a-f-]{36}#/api/v1/billing-runs/<id>#g; s#"id":"[0-9a-f-]{36}"#"id":"<id>"#g' | cut -c1-260; }
echo "== core $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
echo "-- RUN $RUN"
denied() { echo "  $1's DEBUG lines from org.springframework.security.web.access.AccessDeniedHandlerImpl (full logger name; count, text):"
  $G -E '^DEBUG org\.springframework\.security\.web\.access\.AccessDeniedHandlerImpl : ' $P/run/$1/full.log | sed 's/^DEBUG //' | sort | uniq -c | sed -E 's/^ +/    /'; }
hrows() { local l=$1 p=$2 u
  for u in Asha Ravi; do req $l $p GET /probe/s5b/whoami $u; req $l $p GET /probe/s5b/h/req $u; req $l $p GET /probe/s5b/h/manual $u; req $l $p GET /probe/s5b/h/m $u; done
  req $l $p GET /revenue Ravi; }
echo "-- Bx before/'s web jar (= unit 32's after): /kitchen on the owner line"
tb Bx tbe 21730 $DBG || exit 1; chain Bx
req Bx 21730 GET /kitchen Asha; req Bx 21730 GET /kitchen Ravi; req Bx 21730 GET /kitchen Kiran
chainline Bx > $P/run/chain-Bx.txt; stoptb Bx
echo "-- Aa after/'s web jar (SHIPPED: /kitchen hasAuthority(KITCHEN) on its own line, V9's Kiran, the bean OWNER > KITCHEN)"
tb Aa ta 21731 $DBG || exit 1; chain Aa
echo " H3 on the shipped kitchen user:"
for x in /kitchen /revenue /dashboard; do req Aa 21731 GET $x Kiran; done
for x in /kitchen /revenue /dashboard; do req Aa 21731 GET $x Asha; done
req Aa 21731 GET /kitchen Ravi; req Aa 21731 GET /kitchen -
echo " BLOCK (3): what the kitchen login still reads (anything under anyRequest()):"
req Aa 21731 GET $C/Meera Kiran
req Aa 21731 GET /customers Kiran
signin Aa 21731 Asha; r=$P/run/Aa
req Aa 21731 POST /api/v1/billing-runs jar:$r/jar-Asha -H @$r/hdr/csrf-Asha | sed -E 's/ · \{.*$/ · <the body: the run as started>/' | mask
rid=$($G -i '^location:' $P/run/req.h | tr -d '\r' | sed -E 's#.*/api/v1/billing-runs/##')
for i in $(seq 1 100); do $CK -H @$r/hdr/Asha "http://127.0.0.1:21731/api/v1/billing-runs/$rid" | $G -q SUCCEEDED && break; sleep 0.1; done
req Aa 21731 GET /api/v1/billing-runs/$rid Kiran | mask
req Aa 21731 GET /api/v1/billing-runs/$rid Ravi | mask
echo " the earlier units' hand-built managers on the new anchor (no change expected; they ask for OWNER):"
echo "  unit 32 billOwner():"; req Aa 21731 GET $C/Meera/bill Asha; req Aa 21731 GET $C/Meera/bill Ravi; req Aa 21731 GET $C/Meera/bill Kiran
echo "  unit 12 ownerWithTwoFactors() (GET /actuator/prometheus):"
asha2f Aa 21731 $r/jar2f; req Aa 21731 GET /actuator/prometheus jar:$r/jar2f | sed -E 's/<[0-9]+ bytes; /<N bytes (a metrics page; size varies); /'
req Aa 21731 GET /actuator/prometheus Ravi; req Aa 21731 GET /actuator/prometheus Kiran
denied Aa
chainline Aa > $P/run/chain-Aa.txt; stoptb Aa
echo "-- Hs th, no switch (after/'s own bean OWNER > KITCHEN)"
tb Hs th 21732 || exit 1; chain Hs
req Hs 21732 GET /probe/s5b/whoami Kiran; hrows Hs 21732
for x in /kitchen /revenue /dashboard; do req Hs 21732 GET $x Kiran; done; req Hs 21732 GET /kitchen Asha; req Hs 21732 GET /kitchen Ravi
chainline Hs > $P/run/chain-Hs.txt; stoptb Hs
echo "-- H0 th, ev34.h=none: NO hierarchy bean (the one thing changed vs Hs)"
tb H0 th 21733 --ev34.h=none || exit 1
req H0 21733 GET /probe/s5b/whoami Kiran; hrows H0 21733
echo " H3b (the shipped rule and Kiran's row, no bean):"
req H0 21733 GET /kitchen Kiran; req H0 21733 GET /kitchen Asha; req H0 21733 GET /revenue Asha; req H0 21733 GET /kitchen Ravi
stoptb H0
echo "-- K th, ev34.h=none + ev34.k=on: /kitchen hasAnyAuthority(\"OWNER\", \"KITCHEN\") above the kitchen line, no bean (one line vs H0)"
tb K th 21736 --ev34.h=none --ev34.k=on || exit 1
req K 21736 GET /kitchen Asha; req K 21736 GET /kitchen Kiran; req K 21736 GET /kitchen Ravi; req K 21736 GET /revenue Kiran; req K 21736 GET /dashboard Kiran
stoptb K
echo "-- H1 th, ev34.h=bare: RoleHierarchyImpl.fromHierarchy(\"OWNER > CUSTOMER\")"
tb H1 th 21734 --ev34.h=bare || exit 1; chain H1; echo "  WARN/ERROR lines under org.springframework.security (full logger name): $(secwarns H1)"
hrows H1 21734; stoptb H1
echo "-- H2 th, ev34.h=prefix: RoleHierarchyImpl.withDefaultRolePrefix().role(\"OWNER\").implies(\"CUSTOMER\")"
tb H2 th 21735 --ev34.h=prefix || exit 1; hrows H2 21735; stoptb H2
echo "-- H4 th, ev34.h=bare + ev34.handler=on: a declared DefaultMethodSecurityExpressionHandler, the bean NOT set on it"
tb H4 th 21737 --ev34.h=bare --ev34.handler=on || exit 1
req H4 21737 GET /probe/s5b/h/req Asha; req H4 21737 GET /probe/s5b/h/m Asha; req H4 21737 GET /probe/s5b/h/m Ravi; stoptb H4
echo "-- H5 th, ev34.h=bare + ev34.handler=withbean: the same handler given the bean (the one thing changed vs H4)"
tb H5 th 21738 --ev34.h=bare --ev34.handler=withbean || exit 1
req H5 21738 GET /probe/s5b/h/m Asha; req H5 21738 GET /probe/s5b/h/m Ravi; stoptb H5
echo "-- W th, ev34.h=kprefix: RoleHierarchyImpl.withDefaultRolePrefix().role(\"OWNER\").implies(\"KITCHEN\") (the wrong solution; one bean vs Hs)"
tb W th 21739 --ev34.h=kprefix || exit 1
req W 21739 GET /probe/s5b/whoami Asha; req W 21739 GET /kitchen Asha; req W 21739 GET /kitchen Kiran; req W 21739 GET /revenue Asha
stoptb W
echo "-- S10.2: Bx = before/'s web jar, Aa = after/'s web jar, no profile (the starts above); Hs = th's default start"
echo "  chain line byte-equal before / after: $(cmp -s $P/run/chain-Bx.txt $P/run/chain-Aa.txt && echo yes || echo NO) · after / th default: $(cmp -s $P/run/chain-Aa.txt $P/run/chain-Hs.txt && echo yes || echo NO)"
echo "  Bx vs Aa WARN / ERROR lines by text (full logger names): lines $(warns Bx | wc -l | tr -d ' ') vs $(warns Aa | wc -l | tr -d ' ') · differing lines $(diff <(warns Bx) <(warns Aa) | $G -c '^[<>]')"
echo "  Aa's WARN / ERROR lines (level logger : message, sorted):"; warns Aa | sed 's/^/    /'
echo "  of them from a logger under org.springframework.security (full name): $(secwarns Aa) (Bx: $(secwarns Bx))"
echo "== core $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
