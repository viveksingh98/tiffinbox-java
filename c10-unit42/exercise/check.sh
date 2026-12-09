# c10-unit42/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: see README.md "Exercise card". usage: check.sh DIR — DIR/args is the LABELLED HARNESS COPY's start line (the copy = harness/
# mktp42.py's tree tp, built by receipts.sh). The broken start line is exercise/args (the copy's chain that asks only for a signed-in user on
# /actuator/env/**, env exposed, show-values when-authorized, roles EMPTY). harness/ex42.sh starts the copy with DIR/args and asks
# GET /actuator/env/tiffinbox.shutdown-token as Ravi AND as Asha, reading the value's CLASS only. PASS only on BOTH: Ravi 200 with Boot's mask
# "******" AND Asha 200 with the value equal to this run's token file. Behaviour first: no start, no status = FAIL. Then the known wrong
# answers are REFUSED BY NAME, read off DIR/args, each with what this run measured:
#   server.error.include-*        -> Boot 3's names (deprecated on this pin); they change nothing in the env answer, nor in the error answer (J6)
#   env deleted from the exposure -> true, but not the lesson's key: management.endpoint.env.roles
# Depends on: the env EX_H (receipts.sh's scratch folder: tree tp built) EX_HARNESS (c10-unit42/harness) EX_PORT (one port in 21810-21819).
d=$1
a=$(cat "$d/args" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')
o=$(EX_CACHE="${EX_CACHE:-}" P="$EX_H" PORT="$EX_PORT" TP=tp /bin/bash "$EX_HARNESS/ex42.sh" $(printf '%s' "$a") 2>&1)
r=$(printf '%s\n' "$o" | grep -E '^as Ravi: ' | sed -E 's/^as Ravi: //')
s=$(printf '%s\n' "$o" | grep -E '^as Asha: ' | sed -E 's/^as Asha: //')
seen="Ravi: ${r:-not seen} · Asha: ${s:-not seen}"
ok=0
case "$r" in '200 · "******" (Boot'"'"'s mask)') case "$s" in "200 · <masked: equals this run's shutdown-token file: yes, "*) ok=1;; esac;; esac
ref=""
case "$a" in *server.error.include-*) ref="$ref ; REFUSED BY NAME: server.error.include-* are Boot 3's names, deprecated on this pin - they change nothing in the answer (Ravi: ${r:-not seen})";; esac
inc=$(printf '%s' "$a" | sed -nE 's/.*exposure\.include=([^ ]*).*/\1/p')
case ",$inc," in *,env,*) ;; *) ref="$ref ; REFUSED BY NAME: env deleted from the exposure - true, but not the lesson's key management.endpoint.env.roles (Ravi: ${r:-not seen})";; esac
if [ $ok = 1 ] && [ -z "$ref" ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )%s' "$seen" "$ref"
exit 1
