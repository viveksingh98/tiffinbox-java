# c10-unit40/exercise/planted-broken — A PLANTED BROKEN ROUTE (the check must go red): the right path, a value that is not the keystore's.
# usage (by harness/ex40.sh): answer.sh RUN_FOLDER PROJECT PASSWORD_FILE
mkdir -p "$1/secrets/spring/ssl/bundle/jks/tiffinbox/keystore"
printf 'not-this-keystores-password' > "$1/secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password"
