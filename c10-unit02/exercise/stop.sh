#!/bin/sh
# stop.sh PORT PID TOKENFILE RUNDIR - the exercise's file. As shipped (BROKEN): the shutdown token alone, Course 9's stop.
printf 'X-Shutdown-Token: %s\n' "$(head -1 "$3")" | curl -q -s -o /dev/null -w 'POST /shutdown with the token alone -> %{http_code}\n' -H @- -X POST "http://127.0.0.1:$1/shutdown"
