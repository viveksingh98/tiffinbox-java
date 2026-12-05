"""c10-unit23/exercise/verdict.py REPORT.xml — each test method's verdict off surefire's XML: green, or FAIL/ERROR with what the assertion
wanted (the Location's start or a parameter it must carry) — never the whole Location. Called by check.sh; prints one line."""
import re, sys, html
t = open(sys.argv[1]).read()
out = []
for m in re.finditer(r'<testcase name="(\w+)"[^>]*?(/>|>(.*?)</testcase>)', t, re.S):
    name, body = m.group(1), m.group(3) or ""
    f = re.search(r'<(failure|error) message="([^"]*)"', body)
    if not f: out.append(f"{name}:green"); continue
    msg = re.sub(r"\s+", " ", html.unescape(f.group(2)))
    e = re.search(r'expected: (\S+)\s*but was: (\S+)', msg)
    if e: why = f"expected {e.group(1)} but was {e.group(2)}"
    elif "to start with" in msg:
        a = re.search(r'Expecting actual: "([^"?]*)', msg); why = "Location not the provider's logout (it starts " + (a.group(1) if a else "?") + ")"
    elif "to contain" in msg:
        w = re.search(r'to contain: "([^"=]*=)', msg); why = "Location missing " + (w.group(1) if w else "a parameter")
    else: why = msg[:80]
    out.append(f"{name}:{'FAIL' if f.group(1) == 'failure' else 'ERROR'} {why}")
print(" " + " ".join(sorted(out)))
