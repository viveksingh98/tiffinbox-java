#!/usr/bin/env python3
"""ev42 2026-12-09 - makes the LABELLED HARNESS COPY tp from ta (= c10-tiffinbox, tree 46ea239e): ONE asserted change, nothing else -
harness/ProbeS7Env.java (the S7 probe's file, byte-equal: two start-property switches, probe.s7.env=authenticated and probe.s7.boom=on, both
off by default) copied into tiffinbox-web's com.tiffinbox.web. With neither switch set no bean of that file exists and the chain is the anchor's.
usage: python3 -I mktp42.py TA TP PROBE_JAVA"""
import shutil, sys, os, filecmp
ta, tp, probe = sys.argv[1:4]
if os.path.exists(tp):
    sys.exit("tp exists - delete it by its literal path first")
shutil.copytree(ta, tp, ignore=shutil.ignore_patterns("target"))
web = os.path.join(tp, "tiffinbox-web/src/main/java/com/tiffinbox/web")
dst = os.path.join(web, "ProbeS7Env.java")
assert not os.path.exists(dst), "ProbeS7Env.java already in the anchor"
shutil.copy(probe, dst)
assert filecmp.cmp(probe, dst, shallow=False)
print("tp made: ProbeS7Env.java added (1 file), no other file touched")
