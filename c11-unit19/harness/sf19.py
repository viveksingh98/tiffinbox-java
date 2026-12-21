"""sf19.py TREE [--watch] — Course 11 unit 19 (EV19b 2026-12-21). Surefire XML of every module of TREE, per report folder (surefire-reports =
default-test, surefire-reports-it = container-tests): classes, tests, failures, errors, skipped, the class list's md5 (first 8) and the classes
with a failure or an error; with --watch, for the four classes this lesson reads (the generated contract test, OpenApiSpecTest, the client's
TiffinBoxClientTest and the consumer's ContractStubTest) GREEN / RED and the first line of each failure message. Prints only what the XML says."""
import sys, os, glob, hashlib, re, xml.etree.ElementTree as ET
tree = sys.argv[1]; watch = "--watch" in sys.argv
WATCH = ("ContractVerifierTest", "OpenApiSpecTest", "TiffinBoxClientTest", "ContractStubTest")
EXE = {"surefire-reports": "default-test", "surefire-reports-it": "container-tests"}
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
                msgs = []
                for tc in r.iter("testcase"):
                    for k in ("failure", "error"):
                        x = tc.find(k)
                        if x is not None:
                            cb = [l.strip() for l in (x.text or "").splitlines() if l.strip().startswith("Caused by:")]
                            if cb:   # a context that failed to load: its deepest cause (the message itself names an object id that varies)
                                msgs.append(f"{x.get('type')}, deepest cause: {cb[-1][:300]}")
                            else:
                                m = [l.strip() for l in (x.get("message") or x.text or "").splitlines() if l.strip()]
                                msgs.append(f"{x.get('type')}: {' '.join(m)[:300]}")
                lines.append(f"  {short}: {'RED' if cf + ce else 'GREEN'} ({cf + ce} of {ct})" + "".join(f"\n      {m}" for m in msgs))
        md = hashlib.md5(("\n".join(sorted(names)) + "\n").encode()).hexdigest()[:8]
        print(f"{os.path.basename(mod)} {EXE[d]}: classes {len(fs)} tests {t} failures {f} errors {e} skipped {s} list-md5 {md}"
              + (f" · red classes {len(red)}: {', '.join(red)}" if red else ""))
        for l in lines: print(l)
