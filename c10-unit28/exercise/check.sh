# c10-unit28/exercise/check.sh — the behavioural exercise check (bash and zsh -f; POSIX sh words only). Run BY receipts.sh.
# "A stolen refresh token still works after Asha has used it. Make a reuse end the sign-in."
# The learner's file is APPLIED to a FRESH realm on the run's Keycloak (exercise/story.py): realm-refresh.json is PUT as realm settings; a
# revoke-request file is SENT. Then: sign in, RT1 used, RT1 used AGAIN, the newer RT2 used. PASS only when the reuse is refused AND RT2 is
# refused (the sign-in ended). Revoking the ACCESS token is REFUSED BY NAME (the refresh tokens keep working).
# Depends on: the env EX_H EX_SEC EX_K EX_PY set by receipts.sh (the run's Keycloak, its 600 admin / user password files and realm
# representation), python3 (urllib only), story.py beside this file.
f=$1; here=$(dirname "$0")
[ -f "$f" ] || { printf 'FAIL ( no such file: %s )' "$f"; exit 1; }
"$EX_PY" -I -B "$here/story.py" "$EX_K" "$EX_SEC" "$f"
