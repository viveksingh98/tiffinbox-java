#!/bin/bash
# core35.sh — ev35 BLOCK (2) (3) (4) (5) + the earlier units' rows + S10.2, one JVM at a time on 127.0.0.1:21740-21749.
# BLUE S5B's filed scripts/u35b.sh (R1-R7) re-taken on unit 34's after with this unit's lib35.sh (= unit 34's lib34.sh, band 21740-21749):
# the row functions are BLUE's, unchanged except that the kitchen login Kiran and the earlier units' rows are added (marked) and every
# R2 status line is also counted. usage: P=... bash core35.sh RUN   (trees under $P: tbe = before/, ta = after/, hS hC hO hN = harness/mk35.py)
#   Bx = before/'s web jar, Aa = after/'s web jar - the default run, no request: S10.2 (filters, chain line, WARN / ERROR lines by text)
#   S = hS (unit 34's after + unit 32's statement counter) · C = hC (after/ + the counter) · O = hO (C, the PATCH line owner-only) · N = hN
#   (C, the key's fingerprint without the signed-in name). Every write carries its own session's CSRF token (S5B.a); a write's witness is the
#   row read back by Asha, a new customer's GET status, or the counter's statements for the request (S5B.b).
set -u; : "${P:?}"; RUN=${1:?run}; S=$(cd "$(dirname "$0")" && pwd)
. "$S/lib35.sh"
echo "== core $RUN $(date '+%F %T %Z') · $(uptime | sed 's/.*load/load/')"
bash "$S/guard.sh" | tail -1
echo "-- RUN $RUN"
row() { $CK -H @$P/run/$1/hdr/Asha -H 'Accept: application/json' "http://127.0.0.1:$2/api/v1/customers/$3" | tr -d '\n'; }
has() { /usr/bin/curl -q -s -o /dev/null -w '%{http_code}' -H @$P/run/$1/hdr/Asha -H 'Accept: application/json' "http://127.0.0.1:$2/api/v1/customers/$3"; }
mask() { sed -E 's#/api/v1/billing-runs/[0-9a-f-]{36}#/api/v1/billing-runs/<id>#g; s#"id":"[0-9a-f-]{36}"#"id":"<id>"#g' | cut -c1-240; }
# runbody: the async run's state / bills in a 202 differ by timing (BLUE normalised it the same way) -> the body is not printed for a 202
runbody() { sed -E '/ -> 202 /s/ · \{.*$/ · <the body: the run as started; its witness = the 202 and the run id in Location>/'; }
reads() { local l=$1 p=$2
  echo " R1 reads (Basic sign-in):"
  req $l $p GET /api/v1/customers/Meera Ravi
  req $l $p GET /api/v1/customers/Ravi Ravi
  req $l $p GET /api/v1/customers/Meera Asha
  req $l $p GET /customers Ravi
  req $l $p GET /api/v1/customers Ravi; }
eight() { local l=$1 p=$2 r=$P/run/$1 o=$P/run/$1/r2
  echo " R2 Course 9 unit 26's writing handlers, each as Ravi with his session's CSRF token (POST /shutdown last, R7):"
  { req $l $p POST /customers jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/json' --data '{"name":"Zed","mealsPerDay":1,"pricePerMeal":50,"mealType":"VEG"}'; last $l $p
  echo "   witness: Asha GET /api/v1/customers/Zed -> $(has $l $p Zed)"
  req $l $p POST /customers jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/x-www-form-urlencoded' --data 'name=Zef&mealsPerDay=1&pricePerMeal=50&mealType=VEG'; last $l $p
  echo "   witness: Asha GET /api/v1/customers/Zef -> $(has $l $p Zef)"
  printf 'Zeg,1,50,VEG\n' > $r/import.csv
  req $l $p POST /customers/import jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -F "file=@$r/import.csv;type=text/csv"; last $l $p
  echo "   witness: Asha GET /api/v1/customers/Zeg -> $(has $l $p Zeg)"
  req $l $p PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"pricePerMeal":1}'; last $l $p
  echo "   witness: Ravi's row read by Asha: $(row $l $p Ravi)"
  req $l $p PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/json-patch+json' --data '[{"op":"replace","path":"/pricePerMeal","value":2}]'; last $l $p
  echo "   witness: Ravi's row read by Asha: $(row $l $p Ravi)"
  req $l $p POST '/api/v1/customers/Meera/pauses?days=2' jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Idempotency-Key: "b-k9"'; last $l $p
  req $l $p POST /api/v1/billing-runs jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi | runbody | mask   # no counter line: the run's statements are asynchronous
  req $l $p POST /shutdown jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi; } > $o
  cat $o
  echo "   R2 COUNT (ev35, by command over the eight status lines above): ran (a 2xx or the form's 302) $($G -E '^(POST|PATCH) ' $o | $G -cE ' -> (20[0-9]|302) ') of $($G -cE '^(POST|PATCH) ' $o) · refused 403 $($G -E '^(POST|PATCH) ' $o | $G -c ' -> 403 ')"; }
