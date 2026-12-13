#!/usr/bin/env python3
"""chk16.py UNITDIR — Course 11 unit 16's checker (chk15's form). Each check reads the shipped captures (.r-*.out, README.md, the harness and
exercise sources, exercise/QUESTION.txt) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing
changed the way a wrong run or a wrong sentence would change it (must be red). Exit 0 only if every check is green on the real text AND red on
its plant. Values are read off the lines (the table's ROW lines per side, the journal's key lists per run, the exercise's two sides per answer),
never a verdict word alone. A plant replaces EVERY copy of its anchor text."""
import glob, importlib.util, os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
CAPS = ("tree", "layout", "mock", "socket", "table", "journal", "exercise", "names", "stale")
REAL = {k: rd(f".r-{k}.out") for k in CAPS + ("scan",)}
REAL["readme"] = rd("README.md")
REAL["question"] = rd("exercise/QUESTION.txt") + rd("exercise/SOLUTION.txt") + rd("exercise/check.sh")
REAL["src"] = "\n".join(f"=== {os.path.relpath(f, u)}\n" + open(f, encoding="utf-8").read()
                        for f in sorted(glob.glob(os.path.join(u, "harness", "**", "*.java"), recursive=True) + glob.glob(os.path.join(u, "exercise", "**", "*.java"), recursive=True)))
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def sub(T, k, a, b):
    assert a in T[k], f"plant anchor not found: {a[:60]}"
    T = dict(T); T[k] = T[k].replace(a, b); return T
def rsub(T, k, rx, b):
    assert re.search(rx, T[k], re.M), f"plant anchor not found: {rx[:60]}"
    T = dict(T); T[k] = re.sub(rx, b, T[k], flags=re.M); return T
def add(T, k, s): T = dict(T); T[k] = T[k] + s; return T
MOCKN, SOCKN = "the mock server", "the loopback server"
def c_tree(T):
    t = T["tree"]; a, b = g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t), g(r"HEAD:c11-unit14/after ([0-9a-f]{40})", t)
    return a and a == b and "equal: yes" in t and "byte for byte (target/ excluded): yes" in t and "0 of before/ after/ present" in t
def c_s1139(T):
    return (re.search(r"package com\.tiffinbox or below: 0 ·", T["tree"]) is not None and "files added under the scratch copy's src/test/java/com/tiffinbox: 0" in T["tree"]
            and not re.search(r"^package com\.tiffinbox", T["src"], re.M) and len(re.findall(r"^package ev16[ht];$", T["src"], re.M)) == 5)
PORTLIT = re.compile(r"InetSocketAddress\([^,]+, *[1-9][0-9]*\)|(127\.0\.0\.1|localhost):[0-9]")
def c_port(T):  # S11.6: nothing binds a fixed port in the test JVM
    return (not PORTLIT.search(T["src"]) and re.search(r"host:digits\): 0 · InetSocketAddress\(\"127\.0\.0\.1\", 0\) lines: (\d+)", T["tree"]) is not None
            and int(g(r'InetSocketAddress\("127\.0\.0\.1", 0\) lines: (\d+)', T["tree"]) or 0) >= 2)
def runs_ok(t): return re.search(r"give the same ROW and EV16 lines: yes", t) is not None
def c_runs(T):
    n = g(r"^runs: (\d+) ·", T["journal"], 1)
    return n is not None and int(n) >= 2 and all(runs_ok(T[k]) for k in ("layout", "mock", "socket", "table", "journal"))
def c_offline(T):
    per = re.findall(r"run-\d+ (\d+)/(\d+)/(\d+) ·", g(r"^runs: .*per run: (.*)$", T["journal"]) or "")
    return len(per) >= 2 and all(d == "0" and l == "0" for _, d, l in per)
