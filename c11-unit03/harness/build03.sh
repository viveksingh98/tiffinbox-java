#!/bin/bash
# build03.sh (unit 01's build01.sh, its guard renamed) TREE LOG [mvn args] — offline against the run's seed clone $P/m2; JDK 25; en-US; Ryuk off; Docker only if DH is set; the guard first.
set -u; tree=$1 log=$2; shift 2
export JAVA_HOME=/opt/homebrew/opt/openjdk@25; export PATH="$JAVA_HOME/bin:$PATH"; export HOME="$P/home"; mkdir -p "$P/home"
export MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US"
export DOCKER_HOST=${DH:-unix:///nonexistent/docker.sock}; export TESTCONTAINERS_RYUK_DISABLED=true
cd "$tree" || exit 9
bash "$H/guard03.sh" > "$log.guard" 2>&1 || { cat "$log.guard"; echo GUARD HIT; exit 8; }
echo "BUILD $(date '+%H:%M:%S') load1 $(sysctl -n vm.loadavg | awk '{print $2}') args=$*" > "$log"
mvn -o -B -Dmaven.repo.local="$P/m2" "$@" >> "$log" 2>&1; rc=$?
echo "EXIT $rc $(date '+%H:%M:%S')" >> "$log"; exit $rc
