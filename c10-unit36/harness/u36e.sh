#!/bin/bash
# u36e.sh — ev36-finish 2026-12-08: the earlier units' rows re-taken ONCE on the NEW anchor (ta = after/), in the form of c10-unit35/harness/core35.sh
# (its C rows, unchanged requests): unit 35's hook row (Ravi PATCHes his own pricePerMeal to 1 with his session's CSRF token -> 403 "only the
# owner sets a price", the stored price read back by Asha) and unit 32's rename (Ravi renames his own row to Ravindra -> 200; Ravindra 200,
# Ravi 404). usage: P=... RUN=rec bash u36e.sh   port 21759
set -u; : "${P:?}"; : "${RUN:?}"
. "$(dirname "$0")/lib36.sh"
echo "u36e $RUN head: $(date '+%F %T') · $(uptime | sed 's/.*load/load/')"
bash "$(dirname "$0")/guard.sh" | tail -1
row() { $CK -H @$P/run/$1/hdr/Asha -H 'Accept: application/json' "http://127.0.0.1:$2/api/v1/customers/$3" | tr -d '\n'; }
has() { /usr/bin/curl -q -s -o /dev/null -w '%{http_code}' -H @$P/run/$1/hdr/Asha -H 'Accept: application/json' "http://127.0.0.1:$2/api/v1/customers/$3"; }
tb E ta 21759 || exit 1
r=$P/run/E; chain E
signin E 21759 Ravi
echo "-- E1 unit 35's hook row on the new anchor: Ravi PATCHes his own price (his session's CSRF token)"
req E 21759 PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"pricePerMeal":1}'
echo "   witness: Ravi's row read by Asha: $(row E 21759 Ravi)"
echo "-- E2 unit 32's rename on the new anchor: Ravi renames his own row"
req E 21759 PATCH /api/v1/customers/Ravi jar:$r/jar-Ravi -H @$r/hdr/csrf-Ravi -H 'Content-Type: application/merge-patch+json' --data '{"name":"Ravindra"}'
echo "   witness: Asha GET /api/v1/customers/Ravindra -> $(has E 21759 Ravindra) · /Ravi -> $(has E 21759 Ravi)"
stoptb E
echo "u36e $RUN tail: $(date '+%F %T') · $(uptime | sed 's/.*load/load/') · java $(pgrep -x java | wc -l | tr -d ' ')"