L1 = "RED ERROR java.lang.IllegalStateException :: Unable to find a @SpringBootConfiguration by searching packages upwards from the test."
def c_layout(T):
    t = T["layout"]
    return (re.search(r"^  L1 @RestClientTest with no configuration of its own \(ev16t\.NoConfigurationTest\): " + re.escape(L1), t, re.M) is not None
            and re.search(r"^  L2 .*\(ev16h\.ComponentsOnlyTest\): RED ERROR org\.springframework\.beans\.factory\.UnsatisfiedDependencyException :: .*No qualifying bean of type 'ev16h\.MockServerTest\$CustomerReader'", t, re.M) is not None
            and re.search(r"^  L3 the fix .*\(ev16h\.MockServerTest\): GREEN$", t, re.M) is not None)
def c_search(T):
    t = T["layout"]
    return re.search(r"committed sources \(src/\): 0 files · generated sources after the run \(target/generated-sources\): 0 files · main source folder src/main present: no", t) is not None
def c_client(T):
    t = T["layout"]
    return ("the client: ApiApi is generated — tiffinbox-client/target/generated-sources/openapi/src/main/java/com/tiffinbox/client/api/ApiApi.java" in t
            and "ApiApi from tiffinbox-client/target/classes/" in t
            and "EV16 M0 the mock server's request factory in the reader's RestClient: org.springframework.test.web.client.MockRestServiceServer$MockClientHttpRequestFactory" in t
            and "the loopback server's client: request factory org.springframework.http.client.JdkClientHttpRequestFactory" in t)
MROW = {"M2": "java.lang.AssertionError: Request URI expected:<http://tiffinbox.test/api/v1/customers/Ravi> but was:<http://tiffinbox.test/api/v1/customers/Meera>",
        "M3": "java.lang.AssertionError: Further request(s) expected leaving 1 unsatisfied expectation(s). | 0 request(s) executed.",
        "M6": "org.springframework.web.client.ResourceAccessException: I/O error on GET request for \"http://tiffinbox.test/api/v1/customers/Ravi\": simulated by the test"}
def c_mock(T):
    t = T["mock"]
    return all(re.search(rf"^  EV16 {k} the mock server[^:]* :: " + re.escape(v), t, re.M) for k, v in MROW.items()) and "answer 200 Ravi" in t
def rows(t):
    return re.findall(r"^  ROW (.+?) \| (SAME|DIFFERENT) \| class equal (yes|no) · text equal (yes|no) \| mock (\w+): (.*?) \| socket (\w+): (.*)$", t, re.M)
def c_side(T):   # every row's mock cell comes from an M line and its socket cell from an S line
    r = rows(T["table"])
    return len(r) == 4 and all(m.startswith("M") and s.startswith("S") for _, _, _, _, m, _, s, _ in r) and "MISSING" not in T["table"]
def c_same(T):   # a SAME cell's two texts are equal; a DIFFERENT cell's differ - both texts present
    r = rows(T["table"])
    return len(r) == 4 and all(a and b and ((v == "SAME") == (a == b)) and ((te == "yes") == (a == b)) for _, v, _, te, _, a, _, b in r)
def c_rows(T):   # the measured verdicts: three SAME, the stop-reading row DIFFERENT with the test's words vs the cancellation's
    r = {name.split(" (")[0]: (v, ce, a, b) for name, v, ce, _, _, a, _, b in rows(T["table"])}
    st = r.get("the client stops reading")
    return (r.get("the expected request", ("",))[0] == "SAME" and r.get("a 503", ("",))[0] == "SAME" and r.get("a malformed body", ("",))[0] == "SAME"
            and st is not None and st[0] == "DIFFERENT" and st[1] == "yes" and st[2].endswith("simulated by the test") and st[3].endswith("<the cancellation's words>"))
def c_who(T):    # the 503 / malformed rows are raised by RestClient's own code on both sides (RED #8)
    m = re.search(r"503 mock (\S+) · socket (\S+) · malformed mock (\S+) · socket (\S+) - RestClient's own handling", T["table"])
    return m is not None and m.group(1) == m.group(2) and m.group(3) == m.group(4)
def keylists(t, side):
    return re.findall(rf"^  run-\d+ {side}: +keys (\d+) \[([^\]]*)\] · Upgrade (\S+(?: \S+)?) · Connection", t, re.M)
