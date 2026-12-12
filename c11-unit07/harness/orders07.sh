#!/bin/bash
# orders07.sh — Course 11 unit 07, BLOCK ev07 items 2-4: S1b (the six container tests in BOTH class orders, S11.38), S2 (one container, two
# classes: the database each PostgreSQL IT printed, the shared container's id compared by fingerprint BEFORE any mask, the bean counts of the
# two slices) and S3 (the shared container's events by its id: create / start / kill / die / destroy). On the LABELLED copy $P/h (after/ +
# harness/ev07h, the census listener Ev07Census registered in the test spring.factories; package ev07h is outside com.tiffinbox's scan).
# The census prints, per class: its bean count, its ConnectionDetails bean names, slice.SharedPostgres's container id (first 4 hex) and the
# Testcontainers session. Ids, ports and hashes are compared here and printed only as equal / not equal. Needs P H (receipts.sh).
set -u; . "$H/lib07.sh"
fpword() { if [ "$1" = null ]; then echo no; elif u07_is '^[0-9a-f]{4}$' "$1"; then echo yes; else echo "not read ($1)"; fi; }   # no case inside $( ): bash 3.2 misparses it
SIX=CustomerEntityRepositoryIT,CustomerAggregatesIT,RedisDatastoreIT,MongoDatastoreIT,ElasticsearchIT,SessionsEverywhereIT
echo "== S1b / S2 / S3 on the LABELLED copy (after/ + harness/ev07h): -Dtest=$SIX, test-compile surefire:test@container-tests, offline, Ryuk off"
echo "   expected (lane EV07a, s1b): both orders 5 starts (postgres 1), 6 contexts, 15 tests 0 failures 0 errors; CustomerAggregatesIT customers 5 · Kavya 1; beans 106 / 89; one fingerprint"
for o in alphabetical reversealphabetical; do
  u07_it "$P/h" "orders-$o" "$SIX" -Dsurefire.runOrder=$o || { echo "S1b $o: NOT RUN"; continue; }
  echo; echo "S1b $o: maven exit $RC"
  u07_sum "$P/h/tiffinbox-web/target" "S1b $o"
  echo "S1b $o: witness, the last: $(/usr/bin/grep '^context cache:' "$LOG" | tail -1 | sed 's/, last by .*//')"
  ids=$(u07_sessions_printed "$LOG")
  echo "S1b $o: census lines $(/usr/bin/grep -c '^EV07CENSUS ' "$LOG") · sessions printed $(echo $ids | wc -w | tr -d ' ') (each a UUID: $(for i in $ids; do u07_is "$SH_UUID" "$i" || echo no; done | /usr/bin/grep -c no | sed 's/^0$/yes/; s/^[1-9].*/NO/'))"
  # per class, in the order the classes ran: beans · ConnectionDetails names · the shared container started when the class ended
  /usr/bin/grep '^EV07CENSUS ' "$LOG" | while read -r _ cls ctx _ n _ cd; do
    sf=$(printf '%s' "$cd" | sed -E 's/.* sharedFp ([^ ]+) tcSession.*/\1/'); names=$(printf '%s' "$cd" | sed -E 's/ sharedFp .*//')
    echo "S2 $o: $cls · beans $n · connectionDetails $names · slice.SharedPostgres started when the class ended: $(fpword "$sf")"; done
  fa=$(/usr/bin/grep -E '^EV07CENSUS CustomerAggregatesIT ' "$LOG" | sed -E 's/.* sharedFp ([^ ]+) .*/\1/'); fe=$(/usr/bin/grep -E '^EV07CENSUS CustomerEntityRepositoryIT ' "$LOG" | sed -E 's/.* sharedFp ([^ ]+) .*/\1/')
  pa=$(/usr/bin/grep -E '^IT BINDINGS CustomerAggregatesIT ' "$LOG" | head -1 | sed 's/.*BINDINGS [A-Za-z]* //'); pe=$(/usr/bin/grep -E '^IT BINDINGS CustomerEntityRepositoryIT ' "$LOG" | head -1 | sed 's/.*BINDINGS [A-Za-z]* //')
  echo "S2 $o: the two PostgreSQL ITs' SharedPostgres fingerprints (first 4 hex, compared before any mask): both 4 hex $(u07_is '^[0-9a-f]{4}$' "$fa" && u07_is '^[0-9a-f]{4}$' "$fe" && echo yes || echo no) · equal $([ -n "$fa" ] && [ "$fa" = "$fe" ] && echo yes || echo no) · distinct non-null fingerprints across the six classes $(/usr/bin/grep '^EV07CENSUS ' "$LOG" | sed -E 's/.* sharedFp ([^ ]+) .*/\1/' | /usr/bin/grep -E '^[0-9a-f]{4}$' | sort -u | wc -l | tr -d ' ')"
  echo "S2 $o: the two ITs' printed bindings (IT BINDINGS, compared before masking): equal $([ -n "$pa" ] && [ "$pa" = "$pe" ] && echo yes || echo no) · $(printf '%s' "$pa" | u07_mask)"
  echo "S2 $o: the database each answered: CustomerEntityRepositoryIT $(/usr/bin/grep -m1 '^IT the database: ' "$LOG" | sed 's/^IT the database: //' | u07_mask) · CustomerAggregatesIT $(/usr/bin/grep '^JDBC IT test [0-9] the database: ' "$LOG" | sed -E 's/^JDBC IT test [0-9] the database: //' | sort -u | u07_mask | paste -sd'|' -)"
  echo "S2 $o: data: CustomerAggregatesIT $(/usr/bin/grep -E '^JDBC IT test [0-9] customers ' "$LOG" | sed -E 's/^JDBC IT (test [0-9]) customers ([0-9]+) · Kavya ([0-9]+) .*/\1 customers \2 · Kavya \3/' | paste -sd'|' -) · CustomerEntityRepositoryIT $(/usr/bin/grep -m1 -E '^IT customers [0-9]+ ' "$LOG" | sed -E 's/^IT (customers [0-9]+) .*/\1/')"
  echo "S2 $o: the assertion line (S11.31) failed: $(/usr/bin/grep -c 'expected: "PostgreSQL"' "$LOG")"
  SHAREDFP=$fa u07_events "orders-$o" "$SINCE" "$UNTIL" $ids
done
