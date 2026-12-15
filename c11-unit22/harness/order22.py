"""order22.py SCRATCH HARNESS — writes harness/order-record.txt's body from EV22b's batch runs ob-k (before) / oa-k (after), k = 1..30 in pair
order. Per run, from its own log and XML: the seed Surefire printed, feed@ / fields@ = the 1-based positions of FeedTest's and CustomerFieldsTest's
'Running' lines, red / green, the red test ids. A run without MAVEN-EXIT or with fewer than 197 tests is EXCLUDED (listed). The bound and Fisher's
p are computed by the filed commands (order-prereg.txt) and printed with the command."""
import os, re, sys, glob, subprocess, xml.etree.ElementTree as ET
P, H = sys.argv[1], sys.argv[2]
def one(n):
    L = os.path.join(P, "logs", n + ".log")
    if not os.path.exists(L): return None
    t = open(L, errors="replace").read()
    if "MAVEN-EXIT" not in t: return dict(n=n, ex="no MAVEN-EXIT (killed or running)")
    o = [l.split()[2] for l in t.splitlines() if l.startswith("[INFO] Running com")]
    fe = o.index("com.tiffinbox.web.FeedTest") + 1 if "com.tiffinbox.web.FeedTest" in o else None
    fi = o.index("com.tiffinbox.web.CustomerFieldsTest") + 1 if "com.tiffinbox.web.CustomerFieldsTest" in o else None
    sd = re.search(r"runOrder\.random\.seed=(\d+)", t); tests = bad = 0; reds = []
    for x in glob.glob(os.path.join(P, "xml", n, "TEST-*.xml")):
        r = ET.parse(x).getroot(); tests += int(r.get("tests")); bad += int(r.get("failures")) + int(r.get("errors"))
        for tc in r.iter("testcase"):
            if tc.find("failure") is not None or tc.find("error") is not None: reds.append(tc.get("classname").split(".")[-1] + "#" + tc.get("name"))
    d = dict(n=n, seed=sd.group(1) if sd else "none", fe=fe, fi=fi, tests=tests, bad=bad, reds=sorted(reds), classes=len(o))
    if tests != 197: d["ex"] = f"incomplete: tests {tests}"
    return d
runs = {"b": [], "a": []}; ex = []
for k in range(1, 31):
    for s in ("b", "a"):
        d = one(f"o{s}-{k}")
        if d is None: continue
        if "ex" in d: ex.append(d); continue
        runs[s].append(d)
def rel(d): return "feed-before-fields" if d["fe"] and d["fi"] and d["fe"] < d["fi"] else "fields-before-feed"
for k in range(1, 31):
    for s in ("b", "a"):
        for d in runs[s]:
            if d["n"] == f"o{s}-{k}":
                print(f"{d['n']} seed {d['seed']} · classes run {d['classes']} · feed@{d['fe']} fields@{d['fi']} {rel(d)} {'RED' if d['bad'] else 'green'} · tests {d['tests']} · red {d['bad']}" + (f" · reds {' '.join(d['reds'])}" if d["reds"] else ""))
for d in ex: print(f"EXCLUDED {d['n']}: {d['ex']}")
side = {"b": "before/", "a": "after/"}; N = {}; RD = {}
for s in ("b", "a"):
    rs = runs[s]; N[s] = len(rs); RD[s] = sum(1 for d in rs if d["bad"])
    c = lambda f, r: sum(1 for d in rs if rel(d) == f and bool(d["bad"]) == r)
    print(f"TALLY {side[s]} complete runs {len(rs)} · red {RD[s]} · green {len(rs) - RD[s]}")
    print(f"TWO-BY-TWO {side[s]} feed-before-fields & red {c('feed-before-fields', True)} · feed-before-fields & green {c('feed-before-fields', False)} · fields-before-feed & red {c('fields-before-feed', True)} · fields-before-feed & green {c('fields-before-feed', False)}")
    rset = sorted({x for d in rs for x in d["reds"]}); print(f"REDS {side[s]} test ids red in any run: {' '.join(rset) if rset else 'none'}")
for s in ("b", "a"):
    if RD[s] == 0 and N[s]:
        cmd = f"python3 -c 'N={N[s]}; print(round(1-0.05**(1/N),4))'"; v = subprocess.run(["python3", "-c", f"N={N[s]}; print(round(1-0.05**(1/N),4))"], capture_output=True, text=True).stdout.strip()
        print(f"BOUND {side[s]} 0 red of {N[s]}: one-sided 95 % upper bound {v} (command: {cmd})")
f = subprocess.run(["python3", "-I", os.path.join(H, "fisher.py"), str(RD["b"]), str(N["b"]), str(RD["a"]), str(N["a"])], capture_output=True, text=True).stdout.strip()
print(f"{f} (command: python3 -I harness/fisher.py {RD['b']} {N['b']} {RD['a']} {N['a']})")
print(f"RUNS the record's runs per side: before {N['b']}, after {N['a']} - N = 30 per side was the design; a smaller N is said with ITS bound, never 30")