def c_journal(T):  # the count is the list's own length (never typed); the same set in every run; mock 1, socket 7 with Upgrade [h2c]
    t = T["journal"]; ms, ss = keylists(t, "mock"), keylists(t, "socket"); n = int(g(r"^runs: (\d+)", t) or 0)
    if len(ms) != n or len(ss) != n or n < 2: return False
    if any(int(c) != len([x for x in l.split(", ") if x]) for c, l, _ in ms + ss): return False
    if len({l for _, l, _ in ms}) != 1 or len({l for _, l, _ in ss}) != 1: return False
    return (ms[0][0] == "1" and ms[0][1] == "Accept" and ss[0][0] == "7" and "Upgrade" in ss[0][1] and ss[0][2] == "[h2c]"
            and "distinct key sets across the" in t and re.search(r"distinct key sets across the \d+ runs: mock 1 · socket 1", t) is not None)
def c_upgrade(T):
    t = T["journal"]
    return ("request factory org.springframework.http.client.JdkClientHttpRequestFactory · its HttpClient jdk.internal.net.http.HttpClientFacade version HTTP_2" in t
            and re.search(r"EV16 S0 JDK 25 \(.*\) · on this module's test class path: Apache HttpClient 5 absent · Jetty client absent · Reactor Netty absent", t) is not None)
def c_listen(T):
    t = T["socket"]; per = re.findall(r"run-\d+ (\d+) ·", g(r"left after each run \(lsof, by the scratch path\): (.*)$", t) or "")
    return (len(per) >= 2 and all(x == "0" for x in per) and "listeners in this unit's band 22250-22259 now: 0" in t
            and "a connect to the same port: connection refused (java.net.ConnectException)" in t
            and "bound by the JDK on 127.0.0.1:<port> (port 0 asked; a port above 0 read back true)" in t)
def c_s4r(T):    # the S4 situation over fresh clients: ONE class chain (what a test may assert); the words only from the measured set
    m = re.search(r"^  EV16 S4R the loopback server holds the answer, (\d+) fresh servers and clients: class chains (\d+) distinct: \[(.*?)\] · each word after the URL is one of \[Request cancelled, get\]: (\w+)$", T["socket"], re.M)
    return (m is not None and int(m.group(1)) >= 10 and m.group(2) == "1" and m.group(3) == "org.springframework.web.client.ResourceAccessException > java.net.http.HttpTimeoutException"
            and m.group(4) == "true" and "masked <the cancellation's words> in every capture" in T["socket"]
            and "Method java/util/concurrent/CancellationException.getMessage|Method java/net/http/HttpTimeoutException.\"<init>\":(Ljava/lang/String;)V" in T["socket"])
def c_names(T):  # one plain spoken name per side, the same in every printed label (lesson 21)
    m, s = T["mock"], T["socket"]
    ml = re.findall(r"^  EV16 M[1-6] (.*?)[ ,]", m, re.M); sl = re.findall(r"^  EV16 S[1-4] (.*?) (?:answers|holds|,)", s, re.M)
    return (len(ml) >= 6 and all(x.startswith("the") for x in ml) and all(re.match(r"^  EV16 M[1-6] the mock server\b", l) for l in re.findall(r"^  EV16 M[1-6] .*$", m, re.M))
            and len(sl) >= 4 and all(re.match(r"^  EV16 S[1-4] the loopback server\b", l) for l in re.findall(r"^  EV16 S[1-4] .*$", s, re.M)))
# lesson 20 (RED-U15 #205): names a LIVE lesson uses for ANOTHER mechanism - "stub" (Course 3 U14/U15: a test double with a canned answer;
# Course 6 U25/U26 and Course 9 U21: their own HTTP stub server), "strict stub" (Mockito's strictness, Course 3 U15), "fake" (Course 3 U14,
# Course 11 U15), "spy", "real server" (Course 6 U28: TiffinBox on a real Tomcat). Refused in this unit's own files; a quoted LIVE line
# ('NNN:> "…"' or a '   file:NNN:> …' listing in .r-names.out / .r-stale.out) is not this unit's words.
REFUSED = re.compile(r"\b(strict[ -]?stubs?|stubs?|fakes?|spy|spies|real server)\b", re.I)
QUOTED = re.compile(r'^\s*(?:[\w./-]+:)?\d+:>.*$|^NAME ".*$', re.M)
def c_refused(T):
    texts = [T[k] for k in ("layout", "mock", "socket", "table", "journal", "exercise", "readme", "src", "question")]
    return not any(REFUSED.search(QUOTED.sub("", t)) for t in texts) and re.search(r'^NAME "stub": spoken lines [1-9]', T["names"], re.M) is not None
