#!/bin/bash
# check.sh ANSWER UNITDIR — Course 11 unit 22's exercise check: reads each answer's TWO lines (its result line and its other line) from the
# receipt's captures (.r-seeds.out: the shipped test and the fix under the record's red seed; .r-plants.out: the near misses, recorded) and
# prints one verdict per answer; never one exit code. A near miss needs three recorded runs with the same result (ruling 5), or it says NOT JUDGED.
exec python3 -I -B "$(cd "$(dirname "$0")" && pwd)/check22.py" "$@"
