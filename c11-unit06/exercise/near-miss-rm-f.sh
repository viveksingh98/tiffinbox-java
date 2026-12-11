#!/bin/bash
# exercise/near-miss-rm-f.sh — the NEAR MISS: solution.sh with `docker rm -f` (no -v). The container goes; PostgreSQL's anonymous volume
# (/var/lib/postgresql, declared by the image) stays. exercise/check.sh must REFUSE it by the volume count, not pass it on the empty list.
set -u; DK="${DK:-docker}"
for id in $($DK ps -aq --filter label=org.testcontainers=true); do
  s=$($DK inspect --format '{{index .Config.Labels "org.testcontainers.sessionId"}}' "$id")
  [ "$s" = "${OWN:?}" ] || continue
  $DK ps -aq --filter "label=org.testcontainers.sessionId=$s" | xargs $DK rm -f
done