BADV = re.compile(r"faithful|identical behaviou?r|behaves the same|catches nothing|catch nothing|for ever|forever", re.I)
def c_verdicts(T): return not any(BADV.search(T[k]) for k in ("question", "readme", "exercise", "table", "src"))
def c_masks(T):
    return not any(re.search(r"@[0-9a-f]{4,8}\b", T[k]) or re.search(r"(127\.0\.0\.1|localhost):\d", T[k]) or "SHAPE-FAIL" in T[k] for k in CAPS + ("readme",))
DUR = re.compile(r"Time elapsed|\b\d+(\.\d+)?\s?(ms|s|sec|secs|seconds?|minutes?|min)\b|\btook\b|ofMillis\(\d|sleep\(\d", re.I)
def c_nodur(T): return not any(DUR.search(T[k]) for k in CAPS + ("readme",))
def load_dur11():
    b = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
    spec = importlib.util.spec_from_file_location("dur11", os.path.join(b, "dur11.py")); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
try: DUR11 = load_dur11().DUR
except Exception: DUR11 = None
def c_dur11(T):  # dur11 over every student-facing line: QUESTION / SOLUTION / check.sh's verdicts / README prose
    if DUR11 is None: return False
    lines = [l for l in (T["question"] + "\n" + T["readme"]).splitlines() if l.strip()]
    return not any(DUR11.search(l) for l in lines)
def exl(t, name):
    m = re.search(rf"^{re.escape(name)} \(package ev16x\.\w+\) · \[onTheMockServer\] (green|red|none)(?: \([^\n]*?\))? · \[onTheLoopbackServer\] (green|red|none)(?: \(.*\))? -> (SOLVED|NOT SOLVED)", t, re.M)
    return m.groups() if m else None
def c_ex(T):
    t = T["exercise"]; q = T["question"]
    if g(r'^EXERCISE — exercise/check\.sh: ".*" \((\d+) words', t) != "15" or g(r'^the solution, in one sentence: ".*" \((\d+) words', t) != "13": return False
    if exl(t, "shipped") != ("green", "red", "NOT SOLVED") or exl(t, "solution") != ("green", "green", "SOLVED"): return False
    if not re.search(r"^shipped .*\[onTheLoopbackServer\] red \(.*<the cancellation's words>.*to contain: \|   \"simulated\"", t, re.M): return False
    tags = re.findall(r"^(ALSO ACCEPTED|NEAR MISS) \[mock (green|red) · socket (green|red)\] ([a-z0-9-]+) - ", q, re.M)
    for kind, mo, so, name in tags:
        x = exl(t, name)
        if not x or x[0] != mo or x[1] != so or (x[2] == "SOLVED") != (kind == "ALSO ACCEPTED"): return False
    return len(tags) == 6
def c_exboth(T):
    lines = re.findall(r"^(?:shipped|solution|also-[a-z-]+|near-miss-[a-z-]+) \(package ev16x\..*$", T["exercise"], re.M)
    return len(lines) == 8 and all("[onTheMockServer] " in l and "[onTheLoopbackServer] " in l for l in lines)
def c_one(T):    # each answer changes ONE line of the shipped file
    m = g(r"^lines differing from the shipped file \(diff, '<' and '>' lines\): (.*)$", T["exercise"]) or ""
    n = re.findall(r"[a-z-]+ (\d+) ·", m)
    return len(n) == 7 and all(x == "2" for x in n)
def c_scan(T):
    s = T["scan"]
    return re.search(r"^files scanned: \d+ · CLEAN", s, re.M) is not None and "secrets16u exit 0" in s and \
        len(re.findall(r"^plant\d+ -> exit 1 ", s, re.M)) == 10 and re.search(r"^plant0 -> exit 0 ", s, re.M) is not None
