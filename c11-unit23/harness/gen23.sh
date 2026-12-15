#!/bin/bash
# gen23.sh OUTDIR — generates every .flake record named in records23.txt from record/runs.tsv (flake23.py; never typed). bash 3.2.
H="$(cd "$(dirname "$0")" && pwd)"; O="$1"; mkdir -p "$O"
grep -v '^#' "$H/records23.txt" | while IFS='|' read -r f b t p pr ex; do
  f=$(echo $f); b=$(echo $b); t=$(echo "$t" | sed 's/^ *//; s/ *$//'); p=$(echo $p); pr=$(echo "$pr" | sed 's/^ *//; s/ *$//'); ex=$(echo "$ex" | sed 's/^ *//; s/ *$//')
  args=(); if [ -n "$ex" ]; then IFS=';' read -r -a args <<< "$ex"; fi
  python3 -I "$H/flake23.py" "$H/record/runs.tsv" "$b" "$t" "$p" "$pr" "${args[@]}" > "$O/$f" || exit 1
done
