#!/bin/bash
# wirings_08.sh — Course 11 unit 08, BLOCK ev08 items 2 and 3, on the LABELLED copy $P/h (after/ + harness/ev08h, package ev08h, outside
# com.tiffinbox, + ev08h.Ev08Census registered beside ContextCacheReport). W1-W3: one @DataJpaTest three ways, each class ALONE in Surefire's
# container-tests execution; every line printed by ONE named method (Ev08Report.wiring: the database that answered off a connection, the
# property, the JdbcConnectionDetails beans, Flyway's DataSource) and Ev08Census (the context's ConnectionDetails beans); starts by Docker's
# events of the run's own session. W3c = W3 + the check (S11.31's plant: red on it, green without it). C1: the six shipped ITs in ONE run,
# their ConnectionDetails beans by name. Sourced setting: P, H.
set -u; . "$H/lib08.sh"
w() { local lab=$1 cls=$2 exp=$3; echo "EXPECT $lab: $exp"; u08_it "$P/h" "$lab" "$cls"
  echo "$lab: $cls alone · maven exit $RC · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$LOG")"; u08_sum "$P/h/tiffinbox-web/target" "$lab"
  /usr/bin/grep -E '^EV08(W|C) ' "$LOG" | sed -E 's/ \(container running: (true|false)\)\]/] (container running: \1)/' | u08_mask | sed "s/^/$lab: /"
  echo "$lab: the check's lines: expected \"PostgreSQL\" $(/usr/bin/grep -c 'expected: "PostgreSQL"' "$LOG") · but was \"H2\" $(/usr/bin/grep -c 'but was: "H2"' "$LOG")"
  /usr/bin/grep -oE 'Successfully applied [0-9]+ migrations? to schema "[^"]+", now at version v[0-9]+' "$LOG" | sort -u | sed "s/^/$lab: Flyway: /"
  u08_events "$lab" "$SINCE" "$UNTIL" $(u08_sessions_printed "$LOG"); }
w w1 W1ServiceConnectionIT "@ServiceConnection: green · the database PostgreSQL · spring.datasource.url still H2's · 1 JdbcConnectionDetails bean, the container kind · Flyway on PostgreSQL · postgres 1 start"
w w2 W2DynamicPropertySourceIT "@DynamicPropertySource: green · PostgreSQL · the property = the container's URL · PropertiesJdbcConnectionDetails · postgres 1 start"
w w3 W3NeitherIT "neither: GREEN on embedded H2 · the container running unused · postgres 1 start"
w w3c W3NeitherCheckedIT "neither + the check (S11.31's plant): RED, expected \"PostgreSQL\" but was \"H2\" · postgres 1 start"
echo "EXPECT c1: the six shipped ITs, ONE run: their ConnectionDetails beans per class (names and classes) · 0 failures"
u08_it "$P/h" c1 'CustomerAggregatesIT,CustomerEntityRepositoryIT,ElasticsearchIT,MongoDatastoreIT,RedisDatastoreIT,SessionsEverywhereIT'
echo "c1: the six ITs · maven exit $RC · 'Downloading from' lines $(/usr/bin/grep -c 'Downloading from' "$LOG")"; u08_sum "$P/h/tiffinbox-web/target" c1
/usr/bin/grep -E '^EV08C ' "$LOG" | sort | u08_mask | sed 's/^/c1: /'
u08_events c1 "$SINCE" "$UNTIL" $(u08_sessions_printed "$LOG")
