"""A tree, hashed (python3 -I harness/tree25.py DIR): every file under DIR (links followed), its path and the md5 of its bytes, sorted,
hashed once more - prints the file count and that md5. Course 9 unit 10's tree10.py, the same code lines; only this docstring names Course 9
unit 26, whose before and after are both links to ../c9-unit25/after (one hop): this unit changes no
anchor path."""
import hashlib, os, sys

r = sys.argv[1]; out = []
for d, ds, fs in os.walk(r):
    ds.sort()
    for f in sorted(fs):
        p = os.path.join(d, f)
        out.append(os.path.relpath(p, r) + "\0" + hashlib.md5(open(p, "rb").read()).hexdigest())
print(len(out), hashlib.md5("\n".join(sorted(out)).encode()).hexdigest())
