#!/bin/bash
# c10-unit23/exercise/mvn-tests.sh TREE M2 — the unit's logout test, offline (-o), from the seed clone M2; called by check.sh (the Maven line in bash).
cd "$1" || exit 2
exec mvn -o -B -q -Dmaven.repo.local="$2" "-DargLine=-Duser.language=en -Duser.country=US" test -Dtest=OidcLogoutTest -Dsurefire.failIfNoSpecifiedTests=false
