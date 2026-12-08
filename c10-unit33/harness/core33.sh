#!/bin/bash
# core33.sh — c10-unit33 (ev33 2026-12-08): BLOCK ev33 (2)-(5) + S10.2, each row set ×3 (r1 r2 r3) in this one run. One JVM at a time on
# 127.0.0.1:21720-21728 (a port is used again only after its JVM stopped). Needs: $P/th (the harness tree, harness/mk33.py) and $P/ta
# (after/ = c10-tiffinbox), both built. Statements are counted by unit 32's harness datasource proxy (Ev32Sql, keyed by SQL shape).
#   J  = the S5B probe's u33.sh rows: J1 the ACL wired on a declared MethodSecurityExpressionHandler + one shared entry (Meera's record: READ
#        for Ravi) — the labelled harness route beside TiffinBox's real bill route in ONE JVM · J2 = J1 with ONE thing changed: no shared entry ·
#        J3 = no ACL beans at all
#   S  = BLUE S5B's u33b.sh rows: S1 the ACL (J1's switches) AND a shares table with one row Meera -> Ravi read by unit 32's rule widened by one
#        query, on the REAL bill route · S2 = S1 with ONE thing changed: the row absent · S0 = S1 without the shares switch (the shipped rule)
#   X  = the S5B probe's u33x.sh rows: the module started with ONE wiring step left out (X1 no cache · X2 the module's own identity query on
#        H2 · X3 no transaction around the seed · X4 no tables · X5 the evaluator as a PermissionEvaluator bean only)
#   W  = the exercise's wrong solution: W0 = X5's wiring · W1 = W0 with ONE thing changed: Ravi re-stored with OWNER ("make him admin") ·
#        W2 = W1 with ONE thing changed: the evaluator set on a declared MethodSecurityExpressionHandler (the exercise's solution)
#   S10.2 = after/'s default start beside th's default start (no harness switch): filters, the chain line, WARN lines by text
set -u; : "${P:?}"
H="$(cd "$(dirname "$0")" && pwd)"
. "$H/lib33.sh"
LOC=--spring.flyway.locations=classpath:db/migration,classpath:db/probe-acl
row() { req "$@"; last $1 $2; }
deny() { echo "   DenyAllPermissionEvaluator lines in $1's log: $($G -c DenyAllPermissionEvaluator $P/run/$1/full.log)"
  $G -h DenyAllPermissionEvaluator $P/run/$1/full.log | sed -E 's/@[0-9a-f]{6,}//g' | sort -u | cut -c1-200 | sed 's/^/    /'; }
J() { local r=$1
  echo "-- J r$r"
  echo " J1 the evaluator on a declared MethodSecurityExpressionHandler, one shared entry Meera:Ravi"
  tb J1 th 21720 --probe.s5b.acl=handler --probe.s5b.share=Meera:Ravi $LOC || return 1
  $G -h 'PROBE-S5B' $P/run/J1/jvm.log | sed 's/^/  /'
  chain J1; echo "  WARN/ERROR lines under org.springframework.security: $(secwarns J1)"
  echo " the ACL cache emptied (the seed's updateAcl calls filled it): $(st J1 21720 GET /probe/s5b/aclclear Asha) $(cat $P/run/req.b)"
  echo " the first check of each record after that, then again:"
  row J1 21720 GET /probe/s5b/acl/Meera Ravi
  row J1 21720 GET /probe/s5b/acl/Meera Ravi
  row J1 21720 GET /probe/s5b/acl/Sunil Ravi
  row J1 21720 GET /probe/s5b/acl/Ravi Ravi
  row J1 21720 GET /probe/s5b/acl/Meera Meera
  row J1 21720 GET /probe/s5b/acl/Meera Asha
  row J1 21720 GET /probe/s5b/acl/Nobody Ravi
  echo " TiffinBox's real bill route, the same JVM, the same entry in the tables:"
  row J1 21720 GET /api/v1/customers/Meera/bill Ravi
  deny J1
  stoptb J1
  echo " J2 = J1 without the shared entry"
  tb J2 th 21721 --probe.s5b.acl=handler $LOC || return 1
  $G -h 'PROBE-S5B' $P/run/J2/jvm.log | sed 's/^/  /'
  echo " the ACL cache emptied: $(st J2 21721 GET /probe/s5b/aclclear Asha)"
  row J2 21721 GET /probe/s5b/acl/Meera Ravi
  row J2 21721 GET /probe/s5b/acl/Ravi Ravi
  stoptb J2
  echo " J3 no ACL bean, no ACL table"
  tb J3 th 21722 || return 1
  row J3 21722 GET /probe/s5b/acl/Ravi Ravi
  row J3 21722 GET /probe/s5b/acl/Meera Asha
  deny J3
  stoptb J3; }
S() { local r=$1
  echo "-- S r$r"
  echo " S1 the ACL (J1's switches) + the shares table, one row Meera:Ravi"
  tb S1 th 21723 --probe.s5b.acl=handler --probe.s5b.share=Meera:Ravi $LOC --blue.share=Meera:Ravi || return 1
  $G -h 'BLUE-S5B' $P/run/S1/jvm.log | sed 's/^/  /'
  echo " the ACL cache emptied: $(st S1 21723 GET /probe/s5b/aclclear Asha)"
  row S1 21723 GET /probe/s5b/acl/Meera Ravi
  row S1 21723 GET /probe/s5b/acl/Meera Ravi
  echo " the real bill route, the shares rule:"
  row S1 21723 GET /api/v1/customers/Meera/bill Ravi
  row S1 21723 GET /api/v1/customers/Meera/bill Ravi
  row S1 21723 GET /api/v1/customers/Sunil/bill Ravi
  row S1 21723 GET /api/v1/customers/Ravi/bill Ravi
  row S1 21723 GET /api/v1/customers/Meera/bill Asha
  stoptb S1
  echo " S2 = S1 with the share row absent"
  tb S2 th 21724 --probe.s5b.acl=handler --probe.s5b.share=Meera:Ravi $LOC --blue.share=none || return 1
  $G -h 'BLUE-S5B' $P/run/S2/jvm.log | sed 's/^/  /'
  row S2 21724 GET /api/v1/customers/Meera/bill Ravi
  row S2 21724 GET /api/v1/customers/Ravi/bill Ravi
  stoptb S2
  echo " S0 = S1 without the shares switch (unit 32's rule on the bill route)"
  tb S0 th 21725 --probe.s5b.acl=handler --probe.s5b.share=Meera:Ravi $LOC || return 1
  row S0 21725 GET /api/v1/customers/Meera/bill Ravi
  row S0 21725 GET /api/v1/customers/Ravi/bill Ravi
  stoptb S0; }
