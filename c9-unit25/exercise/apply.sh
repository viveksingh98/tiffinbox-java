#!/bin/sh
# Course 9 unit 25's exercise, the solution applied: sh apply.sh TREE. Adds SOLUTION.md's one annotation (and its two imports) to the
# pause route in CustomerPauses.java, builds the web jar offline, starts it on $PORT (default 21148) and regenerates the committed
# contract from the document it serves (the recipe: servers removed, json.dump(indent=2, ensure_ascii=False), a final newline). The
# refused variants (HOW=noregen|handspec|othername|optional) are the receipts' - each must FAIL the check.
[ -n "$1" ] && [ -d "$1/tiffinbox-web" ] || { echo "usage: sh apply.sh TREE"; exit 2; }
T=$(cd "$1" && pwd); X=$(cd "$(dirname "$0")" && pwd); P=${PORT:-21148}; R=${MAVEN_REPO:-$HOME/.m2/repository}; H=${HOW:-solved}
SPECF="$T/tiffinbox-web/src/test/resources/openapi/tiffinbox.json"
python3 -I - "$T/tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerPauses.java" "$X/SOLUTION.md" "$H" "$SPECF" <<'PY' || exit 1
import sys, re, json
p, sol, how, spec = sys.argv[1:5]
s = open(p, encoding="utf-8").read()
blk = re.search(r"```java\n(.*?)```", open(sol, encoding="utf-8").read(), re.S).group(1)
imports = [l for l in blk.splitlines() if l.startswith("import ")]
ann = [l for l in blk.splitlines() if l.strip().startswith("@Parameter(")][0]
if how == "handspec":
    d = json.load(open(spec, encoding="utf-8"))
    d["paths"]["/api/v1/customers/{name}/pauses"]["post"]["parameters"].append({"name": "Idempotency-Key", "in": "header", "required": True, "schema": {"type": "string"}})
    w = open(spec, "w", encoding="utf-8"); json.dump(d, w, indent=2, ensure_ascii=False); w.write("\n"); w.close()
    print("apply (%s): the committed contract edited by hand, no annotation" % how); sys.exit(0)
if how == "othername": ann = ann.replace("name = IdempotencyKeyFilter.HEADER", 'name = "Idempotency-Token"')
if how == "optional": ann = ann.replace("required = true", "required = false")
anchor = '    @PostMapping("/api/v1/customers/{name}/pauses")\n'
if s.count(anchor) != 1: print("apply: the pause route's mapping is not there once"); sys.exit(1)
s = s.replace(anchor, ann.rstrip() + "\n" + anchor)
s = s.replace("import com.tiffinbox.PauseEntity;\n", "import com.tiffinbox.PauseEntity;\n" + "".join(l + "\n" for l in imports), 1)
open(p, "w", encoding="utf-8").write(s)
print("apply (%s): the annotation on CustomerPauses.add, %d imports" % (how, len(imports)))
PY
[ "$H" = handspec ] || [ "$H" = noregen ] && exit 0
W="$X/apply.run"; rm -rf "$W"; mkdir -p "$W/secrets/tiffinbox"
(cd "$T" && mvn -o -B -Dmaven.repo.local="$R" -DskipTests clean package -pl tiffinbox-web -am) > "$W/build.log" 2>&1 || { echo "apply: the tree does not build"; rm -rf "$W"; exit 1; }
(umask 077 && openssl rand -hex 16 > "$W/secrets/tiffinbox/shutdown-token")
(cd "$W" && exec java -Duser.language=en -Duser.country=US -jar "$T/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$P > jvm.log 2>&1) & jp=$!
i=0; until grep -q 'Started TiffinBox' "$W/jvm.log" 2> /dev/null; do kill -0 $jp 2> /dev/null || break; i=$((i + 1)); [ $i -lt 600 ] || break; sleep 0.1; done
curl --noproxy '*' -s -o "$W/served.json" "http://127.0.0.1:$P/v3/api-docs"
if kill -0 $jp 2> /dev/null; then printf 'X-Shutdown-Token: %s\n' "$(head -1 "$W/secrets/tiffinbox/shutdown-token")" | curl --noproxy '*' -s -o /dev/null --max-time 5 -H @- -X POST "http://127.0.0.1:$P/shutdown"; fi
i=0; while kill -0 $jp 2> /dev/null; do i=$((i + 1)); [ $i = 100 ] && kill $jp 2> /dev/null; [ $i -lt 300 ] || break; sleep 0.05; done; wait $jp 2> /dev/null
python3 -I - "$W/served.json" "$SPECF" <<'PY' || { rm -rf "$W"; exit 1; }
import sys, json
# the recipe: the served document, servers removed, json.dump(indent=2, ensure_ascii=False) and a final newline
s = json.load(open(sys.argv[1], encoding="utf-8")); s.pop("servers", None)
w = open(sys.argv[2], "w", encoding="utf-8"); json.dump(s, w, indent=2, ensure_ascii=False); w.write("\n"); w.close()
print("apply: the committed contract regenerated from the served document")
PY
rm -rf "$W"
