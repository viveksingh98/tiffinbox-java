#!/bin/bash
# stale02.sh — BLOCK item 8: who still reads the anchor's ITs on 21890-21895, or names c11-tiffinbox live? Lists, per place, the files and what
# they are: (a) c11-tiffinbox/ (the anchor itself: must hold no bind on those ports after this commit), (b) the Course 10 units' frozen trees
# and receipts (history: each reads its OWN before/ / after/ copy, never c11-tiffinbox), (c) any other file at HEAD naming c11-tiffinbox,
# (d) the factory's Course 11 tools (read by name only: what they do with c11-tiffinbox). Counts and names only.
set -u; R=$(cd "$(dirname "$0")/../.." && pwd); cd "$R"
T="${FACTORY_TOOLS:-$HOME/Desktop/PromptVidya-Automation}"
echo "(a) c11-tiffinbox (this work tree): bindIpAndPort in src/test $(/usr/bin/grep -rn 'bindIpAndPort' c11-tiffinbox/*/src/test | wc -l | tr -d ' ') · 2189x on a non-comment line of src/test $(/usr/bin/grep -rnE '2189[0-5]' c11-tiffinbox/*/src/test | /usr/bin/grep -vE '^[^:]+:[0-9]+: +\*' | wc -l | tr -d ' ') · 2189x in comment lines (Course 9 / 10 history notes) $(/usr/bin/grep -rnE '2189[0-5]' c11-tiffinbox/*/src/test | /usr/bin/grep -cE '^[^:]+:[0-9]+: +\*') · in c11-tiffinbox/README.md $(/usr/bin/grep -c '2189[0-5]' c11-tiffinbox/README.md) lines (history: the set-up header's starting state and Course 10's unit sections)"
echo "(b) files naming 21890-21895 outside c11-* (read from HEAD's objects, so a sparse clone reads the same), by top folder:"
git grep -lE '2189[0-5]' HEAD -- . ':!c11-*' 2>/dev/null | sed 's/^HEAD://' | awk -F/ '{print $1}' | sort | uniq -c | awk '$2 !~ /^c10-unit/ {printf "    %s %s\n", $2, $1}'
echo "    c10-unit* folders: $(git grep -lE '2189[0-5]' HEAD -- 'c10-unit*' | sed 's/^HEAD://' | awk -F/ '{print $1}' | sort -u | wc -l | tr -d ' ') (each reads its OWN before/ after/ copies - history) · c10-unit* files naming c11-tiffinbox: $(git grep -l 'c11-tiffinbox' HEAD -- 'c10-unit*' | wc -l | tr -d ' ')"
echo "    c11-tiffinbox (work tree): $(/usr/bin/grep -rlE '2189[0-5]' c11-tiffinbox | wc -l | tr -d ' ') files, all comment lines or README history (see (a))"
echo "(c) files naming c11-tiffinbox outside c11-* (HEAD's objects): $(git grep -l 'c11-tiffinbox' HEAD -- . ':!c11-*' | sed 's/^HEAD://' | paste -sd' ' -)"
echo "(d) the factory's Course 11 tools naming c11-tiffinbox (read only): $(cd "$T" 2>/dev/null && /usr/bin/grep -l 'c11-tiffinbox' java11_series.py check_unit11.py upload_java11.py deck_kit11.py build_java11.py 2>/dev/null | paste -sd' ' -) - java11_series.LONG_LIVED (the folder name), its boot-version reader (pom.xml's parent), check_unit11's 'git show HEAD:c11-tiffinbox/pom.xml', upload_java11's footer rows: none reads an IT port"
echo "    the factory's tools naming 21890-21895: $(cd "$T" 2>/dev/null && /usr/bin/grep -lE '2189[0-5]' java11_series.py check_unit11.py upload_java11.py deck_kit11.py build_java11.py qa_java11.py gen_thumbs_java11.py 2>/dev/null | wc -l | tr -d ' ')"
