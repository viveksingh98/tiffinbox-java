#!/bin/bash
# core31.sh — ev31 BLOCK (2) + (3)'s wrong solution + S10.2, one JVM at a time on 127.0.0.1:21700-21706. usage: P=... bash core31.sh RUN
#   tw  = before/ + harness/tw.diff (the S5A probe's filed harness tree, as units 29 / 30 filed it; never shipped; method security only
#         with probe.s5a.ms=true). GG = tw, probe.s5a.ms=true: EVERY G / G2 row in ONE JVM life, back to back (⚑S5A-3): first G2 (the
#         probe's control: the method returns a copy), then @PostAuthorize's counter, then G (the probe's plant: the cached list as
#         returned). One thing changed between G2 and G: the returned object. A G row that reads 4 where 1 is expected VOIDS the run.
#   tr  = after/ + harness/ProbeS31.java (one harness route, /probe/s31/visible, over the SHIPPED CustomerDirectory bean):
#     S  = the shipped file (exercise/solution = after/'s CustomerDirectory.java)  — the control
#     Sb = exercise/CustomerDirectory.java (returns customers.findAll() itself)     — the hook's plant on the shipped bean; ONE line changed
#     Sw = exercise/refused/CustomerDirectory.java (Sb with @PreFilter in place of @PostFilter) — the exercise's WRONG solution (S10.35)
#   S10.2: Bx = before/'s web jar, Aa = after/'s web jar, no profile — filters, and the WARN / ERROR lines by text with FULL logger names
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib31.sh"
echo "== core $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
echo "-- GG the probe's G / G2 rows in ONE JVM life: tw, probe.s5a.ms=true"; tb GG tw 21700 --probe.s5a.ms=true || exit 1; chain GG
echo " G2 control first (the method returns a copy):"
req GG 21700 GET /probe/s5a/all-copy Asha; req GG 21700 GET /probe/s5a/all-copy Ravi; req GG 21700 GET /probe/s5a/all-copy Asha; req GG 21700 GET /dashboard Asha
echo " @PostAuthorize (the counter counts the method's runs):"
req GG 21700 GET /probe/s5a/post-calls Ravi; req GG 21700 GET /probe/s5a/post/Meera Ravi; req GG 21700 GET /probe/s5a/post-calls Ravi
req GG 21700 GET /probe/s5a/post/Ravi Ravi; req GG 21700 GET /probe/s5a/post-calls Ravi
echo " G the plant (@PostFilter over the cached list as returned), then Asha:"
req GG 21700 GET /probe/s5a/all Asha; req GG 21700 GET /dashboard Asha; req GG 21700 GET /probe/s5a/all Ravi
g1=$(req GG 21700 GET /probe/s5a/all Asha); echo "$g1"; g2=$(req GG 21700 GET /dashboard Asha); echo "$g2"
echo "  G void check (Asha's rows after Ravi's call must read one customer): $(echo "$g1" | $G -q 'all \[Ravi\]$' && echo "$g2" | $G -q '"customers":1,' && echo 'not void' || echo VOID)"
stoptb GG
for v in S Sb Sw; do case $v in S) f=solution/CustomerDirectory.java; port=21701; what="the shipped file (the control)";;
    Sb) f=CustomerDirectory.java; port=21702; what="returns customers.findAll() itself (the hook's plant)";;
    Sw) f=refused/CustomerDirectory.java; port=21703; what="@PreFilter in place of @PostFilter (the wrong solution)";; esac
  echo "-- $v tr = after/ + ProbeS31.java, CustomerDirectory.java = exercise/$f: $what"
  echo "  the file vs after/'s (lines starting < or >): $(diff "$P/ta/tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerDirectory.java" "$S/../exercise/$f" | $G -E '^[<>]' | sed 's/^\([<>]\) */\1 /' | paste -sd'|' - | sed 's/|/ | /g')"
  tb $v tr-$v $port || { echo "  $v did not start"; continue; }
  req $v $port GET /probe/s31/visible Asha; req $v $port GET /dashboard Asha; req $v $port GET /probe/s31/visible Ravi
  req $v $port GET /probe/s31/visible Asha; req $v $port GET /dashboard Asha
  echo "  $v's log, exception lines (class + message, sorted unique):"; $G -oE '[A-Za-z.]+(Exception|Error): .*' $P/run/$v/jvm.log | sed -E 's/\$\$[A-Za-z0-9$]+//g; s/\] with root cause$//' | cut -c1-240 | sort -u | head -4 | sed 's/^/    /'
  stoptb $v; done
echo "-- S10.2: Bx = before/'s web jar, Aa = after/'s web jar, no profile"
tb Bx tbe 21704 || exit 1; chain Bx; chainline Bx > $P/run/chain-Bx.txt; stoptb Bx
tb Aa ta 21705 || exit 1; chain Aa; chainline Aa > $P/run/chain-Aa.txt; stoptb Aa
echo "  chain line byte-equal before / after: $(cmp -s $P/run/chain-Bx.txt $P/run/chain-Aa.txt && echo yes || echo NO)"
echo "  Bx vs Aa WARN / ERROR lines by text (full logger names): lines $(warns Bx | wc -l | tr -d ' ') vs $(warns Aa | wc -l | tr -d ' ') · differing lines $(diff <(warns Bx) <(warns Aa) | $G -c '^[<>]')"
echo "  Aa's WARN / ERROR lines (level logger : message, sorted):"; warns Aa | sed 's/^/    /'
echo "  of them from a logger under org.springframework.security (full name): $(secwarns Aa) (Bx: $(secwarns Bx))"
echo "== core $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
