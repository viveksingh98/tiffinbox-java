#!/usr/bin/env python3
"""S6 probe 2026-12-08 - makes the probe tree tp from ta (git archive afd28d0 c10-tiffinbox): TWO asserted changes, nothing else.
  1. ProbeS6.java (harness, start-property switches only; trees/ProbeS6.java) copied into tiffinbox-web's com.tiffinbox.web
  2. TiffinBoxSecurity: one line after the webAuthn(...) call - `ProbeS6.apply(http, env);` (the chain is the anchor's when no switch is set)
usage: python3 -I mktp.py TA TP PROBE_JAVA
"""
import shutil, sys, os

ta, tp, probe = sys.argv[1:4]
if os.path.exists(tp):
    sys.exit("tp exists - delete it by its literal path first")
shutil.copytree(ta, tp, ignore=shutil.ignore_patterns("target"))
web = os.path.join(tp, "tiffinbox-web/src/main/java/com/tiffinbox/web")
shutil.copy(probe, os.path.join(web, "ProbeS6.java"))
f = os.path.join(web, "TiffinBoxSecurity.java")
s = open(f).read()
old = '.webAuthn(w -> w.rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin));\n'
assert s.count(old) == 1, "hook line not found exactly once"
s = s.replace(old, old + "        ProbeS6.apply(http, env); // S6 PROBE HARNESS - start-property switches only\n")
open(f, "w").write(s)
print("tp made: ProbeS6.java added, 1 line added to TiffinBoxSecurity")
