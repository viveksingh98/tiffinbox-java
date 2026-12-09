#!/usr/bin/env python3
"""ev39 (copy of c10-unit36/harness/mktp36.py, names changed) - makes a LABELLED HARNESS COPY from a tree: TWO asserted changes, nothing else.
  1. ProbeS6B.java (harness/ProbeS6B.java: start-property switches only + the labelled page) copied into tiffinbox-web's com.tiffinbox.web
  2. TiffinBoxSecurity: one line after the webAuthn(...) call - `ProbeS6B.apply(http, env);` (the chain is the tree's own when no switch is set)
Used twice: tp = before/ + the two (the pin's defaults; rows A B F, the sameorigin row, the PP-list row, the exercise) and tpx = after/ + the
two (the NEW anchor; row X with only the labelled page switched on).
usage: python3 -I mktp39.py TREE OUT PROBE_JAVA
"""
import shutil, sys, os

ta, tp, probe = sys.argv[1:4]
if os.path.exists(tp):
    sys.exit("out exists - delete it by its literal path first")
shutil.copytree(ta, tp, ignore=shutil.ignore_patterns("target"))
web = os.path.join(tp, "tiffinbox-web/src/main/java/com/tiffinbox/web")
assert not os.path.exists(os.path.join(web, "ProbeS6B.java"))
shutil.copy(probe, os.path.join(web, "ProbeS6B.java"))
f = os.path.join(web, "TiffinBoxSecurity.java")
s = open(f).read()
old = '.webAuthn(w -> w.rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin));\n'
assert s.count(old) == 1, "hook line not found exactly once"
s = s.replace(old, old + "        ProbeS6B.apply(http, env); // ev39 HARNESS - start-property switches only\n")
open(f, "w").write(s)
print("made: ProbeS6B.java added, 1 line added to TiffinBoxSecurity")
