#!/bin/bash
# client43.sh — S7B probe 2026-12-10: one offline surefire run of the LABELLED ProbeS7BClientTest (trees/) in TREE's tiffinbox-client against a
# RUNNING TiffinBox. usage: P=... TAG=... bash client43.sh TREE URL TOKENFILE   (the multi-flag Maven line lives here, not in a Bash command)
set -u; : "${P:?}"; here="$(cd "$(dirname "$0")" && pwd)"
t=$1 url=$2 tf=$3
bash "$here/build.sh" "$t" test -pl tiffinbox-client -Dtest=ProbeS7BClientTest -Dsurefire.failIfNoSpecifiedTests=false -Dprobe.url="$url" -Dprobe.tokenfile="$tf"
