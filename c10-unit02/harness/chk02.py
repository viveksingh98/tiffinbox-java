#!/usr/bin/env python3
"""c10-unit02/harness/chk02.py — the course's harness, never TiffinBox's. The checker of unit 02's captures.
  chk02.py check NAME FILE   the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk02.py selftest DIR      every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused) —
                             each check can fail, and it distinguishes the fact it names from its neighbour
  chk02.py surefire TREE     per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk02.py cdp EVENTS.json   the visit Chrome made (cdp.mjs's Network events): each URL's status, by request
  chk02.py netlog NETLOG PORT  Chrome's NetLog: URL requests by host class, TCP connects off 127.0.0.1"""
import glob, json, os, re, sys
import xml.etree.ElementTree as ET

def blocks(t):
    out = []; cur = None
    for l in t.splitlines():
        if l.startswith("== "):
            cur = [l]; out.append(cur)
        elif cur is not None:
            cur.append(l)
    return out

def status(b):
    m = re.match(r"== .* -> (\d{3})", b[0]); return m.group(1) if m else "?"

def F(cond, fact, fails, seen):
    seen.append(("ok  " if cond else "FAIL") + " " + fact)
    if not cond: fails.append(fact)

def c_tests(t, f, s):
    secs = dict(re.findall(r"^-- (\w+) \(mvn[^\n]*\n((?:(?!^-- ).*\n?)*)", t, re.M))
    def tot(name, mod):
        m = re.search(rf"^   {mod}: tests (\d+) · failures (\d+) · errors (\d+)", secs.get(name, ""), re.M)
        return tuple(map(int, m.groups())) if m else None
    F(tot("before", "tiffinbox-web") == (95, 0, 0) and tot("before", "tiffinbox-client") == (6, 0, 0), "before/: web 95 / 0, client 6 / 0", f, s)
    a = tot("A", "tiffinbox-web"); F(a is not None and a[1] + a[2] == 29, f"A (the starter alone): 29 red in web (read {a})", f, s)
    F(len(re.findall(r"^     red class", secs.get("A", ""), re.M)) == 5, "A: 5 classes red", f, s)
    b = tot("B", "tiffinbox-web"); F(b is not None and b[1] + b[2] == 42, f"B (both starters): 42 red in web (read {b})", f, s)
    F(re.search(r"red class TiffinBoxWebTest: 13 ", secs.get("B", "")) is not None, "B: TiffinBoxWebTest 13 red", f, s)
    F("Async" in secs.get("B", ""), "B: 'Async not started' named", f, s)
    F(tot("after", "tiffinbox-web") == (95, 0, 0) and tot("after", "tiffinbox-client") == (6, 0, 0), "after/: web 95 / 0, client 6 / 0", f, s)
    p = tot("P", "tiffinbox-web"); F(p is not None and p[1] + p[2] == 23, f"P (no CSRF line): 23 red (read {p})", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(re.search(r"Tests run: 95, Failures: 0, Errors: 0", t) is not None and re.search(r"Tests run: 14, Failures: 0, Errors: 0", t) is not None
      and re.search(r"Tests run: 6, Failures: 0, Errors: 0", t) is not None, "verify: 95 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"2128[0-9]", t) is None, "no 2128x port", f, s)
    F(re.search(r"BOOT-INF/lib: before 167 · after 172", t) is not None, "BOOT-INF/lib 167 -> 172", f, s)
    m = re.search(r"^before/: (\d+ \w+) · the set-up commit's c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = the set-up commit's tree", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F("R.605 grep over" in t and re.search(r": 0 line\(s\) disable or ignore CSRF", t) is not None, "R.605: 0 test lines disable CSRF", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)

def c_before(t, f, s):
    F("the seven 466c20ed7e0d5439cb052f32ce09de1b" in t, "before/ seven 466c20ed…", f, s)
    F("the old surface 9ae1ea6dc871572f273d2e1cdcf5f877 (13 requests)" in t, "before/ old surface 9ae1ea6d… (13)", f, s)
    F("Course 9's API surface 92ee56fc4f9350e011b8731a9c61f067 (10 requests)" in t, "before/ API surface 92ee56fc… (10)", f, s)
    F("-> 200 839\nbody md5 87df349ae83a86f946fe185e5931153f" in t and "-> 200 1022\nbody md5 1073b51db599ca5a419d5ad6bcdcbeae" in t, "before/ pages 87df349a… / 1073b51d…", f, s)

def c_start(t, f, s):
    F(re.search(r"level WARN · logger \.s\.a\.UserDetailsServiceAutoConfiguration · text: Using generated security password: <secret> · the value 36 characters", t) is not None, "the generated line: WARN, Boot's logger, masked, 36 characters", f, s)
    F("its occurrences in the JVM log: 1" in t, "the value once in the log", f, s)
    F("secrets/generated: mode 600" in t, "the value's file 600", f, s)
    F(re.search(r"one chain: 1 'Will secure' line · filters in it: 17", t) is not None, "one chain, 17 filters", f, s)
    F(re.search(r"^   ManagementWebSecurityAutoConfiguration matched:", t, re.M) is not None, "Actuator's chain matched", f, s)
    F(re.search(r"^   ServletWebSecurityAutoConfiguration\.SecurityFilterChainConfiguration:$", t, re.M) is not None, "SecurityFilterChainConfiguration did not match", f, s)
    F("name=springSecurityFilterChain" in t and "order=-100 name=springSecurityFilterChain" in t, "the chain's servlet filter at -100", f, s)
    F(re.search(r"PROBE multipart maxFileSize=1048576 maxRequestSize=10485760", t) is not None, "the limits off the harness bean (1 MiB / 10 MiB)", f, s)

def c_anon(t, f, s):
    b = blocks(t); st = [status(x) for x in b]
    F(len(b) == 42, f"42 requests (read {len(b)})", f, s)
    c = {k: st.count(k) for k in ("401", "200", "302", "304", "413")}
    F((c["401"], c["200"], c["302"], c["304"], c["413"]) == (34, 4, 3, 0, 1), f"401/200/302/304/413 = 34/4/3/0/1 (read {c})", f, s)
    u = [x for x in b if status(x) == "401"]
    ck = [x for x in u if any(l.startswith("Set-Cookie: JSESSIONID=") for l in x)]
    F(len(ck) == 33, f"33 of the 34 401s set a session (read {len(ck)})", f, s)
    no = [x[0] for x in u if x not in ck]
    F(len(no) == 1 and "GET /dashboard (Accept: application/json)" in no[0], f"the one without: the JSON /dashboard (read {no})", f, s)
    F(all(any(l.startswith('WWW-Authenticate: Basic realm="Realm"') for l in x) for x in u), "every 401 of the 34 carries WWW-Authenticate: Basic", f, s)
    F(all(any(l == "body: " for l in x) for x in u), "the 34 401 bodies empty", f, s)
    loc = [l for x in b if status(x) == "302" for l in x if l.startswith("Location:")]
    F(len(loc) == 3 and all(l in ("Location: http://127.0.0.1:<port>/login",) for l in loc[:2]), f"302s: Location absolute http://127.0.0.1:<port>/login (read {loc})", f, s)
    big = [x for x in b if status(x) == "413"]
    F(len(big) == 1 and "over-limit" in big[0][0] and any("Payload Too Large" in l for l in big[0]) and any("CsrfFilter.doFilterInternal" in l for l in big[0]), "the import 413: Tomcat's page, parsed in CsrfFilter (S10.29)", f, s)
    F(sum(1 for l in t.splitlines() if "PROBE handler-ran" in l) == 0, "TiffinBox's handlers ran 0 times (BasicErrorController included)", f, s)
    ok = {x[0].split(" -> ")[0][3:] for x in b if status(x) == "200"}
    F(ok == {"GET /actuator/health", "GET /actuator/health/readiness", "GET /login", "OPTIONS /customers (preflight from http://evil.test:21419, PUT)"}, f"the 200s: health, readiness, /login, the preflight (read {sorted(ok)})", f, s)

def c_anonhtml(t, f, s):
    b = blocks(t)
    F(len(b) == 42, f"42 requests with Accept: text/html (read {len(b)})", f, s)
    F(sum(1 for l in t.splitlines() if "PROBE handler-ran" in l) == 0, "TiffinBox's handlers ran 0 times", f, s)
    h = [x for x in b if x[0].startswith("== GET /actuator/health ->")]
    F(len(h) == 1 and status(h[0]) == "406", "health under Accept: text/html -> 406", f, s)

def c_shutdown(t, f, s):
    F(re.search(r"^== POST /shutdown with the token alone .* -> 401$", t, re.M) is not None, "the token alone -> 401", f, s)
    F("Invalid CSRF token" in t, "REQUEST: CsrfFilter refused it", f, s)
    F("entry point" in t, "ERROR: the entry point answered", f, s)
    F("the JVM still running after it: yes" in t, "the JVM still running", f, s)

def c_stop(t, f, s):
    F("the token POST answered 401" in t, "Course 9's token stop answered 401", f, s)
    F("(SIGTERM sent at poll 120); exit 143; anon stopped by its recorded pid (SIGTERM)" in t, "Course 9's fallback SIGTERM: exit 143", f, s)
    F("stopped by its recorded pid (SIGTERM)" in t and "SIGTERM at poll 120 reached (the JVM outlived 119 polls of 0.05 s): 1" in t, "Course 9's tbstop fell back to SIGTERM at poll 120", f, s)
    F(re.search(r"stop10 stopped by SIGTERM \(exit 143\)", t) is not None, "Course 10's stop: SIGTERM, exit 143", f, s)
    F("Course 10's stop: Commencing graceful shutdown|Graceful shutdown complete" in t, "Boot's two graceful lines", f, s)

def c_csrf(t, f, s):
    F(re.search(r"_csrf fields 1 · length 96 · alphabet \[A-Za-z0-9_-\] only: True", t) is not None, "obtain: one field, 96 characters, base64url", f, s)
    F("the token file: mode 600" in t and "JSESSIONID in the jar: 1" in t, "the token file 600, one session in the jar", f, s)
    m1 = re.search(r"^\(1\) .* -> 201 · rows (\d+) -> (\d+)", t, re.M); F(bool(m1) and int(m1.group(2)) == int(m1.group(1)) + 1, "(1) with the token: 201, +1 row", f, s)
    m2 = re.search(r"^\(2\) .* -> 401 · WWW-Authenticate: (\S*).* · rows (\d+) -> (\d+)", t, re.M); F(bool(m2) and m2.group(2) == m2.group(3), "(2) no token, same credential: 401, +0 rows", f, s)
    F(re.search(r"^\(3\) .* -> 201", t, re.M) is not None and re.search(r"^\(4\) .* -> 200", t, re.M) is not None, "(3) the token survives a write · (4) the import with the header 200", f, s)
    pl = re.findall(r"^plant (\w+): exit (\d+) · 'CSRF token missing — write not sent' · new access-log lines (\d+)", t, re.M)
    F(len(pl) == 4 and all(e == "1" and n == "0" for _, e, n in pl), f"four plants: exit 1, nothing sent (read {pl})", f, s)
    F(re.search(r"holding the token's value 0$", t, re.M) is not None and re.search(r"naming the header file's path [1-9]", t) is not None, "ps shows the file's path, never the value", f, s)

def c_sevensigned(t, f, s):
    F("md5 466c20ed7e0d5439cb052f32ce09de1b · requests 7 · access lines carrying the .curlrc's agent 7" in t, "the seven signed in = before/'s 466c20ed…, 7 of 7 through the .curlrc", f, s)
    F(re.search(r"security lines naming Boot's user [1-9]", t) is not None, "the principal named in the security log", f, s)
    F("the seven's POST /shutdown stopped the JVM: yes" in t, "its POST /shutdown stopped the JVM", f, s)

def c_sevenanon(t, f, s):
    F(len(re.findall(r"^absent ", t, re.M)) == 4 and "PRESENT" not in t, "no default curl config at the four places", f, s)
    F("md5 afd26892351d115929c67e0244e57d08" in t, "the anonymous seven afd26892…", f, s)
    lines = [l for l in t.splitlines() if re.match(r"^(GET|POST) ", l)]
    F(len(lines) == 7 and all(" -> 401" in l for l in lines), "7 of 7 answered 401", f, s)
    F("still running after its POST /shutdown: yes" in t, "the JVM still running", f, s)

def c_surfaces(t, f, s):
    m = re.search(r"start A 21410 (\w+) · start B 21412 (\w+) · EQUAL", t); F(m is not None, "the API surface signed in equal on two ports, two starts", f, s)
    F(re.search(r"the old surface \w+ \(13 requests\) against before/'s 9ae1ea6dc871572f273d2e1cdcf5f877", t) is not None, "the old surface signed in, 13 requests, against 9ae1ea6d…", f, s)
    F(re.search(r"after: == GET /dashboard \(Accept: text/html\) -> 200 1022 .*\n.*body md5 1073b51db599ca5a419d5ad6bcdcbeae · _csrf fields 0 body md5 1073b51db599ca5a419d5ad6bcdcbeae · _csrf fields 0", t) is not None, "/dashboard equal", f, s)
    F(re.search(r"body md5 87df349ae83a86f946fe185e5931153f · _csrf fields 0 body md5 \w+ · _csrf fields 1", t) is not None, "/customers/new moved by the hidden field (1)", f, s)
    F(re.search(r"GET /css/tiffinbox-<md5>\.css: HTTP/1\.1 200[^\n]*max-age=31536000", t) is not None and re.search(r"If-Modified-Since its Last-Modified: HTTP/1\.1 304", t) is not None, "the stylesheet keeps max-age=31536000 and its 304", f, s)
    F(re.search(r"GET /api/v1/customers/Ravi: HTTP/1\.1 200[^\n]*no-store[^\n]*|GET /api/v1/customers/Ravi: HTTP/1\.1 200[^\n]*ETag", t) is not None and re.search(r"If-None-Match its ETag: HTTP/1\.1 304", t) is not None, "the ETag route: 200 with its ETag, then 304", f, s)
    F(len(re.findall(r"^   1[03] > (Cache-Control|Expires|Pragma|X-Content-Type-Options|X-Frame-Options|X-XSS-Protection)", t, re.M)) >= 6, "Spring Security's header lines named in the moved lines", f, s)

def c_key(t, f, s):
    st = re.findall(r"^#\d Boot's user \+ the token, key stored: (\d+) .* handler-ran lines (\d+)", t, re.M)
    F(len(st) == 3 and all(a == "201" and b == "1" for a, b in st), f"3 stores signed in: 201, the handler ran (read {st})", f, s)
    r1 = re.findall(r"^#\d the same key replayed ANONYMOUSLY with an anonymous session's CSRF token: (\d+) .*body (\d+)$", t, re.M)
    r2 = re.findall(r"^#\d the same key replayed anonymously, NO token: (\d+) .*body (\d+)$", t, re.M)
    F(len(r1) == 3 and all(a == "401" and b == "0" for a, b in r1), "anonymous + token: 401 ×3, no stored answer", f, s)
    F(len(r2) == 3 and all(a == "401" and b == "0" for a, b in r2), "anonymous, no token: 401 ×3, no stored answer", f, s)
    segs = re.split(r"^#\d ", t, flags=re.M)
    tok = [x for x in segs if x.startswith("the same key replayed ANONYMOUSLY")]; non = [x for x in segs if x.startswith("the same key replayed anonymously, NO")]
    F(all("Invalid CSRF" not in x and "entry point" in x and "PROBE handler-ran" not in x for x in tok) and len(tok) == 3, "with a token: authorization refuses (no CSRF line), the handler 0", f, s)
    F(all("Invalid CSRF" in x and "PROBE handler-ran" not in x for x in non) and len(non) == 3, "without: CSRF refuses, the handler 0", f, s)

def c_browser(t, f, s):
    if "carried" in t.splitlines()[0]: F(False, "the browser beat ran", f, s); return
    F(re.search(r"^Chrome: Google Chrome \d+", t, re.M) is not None, "Chrome's version printed", f, s)
    F("Please sign in" in t, "the page Chrome showed: Please sign in", f, s)
    F(re.search(r"GET http://127\.0\.0\.1:<port>/dashboard -> 302", t) is not None and re.search(r"GET http://127\.0\.0\.1:<port>/login -> 200", t) is not None, "Chrome: /dashboard 302 -> /login 200", f, s)
    F(re.search(r"TCP connects off 127\.0\.0\.1: 0$", t, re.M) is not None, "NetLog: every TCP connect on 127.0.0.1", f, s)
    s.append("note R.601's URL count: " + ("0" if "to another host 0" in t else "NOT 0 with Course 6 U23's flags - carried, said in the README"))

def c_exercise(t, f, s):
    F(re.search(r"\((\d+) words\)", t) is not None and int(re.search(r"\((\d+) words\)", t).group(1)) <= 25, "the line ≤ 25 words", f, s)
    for sh in ("bash", "zsh -f"):
        seg = t.split(f"-- {sh} exercise/check.sh")
        segs = {x.split()[2]: x for x in seg[1:]}
        b = segs.get("exercise/stop.sh", ""); so = segs.get("exercise/solution/stop.sh", ""); k = segs.get("exercise/refused/kill9.sh", ""); n = segs.get("exercise/refused/basic-no-csrf.sh", "")
        F("-> 401" in b and "FAIL: TiffinBox is still running" in b and "exit 1" in b, f"{sh}: the broken stop 401, still running, refused", f, s)
        F("exit 143" in so and "'Commencing graceful shutdown' 1 · 'Graceful shutdown complete' 1" in so and "PASS" in so and "exit 0" in so, f"{sh}: the solution exit 143 + both lines, PASS", f, s)
        F("exit 137" in k and "FAIL: SIGKILL" in k and "exit 1" in k, f"{sh}: kill -9 refused by name", f, s)
        F("-> 401" in n and "FAIL: TiffinBox is still running" in n, f"{sh}: token + Basic, no CSRF: 401, refused", f, s)

def c_plants(t, f, s):
    F(len(re.findall(r"^  plant .*: refused", t, re.M)) == 5 and "PASSED" not in t and "near miss (masked forms, a lower-case md5): passed" in t, "the gate's 5 plants refused, the near miss passed", f, s)
    F(re.search(r"chk02 plants: (\d+) refused · 0 passed", t) is not None, "every chk02 plant refused", f, s)

CHECKS = {"tests": c_tests, "before": c_before, "start": c_start, "anon": c_anon, "anonhtml": c_anonhtml, "shutdown": c_shutdown, "stop": c_stop,
          "csrf": c_csrf, "sevensigned": c_sevensigned, "sevenanon": c_sevenanon, "surfaces": c_surfaces, "key": c_key, "browser": c_browser,
          "exercise": c_exercise, "plants": c_plants}
# one plant per check: a substitution that breaks the fact the check names (count, regex, replacement)
PLANTS = {"tests": (r"BOOT-INF/lib: before 167 · after 172", "BOOT-INF/lib: before 167 · after 171"),
          "before": (r"the seven 466c20ed", "the seven 466c20ee"),
          "start": (r"filters in it: 17", "filters in it: 16"),
          "anon": (r"Set-Cookie: JSESSIONID=<session>", "X-Cookie: none"),
          "anonhtml": (r"-> 406", "-> 200"),
          "shutdown": (r"still running after it: yes", "still running after it: no"),
          "stop": (r"exit 143", "exit 137"),
          "csrf": (r"new access-log lines 0", "new access-log lines 1"),
          "sevensigned": (r"md5 466c20ed", "md5 9ebbbc9c"),
          "sevenanon": (r"^absent ", "PRESENT "),
          "surfaces": (r" · EQUAL", " · DIFFERENT"),
          "key": (r"(NO token: 401 \d+ · the stored answer in the body )0", r"\g<1>1"),
          "browser": (r"Please sign in", "Dashboard"),
          "exercise": (r"FAIL: SIGKILL", "PASS: SIGKILL")}

def check(name, text, quiet=False):
    f, s = [], []
    CHECKS[name](text, f, s)
    if not quiet:
        for l in s: print(f"  chk02 {name}: {l}")
    return f

def surefire(tree):
    for mod in ("tiffinbox-core", "tiffinbox-web", "tiffinbox-client"):
        xs = glob.glob(os.path.join(tree, mod, "target", "surefire-reports", "TEST-*.xml"))
        if not xs: continue
        T = Fa = E = 0; red = []
        for x in sorted(xs):
            r = ET.parse(x).getroot(); n, fa, e = int(r.get("tests")), int(r.get("failures")), int(r.get("errors")); T += n; Fa += fa; E += e
            if fa + e:
                msg = ""
                for tc in r.iter("testcase"):
                    for k in ("failure", "error"):
                        el = tc.find(k)
                        if el is not None and not msg: msg = (el.get("message") or el.get("type") or "")[:90].replace("\n", " ")
                red.append(f"     red class {r.get('name').split('.')[-1]}: {fa + e} of {n} · first: {re.sub(r'[0-9]{4,5}', '<n>', msg)}")
        print(f"   {mod}: tests {T} · failures {Fa} · errors {E}")
        for l in red: print(l)

def cdp(path):
    ev = json.load(open(path)); req = {}
    for e in ev:
        p = e.get("params", {})
        if e.get("method") == "Network.requestWillBeSent":
            rid = p["requestId"]; req.setdefault(rid, []).append([p["request"]["method"], p["request"]["url"], None])
            if p.get("redirectResponse"): req[rid][-2][2] = p["redirectResponse"]["status"]
        elif e.get("method") == "Network.responseReceived":
            if p["requestId"] in req: req[p["requestId"]][-1][2] = p["response"]["status"]
    for rid in req:
        for m, u, st in req[rid]:
            uu = re.sub(r"127\.0\.0\.1:\d+", "127.0.0.1:<port>", u)
            print(f"   {m} {uu} -> {st}")

def netlog(path, port):
    t = open(path).read()
    if not t.rstrip().endswith("}"): t = t.rstrip().rstrip(",") + "]}"
    d = json.loads(t); ct = {v: k for k, v in d["constants"]["logEventTypes"].items()}
    urls = set(); conns = set()
    for e in d["events"]:
        p = e.get("params", {}); ty = ct.get(e["type"], "")
        if "url" in p: urls.add(p["url"])
        if ty == "TCP_CONNECT_ATTEMPT" and "address" in p: conns.add(p["address"])
        if ty == "TCP_CONNECT" and "remote_address" in p: conns.add(p["remote_address"])
    loop = [u for u in urls if re.match(r"^(https?|ws)://127\.0\.0\.1(:|/)", u)]
    other = [u for u in urls if u not in loop and not u.startswith(("data:", "chrome:", "about:", "blob:", "chrome-extension:"))]
    off = sorted(c for c in conns if not c.startswith("127.0.0.1:"))
    hosts = sorted({re.sub(r"^\w+://([^/:]+).*", r"\1", u) for u in other})
    print(f"Chrome's NetLog: URL requests to 127.0.0.1 {len(loop)} · to another host {len(other)} (hosts: {', '.join(hosts) or 'none'})")
    print(f"Chrome's NetLog: TCP connects on 127.0.0.1 ports {', '.join(sorted({c.split(':')[1] for c in conns if c.startswith('127.0.0.1:')}))} · TCP connects off 127.0.0.1: {len(off)}")

def selftest(d):
    ok = 0; bad = 0
    for name, (rx, rep) in PLANTS.items():
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk02 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read()
        real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got:
            ok += 1; print(f"  chk02 plant {name}: refused — {got[0]}")
        else:
            bad += 1; print(f"  chk02 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    print(f"  chk02 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails: print(f"  chk02 {a[1]}: REFUSED — {len(fails)} fact(s) failed"); sys.exit(1)
        print(f"  chk02 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "cdp": cdp(a[1])
    elif a[0] == "netlog": netlog(a[1], a[2])
