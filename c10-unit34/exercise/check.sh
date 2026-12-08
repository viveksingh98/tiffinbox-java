# c10-unit34/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "The kitchen login works, but Asha gets four oh three on /kitchen. Fix it without touching the /kitchen rule." (19 words, wc -w)
# usage: check.sh DIR — DIR/TiffinBoxSecurity.java (the learner's file) is APPLIED: copied over a fresh copy of after/'s web source (after/
# ships V9's kitchen user Kiran), the web jar built offline (cached by the file's md5, so bash and zsh -f judge the same build), started on
# 127.0.0.1:21739 with a generated config tree, and asked in ONE JVM life, in this order: Kiran GET /kitchen, Asha GET /kitchen, Kiran GET
# /revenue, Ravi GET /kitchen (HTTP Basic from 600 header files).
# PASS only on: Kiran -> /kitchen 200 (the kitchen login works) · Asha -> /kitchen 200 (the owner is back) · Kiran -> /revenue 403 (the kitchen
# login did not become the owner) · Ravi -> /kitchen 403 (a customer stays out) · AND the /kitchen rule untouched: exactly one code line names
# "/kitchen" and it reads .requestMatchers("/kitchen").hasAuthority("KITCHEN"), and the owner line reads
# .requestMatchers("/revenue", "/dashboard").hasAuthority("OWNER") (the card: "without touching the /kitchen rule").
# BEHAVIOUR FIRST: a file that does not build, a start that stops, or other answers FAIL; only then are two known answers REFUSED BY NAME with
# what this run measured: the docs' prefix form withDefaultRolePrefix() (Asha's /kitchen answer), and the /kitchen rule changed - the near
# miss hasAnyAuthority("OWNER", "KITCHEN") passes every request above and is refused by the rule test.
# Depends on: the env EX_H (a scratch folder without spaces) EX_TREE (after/, unbuilt, copied there) EX_M2 (the seed clone), set by
# receipts.sh; /usr/bin/curl, java on JAVA_HOME, mvn, openssl, perl (the 300 s alarm), md5, grep, sed.
d=$1; H=$EX_H; PORT=21739; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web; f="$d/TiffinBoxSecurity.java"
sum=$(cat "$f" | md5 -q); b=$H/ex-build-$sum
if [ ! -f "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ]; then
  rm -rf "$b"; cp -c -R "$EX_TREE" "$b"; find "$b" -maxdepth 2 -type d -name target -exec rm -rf {} +
  cp "$f" "$b/$WEB/TiffinBoxSecurity.java"
  (cd "$b" && mvn -o -B -q -Dmaven.repo.local="$EX_M2" -DskipTests -pl tiffinbox-web -am package > "$H/ex-build-$sum.log" 2>&1) || { printf 'FAIL ( the file does not build: %s )' "$(grep -m1 -E 'ERROR.*\.java' "$H/ex-build-$sum.log" | sed 's/.*\///' | cut -c1-120)"; exit 1; }
fi
run=$H/run/EX; rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
(umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
 for u in Asha Ravi Kiran; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
   printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat "$run/secrets/tiffinbox/users/$l")" | base64)" > "$run/hdr/$u"; done)
(cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
   -jar "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$PORT > jvm.log 2>&1) &
xp=$!; i=0; up=no; until grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do i=$((i+1)); [ $i -lt 1500 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null && up=yes
if [ $up = yes ]; then i=0; up=no; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
  [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ] && up=yes; fi
if [ $up = no ]; then kill -9 $xp 2>/dev/null; printf 'FAIL ( the start stopped )'; exit 1; fi
ask() { /usr/bin/curl -q --http1.1 -sS --max-time 30 -o "$run/body" -w '%{http_code}' -H 'Accept: application/json' -H @"$run/hdr/$1" "http://127.0.0.1:$PORT$2"; }
kk=$(ask Kiran /kitchen); ak=$(ask Asha /kitchen); kr=$(ask Kiran /revenue); rk=$(ask Ravi /kitchen)
kill -TERM $xp 2>/dev/null; i=0; while kill -0 $xp 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { kill -9 $xp 2>/dev/null; break; }; sleep 0.2; done
code() { grep -v '^ *//' "$f" | grep -v '^ *\*' | grep -v '^ */\*'; }
kl=$(code | grep -c '"/kitchen"'); kline=$(code | grep '"/kitchen"' | sed 's/^ *//; s/ *$//')
ol=$(code | grep -c '^ *\.requestMatchers("/revenue", "/dashboard")\.hasAuthority("OWNER")$')
rule=changed; [ "$kl" = 1 ] && [ "$kline" = '.requestMatchers("/kitchen").hasAuthority("KITCHEN")' ] && [ "$ol" = 1 ] && rule=untouched
seen="Kiran /kitchen $kk · Asha /kitchen $ak · Kiran /revenue $kr · Ravi /kitchen $rk · the /kitchen rule $rule"
if [ "$kk" = 200 ] && [ "$ak" = 200 ] && [ "$kr" = 403 ] && [ "$rk" = 403 ] && [ $rule = untouched ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
if grep -q 'withDefaultRolePrefix()' "$f"; then
  printf " ; REFUSED BY NAME: the docs' prefix form withDefaultRolePrefix().role(\"OWNER\").implies(\"KITCHEN\") - Asha's /kitchen: %s" "$ak"
elif [ $rule = changed ]; then
  if code | grep '"/kitchen"' | grep -q 'hasAnyAuthority'; then
    printf ' ; REFUSED BY NAME: the /kitchen rule widened with hasAnyAuthority (the card: without touching the /kitchen rule) - Asha'"'"'s /kitchen: %s' "$ak"
  else printf ' ; REFUSED BY NAME: the /kitchen rule or the owner line changed (the card: without touching the /kitchen rule)'; fi
fi
exit 1
