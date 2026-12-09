# c10-unit40/exercise/solution — the password as the config tree's file the bundle reads (application.yaml already imports ./secrets/).
# usage (by harness/ex40.sh): answer.sh RUN_FOLDER PROJECT PASSWORD_FILE
mkdir -p "$1/secrets/spring/ssl/bundle/jks/tiffinbox/keystore"
cp "$3" "$1/secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password"
