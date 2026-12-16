#!/bin/bash
# pin.sh — Course 11 unit 09: unit 24's pin.sh unchanged but this line (lesson 46; ORCHESTRATOR RULING 11, EV24b 2026-12-15): a unit pins ITS OWN frozen trees by a GENERATED record, tree.pin.
#   bash harness/pin.sh write LABEL...     writes tree.pin in the unit folder: one line per frozen tree, "<label> <content hash>"; a label is a
#                                          path relative to the repository root (the unit folder's parent), e.g. c11-unit22/after
#   bash harness/pin.sh check [ROOT]       re-derives each pinned tree's content hash under ROOT (default: the repository root) and prints
#                                          "pin <label>: re-derived equal: yes|no" — never the hash itself. It never reads ../c11-tiffinbox
#                                          unless a label names it (none does).
#   bash harness/pin.sh plants             the pair of plants (ruling 2): (1) a scratch copy of the repository's pinned trees PLUS a copy of
#                                          the live anchor with one extra file → every pin still "yes"; (2) the same copy with one byte
#                                          appended to one file of the first pinned tree → that pin "no". Prints both verdict lines.
# content hash = md5 of the sorted list "<md5> <path>" of every file under the tree, target/ excluded (unit 23's chash). bash 3.2.
set -u
U="$(cd "$(dirname "$0")/.." && pwd)"; ROOT0="$(cd "$U/.." && pwd)"
chash() { ( cd "$1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | while read -r f; do echo "$(md5 -q "$f") $f"; done | md5 -q ); }
case "${1:-}" in
  write) shift; : > "$U/tree.pin"; for l in "$@"; do case "$l" in "#"*) echo "$l" >> "$U/tree.pin";; *) echo "$l $(chash "$ROOT0/$l/")" >> "$U/tree.pin";; esac; done ;;
  check) R="${2:-$ROOT0}"; while read -r l h; do case "$l" in ""|"#"*) continue;; esac
           g=$(chash "$R/$l/" 2>/dev/null); echo "pin $l: re-derived equal: $( [ "$g" = "$h" ] && echo yes || echo no)"; done < "$U/tree.pin" ;;
  plants) S="$(mktemp -d "${TMPDIR:-/tmp}/pin.XXXXXX")"
          while read -r l h; do case "$l" in ""|"#"*) continue;; esac; mkdir -p "$S/$(dirname "$l")"; cp -R "$ROOT0/$l/" "$S/$l"; done < "$U/tree.pin"
          [ -d "$ROOT0/c11-tiffinbox" ] && cp -R "$ROOT0/c11-tiffinbox" "$S/c11-tiffinbox"; mkdir -p "$S/c11-tiffinbox"; echo "planted extra file" > "$S/c11-tiffinbox/planted-extra-file.txt"
          a=$(bash "$0" check "$S" | grep -c ': re-derived equal: no$')
          echo "pin plant 1 (a file added to the live anchor): pins not equal $a → $( [ "$a" = 0 ] && echo 'stays green' || echo RED)"
          l1=$(awk 'NF && $1 !~ /^#/ {print $1; exit}' "$U/tree.pin"); f1=$(cd "$S/$l1" && find . -type f ! -path '*/target/*' | LC_ALL=C sort | head -1)
          printf 'x' >> "$S/$l1/$f1"
          b=$(bash "$0" check "$S" | grep -c ': re-derived equal: no$')
          echo "pin plant 2 (one byte appended to a file of the frozen tree $l1): pins not equal $b → $( [ "$b" -ge 1 ] && echo RED || echo 'stays green')"
          rm -rf "$S" ;;
  *) echo "usage: pin.sh write LABEL... | check [ROOT] | plants" >&2; exit 2 ;;
esac
