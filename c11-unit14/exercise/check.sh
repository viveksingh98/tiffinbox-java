#!/bin/bash
# exercise/check.sh ANSWER-DIR — Course 11 unit 14's exercise check: "This test renames Ravi to Meera and passes. Make it catch the taken name."
# receipts.sh runs every answer class (copied as package ev14x.<dir name without '-'>) twice: taken (as written: Meera) and free
# (-Dev14x.to=Nobody), and keeps each run's Surefire XML ($EXXML/taken, $EXXML/free). SOLVED only if the answer is GREEN on the taken name AND
# RED BY AN ASSERTION FAILURE (failures 1, errors 0) on the free name: a check that can fail. Red by an ERROR is named as such, never counted as
# catching. Read per method from Surefire's XML (tests / failures / errors + the failure's type), never the exit alone.
set -u; d="$1"; : "${EXXML:?}"
case "$d" in */.|*/exercise) pk=broken; name=shipped;; *) b=$(basename "$d"); pk=$(echo "$b" | tr -d '.-'); name=$b;; esac
res() { python3 -I -c '
import sys, os, xml.etree.ElementTree as E
p = sys.argv[1]
if not os.path.exists(p): print("none"); sys.exit()
r = E.parse(p).getroot(); tc = r.find("testcase"); f = tc.find("failure") if tc is not None else None; e = tc.find("error") if tc is not None else None
if r.get("tests") != "1": print("none")
elif f is not None: print("red-by-assertion " + (f.get("type") or "").split(".")[-1])
elif e is not None: print("red-by-error " + (e.get("type") or ""))
else: print("green")' "$EXXML/$1/TEST-ev14x.$pk.CustomerRenameTest.xml"; }
t=$(res taken); f=$(res free)
out="$name (package ev14x.$pk) · [taken: Meera] $t · [free: Nobody] $f"
why=""
case "$t" in green) ;; red-by-error*) why="$why red by ERROR on the taken name (not an assertion: red for ever, catches nothing);";; none) why="$why [taken] did not run;";; *) why="$why red on the taken name (${t#red-by-assertion });";; esac
case "$f" in red-by-assertion*) ;; green) why="$why green on the free name: the check cannot fail;";; red-by-error*) why="$why red by ERROR on the free name;";; none) why="$why [free] did not run;";; esac
[ -z "$why" ] && echo "$out -> SOLVED" || echo "$out -> NOT SOLVED:$why"
