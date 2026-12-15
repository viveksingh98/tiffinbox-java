"""sf23.py <reports dir> — sums Surefire XML (testsuite tests/failures/errors/skipped/flakes) and lists failing/flaky test ids + first message line."""
import sys, os, glob, xml.etree.ElementTree as ET
d = sys.argv[1]; T = F = E = Sk = Fl = 0; bad = []
for p in sorted(glob.glob(os.path.join(d, "TEST-*.xml"))):
    r = ET.parse(p).getroot()
    T += int(r.get("tests", 0)); F += int(r.get("failures", 0)); E += int(r.get("errors", 0)); Sk += int(r.get("skipped", 0))
    for tc in r.iter("testcase"):
        tid = tc.get("classname", "") + "#" + tc.get("name", "")
        for kind in ("failure", "error"):
            for x in tc.findall(kind):
                bad.append(f"{kind.upper()} {tid} {(x.get('message') or '').splitlines()[0][:120] if x.get('message') else ''}")
        fl = tc.findall("flakyFailure") + tc.findall("flakyError")
        if fl:
            Fl += 1; bad.append(f"FLAKY {tid} x{len(fl)}")
print(f"tests={T} failures={F} errors={E} skipped={Sk} flakes={Fl}" + ("" if not bad else " | " + " | ".join(bad)))
