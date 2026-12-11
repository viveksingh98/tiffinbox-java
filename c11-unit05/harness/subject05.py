#!/usr/bin/env python3
"""subject05.py REPORTS [LOG] — Course 11 unit 05, L3 "by subject": a NAME rule, labelled as one. A test class is counted "security by
name" when its simple name contains one of WORDS (case-sensitive, as Java names are written). The word list is printed first; the rule
reads ONLY the class name and the report's test count — it never decides a layer (L1 reads the layer off the census). With LOG, the
matched classes are printed beside the layer the census gives them (harness/layers05.py's rule), so the two kinds of grouping stay apart.
PLANT=word drops the last word in memory (the count must move)."""
import glob, os, re, subprocess, sys
import xml.etree.ElementTree as E
WORDS = ["Authority", "Authorization", "Csrf", "Directory", "Hardening", "Login", "Logout", "Mfa", "OAuth2", "Oidc", "OneTimeCode",
         "Opaque", "Owner", "Passkey", "RateLimit", "RememberMe", "ResourceServer", "Security", "Session", "Tls"]
if os.environ.get("PLANT") == "word":
    WORDS = WORDS[:-1]
R = {}
for f in glob.glob(os.path.join(sys.argv[1], "TEST-*.xml")):
    r = E.parse(f).getroot(); R[r.get("name").rsplit(".", 1)[1]] = int(r.get("tests"))
print(f"the NAME rule (a name rule, not a layer): a class counts when its simple name contains one of these {len(WORDS)} words: {' '.join(WORDS)}")
m = sorted(k for k in R if any(w in k for w in WORDS))
lay = {}
if len(sys.argv) > 2:
    here = os.path.dirname(os.path.abspath(__file__))
    out = subprocess.run([sys.executable, "-I", "-B", os.path.join(here, "layers05.py"), sys.argv[2], sys.argv[1]], capture_output=True, text=True,
                         env={k: v for k, v in os.environ.items() if k != "PLANT"}).stdout
    for l in out.splitlines():
        x = re.match(r"^  (\w+) · \d+ · \S+ · .* · (no context|minimal context|slice|full MOCK|full RANDOM_PORT)$", l)
        if x: lay[x.group(1)] = x.group(2)
for k in m:
    w = [x for x in WORDS if x in k]
    print(f"  {k} · {R[k]} · word {'+'.join(w)}" + (f" · its layer by the census: {lay.get(k, '?')}" if lay else ""))
print(f"BY NAME: {len(m)} classes / {sum(R[k] for k in m)} tests of {len(R)} / {sum(R.values())} (the name rule above)")
if lay:
    by = {}
    for k in m: by.setdefault(lay.get(k, "?"), [0, 0]); by[lay.get(k, "?")][0] += 1; by[lay.get(k, "?")][1] += R[k]
    print("BY NAME, spread over the census layers: " + " · ".join(f"{L} {c}/{t}" for L, (c, t) in sorted(by.items())))
