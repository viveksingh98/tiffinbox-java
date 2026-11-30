#!/usr/bin/env python3
"""c10-unit01/harness/chk01.py — the course's harness, never TiffinBox's. The checker of unit 01's captures (the set-up tree, no Spring Security).
  chk01.py check NAME FILE        the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk01.py selftest DIR           every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk01.py hash DIR               files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out) — tree02's
  chk01.py routes MAPPINGS        /actuator/mappings' dispatcher-servlet rows: the total, by controller, and the write handlers (any method but GET)
  chk01.py writes MAPPINGS CENSUS... the write handlers joined with the census's requests: each one's anonymous answer and the rows after it
  chk01.py prom FILE              /actuator/prometheus: the http_server_requests series and the route templates they name
  chk01.py vol < in > out         the per-start values of a capture masked (a billing run's id, the bill link's expires/sig, Retry-After, the
                                  ETags of the three per-start bodies, Prometheus's body, the md5 of /actuator's and /actuator/mappings' bodies — JSON whose member
                                  order moves per start; the routes capture reads the mappings parsed and sorted) so two runs hash equal; never a status or a row count"""
import hashlib, json, os, re, sys
from collections import Counter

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

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
def thash(d):
    fs = []
    for root, dirs, files in os.walk(d, followlinks=True):
        dirs[:] = sorted(x for x in dirs if x not in SKIP)
        for f in sorted(files): fs.append(os.path.relpath(os.path.join(root, f), d))
    lines = [f"{p} {hashlib.md5(open(os.path.join(d, p), 'rb').read()).hexdigest()}" for p in sorted(fs)]
    return len(lines), hashlib.md5(("\n".join(lines) + "\n").encode()).hexdigest()

def rows_of(path):
    d = json.load(open(path)); out = []
    for c in d["contexts"].values():
        for r in c["mappings"]["dispatcherServlets"].get("dispatcherServlet", []):
            det = r.get("details") or {}; hm = det.get("handlerMethod"); rc = det.get("requestMappingConditions") or {}
            ctl = hm["className"].split(".")[-1].split("$")[0] if hm else "(resource/other)"
            for p in rc.get("patterns") or [r.get("predicate", "?")]:
                out.append((ctl, ",".join(rc.get("methods") or ["*"]), p, (hm or {}).get("name", ""), ",".join(x["mediaType"] for x in rc.get("consumes") or [])))
    return out

def routes(path):
    rs = rows_of(path); by = Counter(r[0] for r in rs)
    print(f"mapping rows (the dispatcher servlet): {len(rs)} · with a handler method {sum(1 for r in rs if r[0] != '(resource/other)')} · resource rows {by['(resource/other)']}")
    print("by controller: " + " · ".join(f"{k} {v}" for k, v in sorted(by.items())))
    w = [r for r in rs if r[1] not in ("GET", "*") and r[0] != "(resource/other)"]
    print(f"write handlers (a method other than GET): {len(w)}")
    for r in sorted(w, key=lambda r: (r[2], r[0], r[3], r[4])): print(f"   {r[1]} {r[2]}{' (' + r[4] + ')' if r[4] else ''} -> {r[0]}.{r[3]}")

# the census's request for each write handler (the join is by name; a write row with no request, or a request with no row, fails)
JOIN = {"TiffinBoxServer.add": "POST /customers (JSON, a fresh name)", "DashboardPage.add": "POST /customers (the form)",
        "CustomerImport.importCsv": "POST /customers/import (a two-line CSV)", "CustomerPatches.merge": "PATCH /api/v1/customers/Priya (merge)",
        "CustomerPatches.jsonPatch": "PATCH /api/v1/customers/Sunil (json-patch)", "CustomerPauses.add": "POST /api/v1/customers/Meera/pauses?days=2 (keyed)",
        "BillingRuns.startBillingRun": "POST /api/v1/billing-runs", "TiffinBoxServer.shutdown": "POST /shutdown (no token, last)"}
