#!/bin/sh
# check.sh COPYDIR PORT RUNDIR VARIANT - unit 18's exercise check (bash and zsh -f), BEHAVIOURAL (RED #265). COPYDIR = the labelled copy's
# extracted jar (receipts.sh builds .harness/x/copy). VARIANT: exercise (exercise/Exercise18.java, as shipped), solution, refused
# (exercise/solution/, exercise/refused/), plant-method-ref or plant-ignoring-all (exercise/plants/*/ - the check's own plants).
# 1. Compiles that folder's Exercise18.java against the copy (javac) and starts the copy on 127.0.0.1:PORT under env -i (no copy18 switch:
#    the settings are YOUR Exercise18.java's). Passwords and keys generated into the run's config tree (600 files); nothing is ever printed
#    but statuses, Locations and the principal's name.
# 2. The session half: Asha signs in with the sign-in page's form (a cookie jar, the page's CSRF field), then asks /copy18/whoami 3 times.
# 3. The CSRF half, on a real write route - the dashboard's "Add a customer" form, POST /customers: once WITHOUT the form's _csrf field, once
#    WITH the field the page /customers/new handed her.
# PASS only when all 3 whoami answers are 200 principal=Asha AND the write without the token answers 403 AND the write with it answers
# 302 to /dashboard.
X=$(cd "$1" && pwd); PORT=$2; R=$3; V=$4; HERE=$(cd "$(dirname "$0")" && pwd)
case "$V" in exercise) VD=$HERE;; solution|refused) VD=$HERE/$V;; plant-method-ref) VD=$HERE/plants/method-ref;; plant-ignoring-all) VD=$HERE/plants/ignoring-all;;
  *) echo "FAIL: variant $V (exercise, solution, refused, plant-method-ref, plant-ignoring-all)"; exit 2;; esac
