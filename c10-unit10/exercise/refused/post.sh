#!/bin/sh
# post.sh BASE SECRETS — unit 10's exercise client, the file YOU edit. A Basic POST /customers as Asha: her password is read from
# SECRETS/tiffinbox/users/asha (a 600 file the check generates) and handed to curl on standard input, never on a command line.
# Prints the status code. As shipped it sends no CSRF token: TiffinBox answers 403. Make it pass without weakening anything.
B=$1; S=$2; C=/usr/bin/curl
printf 'user = "Asha:%s"\n' "$(head -1 "$S/tiffinbox/users/asha")" | $C -q -sS -K - --max-time 10 -o /dev/null -w '%{http_code}' \
  -X POST -H 'Content-Type: application/json' --data-binary '{"name":"Kiran","mealsPerDay":1,"pricePerMeal":100,"mealType":"VEG"}' "$B/customers"
