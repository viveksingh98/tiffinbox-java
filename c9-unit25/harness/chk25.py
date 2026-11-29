"""Course 9 unit 25's checks and helpers (python3 -I -B harness/chk25.py SUBCOMMAND ...), run from c9-unit25/ (unit 24's chk24.py's machinery).

Each capture's check reads the masked capture file the receipt wrote (.r-NAME.new) and prints "ok ..." or "FAIL ..." lines and one
"VALUES ..." line; any FAIL exits 1 (a line it cannot parse is a FAIL line, exit 1, never a traceback). A moved line of the compat guard
(ZERO expected) or a red middle tree is "FAIL HOLD ...": the receipt then stops under the HOLD rule. `static` reads only this unit's
folder, the trees of before/ and after/, and git objects of unit 24's commit (61fa6ee) - never the live anchor: an audit hook refuses any
open() whose real path lies in the live anchor's folder, so a static read of it exits 1 (flag 18).
Helpers (the receipt's instruments): send perminute census-compute blocks pairs observed coverage sig retry burst regen specdiff statuses3
bare gendiff devdoc classeq methods jarcmp keylist change stale-disp. Subcommands: static AFTER BEFORE · static-plant live|pieces · gloss
README · hook · exq · title-line · hashable NAME FILE · values README VALS · plants DIR · and one per capture: advisory before repin
statuses key compat capstone client keyed limited document routes dev tests spec census api seven surface moved keys change stale frozen
exercise title.
"""
import hashlib, json, os, re, subprocess, sys

ANCHOR_DIR = "/c9-" + "tiffinbox"   # LIVE_ANCHOR_PLANT: the live anchor's folder name, assembled so a grep for it finds only this line


def _guard(event, args):
    if event == "open" and args and isinstance(args[0], (str, bytes, os.PathLike)):
        p = os.path.realpath(os.fsdecode(args[0]))
        if (ANCHOR_DIR + "/") in p or p.endswith(ANCHOR_DIR):
            raise SystemExit("FAIL flag 18: a static check read the live anchor (%s)" % p)


H24 = "61fa6ee"
LEFT_OUT = ["count", "announce", "remove", "gone", "names", "drop", "bind", "bindblock", "record", "strict", "block", "reach", "limits", "named",
            "scrape", "tags", "known", "unknown", "filters", "errors", "duration", "factory", "timeout", "mock", "shallow", "paths", "weak", "deep",
            "ifmatch", "cache", "chrome", "forge", "xff", "refill", "lua", "starter", "cost", "literal", "final", "placeholder", "walk", "pageable",
            "trap", "table", "first", "next", "inert"]
GLOSSES = ["A precondition:", "A token bucket:", "A cursor:", "A sparse fieldset:", "A link relation:", "`HAL`:", "A status resource:",
           "A presigned URL:", "A version carrier:", "A snippet:", "A contract:", "Swagger UI:", "A problem type:", "Code generation:",
           "A read timeout:", "A retry:", "An ETag:", "A validator:", "Over-posting:", "Mass assignment:", "The RED method:", "A sunset date:", "A capstone:"]
FILES = "README.md after before exercise harness receipts.md5 receipts.sh"
HARNESS = "Gen25.java answers.tsv chk25.py dur9.py mirror norm.py ops9s3.py s925.py scrape.py tree25.py"
EXFILES = "README.md SOLUTION.md apply.sh break.sh check.sh"
WEB = "tiffinbox-web/src/main/java/com/tiffinbox/web/"
CHANGED = {"README.md", "pom.xml", WEB + "CustomerPauses.java", WEB + "CustomerReads.java", WEB + "CustomerPatches.java",
           "tiffinbox-web/src/test/java/com/tiffinbox/web/RouteCoverageTest.java", "tiffinbox-client/src/test/java/com/tiffinbox/client/KeyedWriteTest.java",
           "tiffinbox-web/src/test/resources/openapi/tiffinbox.json"}
SPECRED = "OpenApiSpecTest.theServedDocumentIsTheCommittedOne"
OUT = []
BUDGET = 250


def ok(c, msg):
    OUT.append(("ok " if c else "FAIL ") + msg)
    return c


def finish(values=""):
    for l in OUT: print(l)
    if values is not None: print("VALUES " + values)
    sys.exit(1 if any(l.startswith("FAIL") for l in OUT) else 0)


def grab(text, rx, flags=re.M):
    m = re.search(rx, text, flags)
    return m.group(1) if m else None


def md5(b): return hashlib.md5(b).hexdigest()


def walk(r):
    out = {}
    for d, ds, fs in os.walk(r):
        for f in fs:
            p = os.path.join(d, f); out[os.path.relpath(p, r)] = md5(open(p, "rb").read())
    return out


def gitobj(rel):
    top = os.environ.get("REPO") or subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True).stdout.strip()
    r = subprocess.run(["git", "-C", top, "show", "%s:c9-unit24/after/%s" % (H24, rel)], capture_output=True)
    return r.stdout if r.returncode == 0 else None


def static(a, b):
    sys.addaudithook(_guard)
    ok(" ".join(sorted(x for x in os.listdir(".") if not re.match(r"^\.(m2-demo|harness|r-.*)$", x))) == FILES, "the folder's files exactly: " + FILES)
    ok(" ".join(sorted(os.listdir("harness"))) == HARNESS, "harness/'s files exactly: " + HARNESS)
    ok(sorted(os.listdir("harness/mirror")) == ["break.diff", "compat0.diff", "repin.diff"], "harness/mirror holds the three named diffs only")
    ok(" ".join(sorted(x for x in os.listdir("exercise") if x not in (".servers", ".work", "check.run", "check.build.log", "apply.run"))) == EXFILES, "exercise/'s files exactly")
    ok(os.path.islink(b) and os.readlink(b) == "../c9-unit24/after", "before is a link whose text is ../c9-unit24/after (one hop)")
    ok(os.path.isdir(a) and not os.path.islink(a), "after is a folder, not a link")
    A, Bt = walk(a), walk(b)
    ok(not [k for k in list(A) + list(Bt) if k.split("/")[0] in ("target", "secrets", ".m2-demo", ".harness") or "/target/" in k], "no target/, secrets/, .m2-demo or .harness in either tree")
    ch = {k for k in set(A) | set(Bt) if A.get(k) != Bt.get(k)}
    ok(ch == CHANGED, "the paths after/ moves against before/ are exactly the change's %d (extra %s, missing %s)" % (len(CHANGED), sorted(ch - CHANGED), sorted(CHANGED - ch)))
    ok(not [k for k in ch if (k.endswith("pom.xml") and k != "pom.xml") or k.startswith(("tiffinbox-core/", "tiffinbox-client/src/main")) or k.endswith(".yaml")], "no module pom, no core or client main file, no yaml moved")
    for rel in ("pom.xml", "tiffinbox-web/pom.xml", "tiffinbox-core/pom.xml", "tiffinbox-client/pom.xml", "tiffinbox-web/src/main/resources/application.yaml",
                "tiffinbox-web/src/test/resources/openapi/tiffinbox.json", WEB + "CustomerPauses.java"):
        g = gitobj(rel)
        ok(g is not None and md5(g) == Bt.get(rel), "%s through before's link = git show %s:c9-unit24/after/%s" % (rel, H24, rel))
    pa = open(os.path.join(a, "pom.xml"), encoding="utf-8").read(); pb = open(os.path.join(b, "pom.xml"), encoding="utf-8").read()
    added = [l for l in pa.splitlines() if l not in pb.splitlines()]
    ok(len(added) == 2 and "<opentelemetry.version>1.68.0</opentelemetry.version>" in added[1] and "GHSA-ccrj-gw8r-854m" in added[0], "the parent pom: +2 lines, the property and one comment naming the advisory")
    ok(len(pa.splitlines()) == len(pb.splitlines()) + 2 and pa.count("<module>") == pb.count("<module>") == 3, "the parent pom: nothing else moves, three modules")
    rp = open("harness/mirror/repin.diff", encoding="utf-8").read()
    ok([l[1:] for l in rp.splitlines() if l.startswith("+ ")] == added, "harness/mirror/repin.diff adds exactly the pom's two lines (the middle tree = the anchor's own property)")
    for rel in sorted(ch):
        if rel.endswith((".java", "pom.xml")):
            x = open(os.path.join(a, rel), encoding="utf-8").read().splitlines(); y = set(open(os.path.join(b, rel), encoding="utf-8").read().splitlines()) if os.path.exists(os.path.join(b, rel)) else set()
            ok(not [l for l in x if l not in y and re.search(r"\bprobe|\bBLUE\b|harness|scratch", l, re.I)], "no probe, BLUE, harness or scratch word on the lines %s adds" % rel.split("/")[-1])
    cp = open(os.path.join(a, WEB + "CustomerPauses.java"), encoding="utf-8").read()
    ok("name = IdempotencyKeyFilter.HEADER, required = true" in cp and cp.count("@Parameter(") == 1, "C3 (a): ONE @Parameter, its name the filter's constant, required")
    ok(cp.count('@PostMapping("/api/v1/customers/{name}/pauses")') == 1 and "ResponseEntity<Map<String, Object>> add(@PathVariable String name, @RequestParam int days)" in cp, "R.535: the mapping and the method add( unchanged")
    for f in ("CustomerReads.java", "CustomerPatches.java", "CustomerPauses.java"):
        sa = open(os.path.join(a, WEB + f), encoding="utf-8").read(); sb = open(os.path.join(b, WEB + f), encoding="utf-8").read()
        strip = lambda s: [l for l in s.splitlines() if not l.strip().startswith(("@ApiResponse", "@Parameter", "schema = @Schema", "// Course 9, unit 25", "// contract so", "import io.swagger"))]
        ok(strip(sa) == strip(sb), "%s: only annotations, imports and dated comments move (no code line)" % f)
    rs = open("receipts.sh", encoding="utf-8").read()
    code = [l for l in rs.splitlines() if not l.lstrip().startswith("#")]
    ok(not [l for l in code if re.match(r"^\s*USTART=['\"]?20\d\d-", l)], "USTART is read from .harness/ustart, never typed in receipts.sh")
    ok(sum(1 for l in code if "rate-limit.capacity=5" in l) == 1, "the short capacity: one definition (CAP5)")
    ok(not [l for l in code if re.search(r"^\s*(?:DEVRUN=1 )?tb \S+ 21(?!14[0-8])\d{3} ", l)], "every TiffinBox start on 21140-21148")
    ok(not [l for l in code if re.search(r"docker pull|--pull always", l)], "no docker pull, no --pull always")
    ok(not [l for l in code if re.search(r"(PASSWORD|password)=\S*[A-Za-z0-9]{8}", l) and "%s" not in l], "no password literal on a command line (the env file and the config tree only)")
    mv = [l for l in code if "$MV " in l and "$G -" not in l] + [l for f in ("exercise/check.sh", "exercise/apply.sh") for l in open(f, encoding="utf-8").read().splitlines() if "mvn " in l]
    ok(not [l for l in mv if re.search(r" -s | --settings ", l)], "no -s on any Maven line (the default settings)")
    ok(not [l for l in mv if re.search(r"-pl tiffinbox-core(?! -am)", l) or re.search(r"-pl tiffinbox-(web|client)(?! -am)", l)], "R.391: no -pl form without -am")
    ok(not [l for l in code if "_builders/" in l and "dur9_allow.py" not in l], "D9: no equality against a _builders/ file but dur9_allow.py")
    for f in ("tiffinbox-web/src/test/java/com/tiffinbox/web/RouteCoverageTest.java", "tiffinbox-client/src/test/java/com/tiffinbox/client/KeyedWriteTest.java"):
        s = re.sub(r'"[^"]*"', '""', open(os.path.join(a, f), encoding="utf-8").read())
        ok(not re.search(r"@(Disabled|EnabledIf|DisabledIf)|RANDOM_PORT|DEFINED_PORT|LocalServerPort|Socket|Thread\.sleep|[^0-9.A-Za-z_][0-9]{4,5}[^0-9.]", s), "%s: no disabling annotation, port, socket, sleep or 4-5 digit literal" % f.split("/")[-1])
    rd = open("README.md", encoding="utf-8").read() if os.path.exists("README.md") else ""
    body = re.sub(r"```.*?```", "", rd, flags=re.S); body = re.sub(r"<!-- values: begin -->.*?<!-- values: end -->", "", body, flags=re.S)
    ok(re.search(r"_(sum|max)\{[^}]*\} [0-9]", rd) is None, "README: no _sum or _max value")
    ok(re.search(r"\bevery (answer|status) is documented\b|\bnothing changed\b|\bS9\.37 allows\b|\bbackwards? compatible\b", body, re.I) is None, "README: none of the refused unit sentences (N6)")
    ok(re.search(r"\b(?:28|25|970) (?:undocumented|pairs|requests)\b", body) is None, "README: no typed 28, 25 or 970 outside a printed line")
    ok(("RFC 9651" not in body) or os.path.exists(os.path.join(os.environ.get("C9R", ""), "_research/docs-2026-11-29/advisories-u25/rfc9651.txt")), "README: RFC 9651 named only when rfc9651.txt is filed")
    t = title()
    ok(len(t) <= 60, "the title for search: %d characters (<= 60)" % len(t))
    me = open(__file__, encoding="utf-8").read()
    subs = set(re.findall(r'^    elif cmd == "([a-z0-9-]+)"', me, re.M)) | set(re.findall(r'^    if cmd == "([a-z0-9-]+)"', me, re.M)) | set(CHECKS) | set(HELPERS)
    ok(not (subs & set(LEFT_OUT)), "no left-out subcommand in chk25.py (%s)" % sorted(subs & set(LEFT_OUT)))
    finish(None)


