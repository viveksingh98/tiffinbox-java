# c10-unit31/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "After Ravi lists customers, Asha's dashboard shows only Ravi. Fix the @PostFilter method." (13 words, wc -w)
# The learner's CustomerDirectory.java is APPLIED: copied over a fresh copy of after/'s tiffinbox-web source together with the harness route
# harness/ProbeS31.java (GET /probe/s31/visible calls the bean's visibleCustomers()), the web jar built offline (cached by the file's md5, so
# bash and zsh -f judge the same build), started on 127.0.0.1:21709 with a generated config tree, and asked in ONE JVM life, in this order:
# Ravi GET /probe/s31/visible, then Asha GET /probe/s31/visible, then Asha GET /dashboard (HTTP Basic from 600 header files).
# PASS only on: Ravi's list = [Ravi], Asha's list = all four, Asha's dashboard "customers":4.
# BEHAVIOUR FIRST: a file that does not build, whose start stops, or whose answers differ, FAILS. Only then is a file that writes @PreFilter
# REFUSED BY NAME, with what this run measured (the answers, or the exception line read off this start's log).
# Depends on: the env EX_H (a scratch folder without spaces) EX_TREE (after/ copied there) EX_M2 (the seed clone) EX_ROUTE (ProbeS31.java)
# set by receipts.sh, /usr/bin/curl, java on JAVA_HOME, mvn, openssl, perl (the 300 s alarm), md5, grep, sed.
f=$1; H=$EX_H; PORT=21709; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
sum=$(md5 -q "$f"); b=$H/ex-build-$sum
if [ ! -f "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ]; then
  rm -rf "$b"; cp -c -R "$EX_TREE" "$b"; rm -rf "$b"/*/target
  cp "$f" "$b/$WEB/CustomerDirectory.java"; cp "$EX_ROUTE" "$b/$WEB/ProbeS31.java"
  (cd "$b" && mvn -o -B -q -Dmaven.repo.local="$EX_M2" -DskipTests -pl tiffinbox-web -am package > "$H/ex-build-$sum.log" 2>&1) || { printf 'FAIL ( the file does not build: %s )' "$(grep -m1 -E 'ERROR.*\.java' "$H/ex-build-$sum.log" | sed 's/.*\///' | cut -c1-120)"; exit 1; }
fi
run=$H/run/EX; rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
(umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
 for u in Asha Ravi; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
   printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat "$run/secrets/tiffinbox/users/$l")" | base64)" > "$run/hdr/$u"; done)
(cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
   -jar "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$PORT > jvm.log 2>&1) &
xp=$!; i=0; up=no; until grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do i=$((i+1)); [ $i -lt 1500 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null && up=yes
why() { grep -oE '[A-Za-z.]+(Exception|Error): [^"]{1,200}' "$run/jvm.log" | grep -v '^org.springframework.beans.factory' | sort -u | head -1; }
if [ $up = no ]; then
  kill -9 $xp 2>/dev/null; w=$(why)
  printf 'FAIL ( the start stopped )'
  if grep -q '@PreFilter' "$f"; then printf ' ; REFUSED BY NAME: @PreFilter - the start stopped with: %s' "$w"; fi
  exit 1
fi
i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
ask() { /usr/bin/curl -q --http1.1 -sS --max-time 30 -w ' %{http_code}' -H 'Accept: application/json, text/plain' -H @"$run/hdr/$1" "http://127.0.0.1:$PORT$2" | tr -d '\n'; }
r1=$(ask Ravi /probe/s31/visible); a1=$(ask Asha /probe/s31/visible); d1=$(ask Asha /dashboard)
kill -TERM $xp 2>/dev/null; i=0; while kill -0 $xp 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { kill -9 $xp 2>/dev/null; break; }; sleep 0.2; done
dn=$(echo "$d1" | sed -n 's/.*"customers":\([0-9]*\).*/\1/p'); rs=$(echo "$r1" | sed 's/.* //'); as=$(echo "$a1" | sed 's/.* //')
rl=$(echo "$r1" | sed -n 's/^visible \(\[[^]]*\]\) [0-9]*$/\1/p'); al=$(echo "$a1" | sed -n 's/^visible \(\[[^]]*\]\) [0-9]*$/\1/p')
seen="Ravi's list ${rl:-none} ($rs) · Asha's list ${al:-none} ($as) · Asha's dashboard customers ${dn:-none}"
if [ "$rl" = "[Ravi]" ] && [ "$al" = "[Meera, Priya, Ravi, Sunil]" ] && [ "$dn" = 4 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
if grep -q '@PreFilter' "$f"; then printf ' ; REFUSED BY NAME: @PreFilter'; [ "$rs" = 500 ] && printf ' - the call failed with: %s' "$(why)"; fi
exit 1
