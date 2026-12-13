#!/usr/bin/env python3
"""chk12.py UNITDIR — Course 11 unit 12's checker (chk11's form). Each check reads the shipped captures (.r-*.out, README.md, the harness and
exercise sources) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong
run would change it (must be red). A check that cannot fail, or cannot tell its plant from the real thing, fails this checker. Exit 0 only if
every check is green on the real text AND red on its plant. Values are read off the lines (requests, contexts, byte counts, the K rows' verdicts,
the exercise's two runs), never a verdict word alone (SOLVED is re-derived from the fields printed beside it)."""
import glob, os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "json", "rows", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
REAL["src"] = "\n".join(f"=== {os.path.relpath(f, u)}\n" + open(f, encoding="utf-8").read()
                        for f in sorted(glob.glob(os.path.join(u, "harness", "**", "*.java"), recursive=True) + glob.glob(os.path.join(u, "exercise", "**", "*.java"), recursive=True)))
J_RED = {"j1RedWrongPath": 'No value at JSON path "$[0].nam"', "j2RedIndexPastTheEnd": 'No value at JSON path "$[5].name"',
         "j3RedWrongValue": 'JSON path "$[0].name" expected:<Meera> but was:<Ravi>'}
K_EXPECT = {"K1": "GREEN", "K2": "RED", "K3": "GREEN", "K4": "RED", "K5": "GREEN", "K6": "GREEN", "K7": "RED", "K8": "RED", "K9": "GREEN",
            "K10": "GREEN", "K11": "RED", "K12": "RED"}
