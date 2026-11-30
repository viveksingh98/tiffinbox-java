#!/bin/sh
# stop.sh PORT PID TOKENFILE RUNDIR - the solution: SIGTERM to the JVM's own pid. Boot's graceful shutdown runs on it (exit 143).
kill -TERM "$2" && echo "SIGTERM sent to the JVM's pid"
