#!/usr/bin/env python3
"""sf09.py REPORTSDIR — Course 11 unit 09: Surefire's own XML reports, read per class (never the console, where another context's
asynchronous Lettuce reconnect lines can land): 'CLASS <name> tests N failures F errors E', and per red test 'RED <class>.<method> <type>'
plus each 'Caused by:' line of its trace that is not a Spring beans wrapper (sorted, unique, cut at 200), ids and hashes masked."""
import glob, os, re, sys
import xml.etree.ElementTree as ET
def mask(s):
    s = re.sub(r"@[0-9a-f]{6,8}\b", "@<hash>", s)
    s = re.sub(r"(localhost|127\.0\.0\.1):[0-9]+", r"\1:<port>", s)
    return s
for f in sorted(glob.glob(os.path.join(sys.argv[1], "TEST-*.xml"))):
    r = ET.parse(f).getroot()
    print(f"CLASS {r.get('name')} tests {r.get('tests')} failures {r.get('failures')} errors {r.get('errors')} skipped {r.get('skipped')}")
    for tc in r.iter("testcase"):
        for kind in ("error", "failure"):
            for e in tc.findall(kind):
                print(f"RED {tc.get('classname')}.{tc.get('name')} {kind} {e.get('type')}")
                causes = set()
                for l in (e.text or "").splitlines():
                    if l.startswith("Caused by: ") and "org.springframework.beans." not in l:
                        causes.add(mask(l[len("Caused by: "):])[:200])
                for c in sorted(causes):
                    print(f"CAUSE {tc.get('classname')}: {c}")
