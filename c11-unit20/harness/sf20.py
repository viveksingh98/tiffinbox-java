"""sf20.py TREE [--watch] - Course 11 unit 20 (unit 19's sf19.py; changed: the watched classes, and a red verification prints the verifier's
own numbered lines). Surefire XML of every module of TREE, per report folder (surefire-reports = default-test, surefire-reports-it =
container-tests): classes, tests, failures, errors, skipped, the class list's md5 (first 8) and the classes with a failure or an error; with
--watch, for the four classes this lesson reads, GREEN / RED and what the failure says. Prints only what the XML says."""
import sys, os, glob, hashlib, re, xml.etree.ElementTree as ET
tree = sys.argv[1]; watch = "--watch" in sys.argv
WATCH = ("CustomerPactTest", "CustomerPactVerificationTest", "OpenApiSpecTest", "TiffinBoxClientTest")
EXE = {"surefire-reports": "default-test", "surefire-reports-it": "container-tests"}
def says(x):
    text = x.text or ""; num = [re.sub(r"\s+", " ", l.strip()) for l in text.splitlines() if re.match(r"\s*\d+\.\d+\) ", l)]
    if num: return num                                   # Pact's verifier: its numbered mismatches, each as printed
    miss = re.search(r'Did not find a test class method annotated with @State\("[^"]*"\)', text)
    m = " ".join(l.strip() for l in (x.get("message") or text).splitlines() if l.strip())[:300]
    return [f"{x.get('type')}: {m}" + (f" | {miss.group(0)}" if miss else "")]
for mod in sorted(glob.glob(os.path.join(tree, "tiffinbox-*"))):
    for d in ("surefire-reports", "surefire-reports-it"):
        fs = sorted(glob.glob(os.path.join(mod, "target", d, "TEST-*.xml")))
        if not fs: continue
        t = f = e = s = 0; names = []; red = []; lines = []
        for fn in fs:
            r = ET.parse(fn).getroot(); cls = r.get("name"); short = cls.rsplit(".", 1)[-1]
            ct, cf, ce = int(r.get("tests")), int(r.get("failures")), int(r.get("errors"))
            t += ct; f += cf; e += ce; s += int(r.get("skipped", 0)); names.append(cls)
            if cf + ce: red.append(f"{short} {cf + ce}/{ct}")
            if watch and short in WATCH:
                msgs = [m for tc in r.iter("testcase") for k in ("failure", "error") for x in tc.findall(k) for m in says(x)]
                lines.append(f"  {short}: {'RED' if cf + ce else 'GREEN'} ({cf + ce} of {ct})" + "".join(f"\n      {m}" for m in msgs))
        md = hashlib.md5(("\n".join(sorted(names)) + "\n").encode()).hexdigest()[:8]
        print(f"{os.path.basename(mod)} {EXE[d]}: classes {len(fs)} tests {t} failures {f} errors {e} skipped {s} list-md5 {md}"
              + (f" · red classes {len(red)}: {', '.join(red)}" if red else ""))
        for l in lines: print(l)
