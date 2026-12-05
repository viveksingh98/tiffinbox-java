#!/usr/bin/env python3
"""c10-unit24/harness/strings24.py — WHOSE words (BLUE #476 / RED's `unzip -p … | strings` reads, re-done here): every .class entry of each jar on
the harness decoder's class path searched for each phrase's bytes (a class file stores its string constants as modified UTF-8 — plain
ASCII for these phrases). Prints, per phrase, the jar file name and the class entries that hold it (no other content).
usage: python3 -I -B strings24.py CPFILE PHRASE..."""
import os, sys, zipfile

jars = [l.strip() for l in open(sys.argv[1]) if l.strip()]
for ph in sys.argv[2:]:
    b = ph.encode(); found = []
    for j in jars:
        with zipfile.ZipFile(j) as z:
            for n in z.namelist():
                if n.endswith(".class") and b in z.read(n): found.append(f"{os.path.basename(j)}!{n}")
    print(f"  {ph!r}: {len(found)} class(es)" + "".join(f"\n    {f}" for f in sorted(found)))