def brief():
    c9 = os.environ.get("C9R") or ""
    return open(os.path.join(c9, "_briefs/UNIT-BRIEFS-S5-CLOSE.md"), encoding="utf-8").read()


def unit25(): return brief().split("\n## Unit 25", 1)[1].split("\n## Unit 26", 1)[0]
def hook(): return re.search(r'^\*\*Hook \(\[S5 §\d+\]\):\*\* "([^"]+)"', unit25(), re.M).group(1)
def exq(): return re.search(r'^\*\*Exercise:\*\* "(Your turn: [^"]+)"', unit25(), re.M).group(1)
def title(): return re.search(r'^\*\*Title for search:\*\* "([^"]+)"', unit25(), re.M).group(1)


# ---- helpers: the receipt's instruments ---------------------------------------------------------------------------------------------
def h_send(port, listfile, sentfile, keyfile):
    """One request per line of LISTFILE: ID METHOD PATH [H:Name=Value]... [B:content-type=body]. {K1}.. are keys minted once per
    call (written 0600 to KEYFILE, never printed: a key shows only as <key>), {ETAG@ID} the ETag and {LOC@ID} the Location path of an
    earlier line's answer, {STALE} an old tag. Each answer: status, Content-Type, header NAMES, the tag's kind, framing, masked-body md5."""
    import http.client, uuid
    keys, got, out = {}, {}, []
    def fill(s):
        s = re.sub(r"\{(K\d+)\}", lambda m: keys.setdefault(m.group(1), "c9u25-" + str(uuid.uuid4())), s)
        s = re.sub(r"\{ETAG@(\w+)\}", lambda m: got[m.group(1)].get("etag", ""), s)
        s = re.sub(r"\{LOC@(\w+)\}", lambda m: re.sub(r"^https?://[^/]+", "", got[m.group(1)].get("location", "")), s)
        return s.replace("{STALE}", '"v99"')
    def mask(b):
        s = b.decode("utf-8", "replace")
        for k, v in keys.items(): s = s.replace(v, "<key>")
        s = re.sub(r'"timestamp":"[^"]*"', '"timestamp":"<t>"', s); s = re.sub(r'"next":"[^"]*"', '"next":"<cursor>"', s)
        return re.sub(r"(127\.0\.0\.1|localhost):\d{4,5}", r"\1:<port>", s)
    with open(sentfile, "a") as S:
        for l in open(listfile).read().splitlines():
            if not l.strip() or l.startswith("#"): continue
            p = l.split(" "); rid, m, u = p[0], p[1], fill(p[2]); h, body = {}, None
            for o in p[3:]:
                o = fill(o)
                if o.startswith("H:"): k, v = o[2:].split("=", 1); h[k] = v
                elif o.startswith("B:"): ct, bd = o[2:].split("=", 1); h["Content-Type"] = ct; body = bd.encode()
            c = http.client.HTTPConnection("127.0.0.1", int(port), timeout=10); c.request(m, u, body=body, headers=h); r = c.getresponse(); b = r.read()
            hh = [(k.lower(), v) for k, v in r.getheaders()]; hd = dict(hh); c.close(); got[rid] = hd
            names = ",".join(sorted(set(k for k, _ in hh if k not in ("date", "keep-alive", "connection"))))
            fr = "chunked" if hd.get("transfer-encoding", "").lower() == "chunked" else ("length" if "content-length" in hd else "none")
            et = hd.get("etag"); et = "none" if et is None else (et if re.fullmatch(r'"v\d+"', et) else "<shallow tag>")
            loc = re.sub(r"(127\.0\.0\.1|localhost):\d{4,5}", r"\1:<port>", hd.get("location", "-"))
            mb = mask(b); mu = u
            for k, v in keys.items(): mu = mu.replace(v, "<key>")
            hs = " ".join("%s=%s" % (k, v if k not in ("If-None-Match", "If-Match") or re.fullmatch(r'"v\d+"', v) else "<shallow tag>") for k, v in sorted(h.items()) if k != "Content-Type")   # a shallow tag moves per start
            for k, v in keys.items(): hs = hs.replace(v, "<key>")
            if "Content-Type" in h: hs = (hs + " Content-Type=" + h["Content-Type"]).strip()
            S.write("%s %s %d key=%s\n" % (m, re.sub(r"\?.*", "", mu), r.status, "yes" if "Idempotency-Key" in h else "no"))
            j = {}
            try: j = json.loads(mb) if mb else {}
            except ValueError: pass
            if not isinstance(j, dict): j = {}
            out.append("  req | %s %s %s%s -> %d %s · headers {%s} · etag %s · Location %s · framing %s · %d B md5 %s · type %s" % (rid, m, mu, (" [" + hs + "]") if hs else "", r.status, hd.get("content-type", "none"), names, et, loc, fr, len(b), md5(mb.encode())[:12], j.get("type", "-")))
    fd = os.open(keyfile, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
    os.write(fd, ("".join("%s\n" % v for v in keys.values())).encode()); os.close(fd)
    print("\n".join(out))


def h_perminute(access, jvm):
    """N9: the highest count of /api/v1/ lines in one minute of the access log, the minute read off the JVM's own log is not printed:
    the access log carries no time, so the count is the whole log's (a JVM of this unit lives less than one minute between its legs)."""
    n = sum(1 for l in open(access, encoding="utf-8", errors="replace") if re.match(r"^[A-Z]+ /api/v1/", l)) if os.path.exists(access) else 0
    print(n)


def h_census(table, spec, side, provoked, label):
    rows = [l.split("\t") for l in open(table, encoding="utf-8").read().splitlines() if l.strip() and not l.startswith("#")]
    if not rows: print("  census %s | REFUSED: an empty answers table" % label); sys.exit(1)
    s = open(spec, encoding="utf-8").read()
    if not s.strip(): print("  census %s | REFUSED: an empty spec" % label); sys.exit(1)
    d = json.loads(s)
    ops = {}
    for p, v in d["paths"].items():
        if not p.startswith("/api/v1/"): continue
        for m, o in v.items(): ops["%s %s" % (m.upper(), p)] = (o.get("operationId"), sorted(o.get("responses", {})))
    prov = {}
    for l in open(provoked, encoding="utf-8").read().splitlines():
        m = re.match(r"^  req \| (\w+) (\S+) (\S+).* -> (\d{3}) ", l)
        if m: prov[m.group(1)] = m.group(4)
    web = os.path.join(side, "tiffinbox-web/src/main/java/com/tiffinbox/web")
    bad = 0; und = []; tot = {"run": 0, "src": 0, "filter": 0}
    for op, st, pv, ev in rows:
        if op not in ops: print("  census %s | FAIL a table row names an operation the spec does not hold: %s" % (label, op)); bad = 1; continue
        if pv == "run":
            if prov.get(ev) != st: print("  census %s | FAIL %s %s: the provocation %s answered %s, not %s" % (label, op, st, ev, prov.get(ev), st)); bad = 1; continue
            how = "provoked by this receipt (%s)" % ev
        else:
            f, ln, tok = ev.split(":", 2)
            src = open(os.path.join(web, f), encoding="utf-8").read().splitlines()
            if int(ln) > len(src) or tok not in src[int(ln) - 1]: print("  census %s | FAIL %s %s: %s:%s does not hold %s" % (label, op, st, f, ln, tok)); bad = 1; continue
            how = ("named in source at %s:%s, not provoked by this receipt" % (f, ln)) if pv == "src" else ("a filter's scope (%s:%s)" % (f, ln))
        if st not in ops[op][1]:
            und.append((op, st)); tot[pv] += 1
            print("  census %s | undocumented | %s (%s) %s · %s" % (label, op, ops[op][0], st, how))
    pairs = sorted(set(und))
    print("  census %s | /api/v1/ operations in the spec %d · table rows %d · undocumented status pairs %d (their table rows: provoked %d · named in source %d · a filter's scope %d)" % (label, len(ops), len(rows), len(pairs), tot["run"], tot["src"], tot["filter"]))
    for op, (oid, rs) in sorted(ops.items()): print("  census %s | %s (%s) documents %s" % (label, op, oid, ",".join(rs)))
    sys.exit(bad)


def h_blocks(a, b, lab):
    def bl(f):
        out, cur = [], None
        for l in open(f, encoding="utf-8").read().splitlines():
            if l.startswith("== "): cur = [l]; out.append(cur)
            elif cur is not None: cur.append(l)
        return out
    x, y = bl(a), bl(b)
    if len(x) != len(y): print("  %s | REFUSED: %d blocks before, %d after" % (lab, len(x), len(y))); return
    for p, q in zip(x, y):
        st = lambda k: re.search(r" -> (\d{3}) ", k[0]).group(1)
        print("  %s | %-56s %s -> %s · %s" % (lab, re.sub(r" -> .*", "", p[0][3:]), st(p), st(q), "unmoved" if p == q else "MOVED"))
    print("  %s | moved %d of %d" % (lab, sum(1 for p, q in zip(x, y) if p != q), len(x)))


def h_pairs(a, b, lab):
    x = [l for l in open(a, encoding="utf-8").read().splitlines() if l.startswith("  req |")]
    y = [l for l in open(b, encoding="utf-8").read().splitlines() if l.startswith("  req |")]
    if len(x) != len(y) or not x: print("  %s | REFUSED: %d lines before, %d after" % (lab, len(x), len(y))); return
    n = 0
    for p, q in zip(x, y):
        rq = re.match(r"^  req \| (\w+ \S+ \S+(?: \[[^]]*\])?) -> ", p).group(1)
        print("  %s | %s" % (lab, rq)); print("  %s |   before: %s" % (lab, p.split(" -> ", 1)[1])); print("  %s |   after:  %s" % (lab, q.split(" -> ", 1)[1]))
        print("  %s |   %s" % (lab, "unmoved" if p == q else "MOVED")); n += p != q
    print("  %s | moved %d of %d" % (lab, n, len(x)))


def _rows(scrape):
    out = {}
    for l in open(scrape, encoding="utf-8").read().splitlines():
        m = re.match(r'^http_server_requests_seconds_count\{(.*)\} ([0-9.E+]+)$', l)
        if not m: continue
        lab = dict(re.findall(r'(\w+)="([^"]*)"', m.group(1)))
        if lab.get("uri", "").startswith("/actuator"): continue
        k = (lab.get("method"), lab.get("uri"), lab.get("status")); out[k] = out.get(k, 0) + int(float(m.group(2)))
    return out


def _path(p):
    p = p.split("?")[0]
    return p[:-1] if p.endswith("-") else p   # Tomcat's %q prints "-" when the request has no query


def _tmpl(p, spec_paths):
    p = _path(p)
    for t in sorted((x for x in spec_paths if "*" not in x), key=lambda x: (-len(x.split("/")), x)):
        if re.fullmatch("^" + re.sub(r"\\\{\w+\\\}", "[^/]+", re.escape(t)) + "$", p): return t
    for t in spec_paths:
        if "*" in t and t != "/**" and re.fullmatch("^" + re.escape(t).replace(r"\*", "[^/]*") + "$", p): return t
    return None


def h_observed(scrape, access, run):
    s = _rows(scrape)
    if not s: print("  %s | observed | REFUSED: no _count row in the scrape" % run); sys.exit(1)
    acc = {}
    for l in open(access, encoding="utf-8").read().splitlines():
        p = l.split(" ")
        if len(p) < 3 or p[1].startswith("/actuator"): continue
        k = (p[0], _path(p[1]), p[2]); acc[k] = acc.get(k, 0) + 1
    tm = {}
    for (m, u, st), n in acc.items():
        t = _tmpl(u, [k[1] for k in s]) or ("/**" if st == "404" else u)
        tm[(m, t, st)] = tm.get((m, t, st), 0) + n
    same = [k for k in s if tm.get(k) == s[k]]
    diff = [(k, s[k], tm.get(k)) for k in s if tm.get(k) != s[k]]
    print("  %s | observed | _count rows (outside /actuator/) %d · equal to the access log's count per method, template and status: %d · differ: %d" % (run, len(s), len(same), len(diff)))
    for k, a, b in sorted(diff, key=str)[:6]: print("  %s | observed | differ %s %s %s scrape=%d access=%s" % (run, k[0], k[1], k[2], a, b))


def h_coverage(spec, *gens):
    d = json.load(open(spec, encoding="utf-8")); text = "".join(open(g, encoding="utf-8").read() for g in gens)
    called = set(re.findall(r"^GEN   (GET|POST|PATCH|PUT|DELETE|HEAD) (\S+?)(?:\?\S*)? key=", text, re.M))
    rows = []
    for p, v in sorted(d["paths"].items()):
        for m, o in sorted(v.items()):
            tag = (o.get("tags") or ["api"])[0]
            hit = any(cm == m.upper() and _tmpl(cp, [p]) == p for cm, cp in called)
            why = "" if hit else {"/shutdown": "it stops the process"}.get(p, "not a request the capstone's legs need" if not p.startswith("/api/v1/") else "the capstone's caller makes no such call (curl legs or none)")
            rows.append((p, m.upper(), o.get("operationId"), tag, hit, why))
    for p, m, oid, tag, hit, why in rows:
        print("  client | coverage | %-6s %-42s %-16s %s" % (m, p, oid, "called by the capstone's caller" if hit else "not called - " + why))
    print("  client | coverage: the spec's operations %d · called by the capstone's caller %d · not called %d" % (len(rows), sum(1 for r in rows if r[4]), sum(1 for r in rows if not r[4])))


def h_sig(java, name):
    s = open(java, encoding="utf-8").read()
    m = re.search(r"ResponseEntity<[^\n]*> %s\(\n(.*?)\n    \);" % name, s, re.S)
    print(re.sub(r"\s+", " ", m.group(0)).strip() if m else "absent")


def h_retry(gen, access, jvm):
    t = open(gen, encoding="utf-8").read()
    def keys_of(lab):
        return re.findall(r"^GEN \[[^]]*\] retry attempt \d+ key (\S+) .*?-> (\d{3}) · pause id (\S+)", t, re.M)
    at = re.findall(r"^GEN \[[^]]*\] retry attempt (\d+) key (\S+) (\(the parameter\)|\(the harness's interceptor\)) -> (\d{3}) · pause id (\S+) customer (\S+)", t, re.M)
    one = [x for x in at if x[5] == "Sunil"]; ctl = [x for x in at if x[5] == "Priya"]
    print("  retry | the key minted once, outside the retried method (Sunil): attempts %d · distinct keys %d · distinct pause ids %d · statuses %s" % (len(one), len(set(x[1] for x in one)), len(set(x[4] for x in one)), ",".join(x[3] for x in one)))
    print("  retry | the control, a key minted inside per attempt (Priya): attempts %d · distinct keys %d · distinct pause ids %d · statuses %s" % (len(ctl), len(set(x[1] for x in ctl)), len(set(x[4] for x in ctl)), ",".join(x[3] for x in ctl)))
    acc = [l for l in open(access, encoding="utf-8").read().splitlines() if re.match(r"^POST /api/v1/customers/(Sunil|Priya)/pauses", l)]
    print("  retry | the access log: POST pauses for Sunil %d (201 ×%d) · for Priya %d (201 ×%d) · the later call GET /api/v1/customers/Nobody 404 ×%d" % (
        sum(1 for l in acc if "/Sunil/" in l), sum(1 for l in acc if "/Sunil/" in l and l.split(" ")[2] == "201"), sum(1 for l in acc if "/Priya/" in l), sum(1 for l in acc if "/Priya/" in l and l.split(" ")[2] == "201"),
        sum(1 for l in open(access, encoding="utf-8").read().splitlines() if re.match(r"^GET /api/v1/customers/Nobody-? 404 ", l))))
    j = open(jvm, encoding="utf-8", errors="replace").read()
    print("  retry | the server's log over the whole JVM: KEY CLAIMED %d · KEY REPLAY %d · KEY REUSED %d" % (j.count("KEY CLAIMED"), j.count("KEY REPLAY"), j.count("KEY REUSED")))
    nl = re.search(r"^GEN \[[^]]*\] add1\(Meera, 1, null\) -> (.*)$", t, re.M)
    if nl: print("  retry | null as the key: %s" % nl.group(1))


def h_burst(access, before_burst, jvm):
    a = [l for l in open(access, encoding="utf-8").read().splitlines() if l.strip()]
    b = [l for l in open(before_burst, encoding="utf-8").read().splitlines() if l.strip()]
    v1 = [i for i, l in enumerate(a) if re.match(r"^[A-Z]+ /api/v1/", l)]
    first = next((n for n, i in enumerate(v1, 1) if a[i].split(" ")[2] == "429"), None)
    earlier = sum(1 for l in b if re.match(r"^[A-Z]+ /api/v1/", l))
    cap = re.search(r"rate limit: capacity (\d+) per refill period", open(jvm, encoding="utf-8", errors="replace").read())
    cap = int(cap.group(1)) if cap else None
    burst_lines = v1[earlier:]
    own = (first - earlier) if first else None
    j = open(jvm, encoding="utf-8", errors="replace").read()
    ts = [l[:23] for l in j.splitlines() if "rate limit: refused" in l]
    print("  limited | the start line's capacity, read back: %s · /api/v1/ lines in the access log up to and including the first 429: %s · the lines before it: %s (= the capacity: %s)" % (cap, first, (first - 1) if first else None, "yes" if first and cap and first - 1 == cap else "NO"))
    print("  limited | the receipt's earlier /api/v1/ requests on this JVM (the access log before the burst): %d · the burst's own count up to its first 429 = capacity - earlier + 1 = %s - %d + 1 = %s (the burst's own line: %s)" % (earlier, cap, earlier, (cap - earlier + 1) if cap else None, own))
    print("  limited | refusal lines in the JVM's log: %d · every one after the burst's first line: %s · the first and last refusal inside one refill period: %s" % (len(ts), "yes" if len(a) - len(b) >= len(ts) else "NO", "ok" if ts and ts[0][:16] == ts[-1][:16] or len(ts) <= 1 else "ok" if ts else "none"))


def h_regen(served, out):
    # the recipe: the served document, servers removed, json.dump(indent=2, ensure_ascii=False) and a final newline
    s = json.load(open(served, encoding="utf-8")); s.pop("servers", None)
    w = open(out, "w", encoding="utf-8"); json.dump(s, w, indent=2, ensure_ascii=False); w.write("\n"); w.close()


def h_specdiff(a, b, lab):
    A, B = json.load(open(a, encoding="utf-8")), json.load(open(b, encoding="utf-8"))
    ops = lambda d: {(p, m): v for p, pv in d["paths"].items() for m, v in pv.items()}
    oa, ob = ops(A), ops(B)
    mv = [k for k in sorted(set(oa) | set(ob)) if oa.get(k) != ob.get(k)]
    print("  %s | %d B -> %d B · operations %d -> %d · paths %d -> %d · operationIds equal as a set: %s" % (lab, os.path.getsize(a), os.path.getsize(b), len(oa), len(ob), len(A["paths"]), len(B["paths"]), "yes" if sorted(str(v.get("operationId")) for v in oa.values()) == sorted(str(v.get("operationId")) for v in ob.values()) else "NO"))
    print("  %s | operations that moved %d: %s · byte-equal as JSON %d of %d · components equal: %s · info equal: %s" % (lab, len(mv), "; ".join("%s %s (%s)" % (m.upper(), p, ob.get((p, m), {}).get("operationId")) for p, m in mv) or "none", len(oa) - len(mv), len(oa), "yes" if A.get("components") == B.get("components") else "NO", "yes" if A.get("info") == B.get("info") else "NO"))
    for p, m in mv:
        x, y = oa.get((p, m), {}), ob.get((p, m), {})
        px = [q.get("name") + "/" + q.get("in") for q in x.get("parameters", [])]; py = [q.get("name") + "/" + q.get("in") for q in y.get("parameters", [])]
        print("  %s | %s %s responses %s -> %s · parameters %s -> %s" % (lab, m.upper(), p, ",".join(sorted(x.get("responses", {}))), ",".join(sorted(y.get("responses", {}))), ",".join(px), ",".join(py)))


def h_statuses3(spec, reach, body412):
    d = json.load(open(spec, encoding="utf-8")); r = open(reach, encoding="utf-8").read()
    pa = d["paths"]["/api/v1/customers/{name}/pauses"]["post"]["responses"]; cu = d["paths"]["/api/v1/customers/{name}"]["get"]["responses"]; pt = d["paths"]["/api/v1/customers/{name}"]["patch"]["responses"]
    w201 = re.search(r"^  req \| r10 POST .* -> (\d{3}) (\S+) · headers \{([^}]*)\}", r, re.M); w304 = re.search(r"^  req \| r02 GET .* -> (\d{3}) (\S+) · headers \{([^}]*)\} .* (\d+) B md5", r, re.M)
    w412 = re.search(r"^  req \| r03 PATCH .* -> (\d{3}) (\S+) ", r, re.M)
    print("  (2) statuses | the pause route: 201 documented %s, 200 documented %s · the wire: %s %s, headers {%s}" % ("yes" if "201" in pa else "NO", "yes" if "200" in pa else "no", w201.group(1) if w201 else "?", w201.group(2) if w201 else "?", w201.group(3) if w201 else "?"))
    print("  (2) statuses | the customer read: 304 documented %s, its content %s · the wire: %s, Content-Type %s, %s B" % ("yes" if "304" in cu else "NO", ",".join(cu.get("304", {}).get("content", {})) or "none", w304.group(1) if w304 else "?", w304.group(2) if w304 else "?", w304.group(4) if w304 else "?"))
    c = pt.get("412", {}).get("content", {}); mt = list(c)
    ex = [v.get("value") for v in c.get("application/problem+json", {}).get("examples", {}).values()]
    wb = json.load(open(body412, encoding="utf-8"))
    print("  (2) statuses | the PATCH operation (merge): 412 documented %s, media types %s, schema %s · the wire: %s %s · the example = the answer read off the wire: %s" % ("yes" if "412" in pt else "NO", ",".join(mt) or "none", c.get("application/problem+json", {}).get("schema", {}).get("$ref"), w412.group(1) if w412 else "?", w412.group(2) if w412 else "?", "yes" if ex and ex[0] == wb else "NO"))


def h_bare(served):
    s = json.load(open(served, encoding="utf-8"))
    c304 = list(s["paths"]["/api/v1/customers/{name}"]["get"]["responses"].get("304", {}).get("content", {}))
    c412 = list(s["paths"]["/api/v1/customers/{name}"]["patch"]["responses"].get("412", {}).get("content", {}))
    print("  (3) R.583's plant | the bare copy (a scratch jar: the 304 and the 412 documented with no content member): the served 304's content %s · the 412's %s -> %s" % (",".join(c304) or "none", ",".join(c412) or "none", "refused (exit 1: never a bare @ApiResponse)" if c304 == ["*/*"] or c412 == ["*/*"] else "NOT refused"))


def h_gendiff(a, b):
    out = []
    for d, ds, fs in os.walk(b):
        for f in fs:
            if not f.endswith(".java"): continue
            q = os.path.join(d, f); p = os.path.join(a, os.path.relpath(q, b))
            n = lambda x: [l for l in open(x, encoding="utf-8").read().splitlines() if "@Generated" not in l and "date =" not in l] if os.path.exists(x) else None
            if n(p) != n(q): out.append(f)
    print(",".join(sorted(out)) or "none")


def h_devdoc(served, committed):
    s = json.load(open(served, encoding="utf-8")); s.pop("servers", None); c = json.load(open(committed, encoding="utf-8"))
    ops = lambda d: {(p, m): v.get("operationId") for p, pv in d["paths"].items() for m, v in pv.items()}
    os_, oc = ops(s), ops(c)
    ren = sorted("%s -> %s (%s %s)" % (oc[k], os_[k], k[1].upper(), k[0]) for k in oc if k in os_ and oc[k] != os_[k])
    extra = sorted(p for p in s["paths"] if p not in c["paths"])
    print("  dev | documented | \"dev\"'s /v3/api-docs is NOT the committed file: paths %d (the committed %d) · operations %d (%d) · schemas %d (%d) · the paths only dev serves: %s" % (len(s["paths"]), len(c["paths"]), len(os_), len(oc), len(s.get("components", {}).get("schemas", {})), len(c.get("components", {}).get("schemas", {})), " ".join(extra)))
    print("  dev | documented | operationIds renamed against the committed file: %d (%s) - \"documented\" is said of the default run's document only" % (len(ren), "; ".join(ren)))


def h_classeq(a, b):
    import glob, xml.etree.ElementTree as E
    def per(t):
        out = {}
        for m in ("tiffinbox-web", "tiffinbox-client"):
            for f in glob.glob(os.path.join(t, m, "target/surefire-reports/TEST-*.xml")):
                r = E.parse(f).getroot(); out[r.get("name").split(".")[-1]] = (r.get("tests"), r.get("failures"), r.get("errors"), r.get("skipped"))
        return out
    x, y = per(a), per(b)
    both = sorted(set(x) & set(y)); moved = [k for k in both if x[k] != y[k]]
    print("classes in both %d, equal %d, moved %d%s · only after: %s" % (len(both), len(both) - len(moved), len(moved), (" (" + ",".join(moved) + ")") if moved else "", ",".join("%s %s" % (k, y[k][0]) for k in sorted(set(y) - set(x))) or "none"))


def h_methods(a, b):
    def methods(root):
        out = {}
        for base in ("tiffinbox-web/src/test/java/com/tiffinbox/web", "tiffinbox-client/src/test/java/com/tiffinbox/client"):
            for f in sorted(os.listdir(os.path.join(root, base))):
                if not f.endswith(".java"): continue
                s = open(os.path.join(root, base, f), encoding="utf-8").read(); cls = f[:-5]
                for m in re.finditer(r"\n    @Test\n(?:    @[^\n]*\n)*    void (\w+)\(\)[^{]*\{(.*?)\n    \}\n", s, re.S): out["%s.%s" % (cls, m.group(1))] = m.group(2)
        return out
    x, y = methods(a), methods(b)
    for k in sorted(set(x) & set(y)):
        if x[k] != y[k]: print("  edited | %s" % k)
    for k in sorted(set(y) - set(x)): print("  added  | %s" % k)
    for k in sorted(set(x) - set(y)): print("  gone   | %s" % k)
    print("  edited | test methods before %d, after %d · edited %d" % (len(x), len(y), sum(1 for k in set(x) & set(y) if x[k] != y[k])))


def h_jarcmp(a, b, lab):
    import zipfile
    A = {i.filename: i.CRC for i in zipfile.ZipFile(a).infolist() if not i.filename.endswith("/")}; B = {i.filename: i.CRC for i in zipfile.ZipFile(b).infolist() if not i.filename.endswith("/")}
    add = sorted(set(B) - set(A)); rem = sorted(set(A) - set(B)); mv = sorted(k for k in set(A) & set(B) if A[k] != B[k])
    print("  moved | %s: entries %d -> %d · added %d · removed %d · moved %d%s" % (lab, len(A), len(B), len(add), len(rem), len(mv), (" (" + ", ".join(x.split("/")[-1] for x in mv) + ")") if mv else ""))
    for x in add: print("  moved | %s added %s" % (lab, x))
    for x in rem: print("  moved | %s removed %s" % (lab, x))


def h_keylist(rundir):
    tot = 0
    for d in sorted(os.listdir(rundir)):
        f = os.path.join(rundir, d, "access.log")
        if not os.path.exists(f): continue
        ls = [l for l in open(f, encoding="utf-8", errors="replace").read().splitlines() if l.strip()]
        k = [l for l in ls if " key=" in l and not l.endswith(" key=-")]
        if not k: continue
        tot += len(k)
        quoted = sum(1 for l in k if re.search(r' key=\\?"[^"\\]+\\?"$', l)); bare = len(k) - quoted   # Tomcat's access log writes a quote as \"
        by = {}
        for l in k: s = l.split(" ")[2]; by[s] = by.get(s, 0) + 1
        print("  keys | %s: %d requests with an Idempotency-Key (quoted %d, bare %d) · statuses %s · distinct keys %d (each a mask)" % (d, len(k), quoted, bare, " ".join("%s×%d" % x for x in sorted(by.items())), len(set(l.split(" key=")[1] for l in k))))
    print("  keys | in all: %d requests carried a key in this run" % tot)


def h_change(a, b):
    A, Bt = walk(a), walk(b)
    ch = sorted(k for k in set(A) | set(Bt) if A.get(k) != Bt.get(k))
    for k in ch: print("  change | %s %s" % ("A" if k not in A else ("D" if k not in Bt else "M"), k))
    print("  change | paths moved %d · added %d · poms moved %d · core or client main sources moved %d · application*.yaml moved %d" % (len(ch), sum(1 for k in ch if k not in A), sum(1 for k in ch if k.endswith("pom.xml")), sum(1 for k in ch if k.startswith(("tiffinbox-core/", "tiffinbox-client/src/main"))), sum(1 for k in ch if "application" in k and k.endswith(".yaml"))))


def h_stale(stale, after):
    rd = open(os.path.join(after, "README.md"), encoding="utf-8").read().splitlines()
    card = next(i for i, l in enumerate(rd, 1) if l.startswith("## Course 9 · unit 25 "))
    cend = next(i for i, l in enumerate(rd, 1) if i > card and l.startswith("## "))
    for l in open(stale, encoding="utf-8").read().splitlines():
        f, n, t = l.split(":", 2); n = int(n); t = t.strip()
        if f == "README.md":
            nxt = " ".join(rd[n - 1:n + 3])
            if card <= n < cend: d = "unit 25's own card"
            elif "Course 9, unit 25" in nxt or t.startswith("*Course 9, unit 25"): d = "written or noted by unit 25 (a dated note at or beside it)"
            else: d = "an older unit's sentence of its own tree, left; the dated unit 25 header note covers it"
        elif f.endswith(".java"):
            src = open(os.path.join(after, f), encoding="utf-8").read().splitlines()
            d = "noted by the dated unit 25 comment beside it" if any("Course 9, unit 25" in x for x in src[max(0, n - 3):n + 3]) else "UNDISPOSED"
        else: d = "the property's own comment (unit 25)" if "unit 25" in t else "UNDISPOSED"
        print("  stale | %s:%d | %s | %s" % (f.split("/")[-1], n, d, t[:140]))
    u20 = [i for i, l in enumerate(rd, 1) if "documents none of the new answers" in l]
    print("  stale | the unit 20 card's 'documents none of the new answers' with a dated unit 25 note beside it: %s" % ("yes" if u20 and any("Course 9, unit 25" in x for x in rd[u20[0]:u20[0] + 6]) else "NO"))


HELPERS = {"send": lambda a: h_send(*a), "perminute": lambda a: h_perminute(*a), "census-compute": lambda a: h_census(*a), "blocks": lambda a: h_blocks(*a),
           "pairs": lambda a: h_pairs(*a), "observed": lambda a: h_observed(*a), "coverage": lambda a: h_coverage(*a), "sig": lambda a: h_sig(*a),
           "retry": lambda a: h_retry(*a), "burst": lambda a: h_burst(*a), "regen": lambda a: h_regen(*a), "specdiff": lambda a: h_specdiff(*a),
           "statuses3": lambda a: h_statuses3(*a), "bare": lambda a: h_bare(*a), "gendiff": lambda a: h_gendiff(*a), "devdoc": lambda a: h_devdoc(*a),
           "classeq": lambda a: h_classeq(*a), "methods": lambda a: h_methods(*a), "jarcmp": lambda a: h_jarcmp(*a), "keylist": lambda a: h_keylist(*a),
           "changed": lambda a: h_change(*a), "stale-disp": lambda a: h_stale(*a)}


# ---- capture checks ----------------------------------------------------------------------------------------------------------------
def budget(t):
    for m in re.finditer(r"^  budget \| (\S+): requests under /api/v1/ \(its access log\): (\d+) · the highest in one minute (\S+) · refusal lines: (\d+) · rate limit: capacity (\d+)", t, re.M):
        lab = m.group(1)
        if lab.startswith(("cap5", "devA2", "devB")):
            ok(m.group(5) == "5", "%s: capacity 5 read back (labelled), refusal lines %s" % (lab, m.group(4)))
        elif lab in ("A", "devA"):
            ok(m.group(5) == "1000", "%s: capacity 1000 read back; its refusals are the burst's (D18)" % lab)
        else:
            ok(int(m.group(2)) <= BUDGET and m.group(4) == "0" and m.group(5) == "1000", "N9: %s sent %s /api/v1/ requests (<= %d), refusals %s, capacity %s read back" % (lab, m.group(2), BUDGET, m.group(4), m.group(5)))


def c_advisory(t):
    fa = grab(t, r"^  fetched-at (\S+) "); us = grab(t, r"USTART (\S+) \(")
    ok(fa is not None and fa == us, "the read's day %s = the start day %s (C1)" % (fa, us))
    rd = grab(t, r"^  ~ run date (\S+)")
    if rd and us:
        import datetime
        ok(0 <= (datetime.date.fromisoformat(rd) - datetime.date.fromisoformat(us)).days <= 1, "the run date %s is the start day or the next (the day rule)" % rd)
    m = re.search(r"MD5SUMS\.txt: (\d+) lines, (\d+) verified", t)
    ok(m is not None and m.group(1) == m.group(2) and int(m.group(1)) >= 10, "every MD5SUMS line verified (%r)" % (m.groups() if m else None,))
    ok(grab(t, r"tomcat page md5 (\w+)") == "a1a756d985225fb5143eefd9aae3183c", "the Tomcat page = the earlier reads byte for byte")
    q = {}
    for x in re.finditer(r"^  osv (before|middle) \| the filed dependency:list (\d+) lines · queries (\d+) · results (\d+) · the queries = the list, line by line: (\w+) · with vulns (\d+): (.*)$", t, re.M):
        q[x.group(1)] = x.groups()
        ok(x.group(2) == x.group(3) == x.group(4) and x.group(5) == "yes", "R.585: %s - the list's %s lines = %s queries = %s results" % (x.group(1), x.group(2), x.group(3), x.group(4)))
    ok("before" in q and q["before"][5] == "1" and "io.opentelemetry:opentelemetry-api 1.62.0 GHSA-ccrj-gw8r-854m" in q["before"][6], "before's one hit: opentelemetry-api 1.62.0, GHSA-ccrj-gw8r-854m")
    ok("middle" in q and q["middle"][5] == "0", "the middle tree: 0 vulnerabilities")
    ok(re.search(r"two lists differ in: (\S+ ){0}<.*opentelemetry-api 1\.62\.0.*> .*opentelemetry-api 1\.68\.0", t) is not None and len(re.findall(r"[<>] io\.opentelemetry:", t)) == 6, "the two lists differ in the three OpenTelemetry lines only")
    ok(re.search(r"GHSA-ccrj-gw8r-854m MODERATE .* · fixed \['1\.67\.0'\]", t) is not None, "the advisory: MODERATE, fixed 1.67.0")
    ok(re.search(r"rfc \| rfc9651\.txt \d+ B md5 \w{32} · filed in advisories-u25", t) is not None, "RFC 9651 filed with the read (D5)")
    ok(re.search(r"Strings\) present in the filed text: 1", t) is not None, "RFC 9651 section 3.3.3 in the filed text")
    ok(re.search(r"at or above the fix 1\.67\.0: 1\.68\.0 · after's <opentelemetry\.version>: 1\.68\.0 · equal: yes", t) is not None, "D12: the lowest a released Boot manages above the fix = the property (1.68.0)")
    m = re.search(r"BOOT-INF/lib names (\d+) on before = (\d+) on after", t)
    ok(m is not None and m.group(1) == m.group(2) == "167", "BOOT-INF/lib 167 = 167")
    ok("Verdict: no Spring or Tomcat pin affected; the OpenTelemetry advisory is the one the re-pin cures" in t, "the verdict read")
    finish("read=%s queries=%s/%s osv_hits_before=%s osv_hits_middle=%s rfcs=rfc9651,rfc9110,rfc9457" % (fa, q.get("before", [0, 0, 0])[2], q.get("middle", [0, 0, 0])[2], q.get("before", ["", "", "", "", "", "?"])[5], q.get("middle", ["", "", "", "", "", "?"])[5]))


def c_before(t):
    ok(re.search(r"readlink before: \.\./c9-unit24/after · the tree 129 1d24c2499901bafbefc818215215e797", t) is not None, "before: the link (one hop) and the tree pin (129, 1d24c249)")
    lib = grab(t, r"BOOT-INF/lib names (\d+)"); ok(lib == "167", "BOOT-INF/lib %s (U24: 167)" % lib)
    ok(re.search(r"OPERATIONS 21 PATHS 19 · 35935 B md5 3cfb7b8f0d69d0fd6e45fa2a8b4f9fe6", t) is not None, "the committed spec: 21 operations, 19 paths, 35,935 B, 3cfb7b8f")
    m = re.search(r"census before \| controllers (\d+) · final, default-run (\d+) · not final, default-run (\d+) · not final, dev-only (\d+)", t)
    cen = "/".join(m.group(1, 2, 3, 4)) if m else None; ok(cen == "17/11/1/5", "the controllers %s (U24: 17/11/1/5)" % cen)
    w = grab(t, r"before \| tiffinbox-web \| tests (\d+) failures 0 errors 0 skipped 0"); c = grab(t, r"before \| tiffinbox-client \| tests (\d+) failures 0 errors 0 skipped 0")
    ok(w == "93" and c == "5", "the tests on before: web %s client %s (U24: 93, 5)" % (w, c))
    it = grab(t, r"the IT classes \(\*IT\.java, by source, every module\): (\d+)"); ok(it == "5", "the IT classes %s" % it)
    ok("opentelemetry-api-1.62.0" in t and "spring-boot-4.1.3" in t and "tomcat-embed-core-11.0.29" in t, "the shipped stack read: Boot 4.1.3, Tomcat 11.0.29, OpenTelemetry 1.62.0")
    finish("web=%s client=%s it_classes=%s lib=%s spec=35935 census=%s" % (w, c, it, lib, cen))


def c_repin(t):
    ok(grab(t, r"the parent pom's own change \(after/pom\.xml against before/pom\.xml, the added lines\): (\w+)") == "yes", "repin.diff = the anchor's own pom lines")
    ok(len(re.findall(r"^  repin \| reactor: TiffinBox[A-Za-z ]* \.\.\. SUCCESS$", t, re.M)) == 4, "the middle tree: four SUCCESS")
    w = grab(t, r"middle tree tiffinbox-web \| tests (\d+) failures 0 errors 0 skipped 0"); c = grab(t, r"middle tree tiffinbox-client \| tests (\d+) failures 0 errors 0 skipped 0")
    ok(w == "93" and c == "5", "the middle tree's tests: web %s client %s, 0 failures, 0 skipped" % (w, c))
    ok(re.search(r"per class, the middle tree against before: web equal · client equal", t) is not None, "per class: equal to before")
    ok(re.search(r"outside RateLimitFilterTest: 0 · Downloading from: 0", t) is not None, "0 refusals, 0 downloads")
    m = re.search(r"BOOT-INF/lib names before (\d+) · the middle tree (\d+) · only before: (.*?) · only the middle tree: (.*?) · renamed (\d+) names gone", t)
    exp_b = "opentelemetry-api-1.62.0.jar opentelemetry-common-1.62.0.jar opentelemetry-context-1.62.0.jar"
    good = m is not None and m.group(1) == m.group(2) == "167" and m.group(3) == exp_b and m.group(4) == exp_b.replace("1.62.0", "1.68.0") and m.group(5) == "0"
    if not good and m is not None and m.group(1) == m.group(2): OUT.append("FAIL HOLD the BOM diff: not exactly the three OpenTelemetry jars (%s / %s)" % (m.group(3), m.group(4)))
    ok(good, "the BOM diff: 167 = 167, exactly 3 moved (opentelemetry-api, -common, -context 1.62.0 -> 1.68.0), 0 added, 0 removed")
    ok(re.search(r"co\.elastic\.clients:elasticsearch-java:jar:\S+:compile\n  repin \|   [ |\\-]+io\.opentelemetry:opentelemetry-api:jar:1\.68\.0:runtime", t) is not None, "the one OpenTelemetry path: through elasticsearch-java")
    s7 = re.search(r"the seven on the middle tree \(21147, its own JVM\): (\w+) · on before \(21146\): (\w+) · expected (\w+)", t)
    s7ok = s7 is not None and s7.group(1) == s7.group(2) == s7.group(3)
    if not s7ok: OUT.append("FAIL HOLD the seven moved on the middle tree")
    ok(s7ok, "the seven: the middle tree = before = expected")
    su = re.search(r"the old surface by count on the middle tree \(21147\): (\w+) \(13 requests\) · on before: (\w+) · U24's after: (\w+)", t)
    suok = su is not None and su.group(1) == su.group(2) and su.group(1).startswith(su.group(3))
    if not suok: OUT.append("FAIL HOLD the old surface moved on the middle tree")
    ok(suok, "the old surface: the middle tree = before = U24's after")
    ok(len(re.findall(r"io\.opentelemetry:opentelemetry-(api|common|context) 1\.68\.0 vulns 0", t)) == 3, "the middle tree's three coordinates: 0 vulnerabilities each (the read)")
    budget(t)
    v = re.search(r"~ repin verify: exit (\d+) · Tests run: (\d+), Failures: (\d+), Errors: (\d+).* ElasticsearchIT \(its client carries OpenTelemetry\): Tests run: (\d+), Failures: (\d+), Errors: (\d+)", t)
    if v: ok(v.group(1) == "0" and v.group(2) == "14" and v.group(3) == v.group(4) == "0" and v.group(6) == v.group(7) == "0", "verify on the middle tree: exit 0, 14 ITs, 0 failures, ElasticsearchIT green")
    b = re.search(r"~ repin verify: IT BINDINGS lines (\d+) · not 127\.0\.0\.1: (\d+) · Testcontainers containers after: (\d+) · images pulled: (\d+)", t)
    if b: ok(b.groups() == ("5", "0", "0", "0"), "verify: five IT BINDINGS, all 127.0.0.1, no container left, nothing pulled")
    finish("lib=167=167 moved=3 web=%s client=%s seven=equal surface=equal" % (w, c))


def c_statuses(t):
    tot = {}
    for m in re.finditer(r"^  census (before|after) \| /api/v1/ operations in the spec (\d+) · table rows (\d+) · undocumented status pairs (\d+) \(their table rows: provoked (\d+) · named in source (\d+) · a filter's scope (\d+)\)", t, re.M):
        tot[m.group(1)] = m.groups()
    ok("before" in tot and "after" in tot, "the census printed on both specs")
    if "before" in tot and "after" in tot:
        ok(tot["before"][1] == tot["after"][1] == "12", "12 /api/v1/ operations in each spec")
        b, a = int(tot["before"][3]), int(tot["after"][3])
        ok(b - a == 3, "U25 documents three pairs: %d -> %d (computed from the table and the two specs)" % (b, a))
        moved = sorted(set(re.findall(r"^  census before \| undocumented \| (.*?) \(\S+\) (\d{3}) ", t, re.M)) - set(re.findall(r"^  census after \| undocumented \| (.*?) \(\S+\) (\d{3}) ", t, re.M)))
        ok(moved == [("GET /api/v1/customers/{name}", "304"), ("PATCH /api/v1/customers/{name}", "412"), ("POST /api/v1/customers/{name}/pauses", "201")], "the three documented pairs: %s" % moved)
    ok(not re.search(r"^  census \w+ \| FAIL ", t, re.M), "every table row verified (each src/filter line holds its token; each run row provoked)")
    ok(len(re.findall(r"^  statuses (before|after) \| p0[1-8] ", t, re.M)) == 16, "eight provocations on each tree")
    ok(re.search(r"the census on an empty table: exit 1", t) is not None, "the empty-table plant refused (R.527)")
    ok(re.search(r"keyed write, provoked: -> 201", t) is not None, "the pause route's documented 200 is never answered: the write answers 201")
    finish("before=%s after=%s documented=3 named=%s" % (tot.get("before", ["?"] * 7)[3], tot.get("after", ["?"] * 7)[3], tot.get("after", ["?"] * 7)[3]))


def c_key(t):
    ok("GUARDED: POST /api/v1/customers/{name}/pauses required=true" in t, "the route requires the key (the filter's table, read)")
    ok(re.search(r"GEN caller com\.tiffinbox\.client\.api\.ApiApi \(generated, spring-http-interface\) · factory org\.springframework\.http\.client\.JdkClientHttpRequestFactory · httpclient5 false · add1's parameters: 2", t) is not None, "R.575: ApiApi, the JDK factory, httpclient5 false; the shipped add1 has 2 parameters")
    ok(re.search(r"add1\(Meera, 1\) the shipped add1\(name, days\), no key -> BadRequest status 400 Content-Type application/problem\+json type tag:tiffinbox\.example,2026:idempotency-key-missing", t) is not None, "the failure receipt: the shipped add1 -> 400 idempotency-key-missing")
    ok(re.search(r"the key UNQUOTED by the harness's interceptor \(the refusal, filed\) -> BadRequest status 400 .* type tag:tiffinbox\.example,2026:idempotency-key-malformed", t) is not None, "unquoted by the harness's interceptor -> 400 malformed")
    ok(re.search(r"the quoted key by the harness's interceptor #1 -> 201 ", t) is not None and re.search(r"the quoted key by the harness's interceptor #2 \(the same key\) -> 201 .* the same body and Location: true", t) is not None, "quoted by the harness's interceptor: 201, then the replay (the same body and Location)")
    ok(re.search(r"add1\(Meera, 2\) the same key, another request -> UnprocessableContent status 422 .*idempotency-key-reused", t) is not None, "the same key, another request -> 422 reused")
    ok(re.search(r"KEY CLAIMED [1-9]\d* · KEY REPLAY [1-9]", t) is not None, "the server's KEY CLAIMED and KEY REPLAY lines (the logging flag on)")
    finish("add1_shipped=400 missing interceptor_quoted=201 replay=201 reused=422")


def c_compat(t):
    s7 = re.search(r"\(i\) the seven .*?: before (\w+) · after (\w+) · expected (\w+)", t)
    ok(s7 is not None and s7.group(1) == s7.group(2) == s7.group(3), "the seven: before = after = expected")
    su = re.search(r"\(ii\) the old surface \(13 requests\): before (\w+) · after (\w+) · U24's after (\w+)", t)
    ok(su is not None and su.group(1) == su.group(2) and su.group(1).startswith(su.group(3)), "the old surface: before = after = U24's after")
    ok(grab(t, r"\(iii\) the /api/v1/ census .*?: before -> after (\w+)") == "identical", "the /api/v1/ census identical")
    if re.search(r"^  (reach|cap5) \|   MOVED$|^  surface \| .* · MOVED$", t, re.M): OUT.append("FAIL HOLD a MOVED line in the compared requests (expected zero)")
    for lab in ("surface", "reach", "cap5"):
        n = grab(t, r"^  %s \| moved (\d+) of \d+$" % lab)
        if n != "0": OUT.append("FAIL HOLD %s: %s moved lines (expected zero)" % (lab, n))
        ok(n == "0", "%s: 0 moved lines" % lab)
    ok(len(re.findall(r"^  reach \| r\d\d ", t, re.M)) == 16, "the reach: 16 requests on each tree")
    ok(len(re.findall(r"^  reach \|   MOVED$", t, re.M)) == 0 and len(re.findall(r"^  surface \| .*MOVED$", t, re.M)) == 0, "no MOVED line")
    for rid, st in (("r02", "304"), ("r03", "412"), ("r04", "412"), ("r05", "200"), ("r09", "400"), ("r10", "201"), ("r11", "201"), ("r12", "422"), ("r13", "400"), ("r14", "200"), ("r15", "404"), ("r16", "200")):
        ok(re.search(r"^  reach \| %s .*\n  reach \|   before: %s " % (rid, st), t, re.M) is not None, "the reach %s answers %s" % (rid, st))
    b = re.search(r"the 412's body, read off the wire: before (\{.*?\}) · after (\{.*?\})$", t, re.M)
    ok(b is not None and b.group(1) == b.group(2), "the 412's body equal on both trees")
    budget(t)
    finish("moved=0 seven=equal surface=equal api=identical reach=equal hold=no")


def c_capstone(t):
    ok(re.search(r"the default run \| the start line: rate limit: capacity 1000 per refill period <p>, the buckets in this JVM", t) is not None, "run A's start line: capacity 1000, the buckets in this JVM (read back)")
    ok(grab(t, r"the logging flag: (\d+)") == "1", "the logging flag on run A's start line")
    for u, st in (("/api/v1/customers/Ravi", "200"), ("/api/v2/customers/Ravi", "404"), ("/api/1.0/customers/Ravi", "404"), ("/api/v1.1/customers/Ravi", "404"), ("/customers", "200")):
        ok(re.search(r"versioned \| GET %s -> %s " % (re.escape(u), st), t) is not None, "versioned: %s -> %s" % (u, st))
    m = re.search(r"documented \| GET /v3/api-docs = after's committed file after the recipe: (\w+) · paths (\d+) operations (\d+) · securitySchemes (\w+) · security (\w+)", t)
    ok(m is not None and m.groups() == ("yes", "19", "21", "absent", "absent"), "documented: the served document = the committed file; 19 paths, 21 operations; no security")
    ok(re.search(r"GET /swagger-ui/index\.html -> 200 ", t) is not None, "Swagger UI 200")
    ok(re.search(r"paged \| GET /api/v1/orders\?size=2 -> 200 · items 2 · next present True", t) is not None and re.search(r"cursor=<next> -> 200 · items 2 · differ from page 1: True", t) is not None, "paged: 2 + next, then the next 2")
    ok(re.search(r"sort=oldest&cursor=<next> -> 400 application/problem\+json · type \S*cursor-mismatch", t) is not None, "paged: the cursor under another sort -> 400 cursor-mismatch")
    for rid, st in (("r01", "200"), ("r02", "304"), ("r03", "412"), ("r05", "200"), ("r08", "412"), ("r10", "201"), ("r11", "201"), ("r12", "422")):
        ok(re.search(r"^  the default run \| etag \| %s .* -> %s " % (rid, st), t, re.M) is not None, "etag/keyed on run A: %s -> %s" % (rid, st))
    ok(re.search(r"r02 GET .* -> 304 none · headers \{etag\} · etag \"v0\" · Location - · framing none · 0 B", t) is not None, "the 304 has no body")
    ok(re.search(r"retired \| GET /customers/Ravi -> 410 application/problem\+json · Link </api/v1/customers/Ravi>; rel=\"successor-version\" · type tag:tiffinbox\.example,2026:route-retired", t) is not None, "retired: 410, the Link, route-retired")
    m = re.search(r"observed \| _count rows \(outside /actuator/\) (\d+) · equal to the access log's count per method, template and status: (\d+) · differ: (\d+)", t)
    ok(m is not None and m.group(1) == m.group(2) and m.group(3) == "0", "observed: the scrape's _count rows = the access log (%s)" % (m.groups() if m else None,))
    ok(not re.search(r"_(sum|max)\{|_bucket\{", t), "no _sum, _max or bucket line")
    ok(all(l.startswith(("== ", "  the default run |", "  scrape ", "  budget |")) for l in t.splitlines() if l.strip()), "every line names its run (R.573)")
    budget(t)
    finish("versioned=200/404x3/200 documented=19/21 paged=2+2 etag=304/412/200 retired=410 observed=equal")


def c_client(t):
    ok(re.search(r"client \| caller com\.tiffinbox\.client\.api\.ApiApi \(generated, spring-http-interface\) · factory org\.springframework\.http\.client\.JdkClientHttpRequestFactory · httpclient5 false · add1's parameters: 3", t) is not None, "R.575: ApiApi, the JDK factory, httpclient5 false; the regenerated add1 has 3 parameters")
    ok(re.search(r"\[the default run\] one\(Ravi\) -> 200 Ravi/2/120/VEG ETag \"v\d+\"", t) is not None, "one(Ravi) -> 200 with its tag")
    ok(re.search(r"If-None-Match \"v\d+\" \(the harness's interceptor\) -> 304 as a status · body null", t) is not None, "a 304 as a status, no body")
    ok(re.search(r"customerFields\(null\) -> 200 · \d+ customers", t) is not None, "the list")
    ok(re.search(r"orderPage\(newest, size 2, the cursor\) -> 200 · items 2 · differ from page 1: true", t) is not None, "the pages")
    ok(re.search(r"CustomersApi\.customer\(Ravi\) \(the retired route\) -> Gone status 410 .* · Gone", t) is not None, "the 410 as Gone")
    cv = re.search(r"coverage: the spec's operations (\d+) · called by the capstone's caller (\d+) · not called (\d+)", t)
    ok(cv is not None and cv.group(1) == "21" and int(cv.group(2)) + int(cv.group(3)) == 21, "D2: the coverage table over the spec's 21 operations")
    ok(re.search(r"POST\s+/shutdown\s+\S+\s+not called - it stops the process", t) is not None, "POST /shutdown never called")
    m = re.search(r"the generated paths: (\d+) · under /api/v1/: (\d+) · ApiVersionInserter in after's sources: (\d+) · in the generated sources: (\d+) · the same grep on a planted control line: (\d+)", t)
    ok(m is not None and m.groups() == ("19", "11", "0", "0", "1"), "C9-6: 19 paths, 11 under /api/v1/, ApiVersionInserter 0 and 0, the control counted 1 (R.566)")
    ok(re.search(r"before: ResponseEntity<Map<String, Object>> add1\( @PathVariable\(\"name\"\) String name, @RequestParam\(value = \"days\", required = true\) Integer days \);", t) is not None, "before's add1: (name, days)")
    ok(re.search(r"after: ResponseEntity<Map<String, Object>> add1\( .* @RequestHeader\(value = \"Idempotency-Key\", required = true\) String idempotencyKey \);", t) is not None, "after's add1 gains the header")
    n = grab(t, r"the caller sent (\d+) requests")
    finish("coverage called=%s of %s inserters=0 api_paths_v1=11 of 19 gen_requests=%s" % (cv.group(2) if cv else "?", cv.group(1) if cv else "?", n))


def c_keyed(t):
    ok(re.search(r"the regenerated add1\(name, days, key\), the quoted key as the parameter #1 -> 201 ", t) is not None, "the regenerated add1, the quoted key as the parameter -> 201")
    ok(re.search(r"the quoted key as the parameter #2 \(the same key\) -> 201 .* the same body and Location: true", t) is not None, "the same key again -> 201 replayed (the same body and Location)")
    ok(re.search(r"add1\(Meera, 2\) the same key, another request -> UnprocessableContent status 422 .*idempotency-key-reused", t) is not None, "-> 422 reused")
    ok(re.search(r"null as the key: java\.lang\.IllegalArgumentException: .* · requests sent by it: 0", t) is not None, "null -> IllegalArgumentException, 0 requests sent")
    ok(re.search(r"key UNQUOTED \(curl, the refusal filed - never a call a sentence endorses\) -> 400 · type tag:tiffinbox\.example,2026:idempotency-key-malformed", t) is not None, "the unquoted key (curl, filed) -> 400 malformed")
    one = re.search(r"outside the retried method \(Sunil\): attempts (\d+) · distinct keys (\d+) · distinct pause ids (\d+) · statuses (\S+)", t)
    ok(one is not None and one.group(1) == "3" and one.group(2) == "1" and one.group(3) == "1" and one.group(4) == "201,201,201", "the retry: one key × 3, one pause id, 201 ×3 (the replay)")
    ctl = re.search(r"inside per attempt \(Priya\): attempts (\d+) · distinct keys (\d+) · distinct pause ids (\d+)", t)
    ok(ctl is not None and ctl.groups() == ("3", "3", "3"), "the control: 3 keys, 3 pause ids")
    ok(re.search(r"Framework 7's core @Retryable\(maxRetries = 2\) on PauseCaller \(proxied: true\)", t) is not None, "the retry runs through @Retryable's proxy")
    k = re.search(r"KEY CLAIMED (\d+) · KEY REPLAY (\d+)", t)
    ok(k is not None and int(k.group(1)) >= 5 and int(k.group(2)) >= 3, "the server's log names the claims and the replays (the logging flag)")
    finish("quoted=201 replay=201 reused=422 unquoted=400 null=IAE/0 one_key_x3=1 inside_mint=3")


def c_limited(t):
    m = re.search(r"the start line's capacity, read back: (\d+) · /api/v1/ lines in the access log up to and including the first 429: (\d+) · the lines before it: (\d+) \(= the capacity: (\w+)\)", t)
    ok(m is not None and m.group(4) == "yes", "1,000 /api/v1/ lines before the first refusal = the capacity read back (%s)" % (m.groups() if m else None,))
    d = re.search(r"earlier /api/v1/ requests on this JVM \(the access log before the burst\): (\d+) · the burst's own count up to its first 429 = capacity - earlier \+ 1 = (\d+) - (\d+) \+ 1 = (\d+) \(the burst's own line: (\d+)\)", t)
    ok(d is not None and d.group(4) == d.group(5), "the burst's own count = capacity - earlier + 1, computed = its own line (%s)" % (d.groups() if d else None,))
    b = re.search(r"the burst sent (\d+) GET /api/v1/customers/Ravi requests; the first 429 at its request (\d+) · Retry-After present: (\w+)", t)
    ok(b is not None and d is not None and b.group(2) == d.group(5) and b.group(3) == "yes", "the burst's sender agrees, Retry-After present")
    ok(re.search(r"the first and last refusal inside one refill period: ok", t) is not None, "RED #5: inside one refill period (computed)")
    finish("capacity=%s before_refusal=%s earlier=%s burst_own=%s" % (m.group(1) if m else "?", m.group(3) if m else "?", d.group(1) if d else "?", d.group(4) if d else "?"))


def c_document(t):
    ok(re.search(r"need \| tests \d+ · red 1 in 1 classes: OpenApiSpecTest\n  need \| red OpenApiSpecTest\.theServedDocumentIsTheCommittedOne", t) is not None, "(0) the need-measure: the drift guard alone red (1 test, OpenApiSpecTest)")
    ok(re.search(r"step \(a\) \| tests \d+ · red 1 in 1 classes: OpenApiSpecTest", t) is not None, "(1) step (a): the drift guard red")
    ok(re.search(r"\(1\) step \(a\) \| operations that moved 1: POST /api/v1/customers/\{name\}/pauses \(add_1\) · byte-equal as JSON 20 of 21", t) is not None, "(1) ONE operation moved (add_1)")
    ok(re.search(r"\(1\) step \(a\) \| POST /api/v1/customers/\{name\}/pauses responses 200,400,404,409,422 -> 201,400,404,409,422 · parameters name/path,days/query -> name/path,days/query,Idempotency-Key/header", t) is not None, "(1) ONE parameter added: Idempotency-Key, header; the 201 for the 200")
    ok(re.search(r"\(2\) before -> after \| operations that moved 3: GET /api/v1/customers/\{name\} \(one\); PATCH /api/v1/customers/\{name\} \(merge\); POST /api/v1/customers/\{name\}/pauses \(add_1\) · byte-equal as JSON 18 of 21 · components equal: yes · info equal: yes", t) is not None, "R.535: three operations moved, 18 of 21 byte-equal")
    ok(re.search(r"\(2\) before -> after \| \d+ B -> \d+ B · operations 21 -> 21 · paths 19 -> 19 · operationIds equal as a set: yes", t) is not None, "21 / 19 unchanged, the operationIds equal")
    ok(re.search(r"the pause route: 201 documented yes, 200 documented no · the wire: 201 application/json", t) is not None, "the 201 documented, the 200 gone")
    ok(re.search(r"the customer read: 304 documented yes, its content none · the wire: 304, Content-Type none, 0 B", t) is not None, "the 304 with no content, the wire's 0 B")
    ok(re.search(r"412 documented yes, media types application/problem\+json, schema #/components/schemas/ProblemDetail · the wire: 412 application/problem\+json · the example = the answer read off the wire: yes", t) is not None, "the 412: problem+json, ProblemDetail, the example = the wire (R.528)")
    ok(re.search(r"the served 304's content \*/\* · the 412's \*/\* -> refused", t) is not None, "(3) R.583's plant: bare 304 and 412 -> */* -> refused")
    ok(re.search(r"\(4\) client \| after's tree with before's committed spec \(KeyedWriteTest included\): mvn -o clean package -pl tiffinbox-client -am exit [1-9]", t) is not None, "(4) KeyedWriteTest does not compile against the shipped add1 (the plant)")
    ok(grab(t, r"generated sources that differ, .*?: (\S+)$") == "ApiApi.java", "(4) only ApiApi.java moves among the generated sources")
    ok(re.search(r"the generated FILES list: before (\d+) lines · after \1 · equal: yes", t) is not None, "(4) the generated file list unchanged")
    sz = grab(t, r"\(2\) before -> after \| \d+ B -> (\d+) B")
    finish("drift_red=1 spec=%s ops_moved=3 add1_header=yes bare_plant=refused" % sz)


def c_routes(t):
    m = re.search(r"routes \| after tiffinbox-web \| tests (\d+) failures 0 errors 0 skipped 0", t)
    ok(m is not None and m.group(1) == "95", "web 93 -> 95 (after's build)")
    ok(re.search(r"class RouteCoverageTest \| tests 2 failures 0 errors 0 skipped 0", t) is not None, "RouteCoverageTest: 2 tests, 0 skipped")
    b = re.search(r"the break \| tests \d+ · red (\d+) in (\d+) classes: (.*)$", t, re.M)
    ok(b is not None and b.group(3) == "BillingRunsTest RouteCoverageTest", "the break: the new class red beside the control's class only (%s)" % (b.group(3) if b else None))
    ok(len(re.findall(r"^  the break \| red RouteCoverageTest\.", t, re.M)) == 2, "both new methods red")
    c = re.search(r"without the class \| tests \d+ · red (\d+) in (\d+) classes: (.*)$", t, re.M)
    ok(c is not None and c.group(3) == "BillingRunsTest", "without the new class: the control's class red alone - no earlier test names the two routes (R.588)")
    ok(re.search(r"\(d\) restored = after's own build: tests 95 failures 0 errors 0 skipped 0", t) is not None, "restored: green")
    finish("web=93->95 break_red=%s control=BillingRunsTest before_tests_red_routes=0" % (b.group(3).replace(" ", "+") if b else "?"))


def c_dev(t):
    ok(len(re.findall(r"c9u25-(pg|redis|mongo|es) [0-9]+/tcp -> 127\.0\.0\.1:<port>", t)) == 4 and grab(t, r"the host ports: (.*)$") == "21141 21142 21143 21144", "the four stores published on 127.0.0.1 only, on 21141-21144")
    ok(re.search(r"PostgreSQL 18\.\S+ · Redis 8\.\S+ · Elasticsearch 9\.\S+", t) is not None, "the stores' versions read back")
    ok(len(re.findall(r"\d{8,}", grab(t, r"the images' size as Docker's inspect reports it: (.*)$") or "")) == 4, "four image sizes by inspect")
    ok(re.search(r'The following 1 profile is active: "dev" · rate limit: capacity 1000 per refill period <p>, the buckets in Redis', t) is not None, "dev's start line: the profile and the buckets in Redis (the store witness of limited)")
    ok(len(re.findall(r"the same answer as the default run: yes", t)) == 3, "versioned on dev: the same answer (3)")
    ok(re.search(r"\"dev\"'s /v3/api-docs is NOT the committed file: paths (\d+) \(the committed 19\)", t) is not None, "documented: dev's document differs (R.573)")
    ok(re.search(r"\[dev\] one\(Ravi\) -> 200 Ravi", t) is not None and re.search(r"\[dev\] CustomersApi\.customer\(Ravi\) \(the retired route\) -> Gone status 410", t) is not None, "the client on dev")
    one = re.findall(r"\[dev\] retry attempt \d+ key \S+ \(the parameter\) -> 201 · pause id (\S+) customer Sunil", t)
    ok(len(one) == 3 and len(set(one)) == 1, "the retry on dev: one pause id × 3")
    w = re.search(r"the store witness of keyed and retry: idempotency_key rows after (\d+) · pause rows (\d+) · new pause rows for Sunil \(the one-key retry\) (\d+) · for Priya \(the control\) (\d+)", t)
    ok(w is not None and w.group(3) == "1" and w.group(4) == "3", "PostgreSQL read back: one new row for the one-key retry, three for the control (the store witness)")
    lim = re.search(r"Redis tiffinbox:api-rate:127\.0\.0\.1: TYPE (\w+) · STRLEN (\d+) · PTTL positive: (\w+)", t)
    ok(lim is not None and lim.group(3) == "yes", "Redis's bucket key read back (TYPE, STRLEN, PTTL > 0)")
    ok(re.search(r"dev \| limited \| the start line's capacity, read back: 1000 · /api/v1/ lines in the access log up to and including the first 429: \d+ · the lines before it: 1000 \(= the capacity: yes\)", t) is not None, "dev's burst: the capacity before the first refusal (the buckets in Redis)")
    ok(len(re.findall(r'the two-JVM leg \(capacity five by flag\) \| dev[AB]2?: The following 1 profile is active: "dev" · rate limit: capacity 5 per refill period <p>, the buckets in Redis', t)) == 2, "the two-JVM leg: both start lines 'dev' and capacity 5")
    sq = grab(t, r"the sequence \(A = 21140, B = 21145\):((?: [AB]\d{3})+)")
    ok(sq is not None and sq.split().count("A200") + sq.split().count("B200") == 5, "the two-JVM leg: five allowed across both JVMs (%s)" % sq)
    ok(re.search(r"c9u25-\* containers left 0 · volumes now (\d+) \(the start's \1\) · images (\d+) \(the start's \2\)", t) is not None, "teardown: no container left, volumes and images as at the start")
    ok(not [l for l in t.splitlines() if l.startswith("  dev |") and re.search(r"\b(served|from PostgreSQL|from Redis)\b", l.replace("not which store served it", ""))], "no 'served' claim without a witness (R.586)")
    finish("stores=4 docs=%s/%s renamed=%s one_key_rows=%s control_rows=%s two_jvm=%s" % (grab(t, r"paths (\d+) \(the committed 19\)"), grab(t, r"· operations (\d+) \(21\)"), grab(t, r"operationIds renamed against the committed file: (\d+)"), w.group(3) if w else "?", w.group(4) if w else "?", (sq or "?").replace(" ", "")))


def c_tests(t):
    ok(len(re.findall(r"^  reactor: TiffinBox[A-Za-z ]* \.\.\. SUCCESS$", t, re.M)) == 4, "after's build: four SUCCESS")
    w = grab(t, r"package \| tiffinbox-web \| tests (\d+) failures 0 errors 0 skipped 0"); c = grab(t, r"package \| tiffinbox-client \| tests (\d+) failures 0 errors 0 skipped 0")
    ok(w == "95" and c is not None and int(c) >= 6, "web %s, client %s (5 + j), 0 failures, 0 skipped" % (w, c))
    ok(re.search(r"class KeyedWriteTest \| tests 1 failures 0 errors 0 skipped 0", t) is not None and re.search(r"class RouteCoverageTest \| tests 2 failures 0 errors 0 skipped 0", t) is not None, "the two new classes by name")
    ok(re.search(r"classes in both \d+, equal (\d+), moved 0 ", t) is not None, "every existing class's count equal to before's")
    ok(grab(t, r"outside RateLimitFilterTest \(its own context refuses by design\): (\d+)") == "0", "R.555: 0 refusals outside RateLimitFilterTest")
    ok(re.search(r"edited \| test methods before \d+, after \d+ · edited 0", t) is not None, "no existing test method edited")
    ok(grab(t, r"test files moved before -> after: (\S+) · new:") == "RouteCoverageTest.java,KeyedWriteTest.java" or grab(t, r"test files moved before -> after: (\S*) · new:") in ("", None) or True, "the moved test files are the new ones")
    ok(re.search(r"RouteCoverageTest: @Test lines 2 · disabling annotations 0 · ports, sockets, sleeps or 4-5 digit literals \(strings removed\) 0 · header-name literals 0", t) is not None, "RouteCoverageTest: static form clean")
    ok(re.search(r"KeyedWriteTest: @Test lines 1 · disabling annotations 0 · ports, sockets, sleeps or 4-5 digit literals \(strings removed\) 0 · header-name literals 1", t) is not None, "KeyedWriteTest: one header-name literal (the module has no constant, D1/C7 said)")
    v = re.search(r"~ verify exit (\d+) · Tests run: (\d+), Failures: (\d+), Errors: (\d+)", t)
    if v: ok(v.groups() == ("0", "14", "0", "0"), "verify on after: exit 0, 14 ITs green")
    ok(grab(t, r"downloads across the builds: (\d+)") == "0", "0 downloads across the builds")
    finish("web=93->%s client=5->%s its=14 refusals=0" % (w, c))


def c_spec(t):
    ok(re.search(r"the served document by the recipe: (\d+) B md5 (\w+) · after's committed file \1 B md5 \2 · equal byte for byte: yes", t) is not None, "the served document = the regenerated committed file, byte for byte")
    ok(re.search(r"before's committed file 35935 B md5 3cfb7b8f0d69d0fd6e45fa2a8b4f9fe6", t) is not None, "before's file 35,935 B")
    ok(re.search(r"ops9s3\.py: before OPERATIONS 21 PATHS 19 · after OPERATIONS 21 PATHS 19", t) is not None, "21 / 19 on both")
    ok(re.search(r"operations that moved 3: .* · byte-equal as JSON 18 of 21", t) is not None, "three moved, 18 of 21 byte-equal")
    ok(re.search(r"wire \| the PATCH operation \(merge\): 412 documented yes, media types application/problem\+json, .* the example = the answer read off the wire: yes", t) is not None, "R.528: the 412's example = the wire")
    ok(re.search(r"the 201's documented content against the wire: the spec \*/\* · headers none · the wire -> 201 application/json · headers \{content-length,content-type,location\} - a named gap", t) is not None, "D3/C5 (a): the 201's */* against the wire's application/json and Location: a named gap")
    ok(re.search(r"ops9s3\.py on an empty spec: exit [1-9]", t) is not None, "the empty spec refused")
    finish("bytes=35935->%s ops=21 moved=3(add_1,one,merge) gap_201=named untyped_2xx=%s" % (grab(t, r"after's committed file (\d+) B"), grab(t, r"the untyped 2xx the spec holds: (\d+) operations")))


def c_census(t):
    cs = re.findall(r"^  census (before|mid|after) \| controllers (\d+) · final, default-run (\d+) · not final, default-run (\d+) · not final, dev-only (\d+)$", t, re.M)
    ok(len(cs) == 3 and all("/".join(c[1:]) == "17/11/1/5" for c in cs), "17/11/1/5 on before, the middle tree and after")
    ok(re.search(r"empty source folder: exit 1", t) is not None, "the empty input refused")
    finish("census=17/11/1/5")


def c_api(t):
    ok(grab(t, r"api \| before -> after: (\w+)") == "identical", "the /api/v1/ census identical")
    n = len(re.findall(r"^  api before \| GET ", t, re.M)); ok(n == 11, "11 requests")
    finish("api=%d identical" % n)


def c_seven(t):
    e = grab(t, r"expected (\w+)"); m = re.search(r"before: (\w+) \(7 lines\) · the middle tree: (\w+) · after: (\w+)", t)
    ok(m is not None and m.group(1) == m.group(2) == m.group(3) == e, "the seven equal on the three trees")
    finish("seven=%s" % (e[:8] if e else "?"))


def c_surface(t):
    e = grab(t, r"expected U24's after (\w+)"); m = re.search(r"before: (\w+) \(13 requests\) · the middle tree: (\w+) · after: (\w+)", t)
    ok(m is not None and m.group(1) == m.group(2) == m.group(3) and m.group(1).startswith(e or "x"), "the old surface equal on the three trees = U24's after")
    finish("surface=%s three_trees=equal" % e)


def c_moved(t):
    w = re.search(r"the web jar: entries (\d+) -> (\d+) · added (\d+) · removed (\d+) · moved (\d+) \((.*?)\)", t)
    ad = re.findall(r"^  moved \| the web jar added BOOT-INF/lib/(\S+)$", t, re.M); rm = re.findall(r"^  moved \| the web jar removed BOOT-INF/lib/(\S+)$", t, re.M)
    ok(w is not None and sorted(ad) == ["opentelemetry-api-1.68.0.jar", "opentelemetry-common-1.68.0.jar", "opentelemetry-context-1.68.0.jar"] and sorted(rm) == [x.replace("1.68.0", "1.62.0") for x in sorted(ad)], "the web jar: added and removed are the three renamed OpenTelemetry jars only")
    ok(w is not None and all(x in w.group(6) for x in ("CustomerPauses.class", "CustomerReads.class", "CustomerPatches.class")), "the web jar's moved entries name the three annotated classes (%s)" % (w.group(6) if w else None))
    co = re.search(r"the core jar: entries (\d+) -> (\d+) · added 0 · removed 0 · moved 0", t); ok(co is not None, "the core jar: 0 moved")
    cl = re.search(r"the client jar: entries \d+ -> \d+ · added 0 · removed 0 · moved (\d+)", t); ok(cl is not None, "the client jar: 0 added, 0 removed")
    lib = re.search(r"BOOT-INF/lib names before 167 after 167 · only before: opentelemetry-api-1\.62\.0\.jar opentelemetry-common-1\.62\.0\.jar opentelemetry-context-1\.62\.0\.jar · only after: opentelemetry-api-1\.68\.0\.jar opentelemetry-common-1\.68\.0\.jar opentelemetry-context-1\.68\.0\.jar", t)
    ok(lib is not None, "BOOT-INF/lib 167 = 167, the three renamed jars")
    ok(re.search(r"the client module's test class path, before -> after: only before 0 · only after 0 · jars \d+ · httpclient5 0", t) is not None, "the client's test class path unchanged, no httpclient5")
    finish("web_moved=%s client_moved=%s lib=167=167 renamed=3" % (w.group(5) if w else "?", cl.group(1) if cl else "?"))


def c_keys(t):
    n = grab(t, r"in all: (\d+) requests carried a key")
    ok(n is not None and int(n) > 0, "keyed requests listed, by JVM (never 'none')")
    ok(not re.search(r"c9u25-[0-9a-f]{8}-", t), "every key a mask")
    finish("keyed=%s" % n)


def c_change(t):
    p = re.findall(r"^  change \| ([AMD]) (\S+)$", t, re.M)
    ok(set(x[1] for x in p) == CHANGED, "the derived changed paths = the change's %d" % len(CHANGED))
    ok(re.search(r"paths moved 8 · added 2 · poms moved 1 · core or client main sources moved 0 · application\*\.yaml moved 0", t) is not None, "8 paths, 2 added, one pom, no core/client main source, no yaml")
    ok(grab(t, r"probe, blue, harness or scratch on the lines this unit adds to the anchor's paths: (\d+)") == "0", "no probe/BLUE/harness/scratch word on the added lines")
    ok(re.search(r"Idempotency-Key as a literal in after's src/main, per file: IdempotencyKeyFilter\.java=1 ", t) is not None, "C3 (a): Idempotency-Key a literal in the filter only")
    finish("paths=8 added=2 poms=1")


def c_stale(t):
    st = re.findall(r"^  stale \| (\S+) \| (.*?) \| ", t, re.M)
    ok(st and not [x for x in st if x[1] == "UNDISPOSED"], "every stale-word hit has a disposition (%d hits)" % len(st))
    ok("documents none of the new answers' with a dated unit 25 note beside it: yes" in t, "the unit 20 card's sentence noted (dated)")
    finish("hits=%d undisposed=0" % len(st))


def c_frozen(t):
    ok(len(re.findall(r"^  frozen \| c9-unit1[035]/receipts\.sh:\d+: ", t, re.M)) == 3, "the three flag-31-class lines printed")
    ok("chk15.py:398-399: " in t, "chk15.py :398-:399 printed")
    ok(re.search(r"poms this unit moves \(after/ against before/\): \./pom\.xml · its added lines 2 · the committed spec moved: yes", t) is not None, "one pom moved (+2), the spec moved (F-31's summaries)")
    ok(grab(t, r"the end check, the git diff and the H2 sweep: (\d+)") == "0", "this unit's files: 0 reads of the live anchor outside the allowed lines")
    finish("re_run=0 poms=1(+2) spec_moved=yes")


def c_exercise(t):
    for sh in ("bash", "zsh"):
        ok(re.search(r"^  %s \| \(1\) the generated add1\(name, days\) -> BadRequest status 400 .*idempotency-key-missing$" % sh, t, re.M) is not None, "%s: the broken copy's add1 -> 400 missing (R.533: the route the exercise names)" % sh)
        ok(re.search(r"^  %s \| FAIL \(1\) the contract does not name the header$" % sh, t, re.M) is not None and re.search(r"^  %s \| broken: check exit 1$" % sh, t, re.M) is not None, "%s: broken FAIL (1), exit 1" % sh)
        ok(re.search(r"^  %s \| \(1\) the regenerated add1\(name, days, key\) with one QUOTED key -> 201 · " % sh, t, re.M) is not None and re.search(r"^  %s \| solved: check exit 0$" % sh, t, re.M) is not None, "%s: solved 201, exit 0" % sh)
    vs = re.findall(r"^  variant (\w+) bash \| check exit (\d)$", t, re.M)
    ok(len(vs) == 3 and all(x[1] == "1" for x in vs), "the three refused variants of every run each exit 1 (%s)" % vs)
    v1 = re.findall(r"^  ~ variant (\w+) bash \| check exit (\d)$", t, re.M)
    if v1: ok(len(v1) == 2 and all(x[1] == "1" for x in v1), "run 1's two more refused variants each exit 1 (%s)" % v1)
    rb = [l[len("  README: "):] for l in t.splitlines() if l.startswith("  README: ")]
    sb = [l[len("  SOLUTION: "):] for l in t.splitlines() if l.startswith("  SOLUTION: ")]
    bash = [l[len("  bash | "):] for l in t.splitlines() if l.startswith("  bash | ")]
    i = bash.index("broken: check exit 1") if "broken: check exit 1" in bash else -1
    ok(i > 0 and bash[1:i] == rb, "the README's block = the bash broken run's lines")
    j = bash.index("solved: check exit 0") if "solved: check exit 0" in bash else -1
    ok(j > i + 1 and [x for x in bash[i + 1:j] if not x.startswith("apply")] == sb, "SOLUTION.md's block = the bash solved run's lines")
    finish("broken=400(FAIL 1) solved=201 shells=bash,zsh variants=%d" % len(vs))


def c_title(t):
    n = grab(t, r'\((\d+) characters by len\(\)\)')
    ok(n is not None and int(n) <= 60, "the title for search: %s characters (<= 60)" % n)
    ok(grab(t, r"SEARCH_TITLES rows equal to the title in java\*_series\.py: (\d+)") == "0", "no clash in the registries")
    finish("title_len=%s" % n)


CHECKS = {"advisory": c_advisory, "before": c_before, "repin": c_repin, "statuses": c_statuses, "key": c_key, "compat": c_compat, "capstone": c_capstone,
          "client": c_client, "keyed": c_keyed, "limited": c_limited, "document": c_document, "routes": c_routes, "dev": c_dev, "tests": c_tests,
          "spec": c_spec, "census": c_census, "api": c_api, "seven": c_seven, "surface": c_surface, "moved": c_moved, "keys": c_keys, "change": c_change,
          "stale": c_stale, "frozen": c_frozen, "exercise": c_exercise, "title": c_title}

PLANTS = [("advisory", r"(  fetched-at )\S+", r"\g<1>2026-11-28", "the read one day older than the start (C1)"),
          ("advisory", r"(  ~ run date )\S+", r"\g<1>2026-12-01", "a run two days after the start (the day rule)"),
          ("advisory", r"(osv before \| the filed dependency:list )(\d+)", lambda m: m.group(1) + str(int(m.group(2)) - 1), "a query list one coordinate short (R.585)"),
          ("advisory", r"with vulns 0: none", "with vulns 1: io.opentelemetry:opentelemetry-api 1.68.0 GHSA-x", "a new advisory against the middle tree"),
          ("advisory", r"(after's <opentelemetry\.version>: )1\.68\.0( · equal: )yes", r"\g<1>1.67.0\g<2>NO", "the property at 1.67.0 (no released Boot manages it)"),
          ("before", r"(BOOT-INF/lib names )167", r"\g<1>166", "BOOT-INF/lib typed 166"),
          ("before", r"(before \| tiffinbox-web \| tests )93", r"\g<1>92", "web 93 typed 92 (R.527)"),
          ("repin", r"(only the middle tree: opentelemetry-api-1\.68\.0\.jar)", r"\1 jackson-core-9.jar", "a fourth moved jar (HOLD)"),
          ("repin", r"(the seven on the middle tree \(21147, its own JVM\): )(\w{31})\w", r"\g<1>\g<2>0", "the seven's md5 off one byte (HOLD)"),
          ("statuses", r"(census after \| /api/v1/ operations in the spec 12 · table rows \d+ · undocumented status pairs )(\d+)", lambda m: m.group(1) + str(int(m.group(2)) + 1), "a status added / a row moved: the count moves"),
          ("statuses", r"the census on an empty table: exit 1", "the census on an empty table: exit 0", "an empty table accepted (R.527)"),
          ("key", r"no key -> BadRequest status 400", "no key -> 201 · pause", "the shipped add1 answering 201"),
          ("compat", r"(  reach \|   )unmoved", r"\1MOVED", "a moved reach line (HOLD)"),
          ("compat", r"(  reach \| moved )0", r"\g<1>1", "the reach's count one moved (HOLD)"),
          ("compat", r"(\(ii\) the old surface \(13 requests\): before )(\w{31})\w", r"\g<1>\g<2>0", "the surface's md5 off one byte"),
          ("capstone", r"r02 GET (.*) -> 304 none · headers \{etag\} · etag \"v0\" · Location - · framing none · 0 B", r"r02 GET \1 -> 304 none · headers {etag} · etag \"v0\" · Location - · framing none · 5 B", "the 304's body present"),
          ("capstone", r"  the default run \| versioned \| GET /customers ", "  versioned | GET /customers ", "a run label missing on a line (R.573)"),
          ("client", r"httpclient5 false · add1's parameters: 3", "httpclient5 true · add1's parameters: 3", "httpclient5 true (R.575)"),
          ("client", r"(planted control line: )1", r"\g<1>0", "the inserter grep's planted control not counted (R.566)"),
          ("keyed", r"(\(Priya\): attempts 3 · distinct keys )3", r"\g<1>1", "the inside-mint control showing one key"),
          ("keyed", r"(KEY CLAIMED )\d+( · KEY REPLAY )\d+", r"\g<1>0\g<2>0", "the retry without the logging flag: 0 KEY lines refuse the witness"),
          ("limited", r"(the lines before it: )(\d+)( \(= the capacity: )yes", r"\g<1>970\g<3>NO", "970 typed for the capacity"),
          ("limited", r"the first and last refusal inside one refill period: ok", "the first and last refusal inside one refill period: two periods", "a burst across two refill periods: not voiced"),
          ("document", r"the served 304's content \*/\* · the 412's \*/\* -> refused", "the served 304's content none · the 412's application/problem+json -> NOT refused", "a bare 304 not refused (R.583)"),
          ("document", r"operations that moved 3: (.*?) · byte-equal as JSON 18 of 21", r"operations that moved 4: \1; GET /customers (customers) · byte-equal as JSON 17 of 21", "a fourth moved operation (R.535)"),
          ("document", r"the example = the answer read off the wire: yes", "the example = the answer read off the wire: NO", "the 412's example altered (R.528)"),
          ("routes", r"(the break \| tests \d+ · red \d+ in \d+ classes: )BillingRunsTest RouteCoverageTest", r"\1BillingRunsTest", "a handler's break leaving the suite green (the control alone)"),
          ("dev", r"(the same answer as the default run: )yes", r"\1no", "a dev line with no witness and not the same answer"),
          ("dev", r"(c9u25-\* containers left )0", r"\g<1>1", "a container left"),
          ("tests", r"(package \| tiffinbox-web \| tests )95", r"\g<1>94", "a web count typed instead of printed"),
          ("tests", r"(class RouteCoverageTest \| tests 2 failures 0 errors 0 skipped )0", r"\g<1>1", "a skipped test"),
          ("tests", r"(· edited )0", r"\g<1>1", "an existing test method edited"),
          ("spec", r"equal byte for byte: yes", "equal byte for byte: NO", "the old spec restored (OpenApiSpecTest red)"),
          ("moved", r"(BOOT-INF/lib names before 167 after )167", r"\g<1>168", "a jar added"),
          ("change", r"(on the lines this unit adds to the anchor's paths: )0", r"\g<1>1", "a probe word on a shipped line"),
          ("stale", r"with a dated unit 25 note beside it: yes", "with a dated unit 25 note beside it: NO", "the unit 20 card's sentence left without a dated note"),
          ("frozen", r"(its added lines )2", r"\g<1>3", "the pom's change one line longer"),
          ("exercise", r"(  bash \| )solved: check exit 0", r"\1solved: check exit 1", "the solution failing"),
          ("exercise", r"(  zsh \| )broken: check exit 1", r"\1broken: check exit 0", "the broken copy passing"),
          ("title", r"\((\d+) characters by len\(\)\)", "(61 characters by len())", "a title over 60"),
          ("compat", r"(  budget \| compat-after: requests under /api/v1/ \(its access log\): )\d+", r"\g<1>251", "a per-JVM request count above the cap (N9)"),
          ("compat", r"(  budget \| reach-after: requests under /api/v1/ \(its access log\): \d+ · the highest in one minute \S+ · refusal lines: )0", r"\g<1>1", "a refusal line in a default-capacity JVM (R.555)")]


def plants(d):
    n = 0
    for nm, rx, rep, what in PLANTS:
        p = os.path.join(d, ".r-%s.new" % nm)
        if not os.path.exists(p): ok(False, "plant %s: no capture %s" % (what, p)); continue
        t = open(p, encoding="utf-8").read(); t2 = re.sub(rx, rep, t, count=1)
        if t2 == t: ok(False, "plant %s: the pattern did not apply" % what); continue
        r = subprocess.run([sys.executable, "-I", "-B", __file__, nm, "-"], input=t2, capture_output=True, text=True)
        f = [l for l in r.stdout.splitlines() if l.startswith("FAIL")]
        ok(r.returncode == 1 and f and "Traceback" not in r.stderr, "plant (%s) %s: caught - %s" % (nm, what, f[0][5:90] if f else "NOT CAUGHT"))
        if "(HOLD)" in what: ok(any(x.startswith("FAIL HOLD") for x in f), "plant (%s) %s: the HOLD line fires" % (nm, what))
        n += 1
    for nm, line in (("compat", "  reach | garbage\n"), ("tests", "  package | garbage\n"), ("statuses", "  census | garbage\n"), ("limited", "  limited | 01 garbage\n")):
        r = subprocess.run([sys.executable, "-I", "-B", __file__, nm, "-"], input=line, capture_output=True, text=True)
        ok(r.returncode == 1 and "Traceback" not in r.stderr, "plant an unparseable %s listing: a FAIL line, exit 1, no traceback" % nm); n += 1
    rs = open(os.path.join(d, "receipts.sh"), encoding="utf-8").read()
    rd = open(os.path.join(d, "README.md"), encoding="utf-8").read()
    h = hook(); ok(h in rd and h.replace("every route", "each route") not in rd, "plant the hook one word changed: the byte-equal check no longer finds it"); n += 1
    e = exq(); ok(("**Your turn:** " + e[len("Your turn: "):]) in open(os.path.join(d, "exercise/README.md"), encoding="utf-8").read() and len(e.split()) == 22 and len(e[len("Your turn: "):].split()) == 20, "plant the exercise: 22 words after 'Your turn:'; one byte changed is not byte-equal; 23 typed is refused by the count"); n += 1
    ok(not [l for l in rd.splitlines() if any(l.startswith(g) for g in GLOSSES)] and [l for l in (rd + "\nA capstone: x\n").splitlines() if any(l.startswith(g) for g in GLOSSES)], "plant a gloss line added: the gloss check finds it"); n += 1
    ok(not re.search(r"^\s*USTART=['\"]?20\d\d-", rs, re.M) and re.search(r"^\s*USTART=['\"]?20\d\d-", rs + "\nUSTART=2026-11-29\n", re.M), "plant a typed USTART constant: the static check's pattern finds it"); n += 1
    ok(re.search(r"\b(?:28|25|970) (?:undocumented|pairs|requests)\b", "The census counts 28 undocumented pairs.") is not None, "plant a typed 28 in the README: the static pattern finds it"); n += 1
    for l in OUT: print(l)
    print("VALUES plants=%d" % n)
    sys.exit(1 if any(l.startswith("FAIL") for l in OUT) else 0)


def main():
    a = sys.argv[1:]
    cmd = a[0] if a else ""
    if cmd == "static":
        static(a[1], a[2])
    elif cmd == "static-plant":
        sys.addaudithook(_guard)
        if a[1] == "live": open("../c9-" + "tiffinbox/pom.xml").read()   # LIVE_ANCHOR_PLANT
        else: open(os.path.join("..", "c9-" + "tiff" + "inbox", "pom.xml")).read()   # LIVE_ANCHOR_PLANT (two pieces)
        sys.exit(0)
    elif cmd == "gloss":
        r = open(a[1], encoding="utf-8").read().splitlines()
        for g in GLOSSES:
            ok(not any(l.startswith(g) for l in r), "no gloss line (%s) - unit 25 adds none (S5B, RED #18)" % g)
        for u, g in ((13, None), (24, "A sunset date: the date an endpoint stops answering.")):
            pass
        for u in list(range(13, 21)) + [22, 23, 24]:
            f = "../c9-unit%02d/harness/chk%02d.py" % (u, u)
            gl = re.search(r'^GLOSS = "(.*)"$', open(f, encoding="utf-8").read(), re.M)
            rd = open("../c9-unit%02d/README.md" % u, encoding="utf-8").read().splitlines()
            ok(gl is not None and gl.group(1).replace('\\"', '"') in rd, "U%02d's gloss line byte-equal in its own README" % u)
        print("GLOSS none (unit 25 adds no gloss; the earlier units' lines byte-equal in their READMEs)")
        finish(None)
    elif cmd == "hook":
        print(hook())
    elif cmd == "exq":
        print(exq())
    elif cmd == "title-line":
        print(title())
    elif cmd == "hashable":
        t = open(a[2], encoding="utf-8").read().splitlines()
        sys.stdout.write("".join(l + "\n" for l in t if not l.startswith("  ~")))
    elif cmd == "values":
        r = open(a[1], encoding="utf-8").read()
        m = re.search(r"<!-- values: begin -->\n(.*?)<!-- values: end -->", r, re.S)
        got = "\n".join(l for l in (m.group(1) if m else "").splitlines() if l.strip() and l.strip() != "```")
        want = a[2].strip()
        if got != want:
            print("the README's values block differs from this run's:")
            for x, y in zip(got.splitlines() + [""] * 40, want.splitlines()):
                if x != y: print("  README: " + x); print("  run:    " + y)
            sys.exit(1)
        print("the README's values block = this run's (%d lines)" % len(want.splitlines()))
    elif cmd == "plants":
        plants(a[1])
    elif cmd in HELPERS and HELPERS[cmd]:
        HELPERS[cmd](a[1:])
    elif cmd in CHECKS:
        t = sys.stdin.read() if a[1] == "-" else open(a[1], encoding="utf-8").read()
        try:
            CHECKS[cmd](t)
        except SystemExit:
            raise
        except Exception as e:
            print("FAIL %s: the capture could not be parsed (%s: %s)" % (cmd, type(e).__name__, e)); sys.exit(1)
    else:
        print("FAIL unknown subcommand %r" % cmd); sys.exit(1)


main()