def c_stale(T):
    s = T["stale"]
    return (re.search(r'^   \d+:"In the next lesson, Testing HTTP Clients\.$', s, re.M) is not None
            and re.search(r"^      91:> \"One call reads the list .*offer to upgrade to HTTP two", s, re.M) is not None
            and re.search(r"^      137:> \"A copy with the old address fails with the mock server's own message", s, re.M) is not None
            and "NOT MEASURED (NEEDS #2), never shown" in s)
def c_readme(T):
    r = T["readme"]
    return (len(r) > 800 and "WireMock" in r and "NOT MEASURED" in r and "NEEDS #2" in r and "the test's own words" in r
            and all(re.search(rf"`\.r-{k}\.out` `[0-9a-f]{{32}}`", r) for k in CAPS))
CHECKS = [
    ("tree = the anchor (unit 14's after)", c_tree, lambda T: sub(T, "tree", "equal: yes", "equal: no"), "the tree ids differ"),
    ("S11.39 no harness class under com.tiffinbox", c_s1139, lambda T: add(T, "src", "\n=== planted\npackage com.tiffinbox.client;\n@SpringBootConfiguration\nclass SliceConfig {}\n"), "a harness configuration class in com.tiffinbox.client"),
    ("S11.6 no literal port in the harness", c_port, lambda T: add(T, "src", '\n=== planted\nHttpServer.create(new InetSocketAddress("127.0.0.1", 22250), 0);\n'), "a literal port in the harness"),
    ("the runs agree", c_runs, lambda T: sub(T, "journal", "give the same ROW and EV16 lines: yes", "give the same ROW and EV16 lines: no"), "two runs that differ"),
    ("offline, no listener per run", c_offline, lambda T: rsub(T, "journal", r"(run-1 \d+/)0/", r"\g<1>2/"), "a download"),
    ("L: the trap's line + the fix green", c_layout, lambda T: rsub(T, "layout", r"^(  L3 the fix .*): GREEN$", r"\1: RED ERROR x"), "the fix not green"),
    ("L: the trap's line + the fix green", c_layout, lambda T: sub(T, "layout", "by searching packages upwards from the test.", "by searching packages upward from the test."), "the trap's line one character off"),
    ("L: the module has no @SpringBootConfiguration (the search)", c_search, lambda T: sub(T, "layout", "committed sources (src/): 0 files", "committed sources (src/): 1 files"), "a configuration found in the module"),
    ("L: the generated client + each side's factory", c_client, lambda T: sub(T, "layout", "MockRestServiceServer$MockClientHttpRequestFactory", "JdkClientHttpRequestFactory"), "the mock side's factory misnamed"),
    ("M: the mock server's rows as printed", c_mock, lambda T: sub(T, "mock", "but was:<http://tiffinbox.test/api/v1/customers/Meera>", "but was:<http://tiffinbox.test/api/v1/customers/Meer>"), "the failure receipt one character off"),
    ("T: each cell from its own side", c_side, lambda T: rsub(T, "table", r"\| mock M4: ", "| mock S2: "), "a row credited to the wrong side"),
    ("T: a SAME cell's two texts are equal", c_same, lambda T: rsub(T, "table", r"(\| socket S2: [^\n]*)\[no body\]$", r"\1[empty]"), "a SAME cell whose two texts differ"),
    ("T: the measured verdicts", c_rows, lambda T: rsub(T, "table", r"^(  ROW the client stops reading .*?) \| DIFFERENT \| class equal yes · text equal no", r"\1 | SAME | class equal yes · text equal yes"), "the stop-reading row said SAME"),
    ("T: 503 / malformed raised by the client's own code (RED #8)", c_who, lambda T: rsub(T, "table", r"(503 mock \S+ · socket )\S+", r"\1org.springframework.test.web.client.MockRestServiceServer#x"), "the two sides raised by different code"),
    ("H: the journal counted, the same in every run", c_journal, lambda T: rsub(T, "journal", r"^(  run-1 socket: +keys )7 ", r"\g<1>6 "), "the header-key count typed (6 for a list of 7)"),
    ("H: the journal counted, the same in every run", c_journal, lambda T: rsub(T, "journal", r"^(  run-2 socket: +keys )7 \[Accept, ", r"\g<1>6 ["), "the key set differing between runs"),
    ("H: what made the upgrade offer", c_upgrade, lambda T: sub(T, "journal", "version HTTP_2", "version HTTP_1_1"), "the HttpClient's version changed"),
    ("S: port 0, stopped, no listener left", c_listen, lambda T: sub(T, "socket", "connection refused (java.net.ConnectException)", "a connection was ACCEPTED"), "a listener left after the run"),
    ("S4R: one class chain over fresh clients", c_s4r, lambda T: rsub(T, "socket", r"class chains 1 distinct: \[", "class chains 2 distinct: ["), "two class chains"),
    ("lesson 21: one plain name per side", c_names, lambda T: rsub(T, "socket", r"^(  EV16 S3 )the loopback server", r"\1the socket"), "a second name for the loopback side"),
    ("lesson 20: refused names", c_refused, lambda T: add(T, "readme", "\nThe socket stub answers the same request.\n"), "'stub' (another mechanism in Course 3 U14 / Course 6 U25)"),
    ("verdict phrases (RED #8, RED-U14 #194)", c_verdicts, lambda T: add(T, "readme", "\nThe 503 row shows the mock is faithful.\n"), "'faithful'"),
    ("verdict phrases (RED #8, RED-U14 #194)", c_verdicts, lambda T: add(T, "question", "\nThe shipped check catches nothing.\n"), "'catches nothing'"),
    ("verdict phrases (RED #8, RED-U14 #194)", c_verdicts, lambda T: add(T, "readme", "\nIt stays green for ever.\n"), "'for ever'"),
    ("masks: port, identity hash", c_masks, lambda T: add(T, "socket", "http://127.0.0.1:50123/api\n"), "an unmasked port"),
    ("masks: port, identity hash", c_masks, lambda T: add(T, "mock", "ev16h.MockServerTest$CustomerReader@1f68e4e8\n"), "an unmasked identity hash"),
    ("no duration in a capture", c_nodur, lambda T: add(T, "table", "Tests run: 1, Time elapsed: 2.1 s\n"), "a duration word"),
    ("dur11 = 0 over the student-facing lines", c_dur11, lambda T: add(T, "question", "\nThe loopback server waits two seconds before it answers.\n"), "a duration phrase in QUESTION.txt"),
    ("X1: each answer's two sides vs QUESTION.txt", c_ex, lambda T: sub(T, "question", "NEAR MISS [mock green · socket red] near-miss-root-cause-socket-timeout", "NEAR MISS [mock green · socket green] near-miss-root-cause-socket-timeout"), "a verdict untrue to its socket line"),
    ("X1: each answer's two sides vs QUESTION.txt", c_ex, lambda T: rsub(T, "exercise", r"^(near-miss-socket-cause-class .*) -> NOT SOLVED.*$", r"\1 -> SOLVED"), "a near miss read as SOLVED"),
    ("X1: both sides read", c_exboth, lambda T: rsub(T, "exercise", r"^(shipped \(package ev16x\.broken\) · \[onTheMockServer\] green) · \[onTheLoopbackServer\] red(?: \([^\n]*\))?", r"\1"), "one side read alone"),
    ("X1: one thing changed per answer", c_one, lambda T: rsub(T, "exercise", r"(near-miss-socket-cause-class )2 ·", r"\g<1>4 ·"), "an answer changing two lines"),
    ("scan + secrets", c_scan, lambda T: sub(T, "scan", "secrets16u exit 0", "secrets16u exit 1"), "secrets exit 1"),
    ("stale hunt", c_stale, lambda T: rsub(T, "stale", r"^      137:> [^\n]*\n", ""), "Course 9 U10's mock-server line not listed"),
    ("README", c_readme, lambda T: dict(T, readme=T["readme"].replace("NOT MEASURED", "measured")), "WireMock no longer said NOT MEASURED"),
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
print(f"chk16: {ok}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(0 if ok == len(CHECKS) else 1)
