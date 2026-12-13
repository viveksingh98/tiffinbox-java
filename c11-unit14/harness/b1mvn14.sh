#!/bin/bash
# usage: mvn14.sh <tree> <label> <docker:on|off> <mvn args...>  offline Maven against the ev14b seed clone; log $S/logs/<label>.log
S=${S:?the scratch folder (see b1full_14.sh)}
export JAVA_HOME=/opt/homebrew/opt/openjdk@25; export PATH="$JAVA_HOME/bin:$PATH"
export MAVEN_OPTS="-Duser.home=$S/home -Duser.language=en -Duser.country=US"
export TESTCONTAINERS_RYUK_DISABLED=true
tree=$1; label=$2; dk=$3; shift 3
if [ "$dk" = on ]; then export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock; else export DOCKER_HOST=unix:///nonexistent/docker.sock; fi
cd "$S/$tree" || exit 9
echo "== START $(date +%s) label=$label docker=$dk args=$*" > "$S/logs/$label.log"
mvn -o -B -Dmaven.repo.local=$S/m2 "$@" >> "$S/logs/$label.log" 2>&1
rc=$?
echo "== EXIT $rc $(date +%s) Downloading-from=$(/usr/bin/grep -c 'Downloading from' "$S/logs/$label.log")" >> "$S/logs/$label.log"
exit $rc
