# c10-unit40/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# The card: "Started with the profile tls, TiffinBox stops with Error creating SSLContext. Make it start over HTTPS without writing the
# password into any YAML file." (24 words, wc -w)
# usage: check.sh DIR — DIR/answer.sh is the answer (it may place files in the run folder TiffinBox starts in, or edit the project copy);
# DIR/args, if present, holds extra start arguments. The broken start is exercise/ itself (nothing placed: T1). harness/ex40.sh (run with
# /bin/bash) makes this run's keystore, runs the answer, greps, starts the tree with --spring.profiles.active=tls under env -i, asks curl.
# PASS only if ALL: the start printed its Started line (https) AND curl --cacert got 200 AND the password's value is in NO file of the project
# copy (every file under tiffinbox-web/src/main/resources/ and README.md) AND no start argument names a password (behaviour first: no start,
# no 200 = FAIL). Then the known wrong answers are REFUSED BY NAME with what this run measured:
#   (a) the file at the classic key's path secrets/server/ssl/key-store-password -> "the bundle reads its own key" (the start stopped)
#   (b) the password in a YAML file                                             -> "the password is in a YAML file" (the value grep)
# Depends on: the env EX_H (receipts.sh's scratch folder: the tree EX_TREE built) EX_HARNESS (c10-unit40/harness) EX_PORT (21790-21799);
# bash, java on JAVA_HOME (keytool), openssl, perl, curl, grep, sed.
d=$1
o=$(P="$EX_H" TREE="${EX_TREE:-tn}" PORT="$EX_PORT" /bin/bash "$EX_HARNESS/ex40.sh" "$d" 2>&1)
vg=$(printf '%s\n' "$o" | sed -n 's/^value grep: files holding the password.s value: \([0-9]*\).*/\1/p')
vf=$(printf '%s\n' "$o" | sed -n 's/^value grep: files holding the password.s value: [0-9]* (\(.*\))$/\1/p')
an=$(printf '%s\n' "$o" | sed -n 's/^args: start arguments naming a password: \([0-9]*\).*/\1/p')
cl=$(printf '%s\n' "$o" | sed -n 's/^classic: a file at secrets\/server\/ssl\/key-store-password: \([a-z]*\)$/\1/p')
st=$(printf '%s\n' "$o" | sed -n 's/^start: //p')
cu=$(printf '%s\n' "$o" | sed -n 's/^curl: //p')
seen="start: ${st:-no line} · curl: ${cu:-no line} · password value in project files: ${vg:-no grep}${vf:+ ($vf)} · start arguments naming a password: ${an:-no line}"
case "$st" in Started*https*) s_ok=1;; *) s_ok=0;; esac
case "$cu" in *'-> 200 '*) c_ok=1;; *) c_ok=0;; esac
if [ "$s_ok" = 1 ] && [ "$c_ok" = 1 ] && [ "$vg" = 0 ] && [ "$an" = 0 ]; then printf 'PASS ( %s )' "$seen"; exit 0; fi
printf 'FAIL ( %s )' "$seen"
if [ "$cl" = yes ] && [ "$s_ok" = 0 ]; then printf ' ; REFUSED BY NAME: the classic key'"'"'s path secrets/server/ssl/key-store-password - the bundle reads its own key'; fi
case "$vf" in *.yaml*|*.yml*) printf ' ; REFUSED BY NAME: the password is in a YAML file';; esac
exit 1