K_SIB = {"K1": "K2", "K3": "K4", "K5": "K4", "K6": "K7", "K9": "K12", "K10": "K12"}   # every green row's red sibling: input that could differ
HARNESS_LABEL = "(this test's properties, not TiffinBox's)"
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found: {a[:60]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def dline(t, row, side):
    return g(rf"^  EV12 {row} \[{side}\] ctx=(\S+) req=([^·]+) · (.*)$", t) and re.search(rf"^  EV12 {row} \[{side}\] ctx=(\S+) req=([^·]+) · (.*)$", t, re.M).groups()
def c_tree(T):
    t = T["tree"]; return ("equal: yes" in t and "byte for byte (target/ excluded): yes" in t and
                           g(r"MockMvcVsSocketTest, SessionCookieSameSiteTest\): (\d+)$", t) == "0" and g(r"named by this unit's files: (\d+)$", t) == "0")
def c_s1139(T):                # S11.39: no harness / exercise class in com.tiffinbox, no configuration class among them (sources AND the tree line)
    src = T["src"]
    pk = re.findall(r"^package (\S+);", src, re.M)
    ok_src = pk and all(not p.startswith("com.tiffinbox") for p in pk) and not re.search(r"^\s*@(Test)?Configuration\b|^\s*@Component\b", src, re.M)
    t = T["tree"]
    return bool(ok_src) and g(r"package com\.tiffinbox or below: (\d+)", t) == "0" and g(r"\(@Configuration, @TestConfiguration, @Component\): (\d+)", t) == "0" \
        and g(r"src/test/java/com/tiffinbox: (\d+)$", t) == "0"
def c_runs(T):                 # three runs, the masked bodies identical, in both captures
    return all(g(r"^MVC runs (\d+)", T[k]) == "3" and g(r"identical in all \d+: (yes|no)$", T[k]) == "yes" for k in ("json", "rows"))
def c_j(T):                    # J: green, then each red with its exact line, read from Surefire's summary (FAILLINE) - byte for byte
    t = T["json"]
    if not re.search(r'^  EV12 J0 GREEN jsonPath\("\$\[0\]\.name"\)\.value\("Ravi"\) · jsonPath\("\$\.length\(\)"\)\.value\(2\)$', t, re.M): return False
    fl = dict(re.findall(r"^  FAILLINE MockMvcVsSocketTest\.(\w+):\d+ (.*)$", t, re.M))
    reds = set(re.findall(r"^  RED ev12h\.MockMvcVsSocketTest\.(\w+) <<< FAILURE!$", t, re.M))
    return fl == J_RED and reds == set(J_RED) and g(r"Tests run: (\d+), Failures: (\d+).* -- in ev12h\.MockMvcVsSocketTest$", t) == "6" \
        and g(r"Tests run: \d+, Failures: (\d+).* -- in ev12h\.MockMvcVsSocketTest", t) == "3"
def krows(t):
    return {m.group(1): m.group(2) for m in re.finditer(r"^  EV12 (K\d+) value\((?:Object|Matcher)\) \S+ (GREEN|RED)\b", t, re.M)}
def c_k(T):                    # K: each row's verdict as measured, and every green row has its red sibling (S11.40, lesson 7)
    k = krows(T["json"])
    return k == K_EXPECT and all(k.get(a) == "GREEN" and k.get(b) == "RED" for a, b in K_SIB.items())
def c_pairs(T):                # D1-D4: both sides in the capture, the same request text; the raw comparison yes in all three runs
    t = T["rows"]
    for row in ("D1", "D2", "D3", "D4"):
        a, b = dline(t, row, "MockMvc"), dline(t, row, "socket")
        if not a or not b or a[0] != b[0] or a[1] != b[1]: return False
    rl = re.findall(r"^ROWS mvc-\d one context, one request \(.*\): (.*)$", t, re.M)
    return len(rl) == 3 and all(r == "D1 yes D2 yes D3 yes D4 yes" for r in rl)
def c_d2label(T):              # D2 is the HARNESS's row: both lines carry the two keys and the label
    t = T["rows"]
    return all(HARNESS_LABEL in (dline(t, "D2", s) or ("", "", ""))[2] and "server.compression.enabled=true min-response-size=1" in (dline(t, "D2", s) or ("", "", ""))[2] for s in ("MockMvc", "socket"))
def c_values(T):               # the four rows' values, read off the lines
    t = T["rows"]; v = lambda r, s: (dline(t, r, s) or ("", "", ""))[2]
    return ("THREW jakarta.servlet.ServletException" in v("D1", "MockMvc") and "status 500 body keys [timestamp, status, error, path]" in v("D1", "socket")
            and re.search(r"Content-Encoding null body bytes (\d+)$", v("D2", "MockMvc")) and re.search(r"Content-Encoding gzip body bytes (\d+)$", v("D2", "socket"))
            and int(g(r"bytes (\d+)$", v("D2", "socket"))) < int(g(r"bytes (\d+)$", v("D2", "MockMvc")))
            and "Set-Cookie [] cookies 0" in v("D3", "MockMvc") and "Set-Cookie [JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax]" in v("D3", "socket")
            and "Location /login " in v("D3", "MockMvc") and "Location http://127.0.0.1:<port>/login " in v("D3", "socket")
            and re.search(r"body bytes (\d+) Content-Length null$", v("D4", "MockMvc")) and re.search(r"body bytes 0 Content-Length (\d+)$", v("D4", "socket"))
            and g(r"body bytes (\d+) Content-Length null$", v("D4", "MockMvc")) == g(r"body bytes 0 Content-Length (\d+)$", v("D4", "socket")))
def c_samesite_src(T):         # where SameSite=Lax comes from: TiffinBox's application.yaml (read by the test), and without it Tomcat's default has none
    return ("same-site = lax · first property source holding it: Config resource 'class path resource [application.yaml]'" in T["rows"]
            and re.search(r"\[removed\] Set-Cookie \[JSESSIONID=<masked>; Path=/; HttpOnly\] ", T["exercise"]) is not None)
def c_control(T):              # 'equal' is said only beside a header that DOES differ (input that could differ), compared by text
    t = T["rows"]; eq = g(r"^  EV12 C1 security headers compared \((\d+) names .* equal by text: (yes|no)$", t, 2)
    only = g(r"^  EV12 C2 .* only on the socket \[([^\]]*)\]", t)
    return eq == "yes" and bool(only)
def c_masks(T):
    for k in ("json", "rows", "exercise"):
        t = T[k]
        if re.search(r"(127\.0\.0\.1|localhost):\d", t) or re.search(r"JSESSIONID=[0-9A-F]{8}", t) or re.search(r"ctx=[0-9a-f]", t) or "SHAPE-FAIL" in t \
           or re.search(r'"timestamp":"\d', t): return False
    return True
DUR = re.compile(r"Time elapsed|\b\d+(\.\d+)?\s?(ms|s|sec|secs|seconds?|minutes?|min)\b|\btook\b", re.I)
def c_nodur(T):
    return not any(DUR.search(T[k]) for k in ("tree", "json", "rows", "exercise", "stale", "readme"))
def exl(t, name):
    m = re.search(rf"^{re.escape(name)} \(package ev12x\.(\w+)\) · \[shipped\] Set-Cookie (.*?) · test (green|red) · \[removed\] Set-Cookie (.*?) · test (green|red) -> (SOLVED|NOT SOLVED.*)$", t, re.M)
    return m.groups() if m else None
def solved(x):                 # re-derived: green as shipped on a cookie WITH SameSite=Lax; red with it removed, the cookie printed without SameSite
    _, sc1, v1, sc2, v2, _ = x
    return v1 == "green" and "SameSite=Lax" in sc1 and v2 == "red" and "JSESSIONID=" in sc2 and "SameSite" not in sc2
def c_ex(T):
    t = T["exercise"]; q = g(r'^EXERCISE — exercise/check\.sh: "(.*)" \((\d+) words by wc -w\)$', t)
    n = g(r'^EXERCISE — exercise/check\.sh: ".*" \((\d+) words by wc -w\)$', t)
    if not q or len(q.split()) != int(n) or int(n) > 25: return False
    want = {"shipped": False, "solution": True, "near-miss-weakened": False, "near-miss-httponly": False, "near-miss-mockmvc-exists": False}
    for name, sv in want.items():
        x = exl(t, name)
        if not x or solved(x) != sv or (x[5] == "SOLVED") != sv: return False
    return exl(t, "shipped")[2] == "green" and exl(t, "shipped")[4] == "green"      # the broken test: green both ways - a check that cannot fail
def c_offline(T):
    ds = re.findall(r"Downloading from (\d+)", T["json"] + T["rows"] + T["exercise"])
    return len(ds) >= 3 and all(d == "0" for d in ds)
def c_scan(T):
    s = T["scan"]
    return re.search(r"^files scanned: \d+ · CLEAN", s, re.M) is not None and "secrets12u exit 0" in s and \
        len(re.findall(r"^plant\d+ -> exit 1 ", s, re.M)) == 10 and re.search(r"^plant0 -> exit 0 ", s, re.M) is not None
BAD = ["MockMvc does not check the type", "JSONPath checks the type", "Tomcat compresses the answer", "the same as a real request", "MockMvc starts no server"]
def c_readme(T):
    r = T["readme"]; return len(r) > 500 and not any(b.lower() in r.lower() for b in BAD) and "(this test's properties, not TiffinBox's)" in r
def c_stale(T):
    s = T["stale"]; return re.search(r"^   116:MockMvc is Spring's request simulator: ", s, re.M) is not None and "In the next lesson, MockMvc." in s
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "equal: yes", "equal: no"), "the tree ids differ"),
    ("S11.39 no harness class under com.tiffinbox", c_s1139, lambda T: dict(T, src=T["src"] + "\n=== planted\npackage com.tiffinbox.web;\n@Configuration\nclass FakeRepoConfig {}\n"), "a harness @Configuration class in com.tiffinbox.web"),
    ("three runs", c_runs, lambda T: sub(T, "rows", "identical in all 3: yes", "identical in all 3: no"), "the runs differ"),
    ("J green + reds", c_j, lambda T: sub(T, "json", 'No value at JSON path "$[0].nam"\n', 'No value at JSON path "$[0].nan"\n'), "a red line one character off"),
    ("K verdicts + siblings", c_k, lambda T: dict(T, json=re.sub(r"^  EV12 K2 [^\n]*\n", "", T["json"], flags=re.M)), "value(\"2\") with no red sibling (K2 removed)"),
    ("D rows: one request", c_pairs, lambda T: sub(T, "rows", "EV12 D2 [socket] ctx=<ctx> req=GET /customers [", "EV12 D2 [socket] ctx=<ctx> req=GET /customers?page=2 ["), "the socket side from a different request"),
    ("D2 harness label", c_d2label, lambda T: dict(T, rows=T["rows"].replace(" " + HARNESS_LABEL, "")), "the compression row without its harness label"),
    ("row values", c_values, lambda T: sub(T, "rows", "Set-Cookie [] cookies 0", "Set-Cookie [JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax] cookies 1"), "MockMvc shown setting the cookie"),
    ("SameSite's source", c_samesite_src, lambda T: sub(T, "rows", "first property source holding it: Config resource 'class path resource [application.yaml]'", "first property source holding it: absent"), "the property's source not read"),
    ("control: equal beside a difference", c_control, lambda T: dict(T, rows=re.sub(r"only on the socket \[[^\]]*\]", "only on the socket []", T["rows"])), "'equal' with no header that differs"),
    ("masks: port", c_masks, lambda T: sub(T, "rows", "127.0.0.1:<port>", "127.0.0.1:50123"), "an unmasked port"),
    ("masks: session id", c_masks, lambda T: sub(T, "rows", "JSESSIONID=<masked>", "JSESSIONID=" + "A1B2C3D4" * 4), "an unmasked session id"),
    ("no duration", c_nodur, lambda T: dict(T, json=T["json"] + "Tests run: 6, Failures: 3, Time elapsed: 9.1 s\n"), "a duration word"),
    ("X1 exercise", c_ex, lambda T: dict(T, exercise=re.sub(r"^(solution \(package ev12x\.solution\) .* \[removed\] Set-Cookie .*? · test )red", r"\1green", T["exercise"], flags=re.M)), "the solution green with the attribute removed"),
    ("X1 exercise", c_ex, lambda T: dict(T, exercise=re.sub(r"^(near-miss-weakened .*) -> NOT SOLVED.*$", r"\1 -> SOLVED", T["exercise"], flags=re.M)), "the weakened near miss read as SOLVED"),
    ("X1 exercise", c_ex, lambda T: dict(T, exercise=re.sub(r'^(EXERCISE — exercise/check\.sh: ")(.*)(" \()18( words)', r"\1\2 Do it now, please, before the next run, thanks.\3" + "26" + r"\4", T["exercise"], flags=re.M)), "a 26-word question"),
    ("offline", c_offline, lambda T: sub(T, "json", "Downloading from 0", "Downloading from 3"), "a download"),
    ("scan + secrets", c_scan, lambda T: sub(T, "scan", "secrets12u exit 0", "secrets12u exit 1"), "secrets exit 1"),
    ("README phrases", c_readme, lambda T: dict(T, readme=T["readme"] + "\nMockMvc does not check the type.\n"), "'MockMvc does not check the type'"),
    ("stale hunt", c_stale, lambda T: dict(T, stale=re.sub(r"^   116:MockMvc is[^\n]*\n", "", T["stale"], flags=re.M)), "Course 6's gloss line not read"),
]
ok = 0
for name, fn, plant, what in CHECKS:
    try: real = bool(fn(REAL))
    except Exception as e: real = False
    try: pl = bool(fn(plant(REAL)))
    except AssertionError as e: pl = None
    except Exception: pl = False
    good = real and pl is False
    ok += good
    print(f"{'OK  ' if good else 'FAIL'} {name} (plant: {what}): real {'green' if real else 'RED'} · plant {'RED' if pl is False else ('GREEN' if pl else 'ANCHOR MISSING')}")
print(f"chk12: {ok}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(0 if ok == len(CHECKS) else 1)
