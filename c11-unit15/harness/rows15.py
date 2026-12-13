"""rows15.py XMLDIR RUN [PREFIX] - Course 11 unit 15: one line per test METHOD read from Surefire's XML reports (never the console's
per-class line, which attributes the 9 MockFakeTest methods to the @Nested class - the hazard; this prints the XML's own classname
beside each method). A failure's message is AssertJ's multi-line text joined by ' | ' (DETAIL), an object's identity hash masked.
Python 3.9+ standard library only; run with -I -B."""
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

xmldir, run = Path(sys.argv[1]), sys.argv[2]
prefix = sys.argv[3] if len(sys.argv) > 3 else "ev15"


def clean(s):
    s = (s or "").replace("\r", "")
    s = " | ".join(x.rstrip() for x in s.split("\n") if x.strip())
    s = re.sub(r"@[0-9a-f]{4,8}\b", "@<hash>", s)
    return s[:500]


for f in sorted(xmldir.glob("TEST-%s*.xml" % prefix)):
    root = ET.parse(f).getroot()
    for tc in root.iter("testcase"):
        fail = tc.find("failure")
        err = tc.find("error")
        bad = fail if fail is not None else err
        if bad is None:
            print("ROW %s %s#%s [xml classname %s · file %s] GREEN" % (run, root.get("name"), tc.get("name"), tc.get("classname"), f.name))
        else:
            kind = "FAILURE" if fail is not None else "ERROR"
            print("ROW %s %s#%s [xml classname %s · file %s] RED %s %s :: %s" % (
                run, root.get("name"), tc.get("name"), tc.get("classname"), f.name, kind, bad.get("type"), clean(bad.get("message"))))
