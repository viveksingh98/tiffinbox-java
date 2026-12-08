# c10-unit33/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "Ravi is refused his own record on the ACL route: four oh three. Wire the list so his own entry counts." (20 words, wc -w)
# usage: check.sh DIR — DIR/Ev33Wiring.java (the learner's file) is APPLIED: copied into a fresh copy of the harness tree's web source
# (harness/mk33.py over after/: the ACL module's beans in ProbeS5B.Acl, the labelled route /probe/s5b/acl/{name}), the web jar built
# offline (cached by the file's md5, so bash and zsh -f judge the same build), started on 127.0.0.1:21729 with --probe.s5b.acl=on (the
# evaluator registered as a PermissionEvaluator bean only — the broken start) and the four ACL tables, a generated config tree, and asked in
# ONE JVM life, in this order: Ravi GET his own record, Ravi GET Sunil's record, Meera GET her own record (HTTP Basic from 600 header files).
# PASS only on: Ravi -> Ravi 200 'acl-bill Ravi' · Ravi -> Sunil 403 (the list still decides: no entry, no access) · Meera -> Meera 200
# 'acl-bill Meera' (every customer's own entry counts, not Ravi's alone).
# BEHAVIOUR FIRST: a file that does not build, a start that stops, or other answers FAIL. Only then is a file that re-stores Ravi with the
# OWNER authority ("make him admin") REFUSED BY NAME, with what this run measured (Ravi's answer for his own record).
# Depends on: the env EX_H (a scratch folder without spaces) EX_TREE (the harness tree, unbuilt, copied there) EX_M2 (the seed clone), set
# by receipts.sh; /usr/bin/curl, java on JAVA_HOME, mvn, openssl, perl (the 300 s alarm), md5, grep, sed.
d=$1; H=$EX_H; PORT=21729; WEB=tiffinbox-web/src/main/java/com/tiffinbox/web
sum=$(cat "$d/Ev33Wiring.java" | md5 -q); b=$H/ex-build-$sum
if [ ! -f "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" ]; then
  rm -rf "$b"; cp -c -R "$EX_TREE" "$b"; rm -rf "$b"/*/target
  cp "$d/Ev33Wiring.java" "$b/$WEB/"
  (cd "$b" && mvn -o -B -q -Dmaven.repo.local="$EX_M2" -DskipTests -pl tiffinbox-web -am package > "$H/ex-build-$sum.log" 2>&1) || { printf 'FAIL ( the file does not build: %s )' "$(grep -m1 -E 'ERROR.*\.java' "$H/ex-build-$sum.log" | sed 's/.*\///' | cut -c1-120)"; exit 1; }
fi
run=$H/run/EX; rm -rf "$run"; mkdir -p "$run/secrets/tiffinbox/users" "$run/hdr"; chmod -R 700 "$run/secrets" "$run/hdr"
(umask 077; openssl rand -hex 16 > "$run/secrets/tiffinbox/shutdown-token"; openssl rand -hex 32 > "$run/secrets/tiffinbox/remember-me-key"
 for u in Asha Ravi Meera Sunil; do l=$(echo $u | tr A-Z a-z); openssl rand -hex 16 | tr -d '\n' > "$run/secrets/tiffinbox/users/$l"
   printf 'Authorization: Basic %s\n' "$(printf '%s:%s' $u "$(cat "$run/secrets/tiffinbox/users/$l")" | base64)" > "$run/hdr/$u"; done)
(cd "$run" && exec env -i PATH=/usr/bin:/bin HOME="$run" perl -e 'alarm 300; exec @ARGV' "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
   -jar "$b/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" --tiffinbox.port=$PORT --probe.s5b.acl=on \
   --spring.flyway.locations=classpath:db/migration,classpath:db/probe-acl > jvm.log 2>&1) &
xp=$!; i=0; up=no; until grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null; do i=$((i+1)); [ $i -lt 1500 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
grep -qE 'Started TiffinBox(App|Server) in' "$run/jvm.log" 2>/dev/null && up=yes
if [ $up = yes ]; then i=0; up=no; until [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 600 ] || break; kill -0 $xp 2>/dev/null || break; sleep 0.2; done
  [ "$(/usr/bin/curl -q -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ] && up=yes; fi
if [ $up = no ]; then kill -9 $xp 2>/dev/null; printf 'FAIL ( the start stopped )'; exit 1; fi
ask() { /usr/bin/curl -q --http1.1 -sS --max-time 30 -o "$run/body" -w '%{http_code}' -H 'Accept: text/plain, application/json' -H @"$run/hdr/$1" "http://127.0.0.1:$PORT/probe/s5b/acl/$2"; }
body() { head -1 "$run/body" | tr -d '\r' | cut -c1-40; }
rr=$(ask Ravi Ravi); rrb=$(body); rs=$(ask Ravi Sunil); mm=$(ask Meera Meera); mmb=$(body)
kill -TERM $xp 2>/dev/null; i=0; while kill -0 $xp 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { kill -9 $xp 2>/dev/null; break; }; sleep 0.2; done
ok() { [ "$1" = "$2" ] && echo "'$2'" || echo 'other body'; }
seen="Ravi -> Ravi $rr, $(ok "$rrb" 'acl-bill Ravi') · Ravi -> Sunil $rs · Meera -> Meera $mm, $(ok "$mmb" 'acl-bill Meera')"
if [ "$rr" = 200 ] && [ "$rrb" = 'acl-bill Ravi' ] && [ "$rs" = 403 ] && [ "$mm" = 200 ] && [ "$mmb" = 'acl-bill Meera' ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
if grep -q "authority = 'OWNER'" "$d/Ev33Wiring.java"; then
  printf " ; REFUSED BY NAME: Ravi given the OWNER authority (make him admin) - Ravi's own record: %s" "$rr"; fi
exit 1
