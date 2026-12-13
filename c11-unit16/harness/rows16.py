"""rows16.py XMLDIR RUN [PREFIX] - Course 11 unit 16: one line per test METHOD read from Surefire's XML reports (unit 15's rows15.py; never the console's
per-class line, which attributes a class-level error to the class itself; this prints the XML's own classname
beside each method). A failure's message is AssertJ's multi-line text joined by ' | ' (DETAIL), an object's identity hash masked.
Python 3.9+ standard library only; run with -I -B."""
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

xmldir, run = Path(sys.argv[1]), sys.argv[2]
prefix = sys.argv[3] if len(sys.argv) > 3 else "ev16"


def clean(s):
    s = (s or "").replace("\r", "")
    s = " | ".join(x.rstrip() for x in s.split("\n") if x.strip())
    s = re.sub(r"@[0-9a-f]{4,8}\b", "@<hash>", s)
    s = re.sub(r"(127\.0\.0\.1|localhost):\d+", r"\1:<port>", s)
    # the cancellation's words vary run to run (EV16a: "Request cancelled" / "get"): masked BEFORE the cut, so the cut falls in the same place
    # (EV16a's trial 1: masked after the cut, a 'get' run cut the same row 14 characters later)
    s = re.sub(r'(127\.0\.0\.1:<port>/api/v1/customers/[A-Za-z]+"): (Request cancelled|get)', r"\1: <the cancellation's words>", s)
    s = re.sub(r"(HttpTimeoutException): (Request cancelled|get)( |$)", r"\1: <the cancellation's words>\3", s)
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