patches() { local l=$1 p=$2 r=$P/run/$1
  echo " R3 the PATCH decision (with CSRF tokens):"
  req $l $p PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"mealType":"VEGAN"}'
  echo "   witness: Ravi's row read by Asha: $(row $l $p Ravi)"
  req $l $p PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"pricePerMeal":1}'
  echo "   witness: Ravi's row read by Asha: $(row $l $p Ravi)"
  echo "  unit 06's shape (a customer changes a row that is not his):"
  req $l $p PATCH /api/v1/customers/Meera jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"mealsPerDay":2}'
  echo "   witness: Meera's row read by Asha: $(row $l $p Meera)"
  req $l $p PATCH /api/v1/customers/Meera jar:$r/jar-Meera -H @$r/hdr/csrf-Meera -H 'Content-Type: application/merge-patch+json' --data '{"mealsPerDay":2}'
  echo "   witness: Meera's row read by Asha: $(row $l $p Meera)"
  req $l $p PATCH /api/v1/customers/Meera jar:$r/jar-Asha -H @$r/hdr/csrf-Asha -H 'Content-Type: application/merge-patch+json' --data '{"pricePerMeal":3}'
  echo "   witness: Meera's row read by Asha: $(row $l $p Meera)"; }
runs() { local l=$1 p=$2 r=$P/run/$1 i
  echo " R4 who may read a billing run:"
  req $l $p POST /api/v1/billing-runs jar:$r/jar-Asha -H @$r/hdr/csrf-Asha | runbody | mask
  RID=$($G -i '^location:' $P/run/req.h | tr -d '\r' | sed -E 's#.*/api/v1/billing-runs/##')
  for i in $(seq 1 100); do $CK -H @$r/hdr/Asha "http://127.0.0.1:$p/api/v1/billing-runs/$RID" | $G -q SUCCEEDED && break; sleep 0.1; done
  req $l $p GET /api/v1/billing-runs/$RID Ravi | mask
  req $l $p GET /api/v1/billing-runs/$RID Asha | mask; }
keys() { local l=$1 p=$2 r=$P/run/$1
  echo " R5 pauses and the key (POST /api/v1/customers/Meera/pauses?days=2, key \"b-k1\" unless named):"
  req $l $p POST '/api/v1/customers/Meera/pauses?days=2' jar:$r/jar-Meera -H @$r/hdr/csrf-Meera -H 'Idempotency-Key: "b-k1"'; last $l $p
  PID=$($G -i '^location:' $P/run/req.h | tr -d '\r' | sed -E 's#.*/pauses/##')
  echo "  Ravi, Meera's key:"
  req $l $p POST '/api/v1/customers/Meera/pauses?days=2' jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Idempotency-Key: "b-k1"'; last $l $p
  echo "  Ravi, his own key \"b-k2\":"
  req $l $p POST '/api/v1/customers/Meera/pauses?days=2' jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Idempotency-Key: "b-k2"'; last $l $p
  echo "  Asha (the owner, allowed on Meera's pauses), Meera's key:"
  req $l $p POST '/api/v1/customers/Meera/pauses?days=2' jar:$r/jar-Asha -H @$r/hdr/csrf-Asha -H 'Idempotency-Key: "b-k1"'; last $l $p
  echo "  Meera repeats her own request with her key:"
  req $l $p POST '/api/v1/customers/Meera/pauses?days=2' jar:$r/jar-Meera -H @$r/hdr/csrf-Meera -H 'Idempotency-Key: "b-k1"'; last $l $p
  echo "  the pause read by its id (Basic):"
  req $l $p GET /api/v1/customers/Meera/pauses/$PID Ravi
  req $l $p GET /api/v1/customers/Meera/pauses/$PID Meera; }
