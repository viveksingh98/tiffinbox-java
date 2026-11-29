#!/bin/sh
# Course 9 unit 25's exercise, the check: sh check.sh TREE. Builds the whole tree offline (mvn -o -DskipTests clean package: the web jar
# and the client generated from the committed contract), starts the web jar on $PORT (default 21148; H2 in memory, its own folder and
# token) and asks the harness's caller (../harness/Gen25.java, the JDK's source launcher on the client module's own test class path) to
# make ONE pause call through the generated ApiApi.add1 - with one QUOTED key when the method takes one. (1) must answer 201 with a
# Location; (2) the served document must be the committed file (the recipe below); (3) the contract must name the header on the pause
# route only, as required. MAVEN_REPO = the offline repository. It checks the contract and the call, not the drift guard: no test runs.
[ -n "$1" ] && [ -d "$1/tiffinbox-web" ] || { echo "usage: sh check.sh TREE"; exit 2; }
T=$(cd "$1" && pwd); X=$(cd "$(dirname "$0")" && pwd); P=${PORT:-21148}; R=${MAVEN_REPO:-$HOME/.m2/repository}
W="$X/check.run"; rm -rf "$W"; mkdir -p "$W/secrets/tiffinbox"; L="$X/check.build.log"; : > "$L"; fail=0
J="-Duser.language=en -Duser.country=US"
(cd "$T" && mvn -o -B -Dmaven.repo.local="$R" -DskipTests clean package) >> "$L" 2>&1 || { echo "FAIL the tree does not build"; rm -rf "$W" "$L"; exit 1; }
(cd "$T" && mvn -o -B -Dmaven.repo.local="$R" dependency:build-classpath -pl tiffinbox-client -am -Dmdep.includeScope=test -Dmdep.outputFile="$W/cp.txt") >> "$L" 2>&1 || { echo "FAIL the client's class path"; rm -rf "$W" "$L"; exit 1; }
(umask 077 && openssl rand -hex 16 > "$W/secrets/tiffinbox/shutdown-token")
(cd "$W" && exec java $J -jar "$T/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$P > jvm.log 2>&1) & jp=$!
i=0; until grep -q 'Started TiffinBox' "$W/jvm.log" 2> /dev/null; do kill -0 $jp 2> /dev/null || break; i=$((i + 1)); [ $i -lt 600 ] || break; sleep 0.1; done
CP="$(cat "$W/cp.txt"):$T/tiffinbox-client/target/classes"
o=$(java $J -Dgen.keyform=${KEYFORM:-quoted} -cp "$CP" "$X/../harness/Gen25.java" "http://127.0.0.1:$P" exercise 2>&1 | grep '^GEN exercise ' | sed 's/^GEN exercise //')
echo "(1) $o"
case "$o" in *" -> 201 · "*) ;; *" -> BadRequest status 400 "*"idempotency-key-missing"*) echo "FAIL (1) the contract does not name the header"; fail=1 ;; *) echo "FAIL (1) the pause call did not answer 201"; fail=1 ;; esac
curl --noproxy '*' -s -o "$W/served.json" "http://127.0.0.1:$P/v3/api-docs"
if kill -0 $jp 2> /dev/null; then printf 'X-Shutdown-Token: %s\n' "$(head -1 "$W/secrets/tiffinbox/shutdown-token")" | curl --noproxy '*' -s -o /dev/null --max-time 5 -H @- -X POST "http://127.0.0.1:$P/shutdown"; fi
i=0; while kill -0 $jp 2> /dev/null; do i=$((i + 1)); [ $i = 100 ] && kill $jp 2> /dev/null; [ $i -lt 300 ] || break; sleep 0.05; done; wait $jp 2> /dev/null
python3 -I - "$W/served.json" "$T/tiffinbox-web/src/test/resources/openapi/tiffinbox.json" <<'PY' || fail=1
import sys, json, io
# the recipe: the served document, servers removed, json.dump(indent=2, ensure_ascii=False) and a final newline
s = json.load(open(sys.argv[1], encoding="utf-8")); s.pop("servers", None)
w = io.StringIO(); json.dump(s, w, indent=2, ensure_ascii=False); w.write("\n")
c = open(sys.argv[2], encoding="utf-8").read(); bad = 0
print("(2) the served document = the committed file (the recipe): %s" % ("yes" if w.getvalue() == c else "NO"))
if w.getvalue() != c: print("FAIL (2) the committed contract is not the one the tree serves - regenerate it from the served document"); bad = 1
hs = [(q["name"], q.get("required")) for q in s["paths"]["/api/v1/customers/{name}/pauses"]["post"].get("parameters", []) if q.get("in") == "header"]
ik = [m.upper() + " " + p for p, v in s["paths"].items() for m, o in v.items() for q in o.get("parameters", []) if q.get("name") == "Idempotency-Key"]
print("(3) the pause route's header parameters: %s · operations naming Idempotency-Key: %d" % (", ".join("%s required=%s" % x for x in hs) or "none", len(ik)))
if hs != [("Idempotency-Key", True)] or len(ik) != 1: print("FAIL (3) the contract must name Idempotency-Key, required, on the pause route only"); bad = 1
sys.exit(bad)
PY
rm -rf "$W" "$L"
[ $fail = 0 ] && { echo "PASS"; exit 0; }
exit 1
