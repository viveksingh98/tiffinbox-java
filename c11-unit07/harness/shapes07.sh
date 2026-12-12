#!/bin/bash
# shapes07.sh — Course 11 unit 07, BLOCK ev07 items 6-8 + the first try, each on the LABELLED copy $P/h (after/ + harness/ev07h + the census
# listener), counts by Docker's events of the run's own session (S11.27 / S11.29):
#   T1     the stale trap: ev07h.StaleBase (@Testcontainers + a @Container static field + @DynamicPropertySource), StaleAIT / StaleBIT, one
#          cached context -> the second class's PSQLException refusal line; the refused port compared with the first class's container's
#          mapped port BEFORE masking; Hikari's follow-up 'request timed out after <n>ms' line CUT by name (S11.35).
#   SINGLE the singleton: ev07h.SingletonBase, static { postgres.start(); } -> 1 start.
#   CFG    the third shape: ev07h.CfgPg, a @TestConfiguration with a @Bean @ServiceConnection container, @Import-ed by a DataSlice class and a
#          JdbcSlice class -> 2 contexts, 2 containers.
#   FIRST  the first try (BLUE's frozen set): after/ with slice.SharedPostgres's @ServiceConnection line removed, on a copy $P/h0 ->
#          CustomerAggregatesIT with its S11.31 assertion: the slice falls back to an embedded database; the container starts and is unused.
#   F1-F3  the failure receipts, never a pull: ev07h.FailIT#wrongWait (a log line PostgreSQL never prints), #imageAbsent (an .invalid image,
#          withImagePullPolicy(name -> false)); F3 DOCKER_HOST=tcp://127.0.0.1:1 under the shipped CustomerAggregatesIT.
# Needs P H (receipts.sh).
set -u; . "$H/lib07.sh"
cls_fp() { /usr/bin/grep -E "^EV07 [A-Z]+ $1 container now " "$LOG" | head -1 | awk '{print $6}'; }
cls_port() { /usr/bin/grep -E "^EV07 [A-Z]+ $1 container now " "$LOG" | head -1 | awk '{print $8}'; }
echo "== T1 - the stale trap: StaleAIT, StaleBIT (alphabetical), one cached context"
u07_it "$P/h" t1 StaleAIT,StaleBIT -Dsurefire.runOrder=alphabetical
echo "T1: maven exit $RC"; u07_sum "$P/h/tiffinbox-web/target" T1 | /usr/bin/grep 'per class'
echo "T1: witness, the last: $(/usr/bin/grep '^context cache:' "$LOG" | tail -1)"
echo "T1: StaleAIT $(/usr/bin/grep -m1 '^EV07 STALE StaleAIT the database: ' "$LOG" | sed 's/^EV07 STALE StaleAIT //' | u07_mask) · $(/usr/bin/grep -m1 '^EV07 STALE StaleAIT customers ' "$LOG" | sed 's/^EV07 STALE StaleAIT //')"
ref=$(/usr/bin/grep -m1 '^Caused by: org.postgresql.util.PSQLException: Connection to localhost:[0-9]* refused' "$LOG")
rp=$(printf '%s' "$ref" | sed -E 's/.*localhost:([0-9]+) refused.*/\1/'); ap=$(cls_port StaleAIT)
echo "T1: StaleBIT: $(printf '%s' "$ref" | u07_mask)"
echo "T1: the refused port = StaleAIT's container's mapped port (compared before masking): $([ -n "$rp" ] && [ "$rp" = "$ap" ] && echo yes || echo no) · its plant (port + 1): $([ -n "$ap" ] && [ "$rp" = "$((ap + 1))" ] && echo yes || echo no)"
echo "T1: StaleBIT's own 'container now' line: $(/usr/bin/grep -c '^EV07 STALE StaleBIT container now ' "$LOG") (its test transaction opens the connection before the method body)"
echo "T1: Hikari's 'request timed out after <n>ms' line: CUT by name (in the raw log: $(/usr/bin/grep -c 'request timed out after' "$LOG" | sed 's/^0$/no/; s/^[1-9].*/yes/'))"
u07_events t1 "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG")
echo; echo "== SINGLE - the singleton: SingleAIT, SingleBIT (alphabetical)"
u07_it "$P/h" single SingleAIT,SingleBIT -Dsurefire.runOrder=alphabetical
echo "SINGLE: maven exit $RC"; u07_sum "$P/h/tiffinbox-web/target" SINGLE | /usr/bin/grep 'per class'
a=$(cls_fp SingleAIT); b=$(cls_fp SingleBIT)
echo "SINGLE: the two classes' container (first 4 hex, compared before any mask): equal $([ -n "$a" ] && [ "$a" = "$b" ] && echo yes || echo no) · $(/usr/bin/grep '^EV07 SINGLE Single[AB]IT the database: ' "$LOG" | sed -E 's/^EV07 SINGLE (Single[AB]IT) the database: .* · /\1 /' | paste -sd' ' -)"
u07_events single "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG")
echo; echo "== CFG - the third shape: CfgAIT (DataSlice), CfgBIT (JdbcSlice), each @Import(CfgPg.class)"
u07_it "$P/h" cfg CfgAIT,CfgBIT -Dsurefire.runOrder=alphabetical
echo "CFG: maven exit $RC"; u07_sum "$P/h/tiffinbox-web/target" CFG | /usr/bin/grep 'per class'
echo "CFG: witness, the last: $(/usr/bin/grep '^context cache:' "$LOG" | tail -1)"
fa=$(/usr/bin/grep -m1 '^EV07 CFG A ' "$LOG" | sed -E 's/.* container ([0-9a-f]{4})….*/\1/'); fb=$(/usr/bin/grep -m1 '^EV07 CFG B ' "$LOG" | sed -E 's/.* container ([0-9a-f]{4})….*/\1/')
echo "CFG: the two classes' containers (first 4 hex, compared before any mask): equal $([ "$fa" = "$fb" ] && echo yes || echo no) · $(/usr/bin/grep -E '^EV07 CFG [AB] ' "$LOG" | sed -E 's/^EV07 CFG ([AB]) ([A-Za-z]+) the database: .* · ([A-Za-z]+) · container [0-9a-f]{4}… · (customers [0-9]+)$/\1 \2 \3 \4/' | paste -sd'|' -)"
u07_events cfg "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG")
echo; echo "== FIRST - the first try: slice.SharedPostgres WITHOUT @ServiceConnection (BLUE's frozen set), CustomerAggregatesIT with its S11.31 assertion"
echo "FIRST: lines removed from the copy's SharedPostgres.java: $(diff "$P/h/tiffinbox-web/src/test/java/slice/SharedPostgres.java" "$P/h0/tiffinbox-web/src/test/java/slice/SharedPostgres.java" | /usr/bin/grep -c '^< ') ($(diff "$P/h/tiffinbox-web/src/test/java/slice/SharedPostgres.java" "$P/h0/tiffinbox-web/src/test/java/slice/SharedPostgres.java" | /usr/bin/grep '^< ' | sed 's/^< *//'))"
u07_it "$P/h0" first CustomerAggregatesIT
echo "FIRST: maven exit $RC"; u07_sum "$P/h0/tiffinbox-web/target" FIRST | /usr/bin/grep 'per class'
echo "FIRST: the database each test printed: $(/usr/bin/grep '^JDBC IT test [0-9] the database: ' "$LOG" | sed -E 's/^JDBC IT test [0-9] the database: //' | u07_mask | sort -u | paste -sd'|' -)"
echo "FIRST: the assertion's failure lines (expected: \"PostgreSQL\"): $(/usr/bin/grep -c 'expected: "PostgreSQL"' "$LOG") · Spring's line 'Replacing 'dataSource' DataSource bean with embedded version': $(/usr/bin/grep -c "Replacing 'dataSource' DataSource bean with embedded version" "$LOG")"
u07_events first "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG")
echo; echo "== F1 / F2 - FailIT#wrongWait+imageAbsent (withImagePullPolicy(name -> false); nothing pulled)"
u07_it "$P/h" f12 'FailIT#wrongWait+imageAbsent'
echo "F1F2: maven exit $RC"; u07_sum "$P/h/tiffinbox-web/target" F1F2 | /usr/bin/grep 'per class'
echo "F1 wrongWait: $(/usr/bin/grep -m1 -oE '^org\.testcontainers\.containers\.ContainerLaunchException: Container startup failed for image [^ ]+' "$LOG" | sed -E 's/(sha256:[0-9a-f]{4})[0-9a-f]+/\1…/') · the 'Timed out waiting for log output matching' line: CUT by name (in the raw log: $(/usr/bin/grep -c 'Timed out waiting for log output matching' "$LOG" | sed 's/^0$/no/; s/^[1-9].*/yes/'))"
echo "F2 imageAbsent: $(/usr/bin/grep -m1 -oE 'com\.github\.dockerjava\.api\.exception\.NotFoundException: Status 404: \{"message":"No such image: [^"]+"\}' "$LOG")"
u07_events f12 "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG")
echo; echo "== F3 - the daemon unreachable: DOCKER_HOST=tcp://127.0.0.1:1, the shipped CustomerAggregatesIT"
DH=tcp://127.0.0.1:1 u07_it "$P/h" f3 CustomerAggregatesIT
echo "F3: maven exit $RC"; u07_sum "$P/h/tiffinbox-web/target" F3 | /usr/bin/grep 'per class'
echo "F3: 'Could not find a valid Docker environment' lines: $(/usr/bin/grep -c 'Could not find a valid Docker environment' "$LOG") · the line 'Could not find a valid Docker environment. Please check configuration.': $(/usr/bin/grep -c 'Could not find a valid Docker environment\. Please check configuration\.' "$LOG" | sed 's/^0$/no/; s/^[1-9].*/yes/')"
echo "F3: 'Failed to load ApplicationContext' lines: $(/usr/bin/grep -c 'Failed to load ApplicationContext' "$LOG") · the census: $(/usr/bin/grep -m1 '^EV07CENSUS CustomerAggregatesIT ' "$LOG" | sed -E 's/ · tcSession .*//; s/ ctx@[0-9a-f]+ .*/ (a context)/')"
u07_events f3 "$SINCE" "$UNTIL" $(u07_sessions_printed "$LOG")