kiran() { local l=$1 p=$2 r=$P/run/$1
  echo " K35 (ev35 BLOCK (4), added): the kitchen login Kiran (KITCHEN; neither OWNER nor a customer's name) - Asha's reach beside each:"
  for x in /api/v1/customers/Meera /customers /api/v1/billing-runs/$RID /api/v1/customers/Meera/pauses/$PID; do req $l $p GET $x Kiran | mask; req $l $p GET $x Asha | mask; done
  req $l $p POST '/api/v1/customers/Meera/pauses?days=1' jar:$r/jar-Kiran -H @$r/hdr/csrf-Kiran -H 'Idempotency-Key: "b-k7"'; last $l $p
  echo " L35 (ev35 BLOCK (5), added): the list route GET /api/v1/customers - Ravi, Kiran, Asha (names in the body only):"
  for u in Ravi Kiran Asha; do echo "GET /api/v1/customers as $u -> $(st $l $p GET /api/v1/customers $u) · names in the body: $($CK -H @$r/hdr/$u -H 'Accept: application/json' "http://127.0.0.1:$p/api/v1/customers" | $G -oE '"name":"[^"]*"' | sed 's/"name"://' | tr -d '"' | sort | paste -sd' ' -)"; done
  echo " E35 (added) unit 34's /kitchen rows on this tree: $(st $l $p GET /kitchen Kiran) Kiran · $(st $l $p GET /kitchen Asha) Asha · $(st $l $p GET /kitchen Ravi) Ravi"; }
tail6() { local l=$1 p=$2 r=$P/run/$1
  echo " R6 unit 32's rename (Ravi renames his own row):"
  req $l $p PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"name":"Ravindra"}'
  echo "   witness: Asha GET /api/v1/customers/Ravindra -> $(has $l $p Ravindra) · /Ravi -> $(has $l $p Ravi)"
  echo " Y1 (labelled CsrfFilter's, never counted as a fix): Ravi's PATCH of his own price WITHOUT the session's token:"
  req $l $p PATCH /api/v1/customers/Ravindra jar:$r/jar-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"pricePerMeal":5}'
  echo "   witness: Ravindra's row read by Asha: $(row $l $p Ravindra)"; }
sessions() { signin $1 $2 Ravi; signin $1 $2 Meera; signin $1 $2 Asha; signin $1 $2 Kiran; }
full() { local l=$1 tree=$2 port=$3
  echo "-- $l ($tree)"
  tb $l $tree $port || exit 1
  reads $l $port; sessions $l $port; eight $l $port; patches $l $port; runs $l $port; keys $l $port; kiran $l $port; tail6 $l $port
  rm -f $P/run/$l/hdr/csrf-* $P/run/$l/jar-*; stoptb $l; }
echo "-- Bx before/'s web jar (unit 34's after), Aa after/'s web jar: the default run, S10.2 only"
tb Bx tbe 21744 || exit 1; chain Bx; chainline Bx > $P/run/chain-Bx.txt; stoptb Bx
tb Aa ta 21745 || exit 1; chain Aa; chainline Aa > $P/run/chain-Aa.txt; stoptb Aa
echo "  chain line byte-equal before / after: $(cmp -s $P/run/chain-Bx.txt $P/run/chain-Aa.txt && echo yes || echo NO)"
echo "  Bx vs Aa WARN / ERROR lines by text (full logger names): lines $(warns Bx | wc -l | tr -d ' ') vs $(warns Aa | wc -l | tr -d ' ') · differing lines $(diff <(warns Bx) <(warns Aa) | $G -c '^[<>]')"
echo "  Aa's WARN / ERROR lines (level logger : message, sorted):"; warns Aa | sed 's/^/    /'
echo "  of them from a logger under org.springframework.security (full name): $(secwarns Aa) (Bx: $(secwarns Bx))"
full S hS 21740
full C hC 21741
echo "-- O (hO): C with the PATCH line owner-only (the exercise's wrong solution) - R3 + R6 only"
tb O hO 21742 || exit 1; sessions O 21742; patches O 21742
r=$P/run/O; req O 21742 PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"name":"Ravindra"}'
echo "   witness: Asha GET /api/v1/customers/Ravindra -> $(has O 21742 Ravindra) · /Ravi -> $(has O 21742 Ravi)"
rm -f $r/hdr/csrf-* $r/jar-*; stoptb O
echo "-- N (hN): C without the signed-in name in the key's fingerprint - R5 only"
tb N hN 21743 || exit 1; sessions N 21743; keys N 21743; rm -f $P/run/N/hdr/csrf-* $P/run/N/jar-*; stoptb N
echo "== core $RUN end $(date +%T) · $(uptime | sed 's/.*load/load/') · java processes: $(pgrep -x java | wc -l | tr -d ' ')"
