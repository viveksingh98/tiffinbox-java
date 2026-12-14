#!/bin/bash
# usage: mvn17.sh <tree> <label> <docker:on|off> <mvn args...>  offline Maven against the scratch seed clone; log $S/logs/<label>.log
S=${S:?the scratch folder (see b1full_17.sh)}
export JAVA_HOME=/opt/homebrew/opt/openjdk@25; export PATH="$JAVA_HOME/bin:$PATH"
export MAVEN_OPTS="-Duser.home=$S/home -Duser.language=en -Duser.country=US"
export TESTCONTAINERS_RYUK_DISABLED=true
tree=$1; label=$2; dk=$3; shift 3
if [ "$dk" = on ]; then export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock; else export DOCKER_HOST=unix:///nonexistent/docker.sock; fi
cd "$S/$tree" || exit 9
echo "== START $(date +%s) $(date +%T) label=$label docker=$dk load=$(sysctl -n vm.loadavg) containers=$(docker -H unix://$HOME/.orbstack/run/docker.sock ps --format '{{.Names}}' | tr '\n' ,) args=$*" > "$S/logs/$label.log"
mvn -o -B -Dmaven.repo.local=$S/m2 "$@" >> "$S/logs/$label.log" 2>&1
rc=$?
echo "== EXIT $rc $(date +%s) $(date +%T) Downloading-from=$(/usr/bin/grep -c 'Downloading from' "$S/logs/$label.log")" >> "$S/logs/$label.log"
exit $rc
