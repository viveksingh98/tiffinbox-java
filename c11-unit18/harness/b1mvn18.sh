#!/bin/bash
# b1mvn18.sh TREE LABEL DOCKER(on|off) GOALS... — B1's offline Maven (EV18a's mvn18.sh with the scratch folder from $S, not typed): JDK 25,
# en-US, the seed clone $S/m2, user.home $S/home (a folder WITHOUT a space: a space inside MAVEN_OPTS splits the JVM argument), log $S/logs/LABEL.log.
S="${S:?the scratch folder}"; export JAVA_HOME=/opt/homebrew/opt/openjdk@25; export PATH="$JAVA_HOME/bin:$PATH"
export MAVEN_OPTS="-Duser.home=${MVNHOME:-$S/home} -Duser.language=en -Duser.country=US" TESTCONTAINERS_RYUK_DISABLED=true
tree=$1; label=$2; dk=$3; shift 3
if [ "$dk" = on ]; then export DOCKER_HOST=unix://$HOME/.orbstack/run/docker.sock; else export DOCKER_HOST=unix:///nonexistent/docker.sock; fi
cd "$S/$tree" || exit 9; L="$S/logs/$label.log"
echo "== START label=$label docker=$dk args=$*" > "$L"; mvn -o -B "-Dmaven.repo.local=$S/m2" "$@" >> "$L" 2>&1; rc=$?
echo "== EXIT $rc Downloading-from=$(/usr/bin/grep -c 'Downloading from' "$L")" >> "$L"; exit $rc
