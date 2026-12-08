# c10-unit32/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "Ravi can download Meera's bill. Make /api/v1/customers/{name}/bill refuse him and still serve Asha." (13 words, wc -w)
# usage: check.sh DIR — every *.java file directly in DIR (TiffinBoxSecurity.java, CustomerBills.java, or both) is APPLIED: copied over a
# fresh copy of before/'s tiffinbox-web source (= unit 31's after: no ownership rule), the web jar built offline (cached by the files' md5,
# so bash and zsh -f judge the same build), started on 127.0.0.1:21719 with a generated config tree, and asked in ONE JVM life, in this
# order: Ravi GET Meera's bill, Asha GET Meera's bill, Ravi GET his own bill (HTTP Basic from 600 header files).
# PASS only on: Ravi -> Meera 403 · Asha -> Meera 200 with the bill's first line · Ravi -> Ravi 200 with the bill's first line.
# BEHAVIOUR FIRST: files that do not build, a start that stops, or other answers FAIL. Only then is a CustomerBills.java that scopes its
# query by the signed-in user (join app_user) with no OWNER branch REFUSED BY NAME, with what this run measured (Asha's answer).
# Depends on: the env EX_H (a scratch folder without spaces) EX_TREE (before/ copied there) EX_M2 (the seed clone), set by receipts.sh;
# /usr/bin/curl, java on JAVA_HOME, mvn, openssl, perl (the 300 s alarm), md5, grep, sed.
d=$1; H=$EX_H; PORT=21719; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
FIRST='day,customer,meals,price per meal,amount'
sum=$(cat "$d"/*.java | md5 -q); b=$H/ex-build-$sum
if [ ! -f "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ]; then
  rm -rf "$b"; cp -c -R "$EX_TREE" "$b"; rm -rf "$b"/*/target
  for f in "$d"/*.java; do cp "$f" "$b/$WEB/"; done
  (cd "$b" && mvn -o -B -q -Dmaven.repo.local="$EX_M2" -DskipTests -pl tiffinbox-web -am package > "$H/ex-build-$sum.log" 2>&1) || { printf 'FAIL ( the files do not build: %s )' "$(grep -m1 -E 'ERROR.*\.java' "$H/ex-build-$sum.log" | sed 's/.*\///' | cut -c1-120)"; exit 1; }
fi
run=$H/run/EX; rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
(umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
 for u in Asha Ravi; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
   printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat "$run/secrets/tiffinbox/users/$l")" | base64)" > "$run/hdr/$u"; done)
(cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
   -jar "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$PORT > jvm.log 2>&1) &
xp=$!; i=0; up=no; until grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do i=$((i+1)); [ $i -lt 1500 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null && up=yes
if [ $up = no ]; then kill -9 $xp 2>/dev/null; printf 'FAIL ( the start stopped )'; exit 1; fi
i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
ask() { /usr/bin/curl -q --http1.1 -sS --max-time 30 -o "$run/body" -w '%{http_code}' -H 'Accept: application/json, text/csv' -H @"$run/hdr/$1" "http://127.0.0.1:$PORT/api/v1/customers/$2/bill"; }
line() { head -1 "$run/body" | tr -d '\r'; }
rm_=$(ask Ravi Meera); am=$(ask Asha Meera); aml=$(line); adetail=$(sed -n 's/.*"detail":"\([^"]*\)".*/\1/p' "$run/body"); rr=$(ask Ravi Ravi); rrl=$(line)
kill -TERM $xp 2>/dev/null; i=0; while kill -0 $xp 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { kill -9 $xp 2>/dev/null; break; }; sleep 0.2; done
ok() { [ "$1" = "$FIRST" ] && echo 'first line ok' || echo "${2:-other body}"; }
seen="Ravi -> Meera $rm_ · Asha -> Meera $am, $(ok "$aml" "$adetail") · Ravi -> Ravi $rr, $(ok "$rrl")"
if [ "$rm_" = 403 ] && [ "$am" = 200 ] && [ "$aml" = "$FIRST" ] && [ "$rr" = 200 ] && [ "$rrl" = "$FIRST" ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
if [ -f "$d/CustomerBills.java" ] && grep -q 'join app_user' "$d/CustomerBills.java" && ! grep -q 'OWNER' "$d/CustomerBills.java"; then
  printf " ; REFUSED BY NAME: way 3's scoped query without an owner branch - Asha's answer: %s %s" "$am" "${adetail:-}"; fi
exit 1
