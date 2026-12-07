#!/bin/bash
# extra31.sh — ev31 BLOCK (2)'s `extra` + (3)'s B WARN text: the S5A probe's FILED extra.sh (_research/s5a-probe-2026-12-06/scripts/extra.sh),
# its rows unchanged, re-taken on unit 30's after (= this unit's before/), one JVM at a time on 127.0.0.1:21700-21706 (the filed script's
# ports re-mapped into unit 31's band; its K ran on 21710, outside it). Trees: A0 = tbe (before/, the anchor this unit changes);
# tw = before/ + harness/tw.diff (the probe's tp); tfinal = tw + harness/tfinal.diff (the probe's own @PreAuthorize on CustomerBills.bill, a
# FINAL class). Added beside the filed rows: B's and G0's WARN / ERROR lines by TEXT with full logger names, diffed against A0's (S10.116,
# RED #604), and the refusal's DEBUG lines read off full.log with full logger names. usage: P=... bash extra31.sh RUN
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib31.sh"
echo "== extra $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
echo "-- A0 the anchor before this unit (before/'s web jar, no profile)"; tb A0 tbe 21700 || exit 1; chainline A0 > $P/run/chain-A0.txt; chain A0
for pth in /revenue/ /REVENUE /revenue/by-customer /Revenue '/revenue;x=1' //revenue /./revenue /revenue%2F /revenue.json; do req A0 21700 GET "$pth" Ravi --path-as-is; done
stoptb A0
echo "-- B tw default (the probe class present, method security OFF)"; tb B tw 21701 || exit 1; chainline B > $P/run/chain-B.txt; chain B
echo "  chain line byte-equal to the anchor's: $(cmp -s $P/run/chain-A0.txt $P/run/chain-B.txt && echo yes || echo NO)"
req B 21701 GET /probe/s5a/a/Meera Ravi; req B 21701 GET /probe/s5a/post/Meera Ravi; req B 21701 GET /probe/s5a/role Ravi
req B 21701 GET /probe/s5a/whoami Asha; req B 21701 GET /probe/s5a/whoami Ravi
stoptb B
echo "  B's WARN / ERROR lines vs A0's, by text (full logger names): lines $(warns B | wc -l | tr -d ' ') vs $(warns A0 | wc -l | tr -d ' ') · differing lines $(diff <(warns A0) <(warns B) | $G -c '^[<>]')"
echo "  B's WARN / ERROR lines (level logger : message, sorted):"; warns B | sed 's/^/    /'
echo "  of B's from a logger under org.springframework.security (full name): $(secwarns B) (A0: $(secwarns A0))"
echo "-- G0 tw method security on: chain line"; tb G0 tw 21702 --probe.s5a.ms=true || exit 1; chainline G0 > $P/run/chain-G0.txt; chain G0
echo "  chain line byte-equal to the anchor's: $(cmp -s $P/run/chain-A0.txt $P/run/chain-G0.txt && echo yes || echo NO)"
stoptb G0
echo "  G0's WARN / ERROR lines vs A0's, by text: differing lines $(diff <(warns A0) <(warns G0) | $G -c '^[<>]') · from org.springframework.security: $(secwarns G0)"
echo "-- E anyRequest first"; tb E tw 21703 --probe.s5a.order=anyfirst && { echo "  E STARTED"; req E 21703 GET /revenue Ravi; stoptb E; }
echo "-- H final class + method security on"; tb H tfinal 21704 --probe.s5a.ms=true && { echo "  H STARTED"; req H 21704 GET /api/v1/customers/Meera/bill Ravi; stoptb H; }
echo "-- H2 final class, method security off"; tb H2 tfinal 21705 && { req H2 21705 GET /api/v1/customers/Meera/bill Ravi; stoptb H2; }
echo "-- K method security on + web.access DEBUG"; tb K tw 21706 --probe.s5a.ms=true --logging.level.org.springframework.security.web.access=DEBUG \
   --logging.level.org.springframework.security.authorization=DEBUG || exit 1
: > $P/run/K/mark; n0=$(wc -l < $P/run/K/full.log)
req K 21706 GET /probe/s5a/a/Meera Ravi
echo "  K's full.log after the refusal (level logger : message, the lines naming access denied / 403 / authorization; sorted unique):"
tail -n +$((n0+1)) $P/run/K/full.log | $G -E 'AccessDenied|Access Denied|AuthorizationDenied|403|ExceptionTranslationFilter|authorization\.' | sed -E 's/@[0-9a-f]{6,}//g' | cut -c1-260 | sort -u | head -8 | sed 's/^/    /'
req K 21706 GET /revenue Ravi
echo " @PreFilter:"; req K 21706 GET '/probe/s5a/names?n=Ravi,Meera,Sunil' Ravi; req K 21706 GET '/probe/s5a/names?n=Ravi,Meera,Sunil' Asha
req K 21706 GET '/probe/s5a/names?n=Ravi,Meera,Sunil&fixed=true' Ravi
echo "  K's log, the fixed-list failure (exception class + message):"; $G -E 'UnsupportedOperationException|IllegalArgument|ImmutableCollections' $P/run/K/jvm.log | sed -E 's/^.*\] *//' | cut -c1-220 | sort -u | head -4 | sed 's/^/    /'
echo " self-invocation (selfCall -> this.billA, Ravi asks Meera) beside the proxied call:"; req K 21706 GET /probe/s5a/self/Meera Ravi; req K 21706 GET /probe/s5a/a/Meera Ravi
echo " @Cacheable + @PreAuthorize on one method, warmed by Asha, then Ravi:"; req K 21706 GET /probe/s5a/cached/Meera Asha; req K 21706 GET /probe/s5a/cached/Meera Asha
req K 21706 GET /probe/s5a/cached/Meera Ravi; req K 21706 GET /probe/s5a/cached/Ravi Ravi
stoptb K
echo "== extra $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
