#!/bin/sh
# a plausible wrong solution: SIGKILL. The JVM is gone, but Boot never ran its graceful shutdown.
kill -9 "$2" && echo "SIGKILL sent to the JVM's pid"