[ -n "${JAVA_HOME:-}" ] || JAVA_HOME=/opt/homebrew/opt/openjdk@25
cu() { /usr/bin/curl -q -sS --http1.1 --max-time 15 "$@"; }   # a function, not a word-split variable: zsh -f does not split
echo "$V: Exercise18.java's settings: $(grep -oE 'sessionCreationPolicy\([A-Za-z._]*\)|csrf\([^;]*\)' "$VD/Exercise18.java" | sed 's/SessionCreationPolicy\.//' | tr '\n' ' ')"
rm -rf "$R"; mkdir -p "$R/secrets/tiffinbox/users" "$R/classes"; R=$(cd "$R" && pwd); chmod 700 "$R" "$R/secrets" "$R/secrets/tiffinbox" "$R/secrets/tiffinbox/users"
(umask 077; openssl rand -hex 16 > "$R/secrets/tiffinbox/shutdown-token"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/asha"; openssl rand -hex 16 > "$R/secrets/tiffinbox/users/ravi"; openssl rand -hex 32 > "$R/secrets/tiffinbox/remember-me-key")
[ "$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | wc -l | tr -d ' ')" = 0 ] || { echo "FAIL: $PORT is already bound"; exit 2; }
"$JAVA_HOME/bin/javac" -nowarn -proc:none -d "$R/classes" -cp "$X/tiffinbox-web-1.0.0.jar:$X/lib/*" "$VD/Exercise18.java" > "$R/javac.log" 2>&1 || { rm -rf "$R/secrets"; echo "FAIL: Exercise18.java does not compile"; exit 1; }
( cd "$R" && exec env -i PATH=/usr/bin:/bin HOME="$R" LANG=en_US.UTF-8 "$JAVA_HOME/bin/java" -Duser.language=en -Duser.country=US \
    -cp "$R/classes:$X/tiffinbox-web-1.0.0.jar:$X/lib/*" com.tiffinbox.web.TiffinBoxServer --tiffinbox.port="$PORT" > "$R/jvm.log" 2>&1 ) &
P=$!
i=0; while ! grep -q 'Started TiffinBox' "$R/jvm.log" 2>/dev/null; do kill -0 "$P" 2>/dev/null || { rm -rf "$R/secrets"; echo "FAIL: the copy exited before its Started line"; exit 2; }; i=$((i+1)); [ $i -lt 1800 ] || { kill "$P"; echo "FAIL: no Started line"; exit 2; }; sleep 0.1; done
i=0; until [ "$(cu -s -o /dev/null -w '%{http_code}' --max-time 2 "http://127.0.0.1:$PORT/actuator/health/readiness")" = 200 ]; do i=$((i+1)); [ $i -lt 300 ] || { kill "$P"; echo "FAIL: not ready"; exit 2; }; sleep 0.1; done
B=http://127.0.0.1:$PORT; J=$R/secrets/jar
(umask 077; : > "$J")
tok() { sed -n 's/.*name="_csrf"[^>]*value="\([^"]*\)".*/\1/p' "$1" | head -1; }
loc() { sed "s#$B##g"; }
# 2 the session half: the form sign-in, then 3 whoami with the jar
cu -H 'Accept: text/html' -c "$J" -b "$J" -o "$R/secrets/page" "$B/login"
(umask 077; printf 'username=Asha&_csrf=%s&password=' "$(tok "$R/secrets/page")" > "$R/secrets/form"; tr -d '\n' < "$R/secrets/tiffinbox/users/asha" >> "$R/secrets/form")
S1=$(cu -H 'Accept: text/html' -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' --data-binary @"$R/secrets/form" "$B/login" | loc)
rm -f "$R/secrets/form"
W=""; OKW=0
for n in 1 2 3; do
  a=$(cu -H 'Accept: text/html' -c "$J" -b "$J" -o "$R/secrets/w" -w '%{http_code} %{redirect_url}' "$B/copy18/whoami" | loc | sed 's/ $//')
  p=$(grep -oE 'principal=[A-Za-z]+' "$R/secrets/w" | head -1)
  W="$W [$a${p:+ $p}]"; [ "$a $p" = "200 principal=Asha" ] && OKW=$((OKW+1))
done
# 3 the CSRF half: the real write route, without and with the form's token
cu -H 'Accept: text/html' -c "$J" -b "$J" -o "$R/secrets/new" -w '' "$B/customers/new"
T=$(tok "$R/secrets/new")
N1=$(cu -H 'Accept: text/html' -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' --data 'name=Check18a&mealsPerDay=1&pricePerMeal=120&mealType=VEG' "$B/customers" | loc | sed 's/ $//')
(umask 077; printf 'name=Check18b&mealsPerDay=1&pricePerMeal=120&mealType=VEG&_csrf=%s' "$T" > "$R/secrets/wform")
N2=$(cu -H 'Accept: text/html' -c "$J" -b "$J" -o /dev/null -w '%{http_code} %{redirect_url}' --data-binary @"$R/secrets/wform" "$B/customers" | loc | sed 's/ $//')
kill -TERM "$P" 2>/dev/null; wait "$P" 2>/dev/null; rc=$?
echo "   the session half: sign-in $S1 · whoami ×3:$W · the CSRF half (POST /customers, the dashboard's form): without the token $N1 · with the page's token $N2 · stopped by SIGTERM (exit $rc)"
rm -rf "$R/secrets"
F=""
[ $OKW = 3 ] || F="the session half: $OKW of 3 whoami answers are 200 principal=Asha - the browser does not stay signed in"
case "$N1" in 403*) ;; *) F="${F:+$F; }the CSRF half: the write WITHOUT the token answered $N1, not 403 - CSRF no longer guards the route";; esac
case "$N2" in "302 /dashboard") ;; *) F="${F:+$F; }the CSRF half: the write WITH the token answered $N2, not 302 /dashboard";; esac
if [ -n "$F" ]; then echo "FAIL: $F"; exit 1; fi
echo "PASS: Asha stays signed in (200 principal=Asha ×3); the write route refuses a request without the token (403) and takes the one with it (302 /dashboard)"; exit 0
