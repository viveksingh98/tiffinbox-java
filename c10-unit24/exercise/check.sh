#!/bin/bash
# c10-unit24/exercise/check.sh — BEHAVIOURAL check of the exercise (runs under bash AND zsh -f; receipts.sh runs both).
#   check.sh LEARNER_FILE   (env: EX_CP = the class path file, EX_ISS = the issuer, EX_JWKS = its key set, EX_GEN / EX_OTHER = token files,
#                            EX_WORK = a 700 scratch folder — ./receipts.sh sets them from the run's Keycloak)
# The learner's IssuerDecoder.java is copied beside ExCheck.java into a fresh folder and run (java's source launcher compiles both); PASS
# only when the genuine token is ACCEPTED and the other-address token REFUSED on its iss claim. The wrong solution is ALSO refused by
# name: setJwtValidator(JwtValidators.createDefault()) (its validators hold no issuer validator).
JAVA=/opt/homebrew/opt/openjdk@25/bin/java
HERE=$(cd "$(dirname "$0")" && pwd)
W=$EX_WORK/x$$; mkdir -p "$W"; chmod 700 "$W"
cp "$1" "$W/IssuerDecoder.java" && cp "$HERE/ExCheck.java" "$W/ExCheck.java" || { echo "SETUP ERROR: copy"; exit 2; }
NAMED=""
if grep -q 'JwtValidators\.createDefault()' "$1"; then NAMED="REFUSED BY NAME: setJwtValidator(JwtValidators.createDefault()) — no issuer validator in that set · "; fi
CPS=$(tr '\n' ':' < "$EX_CP")
OUT=$("$JAVA" -Duser.language=en -Duser.country=US -cp "$CPS" "$W/ExCheck.java" "$EX_ISS" "$EX_JWKS" "$EX_GEN" "$EX_OTHER" 2>&1 | grep -v '^WARNING\|SLF4J'); RC=$?
rm -f "$W/IssuerDecoder.java" "$W/ExCheck.java"; rmdir "$W"
if [ -z "$NAMED" ] && echo "$OUT" | grep -q '^genuine -> ACCEPTED · other-iss -> REFUSED.*iss claim'; then echo "PASS ($OUT)"; exit 0; fi
echo "${NAMED}FAIL ($OUT)"; exit 1
