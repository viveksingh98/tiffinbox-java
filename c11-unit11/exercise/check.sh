#!/bin/bash
# exercise/check.sh ANSWER-DIR — Course 11 unit 11's exercise check: "Make the newest-customer test honest on both databases." Both databases =
# plain H2 and PostgreSQL (QUESTION.txt). Reads the answer's run.env (ANSWER, FILE, LABELS) and the exercise runs' logs in $EXLOGS
# (ex-h2.log, ex-pg.log, ex-h2pg.log — receipts.sh runs every answer class once per label, each copied as package ev11x.<answer>).
# SOLVED only if BOTH the plain-H2 line and the PostgreSQL line are present, each with its database line (H2 · MODE REGULAR / PostgreSQL),
# the newest name printed first = Kavya on both (read off the printed list, never the exit alone), and the test green on both.
# The three-flag H2 URL is never read here (README: the printed SQL shows the nulls clause is not sent to H2 there).
set -u; d="$1"; : "${EXLOGS:?}"
ANSWER=""; FILE=""; LABELS=""; . "$d/run.env"
case "$FILE" in */*) pk=${FILE%%/*}; pk=${pk#near-miss-};; *) pk=broken;; esac
out="$ANSWER: file $FILE (package ev11x.$pk) · labels run: $LABELS"; why=""
for lab in h2 pg; do
  case " $LABELS " in *" $lab "*) ;; *) out="$out · [$lab] no line (not run)"; why="$why [$lab] not run"; continue;; esac
  l=$(/usr/bin/grep -E "^EV11X ev11x\.$pk \[$lab\] " "$EXLOGS/ex-$lab.log" | head -1)
  [ -z "$l" ] && { out="$out · [$lab] no EV11X line"; why="$why [$lab] no line"; continue; }
  db=$(printf '%s' "$l" | sed -E 's/^.* the database: ([^·]+( · H2 MODE [A-Za-z]+)?) · rows with no created_at.*$/\1/' | sed 's/ *$//')
  nd=$(printf '%s' "$l" | sed -E 's/^.* · rows with no created_at ([0-9]+) .*$/\1/')
  first=$(printf '%s' "$l" | sed -E 's/^.* · newest \[([^],]+).*$/\1/')
  tr=$(/usr/bin/grep -E "Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+.* -- in ev11x\.$pk\.NewestCustomerExerciseIT" "$EXLOGS/ex-$lab.log" | head -1 | sed -E 's/^.*Tests run: ([0-9]+), Failures: ([0-9]+), Errors: ([0-9]+).*/\1 \2 \3/')
  set -- $tr; [ "${1:-0}" -ge 1 ] && [ "${2:-1}" = 0 ] && [ "${3:-1}" = 0 ] && v=green || v=red
  out="$out · [$lab] the database: $db · rows with no created_at $nd · newest first $first · test $v"
  case $lab in h2) case "$db" in H2\ *" · H2 MODE REGULAR") ;; *) why="$why [h2] not plain H2";; esac;; pg) case "$db" in PostgreSQL\ *) ;; *) why="$why [pg] not PostgreSQL";; esac;; esac
  [ "$first" = Kavya ] || why="$why [$lab] first $first"; [ $v = green ] || why="$why [$lab] test red"
done
case " $LABELS " in *" h2pg "*) l=$(/usr/bin/grep -E "^EV11X ev11x\.$pk \[h2pg\] " "$EXLOGS/ex-h2pg.log" | head -1)
  out="$out · [h2pg] (read for the record, never counted as plain H2) newest first $(printf '%s' "$l" | sed -E 's/^.* · newest \[([^],]+).*$/\1/') · $(printf '%s' "$l" | /usr/bin/grep -oE 'H2 MODE [A-Za-z]+')";; esac
[ -z "$why" ] && echo "$out -> SOLVED" || echo "$out -> NOT SOLVED:$why"
