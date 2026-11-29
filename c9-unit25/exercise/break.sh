#!/bin/sh
# Course 9 unit 25's exercise, the start: sh break.sh TREE (a copy of ../before - never ../before itself). The broken state IS the shipped
# state of unit 24: the contract never names the pause route's Idempotency-Key header, so the generated ApiApi.add1(name, days) has no
# way to send it. This script edits nothing; it checks that TREE is that state and prints what it checked.
[ -n "$1" ] && [ -d "$1/tiffinbox-web" ] || { echo "usage: sh break.sh TREE (a copy of ../before)"; exit 2; }
T=$(cd "$1" && pwd); B=$(cd "$(dirname "$0")/../before" && pwd -P)
[ "$T" != "$B" ] || { echo "break.sh refuses ../before itself: copy it first"; exit 2; }
python3 -I - "$T" <<'PY'
import sys, json, os
t = sys.argv[1]
s = open(os.path.join(t, "tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerPauses.java"), encoding="utf-8").read()
d = json.load(open(os.path.join(t, "tiffinbox-web/src/test/resources/openapi/tiffinbox.json"), encoding="utf-8"))
ps = [p.get("name") for p in d["paths"]["/api/v1/customers/{name}/pauses"]["post"].get("parameters", [])]
print("the pause route's parameters in the committed contract: %s · a header among them: %s · @Parameter on the route: %s" % (", ".join(ps), "yes" if any(p not in ("name", "days") for p in ps) else "no", "yes" if "@Parameter(" in s else "no"))
sys.exit(0 if ps == ["name", "days"] and "@Parameter(" not in s else 1)
PY
