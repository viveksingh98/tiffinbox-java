#!/usr/bin/env python3
# tc41.py — ev41: one surefire report (TEST-<class>.xml) read: the suite's counts, then ONE line per test case - "pass" or "RED" with the
# failure's message collapsed onto that line (expected vs got, as AssertJ wrote it). Sorted by test name. usage: tc41.py REPORT.xml
import re, sys, xml.etree.ElementTree as ET
p = sys.argv[1]
try:
    s = ET.parse(p).getroot()
except Exception as e:
    print(f"  report: unreadable ({type(e).__name__})"); sys.exit(2)
print(f"  report {s.get('name').split('.')[-1]}: tests {s.get('tests')} · failures {s.get('failures')} · errors {s.get('errors')} · skipped {s.get('skipped')}")
for c in sorted(s.findall('testcase'), key=lambda c: c.get('name')):
    bad = c.find('failure') if c.find('failure') is not None else c.find('error')
    if bad is None:
        print(f"    pass {c.get('name')}")
    else:
        m = re.sub(r'\s+', ' ', bad.get('message') or bad.get('type') or '').strip()
        print(f"    RED  {c.get('name')} :: {bad.tag} {m[:220]}")
