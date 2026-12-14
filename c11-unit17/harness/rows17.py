#!/usr/bin/env python3
"""rows17.py XMLDIR [PREFIX...] - one line per test METHOD from Surefire's XML: 'ROW <class>.<method> GREEN' or 'ROW <class>.<method> RED (failure|error)
<type>: <message, one line, cut>'. Only classes whose name starts with one of the PREFIXes (all when none)."""
import glob, sys, xml.etree.ElementTree as ET
d, pre = sys.argv[1], tuple(sys.argv[2:]) or ("",)
for x in sorted(glob.glob(f"{d}/TEST-*.xml")):
    for tc in ET.parse(x).getroot().iter("testcase"):
        cn = tc.get("classname") or ""
        if not cn.startswith(pre): continue
        r = "GREEN"
        for k in ("failure", "error"):
            el = tc.find(k)
            if el is not None:
                r = f"RED ({k}) {el.get('type')}: {(el.get('message') or '').replace(chr(10), ' ').strip()[:240]}"
        print(f"ROW {cn}.{tc.get('name') or '<class>'} {r}")