why() { local f=$P/run/$1/jvm.log
  echo "   deepest Caused by: $($G -E '^Caused by' $f | tail -1 | cut -c1-200)"
  echo "   after 'Application run failed': $(awk '/Application run failed/{f=1;next} f&&/^[a-zA-Z.]+(Exception|Error)/{print;exit}' $f | cut -c1-200)"
  echo "   its first frame outside org.springframework.util: $(awk '/Application run failed/{f=1;next} f&&/^[a-zA-Z.]+(Exception|Error)/{g=1;next} g&&/^[[:space:]]+at / && !/at org\.springframework\.util\./{sub(/^[[:space:]]+/,"");print;exit}' $f | sed -E 's/\$\$[A-Za-z0-9$]+//g' | cut -c1-160)"
  echo "   lines naming acl_ / ACL_ tables: $($G -ciE 'acl_(sid|class|object_identity|entry)' $f)"; }
one() { local l=$1 port=$2; shift 2
  echo " $l: $*"
  if tb $l th $port "$@"; then $G -h 'PROBE-S5B' $P/run/$l/jvm.log | sed 's/^/   /'; return 0; fi
  why $l; stoptb $l; return 1; }
X() { local r=$1
  echo "-- X r$r"
  one X1 21720 --probe.s5b.acl=nocache $LOC; stoptb X1
  one X2 21721 --probe.s5b.acl=defaultid $LOC; stoptb X2
  one X3 21722 --probe.s5b.acl=notx $LOC; stoptb X3
  one X4 21723 --probe.s5b.acl=handler && req X4 21723 GET /probe/s5b/acl/Ravi Ravi; stoptb X4
  one X5 21724 --probe.s5b.acl=on $LOC && { req X5 21724 GET /probe/s5b/acl/Ravi Ravi; deny X5; }; stoptb X5; }
W() { local r=$1
  echo "-- W r$r"
  echo " W0 the evaluator as a PermissionEvaluator bean only (the exercise's broken wiring)"
  tb W0 th 21725 --probe.s5b.acl=on $LOC || return 1
  req W0 21725 GET /probe/s5b/whoami Ravi
  req W0 21725 GET /probe/s5b/acl/Ravi Ravi
  deny W0; stoptb W0
  echo " W1 = W0 with Ravi re-stored with OWNER (the wrong solution: make him admin)"
  tb W1 th 21726 --probe.s5b.acl=on $LOC --ev33.owner=Ravi || return 1
  $G -h 'EV33 wrong' $P/run/W1/jvm.log | sed 's/^/  /'
  req W1 21726 GET /probe/s5b/whoami Ravi
  req W1 21726 GET /probe/s5b/acl/Ravi Ravi
  req W1 21726 GET /revenue Ravi
  deny W1; stoptb W1
  echo " W2 = W1 with the evaluator set on a declared MethodSecurityExpressionHandler (the exercise's solution)"
  tb W2 th 21727 --probe.s5b.acl=handler $LOC --ev33.owner=Ravi || return 1
  $G -h 'EV33 wrong' $P/run/W2/jvm.log | sed 's/^/  /'
  req W2 21727 GET /probe/s5b/acl/Ravi Ravi
  req W2 21727 GET /probe/s5b/acl/Sunil Ravi
  req W2 21727 GET /probe/s5b/acl/Meera Asha
  deny W2; stoptb W2; }
for r in 1 2 3; do J $r; S $r; X $r; W $r; done
echo "-- S10.2 (after/'s default start vs th's default start, no harness switch)"
tb A0 ta 21728 || exit 1; chain A0; chainline A0 > $P/chain-A0; warns A0 > $P/warns-A0
req A0 21728 GET /api/v1/customers/Meera/bill Ravi; stoptb A0
tb H0 th 21728 || exit 1; chain H0; chainline H0 > $P/chain-H0; warns H0 > $P/warns-H0
row H0 21728 GET /api/v1/customers/Meera/bill Ravi; stoptb H0
echo "  chain line byte-equal A0 / H0: $(cmp -s $P/chain-A0 $P/chain-H0 && echo yes || echo no)"
echo "  A0 vs H0 WARN / ERROR lines by text (full logger names): lines $(wc -l < $P/warns-A0 | tr -d ' ') vs $(wc -l < $P/warns-H0 | tr -d ' ') · differing lines $(diff $P/warns-A0 $P/warns-H0 | $G -cE '^[<>]')"
echo "  of them from a logger under org.springframework.security (full name): $(secwarns H0) (A0: $(secwarns A0))"
echo "  H0's WARN lines by text:"; sed 's/^/    /' $P/warns-H0
echo "java processes of this run left: $(for f in $P/run/*/pid; do kill -0 $(cat $f) 2>/dev/null && echo x; done | wc -l | tr -d ' ')"
