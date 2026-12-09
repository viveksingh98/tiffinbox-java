#!/usr/bin/env python3
"""ev38 2026-12-09 - makes the LABELLED HARNESS COPY tp from ta (= after/ = c10-tiffinbox a5f505e7): TWO asserted changes, nothing else.
  1. ProbeS6.java (harness/ProbeS6.java: the CORS switches + the wrong answer's OPTIONS rule) copied into tiffinbox-web's com.tiffinbox.web
  2. TiffinBoxSecurity: one line BEFORE the anchor's authorizeHttpRequests(...) call - `ProbeS6.apply(http, env);` (unit 37 put it after
     webAuthn(...); here the wrong answer's requestMatchers(OPTIONS) must be registered before the anchor's anyRequest(), which would refuse
     a later requestMatchers). With no switch set the chain is the anchor's.
usage: python3 -I mktp38.py TA TP PROBE_JAVA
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
old = "        directory.ifAvailable(http::authenticationManager);\n        http.authorizeHttpRequests(a -> a\n"
assert s.count(old) == 1, "hook place not found exactly once"
new = old.replace("        http.authorizeHttpRequests", "        ProbeS6.apply(http, env); // S6 HARNESS - start-property switches only\n        http.authorizeHttpRequests")
s = s.replace(old, new)
open(f, "w").write(s)
print("tp made: ProbeS6.java added, 1 line added to TiffinBoxSecurity")
