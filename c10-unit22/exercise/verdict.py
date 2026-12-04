"""c10-unit22/exercise/verdict.py REPORT.xml — each test method's verdict off surefire's XML: green, or FAIL/ERROR with the assertion's
expected/actual (a status or an authority name). Called by check.sh; prints one line."""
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
    elif "to contain" in msg:
        miss = re.search(r'could not find the following element\(s\): \[([^\]]*)\]', msg) or re.search(r'not found: \[([^\]]*)\]', msg)
        why = "missing " + (miss.group(1) if miss else "an element")
    elif "not to contain" in msg or "doesNotContain" in msg: why = "contains a forbidden element"
    else: why = msg[:80]
    out.append(f"{name}:{'FAIL' if f.group(1) == 'failure' else 'ERROR'} {why}")
print(" " + " ".join(sorted(out)))   # by method name: the same order every run
