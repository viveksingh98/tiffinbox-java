"""c10-unit25/exercise/verdict.py REPORT.xml — each test method's verdict off surefire's XML: green, or FAIL/ERROR with the status it wanted
and got. Called by check.sh; prints one line."""
import re, sys, html
t = open(sys.argv[1]).read()
out = []
for m in re.finditer(r'<testcase name="(\w+)"[^>]*?(/>|>(.*?)</testcase>)', t, re.S):
    name, body = m.group(1), m.group(3) or ""
    f = re.search(r'<(failure|error) message="([^"]*)"', body)
    if not f: out.append(f"{name}:green"); continue
    msg = re.sub(r"\s+", " ", html.unescape(f.group(2)))
    e = re.search(r'expected: (\S+)\s*but was: (\S+)', msg)
    why = f"expected {e.group(1)} but was {e.group(2)}" if e else msg[:80]
    out.append(f"{name}:{'FAIL' if f.group(1) == 'failure' else 'ERROR'} {why}")
print(" " + " ".join(sorted(out)))
