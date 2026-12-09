# c10-unit40/exercise/wrong-classic — WRONG ANSWER (a): the file at the CLASSIC key's path (server.ssl.key-store-password) under the bundle profile.
# usage (by harness/ex40.sh): answer.sh RUN_FOLDER PROJECT PASSWORD_FILE
mkdir -p "$1/secrets/server/ssl"
cp "$3" "$1/secrets/server/ssl/key-store-password"
