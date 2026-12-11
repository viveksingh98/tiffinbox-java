#!/bin/bash
# exercise/solution.sh — the answer, as a viewer types it (three commands; the viewer has no session id: the shipped ITs print none).
#   1. find:   docker ps -a --filter label=org.testcontainers=true
#   2. read:   docker inspect --format '{{index .Config.Labels "org.testcontainers.sessionId"}}' <id>
#   3. remove: docker ps -aq --filter label=org.testcontainers.sessionId=<that id> | xargs docker rm -fv
# In the receipt ONLY: other lanes' containers share this daemon, so step 3 runs only for the session this run's own test printed (OWN, set
# by exercise/check.sh) - a viewer's eyes pick the leftover off step 1's list instead. Nothing else is removed.
set -u; DK="${DK:-docker}"
for id in $($DK ps -aq --filter label=org.testcontainers=true); do                                   # 1. find
  s=$($DK inspect --format '{{index .Config.Labels "org.testcontainers.sessionId"}}' "$id")          # 2. read its session
  [ "$s" = "${OWN:?}" ] || continue                                                                   #    (receipt only: this run's own)
  $DK ps -aq --filter "label=org.testcontainers.sessionId=$s" | xargs $DK rm -fv                      # 3. remove, volume included
done