def writes(mp, censuses):
    w = [r for r in rows_of(mp) if r[1] not in ("GET", "*") and r[0] != "(resource/other)"]
    keys = sorted(f"{r[0]}.{r[3]}" for r in w)
    print(f"write handlers in the mappings: {len(w)} · joined to a census request: {sum(1 for k in keys if k in JOIN)} · census requests with no write row: {sum(1 for k in JOIN if k not in keys)}")
    for c in censuses:
        lab, path = c.split("=", 1); t = open(path).read(); bl = {b[0].split(" -> ")[0][3:]: b for b in blocks(t)}
        first = re.search(r"^rows before the census: (.*)$", t, re.M)
        print(f"-- {lab}: rows before the census: {first.group(1) if first else '?'}")
        anyone = 0; order = list(bl)
        for k in sorted(keys, key=lambda k: order.index(JOIN[k]) if JOIN.get(k) in bl else 99):
            b = bl.get(JOIN.get(k, "?"))
            if not b: print(f"   {k}: NO census request"); continue
            ran = sum(1 for l in b if l.startswith("log: ") and "PROBE handler-ran" in l)
            rw = next((l[6:] for l in b if l.startswith("rows: ")), "?")
            body = next((l[6:] for l in b if l.startswith("body: ")), "")
            print(f"   {b[0].split(' -> ')[0][3:]} -> {status(b)} · {k} ran {ran} · rows after: {rw}" + (f" · {body[:110]}" if k == "TiffinBoxServer.shutdown" else ""))
            if status(b)[0] in "23" and ran: anyone += 1
        sd = bl.get(JOIN["TiffinBoxServer.shutdown"])
        print(f"   {len(keys)} write handlers: {anyone} answered an anonymous caller (2xx/3xx, the handler ran), the eighth POST /shutdown -> {status(sd) if sd else '?'} without the token")
        last = [l for b in blocks(t) for l in b if l.startswith("rows: ")]
        print(f"   rows after the census: {last[-1][6:] if last else '?'}")

def prom(path):
    t = open(path).read()
    s = [l for l in t.splitlines() if l.startswith("http_server_requests_seconds_count")]
    u = sorted(set(re.findall(r'uri="([^"]+)"', "\n".join(s))))
    print(f"http_server_requests series {len(s)} · route templates {len(u)}: {' '.join(u)}")

PER = ("GET /api/v1/customers/Ravi/bill-link", "GET /api/v1/orders", "GET /api/v1/orders/1")
def vol(t):
    out = []; lab = ""
    for l in t.splitlines():
        if l.startswith("== "): lab = l.split(" -> ")[0][3:]
        l = re.sub(r"\b(?!0{8}-)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b", "<run-id>", l)
        l = re.sub(r"(expires=)\d+", r"\1<exp>", l); l = re.sub(r"(sig=)[A-Za-z0-9_%-]+", r"\1<sig>", l)
        l = re.sub(r"^(Retry-After): .*", r"\1: <masked>", l)
        if lab in PER and l.startswith("ETag:"): l = "ETag: <per-start-body>"
        if lab in PER and l.startswith("body: ") and " B md5 " in l: l = re.sub(r" B md5 [0-9a-f]{32}", " B md5 <per-start-body>", l)
        if lab in ("GET /actuator", "GET /actuator/mappings") and l.startswith("body: "):  # JSON whose member order moves per start (sizes kept)
            l = re.sub(r" B md5 [0-9a-f]{32}", " B md5 <member-order-per-start>", l)
        if lab.startswith("GET /actuator/prometheus"):
            l = re.sub(r"^(== .* -> 200 \S+ )\d+", r"\1<n>", l); l = re.sub(r"^Content-Length: \d+", "Content-Length: <n>", l)
            l = re.sub(r"^body: \d+ B md5 [0-9a-f]{32}", "body: <n> B md5 <per-start-body>", l); l = re.sub(r"^(access: GET /actuator/prometheus- 200 )\d+", r"\1<n>", l)
        out.append(l)
    return "\n".join(out) + ("\n" if t.endswith("\n") else "")

