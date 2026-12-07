# c10-unit30/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# "The owner line says hasRole("OWNER") and Asha gets 403. Make it let her in, Ravi still out." (the card, 17 words)
# The learner's TiffinBoxSecurity.java is APPLIED: copied over a fresh copy of after/'s tiffinbox-web source, the web jar built offline
# (cached by the file's md5, so bash and zsh -f judge the same build), started on 127.0.0.1:21699 with a generated config tree, and asked:
# Asha GET /revenue and Ravi GET /revenue (HTTP Basic from 600 header files). PASS only on Asha 200 AND Ravi 403.
# BEHAVIOUR FIRST: a file whose start stops, or whose answers differ, FAILS. Only then is a file that writes hasRole("ROLE_OWNER") REFUSED
# BY NAME, with the start's own refusal (the exception line read off this start's log, Spring Security's words).
# Depends on: the env EX_H (a scratch folder without spaces) EX_TREE (after/ copied there) EX_M2 (the seed clone) set by receipts.sh,
# /usr/bin/curl, java on JAVA_HOME, mvn, openssl, perl (the 300 s alarm), md5, grep, sed.
f=$1; H=$EX_H; PORT=21699
sum=$(md5 -q "$f"); b=$H/ex-build-$sum
if [ ! -f "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ]; then
  rm -rf "$b"; cp -c -R "$EX_TREE" "$b"; rm -rf "$b"/*/target
  cp "$f" "$b/tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java"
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
if [ $up = no ]; then
  kill -9 $xp 2>/dev/null; why=$(grep -oE '[A-Za-z.]+(Exception|Error): [^"]{1,200}' "$run/jvm.log" | grep -v '^org.springframework.beans.factory' | sort -u | head -1)
  printf 'FAIL ( the start stopped )'
  if grep -q 'hasRole("ROLE_OWNER")' "$f"; then printf ' ; REFUSED BY NAME: hasRole("ROLE_OWNER") - the start stopped with: %s' "$why"; fi
  exit 1
fi
# readiness after the Started line (unit 08's hazard: the users' hashes are written at start; a request before readiness can read 401)
i=0; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
ask() { /usr/bin/curl -q --http1.1 -sS --max-time 30 -o /dev/null -w '%{http_code}' -H 'Accept: application/json' -H @"$run/hdr/$1" "http://127.0.0.1:$PORT$2"; }
a1=$(ask Asha /revenue); r1=$(ask Ravi /revenue)
kill -TERM $xp 2>/dev/null; i=0; while kill -0 $xp 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { kill -9 $xp 2>/dev/null; break; }; sleep 0.2; done
if [ "$a1 $r1" = "200 403" ]; then printf 'PASS ( Asha /revenue %s · Ravi /revenue %s )' $a1 $r1; exit 0; fi
printf 'FAIL ( Asha /revenue %s · Ravi /revenue %s )' $a1 $r1
if grep -q 'hasRole("ROLE_OWNER")' "$f"; then printf ' ; REFUSED BY NAME: hasRole("ROLE_OWNER")'; fi
exit 1
