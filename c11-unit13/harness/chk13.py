#!/usr/bin/env python3
"""chk13.py UNITDIR — Course 11 unit 13's checker (chk12's form). Each check reads the shipped captures (.r-*.out, README.md, the harness and
exercise sources) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong
run would change it (must be red). Exit 0 only if every check is green on the real text AND red on its plant. Values are read off the lines
(failure lines per client and method, the K rows' verdicts per run, the class lookups, the exercise's two runs), never a verdict word alone."""
import glob, os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "clients", "k", "t", "w", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
REAL["src"] = "\n".join(f"=== {os.path.relpath(f, u)}\n" + open(f, encoding="utf-8").read()
                        for f in sorted(glob.glob(os.path.join(u, "harness", "**", "*.java"), recursive=True) + glob.glob(os.path.join(u, "exercise", "**", "*.java"), recursive=True)))
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found: {a[:60]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
CAPS = ("tree", "clients", "k", "t", "w", "exercise", "stale")
# ---- A/B/C: each failing method, the client it belongs to, and the text that client prints (Surefire FAILLINE or, for AssertJ's multi-line
# messages, the DETAIL line). A method's text found under another client's method = a failure credited to the wrong client.
MV_VAL = 'JSON path "$[0].name" expected:<Meera> but was:<Ravi>'; NOPATH = 'No value at JSON path "$[0].nam"'
ABC = {"a1MockMvcWrongValue": ("F", MV_VAL), "a2MockMvcTesterWrongValue": ("D", 'expected: "Meera" |  but was: "Ravi"'),
       "a3RestTestClientServerWrongValue": ("F", MV_VAL), "a4RestTestClientMockMvcWrongValue": ("F", MV_VAL),
       "b1MockMvcWrongPath": ("F", NOPATH), "b2MockMvcTesterWrongPath": ("D", 'To match JSON path: |   "$[0].nam"'),
       "b3RestTestClientServerWrongPath": ("F", NOPATH), "b4RestTestClientMockMvcWrongPath": ("F", NOPATH),
       "c1MockMvcWrongStatus": ("F", "Status expected:<201> but was:<200>"), "c2MockMvcTesterWrongStatus": ("D", "[HTTP status code] | expected: 201 |  but was: 200"),
       "c3RestTestClientServerWrongStatus": ("F", "Status expected:<201 CREATED> but was:<200 OK>"), "c4RestTestClientMockMvcWrongStatus": ("F", "Status expected:<201 CREATED> but was:<200 OK>")}
def c_abc(T):
    t = T["clients"]
    fl = {m: r for m, r in re.findall(r"^  FAILLINE ThreeClientsTest\.(\w+):\d+(?:->mvcExpect:\d+)? ?(.*)$", t, re.M)}
    dt = {m: r for m, r in re.findall(r"^  DETAIL ev13h\.ThreeClientsTest\.(\w+) <<< FAILURE! :: (.*)$", t, re.M)}
    for m, (kind, txt) in ABC.items():
        got = fl.get(m) if kind == "F" else dt.get(m)
        if got is None or (got.strip() != txt if kind == "F" else txt not in got): return False
    reds = set(re.findall(r"^  RED ev13h\.ThreeClientsTest\.(\w+) <<< FAILURE!$", t, re.M))
    return reds == set(ABC) and g(r"Tests run: (\d+), Failures: \d+.* -- in ev13h\.ThreeClientsTest$", t) == "15" and g(r"Tests run: \d+, Failures: (\d+).* -- in ev13h\.ThreeClientsTest$", t) == "12"
def c_classes(T):              # the class each client comes from and its jar, the started server's class, the two bindings - read, not typed
    t = T["clients"]
    jar = lambda c: g(rf"^  EV13 CLASS {re.escape(c)} from (\S+)$", t)
    return (jar("org.springframework.test.web.servlet.MockMvc") == jar("org.springframework.test.web.servlet.assertj.MockMvcTester") ==
            jar("org.springframework.test.web.servlet.client.RestTestClient") == "spring-test-7.0.11.jar"
            and g(r"started web server (\S+) ctx=", t) == "org.springframework.boot.tomcat.TomcatWebServer"
            and re.search(r"^  EV13 BIND RestTestClient \(server, @AutoConfigureRestTestClient\) .* request URL http://localhost:<port>/customers$", t, re.M) is not None
            and re.search(r"^  EV13 BIND RestTestClient \(RestTestClient\.bindTo\(mvc\)\) .* request URL /customers$", t, re.M) is not None
            and "bindTo(MockMvc)" in (g(r"^  EV13 BINDINGS .*: \[(.*)\]$", t) or "") and "bindToServer()" in (g(r"^  EV13 BINDINGS .*: \[(.*)\]$", t) or ""))
def krows(t):
    return {(m.group(1), m.group(2)): (m.group(3), m.group(4), m.group(5)) for m in re.finditer(r"^  \[(number|string)\] (K\d+) \[([^\]]+)\] (.*?) (GREEN|RED)\b", t, re.M)}
def srcrows(src):
    out = {}
    for m in re.finditer(r'k\("(K\d+)", "([^"]+)", "((?:[^"\\]|\\.)*)", \(\) -> (.*)\);$', src, re.M):
        out[m.group(1)] = (m.group(2), m.group(3).replace('\\"', '"'), m.group(4))
    return out
K_NUM = {"K01": "GREEN", "K02": "RED", "K03": "GREEN", "K04": "RED", "K05": "GREEN", "K06": "RED", "K07": "GREEN", "K08": "RED", "K09": "GREEN",
         "K10": "RED", "K11": "GREEN", "K12": "RED", "K13": "RED", "K14": "GREEN", "K15": "RED", "K16": "GREEN", "K17": "GREEN",
         "K18": "GREEN", "K19": "RED", "K20": "GREEN", "K21": "RED", "K22": "GREEN", "K23": "GREEN", "K24": "GREEN", "K25": "RED"}
K_STR = dict(K_NUM, K08="GREEN", K09="RED", K10="GREEN", K11="RED", K14="RED", K15="GREEN", K22="RED")
def c_k(T):                    # each row's verdict per run as measured; every green row has a red row of the same client and path in the same run
    k = krows(T["k"])
    if {i: v[2] for (r, i), v in k.items() if r == "number"} != K_NUM or {i: v[2] for (r, i), v in k.items() if r == "string"} != K_STR: return False
    for run in ("number", "string"):
        grp = {}
        for (r, i), (cl, call, v) in k.items():
            if r == run: grp.setdefault((cl, call.split(")")[0]), set()).add(v)
        if any("GREEN" in vs and "RED" not in vs for vs in grp.values()): return False
    return True
def c_klabel(T):               # each K row's label = the call its source line runs (BLUE's NOTED half of RED #7: the K5 label)
    s = srcrows(T["src"]); k = krows(T["k"])
    if len(s) != 25: return False
    for (r, i), (cl, call, v) in k.items():
        if i not in s or s[i][0] != cl or s[i][1] != call or call not in s[i][2]: return False
    return k.get(("number", "K05"), ("", "", ""))[1] == 'jsonPath("$[0].mealsPerDay").value(2L)'
def c_t(T):                    # TestRestTemplate: two set-ups, each line labelled with its set-up and "this tree's class path"
    t = T["t"]
    a = g(r"^  EV13 T0 \[TestRestTemplate, set-up: no auto-configuration named; this tree's class path\] .* TestRestTemplate beans (\d+)$", t)
    b = re.search(r"^  EV13 T0b \[TestRestTemplate, set-up: no auto-configuration named; this tree's class path\] org\.springframework\.beans\.factory\.NoSuchBeanDefinitionException: ", t, re.M)
    c = re.search(r"^  T1 \[TestRestTemplate, set-up: @AutoConfigureTestRestTemplate; this tree's class path\] .*: Caused by: java\.lang\.NoClassDefFoundError: org/springframework/boot/restclient/RestTemplateBuilder$", t, re.M)
    return a == "0" and b is not None and c is not None and re.search(r"Tests run: 1, Failures: 0, Errors: 1.* -- in ev13h\.TestRestTemplateAutoConfiguredTest$", t, re.M) is not None
def c_w(T):                    # WebTestClient at the pin: compiles, fails at run time with the exact line, 0 spring-webflux jars by two commands
    t = T["w"]
    jar = lambda c: g(rf"^  EV13 W0 CLASS {re.escape(c)} from (\S+)$", t)
    ok = (jar("org.springframework.test.web.reactive.server.WebTestClient") == "spring-test-7.0.11.jar" and jar("org.springframework.test.web.servlet.client.MockMvcWebTestClient") == "spring-test-7.0.11.jar"
          and jar("org.springframework.http.client.reactive.JdkClientHttpConnector") == "spring-web-7.0.11.jar")
    sf = g(r"surefire\.test\.class\.path\): \d+ entries · spring-webflux jars (\d+)$", t); dp = g(r"entries \d+ · spring-webflux jars (\d+) ·", t)
    fails = re.findall(r"^  FAILLINE WebTestClientAtThePinTest\.(w[12]\w+):\d+ » IllegalState To use WebTestClient, please add spring-webflux to the test classpath\.$", t, re.M)
    return ok and sf == "0" and dp == "0" and len(fails) == 2 and "  EV13 W3 GREEN [RestTestClient, bindToServer]" in t \
        and re.search(r"^  FRAME \(×\d+, [^)]*\) org\.springframework\.test\.web\.reactive\.server\.DefaultWebTestClientBuilder\.<init>\(DefaultWebTestClientBuilder\.java:\d+\)$", t, re.M) is not None \
        and "package org.springframework.web.reactive.function.client.WebClient does not exist" in t
def c_offpin(T):               # S11.42: no off-pin version or the off-pin trial's file anywhere shipped
    return not any(re.search(r"7\.0\.8\b|r13w|OFFPIN|S3pWebFlux", T[k]) for k in CAPS + ("readme", "src"))
def c_s1139(T):
    src = T["src"]; pk = re.findall(r"^package (\S+);", src, re.M)
    ok_src = pk and all(not p.startswith("com.tiffinbox") for p in pk) and not re.search(r"^\s*@(Test)?Configuration\b|^\s*@Component\b", src, re.M)
    t = T["tree"]
    return bool(ok_src) and g(r"package com\.tiffinbox or below: (\d+)", t) == "0" and g(r"\(@Configuration, @TestConfiguration, @Component\): (\d+)", t) == "0" \
        and g(r"src/test/java/com/tiffinbox: (\d+)$", t) == "0"
def c_tree(T):
    t = T["tree"]; return "equal: yes" in t and "byte for byte (target/ excluded): yes" in t and g(r"WebTestClientAtThePinTest\): (\d+)$", t) == "0" and g(r"named by this unit's files: (\d+)$", t) == "0"
def c_runs(T):
    return all(g(r"^MVC runs (\d+)", T[k]) == "3" and g(r"identical in all \d+: (yes|no)$", T[k]) == "yes" for k in ("clients", "t", "w")) and "x-number agrees: yes" in T["k"]
def c_same(T):
    return all(re.search(r"the same files as EV13a's runs: yes$", T[k], re.M) for k in ("clients", "k"))
def c_masks(T):
    for k in CAPS:
        t = T[k]
        if re.search(r"(127\.0\.0\.1|localhost):\d", t) or re.search(r"ctx=[0-9a-f]", t) or "SHAPE-FAIL" in t or re.search(r"(Configuration|AppClassLoader)@[0-9a-f]", t): return False
    return True
DUR = re.compile(r"Time elapsed|\b\d+(\.\d+)?\s?(ms|s|sec|secs|seconds?|minutes?|min)\b|\btook\b", re.I)
def c_nodur(T): return not any(DUR.search(T[k]) for k in CAPS + ("readme",))
def exl(t, name):
    m = re.search(rf"^{re.escape(name)} \(package ev13x\.(\w+)\) · \[number\] mealsPerDay (\S+) · test (green|red|none) · \[string\] mealsPerDay (\S+) · test (green|red|none) -> (SOLVED|NOT SOLVED.*)$", t, re.M)
    return m.groups() if m else None
def solved(x): _, j1, v1, j2, v2, _ = x; return j1 == "2" and v1 == "green" and j2 == '"2"' and v2 == "red"
def c_ex(T):
    t = T["exercise"]; q = g(r'^EXERCISE — exercise/check\.sh: "(.*)" \((\d+) words by wc -w\)$', t); n = g(r'^EXERCISE — exercise/check\.sh: ".*" \((\d+) words by wc -w\)$', t)
    if not q or len(q.split()) != int(n) or int(n) > 25: return False
    want = {"shipped": False, "solution": True, "also-solved-value-is-2": True, "near-miss-value-2": False, "near-miss-value-2.0": False, "near-miss-tester-string": False}
    for name, sv in want.items():
        x = exl(t, name)
        if not x or solved(x) != sv or (x[5] == "SOLVED") != sv: return False
    s = exl(t, "shipped"); return s[2] == "green" and s[4] == "green"
def c_offline(T):
    ds = re.findall(r"Downloading from (\d+)", "".join(T[k] for k in ("clients", "k", "w", "exercise")))
    return len(ds) >= 6 and all(d == "0" for d in ds)
def c_scan(T):
    s = T["scan"]
    return re.search(r"^files scanned: \d+ · CLEAN", s, re.M) is not None and "secrets13u exit 0" in s and \
        len(re.findall(r"^plant\d+ -> exit 1 ", s, re.M)) == 10 and re.search(r"^plant0 -> exit 0 ", s, re.M) is not None
BAD = ["only MockMvcTester refuses", "MockMvc does not check the type", "JSONPath checks the type", "MockMvc says two equals the string two",
       "WebTestClient works", "Tomcat's default", "the same as a real request"]
def c_readme(T):
    r = T["readme"]; return len(r) > 500 and not any(b.lower() in r.lower() for b in BAD) and "this tree's class path" in r
def c_stale(T):
    s = T["stale"]
    return re.search(r"^   138:TestRestTemplate won't start here: it needs Boot's RestClient module\.$", s, re.M) is not None and "In the next lesson, MockMvcTester and WebTestClient." in s
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "equal: yes", "equal: no"), "the tree ids differ"),
    ("S11.39 no harness class under com.tiffinbox", c_s1139, lambda T: dict(T, src=T["src"] + "\n=== planted\npackage com.tiffinbox.web;\n@Configuration\nclass FakeRepoConfig {}\n"), "a harness @Configuration class in com.tiffinbox.web"),
    ("three runs", c_runs, lambda T: sub(T, "clients", "identical in all 3: yes", "identical in all 3: no"), "the runs differ"),
    ("the same harness files", c_same, lambda T: sub(T, "k", "the same files as EV13a's runs: yes", "the same files as EV13a's runs: no"), "a harness file changed after EV13a"),
    ("A/B/C per client", c_abc, lambda T: dict(T, clients=re.sub(r"^(  FAILLINE ThreeClientsTest\.c1MockMvcWrongStatus:\S+ ).*$", r"\1Status expected:<201 CREATED> but was:<200 OK>", T["clients"], flags=re.M)), "RestTestClient's status line credited to MockMvc"),
    ("A/B/C per client", c_abc, lambda T: sub(T, "clients", 'No value at JSON path "$[0].nam"\n', 'No value at JSON path "$[0].nan"\n'), "a red line one character off"),
    ("class, jar, server, bindings", c_classes, lambda T: sub(T, "clients", "started web server org.springframework.boot.tomcat.TomcatWebServer", "started web server (none)"), "no started server class printed"),
    ("K verdicts + red siblings", c_k, lambda T: dict(T, k=re.sub(r"^  \[number\] K25 [^\n]*\n", "", T["k"], flags=re.M)), "RestTestClient (MockMvc)'s green K24 with no red sibling"),
    ("K labels = the calls run", c_klabel, lambda T: sub(T, "k", '[number] K05 [MockMvc] jsonPath("$[0].mealsPerDay").value(2L)', '[number] K05 [MockMvc] jsonPath("$[0].name").value(2)'), "the probe's K5 label (names the wrong call)"),
    ("TestRestTemplate set-ups", c_t, lambda T: sub(T, "t", "set-up: @AutoConfigureTestRestTemplate; this tree's class path]", "set-up: @AutoConfigureTestRestTemplate]"), "a TestRestTemplate line without its set-up label"),
    ("WebTestClient at the pin", c_w, lambda T: dict(T, w=re.sub(r"spring-webflux jars 0", "spring-webflux jars 1", T["w"], count=1)), "a webflux jar on the class path (count 1)"),
    ("off-pin (S11.42)", c_offpin, lambda T: dict(T, w=T["w"] + "spring-webflux 7.0.8 green\n"), "an off-pin 7.0.8 line"),
    ("masks: port", c_masks, lambda T: sub(T, "clients", "localhost:<port>", "localhost:50123"), "an unmasked port"),
    ("masks: identity hash", c_masks, lambda T: dict(T, t=T["t"] + "WebMergedContextConfiguration@1f68e4e8\n"), "an unmasked identity hash"),
    ("no duration", c_nodur, lambda T: dict(T, clients=T["clients"] + "Tests run: 15, Failures: 12, Time elapsed: 9.1 s\n"), "a duration word"),
    ("X1 exercise", c_ex, lambda T: dict(T, exercise=re.sub(r'^(solution \(package ev13x\.solution\) .* \[string\] mealsPerDay "2" · test )red', r"\1green", T["exercise"], flags=re.M)), "the solution green on the string"),
    ("X1 exercise", c_ex, lambda T: dict(T, exercise=re.sub(r"^(near-miss-value-2 .*) -> NOT SOLVED.*$", r"\1 -> SOLVED", T["exercise"], flags=re.M)), "value(2) read as SOLVED"),
    ("X1 exercise", c_ex, lambda T: dict(T, exercise=re.sub(r'^(EXERCISE — exercise/check\.sh: ")(.*)(" \()14( words)', r"\1\2 Do it now, please, before the next run, and say why, thanks.\3" + "26" + r"\4", T["exercise"], flags=re.M)), "a 26-word question"),
    ("offline", c_offline, lambda T: sub(T, "clients", "Downloading from 0", "Downloading from 3"), "a download"),
    ("scan + secrets", c_scan, lambda T: sub(T, "scan", "secrets13u exit 0", "secrets13u exit 1"), "secrets exit 1"),
    ("README phrases", c_readme, lambda T: dict(T, readme=T["readme"] + "\nOnly MockMvcTester refuses the string.\n"), "'only MockMvcTester refuses'"),
    ("stale hunt", c_stale, lambda T: dict(T, stale=re.sub(r"^   138:TestRestTemplate[^\n]*\n", "", T["stale"], flags=re.M)), "Course 6's :138 line not read"),
]
ok = 0
for name, fn, plant, what in CHECKS:
    try: real = bool(fn(REAL))
    except Exception: real = False
    try: pl = bool(fn(plant(REAL)))
    except AssertionError: pl = None
    except Exception: pl = False
    good = real and pl is False; ok += good
    print(f"{'OK  ' if good else 'FAIL'} {name} (plant: {what}): real {'green' if real else 'RED'} · plant {'RED' if pl is False else ('GREEN' if pl else 'ANCHOR MISSING')}")
print(f"chk13: {ok}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(0 if ok == len(CHECKS) else 1)
