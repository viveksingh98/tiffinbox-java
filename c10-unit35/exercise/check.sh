# c10-unit35/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "Ravi can set his own price. Make the price the owner's — and keep Ravi changing his own meal type." (20 words, wc -w)
# usage: check.sh DIR — DIR/CustomerPatches.java (the learner's file) and, if present, DIR/TiffinBoxSecurity.java are APPLIED over a fresh
# copy of after/'s source (after/'s rule lines stand unless the learner's TiffinBoxSecurity.java replaces them), the web jar built offline
# (cached by the two files' md5, so bash and zsh -f judge the same build), started on 127.0.0.1:21749 with a generated config tree, and asked
# in ONE JVM life, every write with its own session's CSRF token, in this order:
#   1 Ravi PATCH /api/v1/customers/Ravi {"pricePerMeal":1}   2 Asha reads Ravi's stored price   3 Ravi PATCH his own {"mealType":"VEGAN"}
#   4 Asha reads Ravi's stored meal type   5 Ravi PATCH /api/v1/customers/Meera {"mealsPerDay":2} (a route the fix must not open)
#   6 Asha PATCH Meera's {"pricePerMeal":3} (the owner still sets a price)
# PASS only on: 1 = 403 · 2 = 120 (unchanged) · 3 = 200 · 4 = VEGAN · 5 = 403 · 6 = 200. Everything the card claims is asked: the price
# refused AND the stored value unchanged AND Ravi's own meal type still changes; and two requests the card does not name but a fix must not
# break (Meera's row stays closed to Ravi; the owner keeps the price).
# BEHAVIOUR FIRST: a file that does not build, a start that stops, or any other answer FAILS; only then is the known wrong answer REFUSED BY
# NAME with what this run measured: the PATCH line made owner-only (Ravi's own meal type refused); a fix that opens Meera's row is named too.
# Depends on: the env EX_H (a scratch folder without spaces) EX_TREE (after/, unbuilt, copied there) EX_M2 (the seed clone), set by
# receipts.sh; /usr/bin/curl, java on JAVA_HOME, mvn, openssl, perl (the 300 s alarm), md5, grep, sed.
d=$1; H=$EX_H; PORT=21749; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web; f="$d/CustomerPatches.java"; s="$d/TiffinBoxSecurity.java"
[ -f "$s" ] || s="$EX_TREE/$WEB/TiffinBoxSecurity.java"
sum=$(cat "$f" "$s" | md5 -q); b=$H/ex-build-$sum
if [ ! -f "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ]; then
  rm -rf "$b"; cp -c -R "$EX_TREE" "$b"; find "$b" -maxdepth 2 -type d -name target -exec rm -rf {} +
  cp "$f" "$b/$WEB/CustomerPatches.java"; cp "$s" "$b/$WEB/TiffinBoxSecurity.java"
  (cd "$b" && mvn -o -B -q -Dmaven.repo.local="$EX_M2" -DskipTests -pl tiffinbox-web -am package > "$H/ex-build-$sum.log" 2>&1) || { printf 'FAIL ( the files do not build: %s )' "$(grep -m1 -E 'ERROR.*\.java' "$H/ex-build-$sum.log" | sed 's/.*\///' | cut -c1-120)"; exit 1; }
fi
run=$H/run/EX; rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
(umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
 for u in Asha Ravi Meera Kiran; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
   printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat "$run/secrets/tiffinbox/users/$l")" | base64)" > "$run/hdr/$u"; done)
(cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
   -jar "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$PORT > jvm.log 2>&1) &
xp=$!; i=0; up=no; until grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do i=$((i+1)); [ $i -lt 1500 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null && up=yes
if [ $up = yes ]; then i=0; up=no; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
  [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ] && up=yes; fi
if [ $up = no ]; then kill -9 $xp 2>/dev/null; printf 'FAIL ( the start stopped )'; exit 1; fi
C() { /usr/bin/curl -q --http1.1 -sS --max-time 30 "$@"; }
# the session's CSRF token: the sign-in page's hidden _csrf, read with the user's cookie jar, straight into a 600 header file (never printed)
tok() { (umask 077; : > "$run/jar-$1"; C -c "$run/jar-$1" -b "$run/jar-$1" -o "$run/login.html" "http://127.0.0.1:$PORT/login"
  printf 'X-CSRF-TOKEN: %s\n' "$(sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$run/login.html" | head -1)" > "$run/hdr/csrf-$1"; rm -f "$run/login.html"); }
patch() { C -X PATCH -o "$run/body" -w '%{http_code}' -H 'Accept: application/json' -H 'Content-Type: application/merge-patch+json' -H @"$run/hdr/$1" \
  -H @"$run/hdr/csrf-$1" -b "$run/jar-$1" -c "$run/jar-$1" --data "$3" "http://127.0.0.1:$PORT/api/v1/customers/$2"; }
field() { C -H 'Accept: application/json' -H @"$run/hdr/Asha" "http://127.0.0.1:$PORT/api/v1/customers/$1" | sed -n "s/.*\"$2\":\"*\([A-Za-z0-9]*\)\"*.*/\1/p"; }
tok Ravi; tok Asha
rp=$(patch Ravi Ravi '{"pricePerMeal":1}'); sp=$(field Ravi pricePerMeal)
rm1=$(patch Ravi Ravi '{"mealType":"VEGAN"}'); sm=$(field Ravi mealType)
ro=$(patch Ravi Meera '{"mealsPerDay":2}'); ap=$(patch Asha Meera '{"pricePerMeal":3}')
kill -TERM $xp 2>/dev/null; i=0; while kill -0 $xp 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { kill -9 $xp 2>/dev/null; break; }; sleep 0.2; done
rm -f "$run"/hdr/csrf-* "$run"/jar-*
seen="Ravi's own price $rp, stored $sp · Ravi's own meal type $rm1, stored $sm · Ravi on Meera's row $ro · Asha sets Meera's price $ap"
if [ "$rp" = 403 ] && [ "$sp" = 120 ] && [ "$rm1" = 200 ] && [ "$sm" = VEGAN ] && [ "$ro" = 403 ] && [ "$ap" = 200 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
code() { grep -v '^ *//' "$s" | grep -v '^ *\*' | grep -v '^ */\*'; }
if [ "$rm1" = 403 ] && code | grep -q 'HttpMethod.PATCH, "/api/v1/customers/{name}").hasAuthority("OWNER")'; then
  printf ' ; REFUSED BY NAME: the PATCH line made owner-only - Ravi'"'"'s own meal type: %s (the card: keep Ravi changing his own meal type)' "$rm1"
elif [ "$ro" != 403 ]; then
  printf ' ; REFUSED BY NAME: the fix opens Meera'"'"'s row to Ravi - Ravi on Meera'"'"'s row: %s' "$ro"
fi
exit 1
