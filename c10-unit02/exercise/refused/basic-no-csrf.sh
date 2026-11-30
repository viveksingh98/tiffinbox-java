#!/bin/sh
# a plausible wrong solution: the token plus Boot's user and generated password (read from RUNDIR's 600 file, on standard input), no CSRF token.
{ printf 'user = "user:%s"\n' "$(head -1 "$4/generated")"; printf 'header = "X-Shutdown-Token: %s"\n' "$(head -1 "$3")"; } | curl -q -s -K - -o /dev/null -w 'POST /shutdown with the token and Basic, no CSRF token -> %{http_code}\n' -X POST "http://127.0.0.1:$1/shutdown"
