"""rows14.py XMLDIR PREFIX... — one line per test METHOD from Surefire's XML (classes whose name starts with a PREFIX): green, or
FAILURE / ERROR with the exception type and the message's first 200 characters (whitespace joined). Intentional reds make Maven exit 1, so
results are read here, per method, never from the exit."""
import glob, re, sys, xml.etree.ElementTree as ET
d = sys.argv[1]; pre = tuple(sys.argv[2:])
for x in sorted(glob.glob(f"{d}/TEST-*.xml")):
    r = ET.parse(x).getroot()
    if not r.get("name", "").startswith(pre): continue
    for tc in r.iter("testcase"):
        v = "green"
        for k in ("failure", "error"):
            el = tc.find(k)
            if el is not None:
                msg = re.sub(r"[ \t\r\n]+", " ", el.get("message") or "").strip()[:200]
                v = k.upper() + " " + str(el.get("type")) + ": " + msg
        print(f"ROW {tc.get('classname')}.{tc.get('name')} {v}")