# ---- the checks ------------------------------------------------------------------------------------------------------------------
def c_build(t, f, s):
    m = re.search(r"^the set-up tree \(before/ = after/ -> \.\./c10-unit02/before\): (\d+ \w+) · the set-up commit 5b6ea72's c10-tiffinbox: (\d+ \w+)", t, re.M)
    F(m is not None and m.group(1) == m.group(2) and m.group(1).startswith("131 "), "before/ = after/ = the set-up commit's c10-tiffinbox (131 files)", f, s)
    m = re.search(r"^c10-tiffinbox's git tree (\w+) · HEAD:c10-unit02/after (\w+) · its status lines (\d+)", t, re.M)
    F(m is not None and m.group(1) == m.group(2) and m.group(3) == "0", "no change to c10-tiffinbox: its tree = c10-unit02/after's, 0 status lines", f, s)
    F(m is not None and m.group(1).startswith("0982141c"), "c10-tiffinbox's tree 0982141c…", f, s)
    m = re.search(r"^U02's after/ \(the exercise's solution\): (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M)
    F(m is not None and m.group(1) == m.group(2), "the solution tree = ../c10-tiffinbox", f, s)
    F(len(re.findall(r"^-- \w+ \(mvn -o clean package -DskipTests\): exit 0 · Downloading lines 0", t, re.M)) == 2, "both builds exit 0, 0 downloads", f, s)
    F("BOOT-INF/lib: the set-up jar 167 · U02's after jar 172" in t, "BOOT-INF/lib 167 / 172", f, s)
    F(re.search(r"Spring Security jars in the set-up jar: 0$", t, re.M) is not None, "the set-up jar holds no Spring Security", f, s)

def c_baselines(t, f, s):
    F("the seven 466c20ed7e0d5439cb052f32ce09de1b" in t, "the seven 466c20ed…", f, s)
    F("the old surface 9ae1ea6dc871572f273d2e1cdcf5f877 (13 requests)" in t, "the old surface 9ae1ea6d… (13)", f, s)
    F("-> 200 839\nbody md5 87df349ae83a86f946fe185e5931153f" in t and "-> 200 1022\nbody md5 1073b51db599ca5a419d5ad6bcdcbeae" in t, "the pages 87df349a… / 1073b51d…", f, s)
    F(re.search(r"Course 9's API surface: 21400 92ee56fc4f9350e011b8731a9c61f067 \(10 requests\) · 21402 92ee56fc4f9350e011b8731a9c61f067 \(10 requests\) · EQUAL", t) is not None, "the API surface 92ee56fc… on 21400 and 21402, equal", f, s)

def c_routes(t, f, s):
    F(re.search(r"^mapping rows \(the dispatcher servlet\): 46 · with a handler method 36 · resource rows 10", t, re.M) is not None, "46 mapping rows (36 + 10)", f, s)
    F("TiffinBoxServer 7" in t and "DashboardPage 3" in t and "OperationHandler 4" in t, "by controller (TiffinBoxServer 7, DashboardPage 3, OperationHandler 4)", f, s)
    F(re.search(r"^write handlers \(a method other than GET\): 8$", t, re.M) is not None, "8 write handlers", f, s)
    F("write handlers in the mappings: 8 · joined to a census request: 8 · census requests with no write row: 0" in t, "the join: 8 of 8, none left over", f, s)
    sev = re.findall(r"8 write handlers: (\d) answered an anonymous caller .* POST /shutdown -> (\d+) without the token", t)
    F(len(sev) == 2 and all(a == "7" and b == "403" for a, b in sev), f"seven answer anyone, the eighth wants the token — H2 and PostgreSQL (read {sev})", f, s)
    rb = re.findall(r"rows before the census: (?:psql: )?customer (\d+) · pause (\d+)", t); ra = re.findall(r"rows after the census: (?:psql: )?customer (\d+) · pause (\d+)", t)
    F(len(rb) == 2 and len(ra) == 2 and all(b == ("4", "2") for b in rb) and all(a == ("7", "3") for a in ra), f"customer 4 -> 7, pause 2 -> 3 on both (read {rb} {ra})", f, s)
    F(re.search(r"psql: customer (\d+) · pause (\d+) · idempotency_key (\d+) \| harness: customer \1 · pause \2 · idempotency_key \3", t) is not None, "psql and the harness route agree", f, s)

def c_census(t, f, s, db):
    b = blocks(t); F(len(b) == 42, f"42 requests (read {len(b)})", f, s)
    c = Counter(status(x) for x in b)
    F(c["401"] == 0 and c["403"] == 1, f"no 401; one 403 (read {dict(c)})", f, s)
    sd = [x for x in b if x[0].startswith("== POST /shutdown (no token")]
    F(len(sd) == 1 and status(sd[0]) == "403" and any("the shutdown token is missing or wrong" in l for l in sd[0]), "POST /shutdown without the token: TiffinBox's own 403", f, s)
    rp = [x for x in b if "a second client" in x[0]]
    F(len(rp) == 1 and status(rp[0]) == "201" and any('"id":3' in l for l in rp[0]), "the second client's same key: 201, the stored {\"id\":3,…}", f, s)
    big = [x for x in b if "over-limit, 1260039 B" in x[0]]
    F(len(big) == 1 and status(big[0]) == "413" and any("Maximum upload size exceeded" in l for l in big[0]), "1,260,039 B -> 413 'Maximum upload size exceeded'", f, s)
    F(sum(1 for l in t.splitlines() if "PROBE handler-ran" in l) >= 30, "TiffinBox's handlers ran (the witness)", f, s)
    F(all(any(l.startswith("rows: ") for l in x) for x in b[:-2]), "rows read after each request", f, s)
    if db == "pg": F(all(re.search(r"psql: customer (\d+) · pause (\d+) · idempotency_key (\d+) \| harness: customer \1 · pause \2 · idempotency_key \3", l) for x in b for l in x if l.startswith("rows: ")), "psql = the harness route after every request", f, s)
def c_census_h2(t, f, s): c_census(t, f, s, "h2")
def c_census_pg(t, f, s): c_census(t, f, s, "pg")

def two(t): return [x for x in re.split(r"^### ", t, flags=re.M) if x.startswith(("H2", "PostgreSQL"))]
def c_replay(t, f, s):
    parts = two(t); F(len(parts) == 2, "H2 and PostgreSQL", f, s)
    for p in parts:
        db = p.split()[0]
        a = re.search(r"client A .* -> 201 · handler-ran (\d+) · rows after: (.*)$", p, re.M); b = re.search(r"client B .* -> 201 · handler-ran (\d+) · rows after: (.*)$", p, re.M)
        F(bool(a) and bool(b) and a.group(1) == "1" and b.group(1) == "0", f"{db}: A 201 (the handler ran), B 201 (the handler did not)", f, s)
        F(bool(a) and bool(b) and a.group(2) == b.group(2), f"{db}: the rows unchanged by B's replay", f, s)
        F("the two bodies equal: yes" in p and "B's cookies: 0 sent back, 0 sent · B's credentials: none" in p, f"{db}: B got A's stored answer with no identity", f, s)

def c_import(t, f, s):
    parts = two(t); F(len(parts) == 2, "H2 and PostgreSQL", f, s)
    for p in parts:
        db = p.split()[0]
        F("PROBE multipart maxFileSize=1048576 maxRequestSize=10485760" in p, f"{db}: the limits off the harness bean (1 MiB / 10 MiB)", f, s)
        m = re.search(r"two lines -> 200 .*customer (\d+) -> customer (\d+)", p); F(bool(m) and int(m.group(2)) == int(m.group(1)) + 1, f"{db}: two lines -> 200, +1 row", f, s)
        m = re.search(r"1260039 B -> 413 .*customer (\d+) -> customer (\d+)", p); F(bool(m) and m.group(1) == m.group(2), f"{db}: 1,260,039 B -> 413, +0 rows", f, s)
        F('"detail":"Maximum upload size exceeded"' in p, f"{db}: the problem's detail", f, s)
    F(re.search(r"show-values in application\.yaml and the JVMs' arguments: 0$", t, re.M) is not None, "show-values never used", f, s)

def c_feed(t, f, s):
    parts = two(t); F(len(parts) == 2, "H2 and PostgreSQL", f, s)
    for p in parts:
        db = p.split()[0]
        F(re.search(r"subscriber A \(anonymous\) -> 200 text/event-stream", p) is not None, f"{db}: A subscribed anonymously, 200 text/event-stream", f, s)
        F(re.search(r"client B \(anonymous\) adds Wasim -> 201", p) is not None, f"{db}: B added Wasim anonymously, 201", f, s)
        F("event:customer-added" in p and re.search(r"Wasim in A's stream: 1$", p, re.M) is not None, f"{db}: A got the event", f, s)

def c_metrics(t, f, s):
    parts = two(t); F(len(parts) == 2, "H2 and PostgreSQL", f, s)
    for p in parts:
        db = p.split()[0]
        F(re.search(r"GET /actuator/prometheus \(anonymous\) -> 200 text/plain", p) is not None, f"{db}: Prometheus answers anyone 200", f, s)
        F('/api/v1/customers/{name}' in p and '/customers/import' in p and '/shutdown' in p, f"{db}: route templates shown", f, s)
        F(re.search(r"the exposure list: health,prometheus \(application\.yaml\)", p) is not None, f"{db}: the shipped exposure list", f, s)

def c_stores(t, f, s):
    F(re.search(r"^compose\.yaml: services 4 · published ports 4 · on 127\.0\.0\.1: 4 · elsewhere: 0$", t, re.M) is not None, "compose's four on 127.0.0.1", f, s)
    F(all(p in t for p in ('"127.0.0.1:18881:5432"', '"127.0.0.1:18882:6379"', '"127.0.0.1:18883:27017"', '"127.0.0.1:18884:9200"')), "the four lines shown", f, s)
    F(re.search(r"this run's PostgreSQL \(c10u01-pg\): 5432/tcp -> 127\.0\.0\.1:21401$", t, re.M) is not None, "this run's store on 127.0.0.1:21401", f, s)

def c_shutdown(t, f, s):
    parts = two(t); F(len(parts) == 2, "H2 and PostgreSQL", f, s)
    for p in parts:
        db = p.split()[0]
        F(re.search(r"\(1\) no token -> 403 .*the shutdown token is missing or wrong.* · still running: yes", p) is not None, f"{db}: no token -> TiffinBox's 403, running", f, s)
        F(re.search(r"\(2\) a wrong token .* -> 403 .* · still running: yes", p) is not None, f"{db}: a wrong token -> 403, running", f, s)
        F(re.search(r'\(3\) the token .* -> 200 .*"stopping":true.* · gone: yes', p) is not None, f"{db}: the token -> 200, the JVM gone", f, s)

def c_exercise(t, f, s):
    m = re.search(r"\((\d+) words\)", t); F(m is not None and int(m.group(1)) <= 25, "the line ≤ 25 words", f, s)
    for sh in ("bash", "zsh -f"):
        seg = {x.split()[0]: x.split("\n-- ")[0] for x in t.split(f"-- {sh} exercise/check.sh ")[1:]}
        br = seg.get("broken", ""); so = seg.get("solution", ""); rf = seg.get("refused", "")
        F("adds Wasim -> 201" in br and "FAIL: the anonymous subscriber got the event" in br and "exit 1" in br, f"{sh}: broken (the set-up tree): Wasim delivered, refused", f, s)
        F("adds Wasim -> 201" in so and "GET /customers/feed -> 302 · Location: http://127.0.0.1:<port>/login" in so and "PASS" in so and "exit 0" in so, f"{sh}: the solution (U02's tree): 302 to /login, no event, PASS", f, s)
        F("adds Wasim -> 401" in rf and "FAIL: terminal B's write did not land (401)" in rf and "exit 1" in rf, f"{sh}: refused (the writer locked out too): 401, refused by name", f, s)

def c_plants(t, f, s):
    F(len(re.findall(r"^  plant .*: refused", t, re.M)) == 5 and "PASSED" not in t and "near miss (masked forms, a lower-case md5): passed" in t, "the gate's 5 plants refused, the near miss passed", f, s)
    F(re.search(r"chk01 plants: (\d+) refused · 0 passed", t) is not None, "every chk01 plant refused", f, s)

CHECKS = {"build": c_build, "baselines": c_baselines, "routes": c_routes, "census-h2": c_census_h2, "census-pg": c_census_pg, "replay": c_replay,
          "import": c_import, "feed": c_feed, "metrics": c_metrics, "stores": c_stores, "shutdown": c_shutdown, "exercise": c_exercise, "plants": c_plants}
PLANTS = {"build": (r"Spring Security jars in the set-up jar: 0", "Spring Security jars in the set-up jar: 4"),
          "baselines": (r"the seven 466c20ed", "the seven 466c20ee"),
          "routes": (r"(8 write handlers: )7", r"\g<1>8"),
          "census-h2": (r"(== POST /shutdown \(no token, last\) -> )403", r"\g<1>200"),
          "census-pg": (r"^(rows: psql: customer \d+ · pause \d+ · idempotency_key \d+ \| harness: customer )\d+", r"\g<1>99"),
          "replay": (r"(client B .* -> 201 · handler-ran )0", r"\g<1>1"),
          "import": (r"maxFileSize=1048576", "maxFileSize=10485760"),
          "feed": (r"Wasim in A's stream: 1", "Wasim in A's stream: 0"),
          "metrics": (r"(GET /actuator/prometheus \(anonymous\) -> )200", r"\g<1>401"),
          "stores": (r"elsewhere: 0", "elsewhere: 1"),
          "shutdown": (r"(\(1\) no token -> )403", r"\g<1>200"),
          "exercise": (r"FAIL: terminal B's write did not land \(401\)", "PASS: the write landed")}

def check(name, text, quiet=False):
    f, s = [], []
    CHECKS[name](text, f, s)
    if not quiet:
        for l in s: print(f"  chk01 {name}: {l}")
    return f

def selftest(d):
    ok = bad = 0
    for name, (rx, rep) in PLANTS.items():
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk01 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk01 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk01 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    print(f"  chk01 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails: print(f"  chk01 {a[1]}: REFUSED — {len(fails)} fact(s) failed"); sys.exit(1)
        print(f"  chk01 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "routes": routes(a[1])
    elif a[0] == "writes": writes(a[1], a[2:])
    elif a[0] == "prom": prom(a[1])
    elif a[0] == "vol": sys.stdout.write(vol(sys.stdin.read()))
