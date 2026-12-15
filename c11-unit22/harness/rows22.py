"""rows22.py XMLDIR total|red|assert — Course 11 unit 22: from one run's Surefire XML: 'total' -> 'classes C · tests T · F f · E e'; 'red' -> one
line per failing or erroring test: 'RED Class#method (failure|error, its type)' + the first 120 characters of the message for a class other than the fields test (whose list varies per run: its ASSERT line carries it); 'assert' -> the fields test's namesOnly assertion as the
shipped test prints it: the first two names of the actual list and the expected start (masked by the caller)."""
import sys, glob, os, re, xml.etree.ElementTree as ET
d, mode = sys.argv[1], sys.argv[2]; c = t = f = e = 0; bad = []; asr = []
for fn in sorted(glob.glob(os.path.join(d, "TEST-*.xml"))):
    r = ET.parse(fn).getroot(); c += 1; t += int(r.get("tests")); f += int(r.get("failures")); e += int(r.get("errors"))
    for tc in r.iter("testcase"):
        for k in ("failure", "error"):
            x = tc.find(k)
            if x is not None:
                m = " ".join((x.get("message") or x.get("type") or "").split())
                bad.append(f"RED {tc.get('classname').split('.')[-1]}#{tc.get('name')} ({k}, {(x.get('type') or '?').split('.')[-1]})" + (f": {m[:120]}" if not tc.get("classname").endswith(".CustomerFieldsTest") else ""))
                if tc.get("classname").endswith(".CustomerFieldsTest") and tc.get("name") == "namesOnly":
                    a = re.search(r'Expecting actual: "(\[\{"name":"[^"]*"\},\{"name":"[^"]*"\})', m); s = re.search(r'to start with: "([^"]*(?:"[^"]*)*?\})"', m)
                    st = (x.text or "").splitlines(); at = [l.strip() for l in st if "CustomerFieldsTest.java" in l][:2]
                    at2 = ' <- '.join(re.sub(r'^at com[.]tiffinbox[.]web[.]', '', l) for l in at)
                    asr.append(f"ASSERT CustomerFieldsTest#namesOnly: actual starts {a.group(1) if a else '?'}… · expected to start with {s.group(1) if s else '?'} · at {at2}")
NL = chr(10)
print(f"classes {c} · tests {t} · F {f} · E {e}" if mode == "total" else NL.join(bad if mode == "red" else asr))
