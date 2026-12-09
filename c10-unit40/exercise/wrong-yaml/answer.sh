# c10-unit40/exercise/wrong-yaml — WRONG ANSWER (b): the password written into application.yaml (a YAML file of the project).
# usage (by harness/ex40.sh): answer.sh RUN_FOLDER PROJECT PASSWORD_FILE
printf '\n---\nspring.ssl.bundle.jks.tiffinbox.keystore.password: %s\n' "$(cat "$3")" >> "$2/tiffinbox-web/src/main/resources/application.yaml"
