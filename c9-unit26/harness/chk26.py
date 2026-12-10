"""Course 9 unit 26's checker and capture printer (python3 -I -B harness/chk26.py BEAT ARGS...). Each beat prints one capture's text
from files read on the day (never a typed count) and ends with its own FAIL line and exit 1 when a check does not hold - never a
traceback. Paths are relative to c9-unit26/ (the receipt's folder); the track folder comes from TRACK_DIR, the registry folder from T9.
Beats: advisory before counts promise readers failure pin readme writes spec next safety change stale frozen exercise title static."""
import hashlib, json, os, re, subprocess, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__)); U = os.path.dirname(HERE); REPO = os.path.dirname(U)
TRACK = os.environ.get("TRACK_DIR", "")
T9 = os.environ.get("T9", os.path.expanduser("~/Desktop/PromptVidya-Automation"))
C8S = os.path.join(TRACK, "spring-data-beyond-jpa"); C9R = os.path.join(TRACK, "rest-apis-done-right")
RM = os.path.join(TRACK, "_briefs", "TRACK-ROADMAP.md")
H25 = "e6a0ce1"; PIN8 = "7698e93"
PUB_README = "73c9cee208ce63e9eb004ec453bfc19e"; NEW_README = "8dfaf66f07e38bbbb19dddc1605dbe1b"   # the published and the republished readme lines (U28's and this unit's receipts.md5 decide; see pin)
BAD = []

def md5b(b): return hashlib.md5(b).hexdigest()
def md5f(p): return md5b(open(p, "rb").read())
def rd(p): return open(p, encoding="utf-8").read()
def git(*a): return subprocess.run(["git", "-C", REPO] + list(a), capture_output=True, text=True).stdout
def ok(c, msg):
    if c: print("ok " + msg)
    else: print("FAIL " + msg); BAD.append(msg)
def done():
    if BAD: print("FAIL %d check(s) of %d" % (len(BAD), len(BAD))); sys.exit(1)
def say(s): print("  " + s)
def first(path, rx):
    """the first line of a tracked file matching rx: (line number, text) or None"""
    for i, l in enumerate(open(path, encoding="utf-8"), 1):
        if re.search(rx, l): return i, l.rstrip("\n")
    return None

def advisory(advu, lst, ustart):
    fa = rd(os.path.join(advu, "fetched-at.txt")).split("\n")[0]
    say("the advisory folder: rest-apis-done-right/_research/" + os.path.relpath(advu, os.path.join(C9R, "_research")) + " · fetched-at " + fa)
    ok(fa[:10] == ustart, "the read's day %s = the evidence's start day (USTART)" % fa[:10])
    n = 0
    for l in rd(os.path.join(advu, "MD5SUMS.txt")).splitlines():
        h, f = l.split(None, 1)
        if f == "MD5SUMS.txt": continue
        n += 1; ok(md5f(os.path.join(advu, f)) == h, "MD5SUMS.txt: %s" % f)
    say("MD5SUMS.txt: %d files verified" % n)
    v = [l for l in rd(os.path.join(advu, "VERDICT.txt")).splitlines() if l.startswith("Verdict:") or l.startswith("tomcat.apache.org")]
    for l in v: say("VERDICT.txt: " + l)
    mine = set()
    for x in open(lst):
        m = re.match(r"^\s+([^\s:]+:[^\s:]+:[^\s:]+:[^\s:]+:[^\s:]+)", x)   # Maven's resolved lines, its " -- module ..." note left out
        if m and not m.group(1).startswith("com.tiffinbox:"): mine.add(m.group(1))
    mine = sorted(mine); filed = sorted(x.strip() for x in open(os.path.join(advu, "coords-middle.txt")) if x.strip())
    ok(len(mine) > 0, "this tree's dependency:list is not empty")
    say("this tree's full dependency:list (all modules, all scopes, offline; TiffinBox's own coordinates left out): %d lines · the filed coords-middle.txt: %d lines" % (len(mine), len(filed)))
    ok(mine == filed, "the two lists are equal, coordinate by coordinate (diff: %d lines)" % len(set(mine) ^ set(filed)))
    r = json.load(open(os.path.join(advu, "osv-result-middle.json"))); vul = sum(1 for x in r.get("results", []) if x.get("vulns"))
    say("osv-result-middle.json: %d results, %d with vulnerabilities - the filed query covers this unit's own list (R.585)" % (len(r.get("results", [])), vul))
    ok(vul == 0, "the middle tree's OSV result has 0 vulnerabilities")
    done()

def surefire(sdir):
    t = f = s = 0; cls = {}
    for fn in sorted(os.listdir(sdir)):
        if fn.startswith("TEST-") and fn.endswith(".xml"):
            x = rd(os.path.join(sdir, fn)); m = re.search(r'<testsuite[^>]*?\btests="(\d+)"[^>]*?\bfailures="(\d+)"', x) or re.search(r'<testsuite[^>]*?\bfailures="(\d+)"[^>]*?\btests="(\d+)"', x)
            tt = int(re.search(r'\btests="(\d+)"', x).group(1)); ff = int(re.search(r'\bfailures="(\d+)"', x).group(1)); ss = int(re.search(r'\bskipped="(\d+)"', x).group(1))
            t += tt; f += ff; s += ss; cls[fn[5:-4].split(".")[-1]] = tt
    return t, f, s, cls

def before(tree, build):
    spec = os.path.join(tree, "tiffinbox-web/src/test/resources/openapi/tiffinbox.json")
    b = open(spec, "rb").read(); d = json.loads(b)
    ops = [(p, m) for p, it in d["paths"].items() for m in it if m in ("get", "put", "post", "delete", "patch", "head", "options", "trace")]
    say("the committed spec: %d bytes · md5 %s · operations %d · paths %d (ops9s3.py's rule: (path, method) pairs)" % (len(b), md5b(b), len(ops), len({p for p, _ in ops})))
    pom = rd(os.path.join(tree, "pom.xml")); ov = re.search(r"<opentelemetry\.version>([^<]+)<", pom)
    say("the parent pom: opentelemetry.version %s · spring-boot parent %s" % (ov.group(1) if ov else "absent", re.search(r"<version>([^<]+)</version>", re.search(r"<parent>.*?</parent>", pom, re.S).group(0)).group(1)))
    its = []
    for root, _, fs in os.walk(tree):
        for f in fs:
            if f.endswith("IT.java"): its.append(f)
    nit = sum(len(re.findall(r"@Test\b", rd(os.path.join(r, f)))) for r, _, fs in os.walk(tree) for f in fs if f.endswith("IT.java"))
    say("integration tests (the *IT.java sources, @Test methods; no verify here): %d classes, %d methods" % (len(its), nit))
    w = surefire(os.path.join(build, "tiffinbox-web/target/surefire-reports")); c = surefire(os.path.join(build, "tiffinbox-client/target/surefire-reports"))
    say("tests per runner (this unit's own offline package with tests, Surefire's XML read): web %d (failures %d, skipped %d) · client %d (failures %d, skipped %d) · KeyedWriteTest %s" % (w[0], w[1], w[2], c[0], c[1], c[2], c[3].get("KeyedWriteTest")))
    ok(w[1] == 0 and c[1] == 0 and w[0] > 0 and c[0] > 0, "the build's tests ran and none failed")
    jar = [f for f in os.listdir(os.path.join(build, "tiffinbox-web/target")) if f.endswith(".jar") and not f.endswith("-plain.jar")]
    ok(len(jar) == 1, "one web jar")
    names = zipfile.ZipFile(os.path.join(build, "tiffinbox-web/target", jar[0])).namelist()
    lib = [n for n in names if n.startswith("BOOT-INF/lib/") and n.endswith(".jar")]
    otel = [n.split("/")[-1] for n in lib if n.split("/")[-1].startswith("opentelemetry-api-")]
    say("the jar: BOOT-INF/lib %d jars · %s · spring-security jars %d" % (len(lib), " ".join(otel), sum(1 for n in lib if "spring-security" in n)))
    done()

def counts():
    sys.path.insert(0, T9); import java9_series as j
    say("the registry (java9_series.py): len(TITLES) %d · len(SECTIONS) %d · SECTION_OF 25 -> %d, 26 -> %d" % (len(j.TITLES), len(j.SECTIONS), j.SECTION_OF["25"], j.SECTION_OF["26"]))
    say("  TITLES 25: %s · TITLES 26: %s" % (j.TITLES["25"], j.TITLES["26"]))
    say("  SECTIONS: " + " · ".join(j.SECTIONS[k] for k in sorted(j.SECTIONS)))
    L = rd(RM).split("\n"); say("the roadmap: _briefs/TRACK-ROADMAP.md, md5 %s, %d lines" % (md5f(RM), len(L)))
    c9 = [i for i, l in enumerate(L) if l.startswith("### COURSE 9 ")]; c10 = [i for i, l in enumerate(L) if l.startswith("### COURSE 10 ")]
    ok(len(c9) == 1 and len(c10) == 1, "one Course 9 and one Course 10 heading")
    say("  :%d %s" % (c9[0] + 1, L[c9[0]])); say("  :%d %s" % (c10[0] + 1, L[c10[0]]))
    m9 = re.search(r"\((\d+) units · (\d+) sections\)", L[c9[0]]); ok(m9 and int(m9.group(1)) == len(j.TITLES) and int(m9.group(2)) == len(j.SECTIONS), "the roadmap's Course 9 heading = the registry's counts")
    end = next(i for i in range(c10[0] + 1, len(L)) if L[i].startswith("### COURSE "))
    units = [l for l in L[c10[0]:end] if re.match(r"^- \d\d \*\*", l)]; secs = [l for l in L[c10[0]:end] if re.match(r"^\*\*S\d ·", l)]
    m10 = re.search(r"\((\d+) units · (\d+) sections\)", L[c10[0]])
    say("  Course 10's unit lines counted between :%d and :%d: %d · its section heads: %d · its heading says %s · %s" % (c10[0] + 1, end + 1, len(units), len(secs), m10.group(1), m10.group(2)))
    ok(len(units) == int(m10.group(1)) and len(secs) == int(m10.group(2)), "Course 10's lines counted = its heading's counts")
    dirs = sorted(d for d in os.listdir(REPO) if re.match(r"c9-unit\d\d$", d) and os.path.isdir(os.path.join(REPO, d, "after")) and not os.path.islink(os.path.join(REPO, d, "after")))
    links = sorted(d for d in os.listdir(REPO) if re.match(r"c9-unit\d\d$", d) and os.path.islink(os.path.join(REPO, d, "after")))
    say("the anchor changes (c9-unit*/after as a folder): %d - %s" % (len(dirs), " ".join(d[7:] for d in dirs)))
    say("  after as a link: %d - %s · without c9-unit26: %d links" % (len(links), " ".join(d[7:] for d in links), len([d for d in links if d != "c9-unit26"])))
    ok("c9-unit26" in links and "c9-unit26" not in dirs, "c9-unit26/after is a link (this unit changes no anchor path)")
    n = sum(1 for l in git("log", "--format=%s", H25).splitlines() if l.startswith("Course 9 unit "))
    say("commits whose subject starts 'Course 9 unit ' up to unit 25's commit: %d" % n)
    done()

def promise():
    sc = os.path.join(C8S, "scripts-and-decks/28-whats-next-the-api-other-people-will-use.md"); L = rd(sc).split("\n")
    say("Course 8 unit 28's script: md5 %s · %d lines" % (md5f(sc), len(L) - 1))
    h = [k for k, l in enumerate(L) if l.startswith('> "') and "Course nine of nineteen" in l]; ok(len(h) == 1, "the hand-off, once as a quoted line of the script")
    sent = L[h[0]][3:].rstrip().rstrip('"') if h else ""
    say("  the hand-off (:%d, the quoted line, its sentence between the quotes): md5 %s" % (h[0] + 1 if h else 0, md5b(sent.encode())))
    pin = os.path.join(REPO, "c8-unit28/pinned.txt"); pb = open(pin, "rb").read()
    say("  c8-unit28/pinned.txt: md5 %s (the file, with its newline) · md5 %s (the sentence, without it)" % (md5b(pb), md5b(pb.rstrip(b"\n"))))
    ps = pb.decode().rstrip("\n"); pk = [k + 1 for k, l in enumerate(L) if ps in l]; say("  the pinned sentence in the script: lines %s" % " ".join(":%d" % k for k in pk)); ok(len(pk) >= 1, "the pinned sentence stands in the script")
    ok(rd(os.path.join(REPO, "c8-unit28/README.md")).count(ps) >= 1, "the pinned sentence stands in c8-unit28/README.md")
    sys.path.insert(0, T9); import java9_series as j
    say("  the hand-off's facts against the registry: %d units · %d sections · TITLES 01-03: %s · %s · %s" % (len(j.TITLES), len(j.SECTIONS), j.TITLES["01"], j.TITLES["02"], j.TITLES["03"]))
    cl = [l for l in L if "a program that is not TiffinBox" in l]; ok(len(cl) >= 1, "the close names a program that is not TiffinBox")
    u = rd(os.path.join(REPO, "c9-unit25/README.md")); m = first(os.path.join(REPO, "c9-unit25/README.md"), r"the caller's client leg sent `\d+` requests and its keyed leg `\d+`")
    say("  the close is paid by unit 25's client run (a program that is not TiffinBox called its routes): c9-unit25/README.md:%d - client leg %s requests, keyed leg %s" % ((m[0],) + re.search(r"client leg sent `(\d+)` requests and its keyed leg `(\d+)`", m[1]).groups()) if m else "  unit 25's client line: not found")
    ok(m is not None, "unit 25's README names its client's requests")
    done()

PAT = [r"\.\./README\.md", r"show [^ ]*:README\.md", r"join\([^)]*README\.md|open\([^)]*README\.md"]
def readers():
    rs = [l for l in git("ls-files", "*/receipts.sh").splitlines() if re.match(r"c\d+-unit\d+/receipts\.sh$|unit\d+/receipts\.sh$", l)]
    hit = [f for f in rs if re.search(PAT[0] + "|" + PAT[1], rd(os.path.join(REPO, f)))]
    say("(i) the H5.2 grep over %d tracked receipts.sh: %d hit - %s" % (len(rs), len(hit), " ".join(h.split("/")[0] for h in hit)))
    bl = []
    for c in ("data-jpa-hibernate", "spring-data-beyond-jpa", "spring-web-mvc", "rest-apis-done-right"):
        bd = os.path.join(TRACK, c, "_builders")
        if os.path.isdir(bd):
            for f in sorted(os.listdir(bd)):
                if f.endswith(".py") and re.search(PAT[0] + "|" + PAT[1], rd(os.path.join(bd, f))): bl.append(c + "/_builders/" + f)   # BLDFORM: a grep of the builders (R.580), no equality
    say("  the builders (_builders/*.py of the four Spring courses): %d hit - %s" % (len(bl), " ".join(bl)))   # BLDFORM: a grep of the builders (R.580), no equality
    hf = [l for l in git("ls-files").splitlines() if re.match(r"c\d+-unit\d+/harness/[^/]+\.(py|sh|mjs)$", l)]
    hh = []
    for f in hf:
        for i, l in enumerate(open(os.path.join(REPO, f), encoding="utf-8", errors="replace"), 1):
            if any(re.search(p, l) for p in PAT) and "README.md" in l: hh.append("%s:%d" % (f, i))
    hh28 = [h for h in hh if h.startswith("c8-unit28/")]
    say("(ii) the widened grep (three forms) over %d tracked harness files: %d hits · in c8-unit28: %s" % (len(hf), len(hh), " ".join(h.split(":")[1] for h in hh28)))
    say("  outside c8-unit28 and this unit: %s" % " ".join(sorted({h.split(":")[0] for h in hh if not h.startswith(("c8-unit28/", "c9-unit26/"))})))
    live = 0   # a live read: ../README.md as a file operand (after a space or <( ), a working-tree numstat, or chk28's os.path.join(REPO, "README.md")
    LV = r"(?:\s|<\()\.\./README\.md(?=\s|$|\)|;)|\$\(git -C \.\. diff --numstat \$BASE -- README\.md|join\(REPO, \"README\.md\"\)"
    for f in ("c8-unit28/receipts.sh", "c8-unit28/harness/chk28.py"):
        for i, l in enumerate(open(os.path.join(REPO, f), encoding="utf-8"), 1):
            if re.search(LV, l):
                live += 1; say("  LIVE %s:%d %s" % (f, i, l.strip()[:110]))
    say("  live reads of the root README in c8-unit28's receipt and checker (this tree): %d" % live)
    old = [l for f in ("c8-unit28/receipts.sh", "c8-unit28/harness/chk28.py") for l in git("show", "%s:%s" % (H25, f)).split("\n") if re.search(LV, l)]
    say("  the same rule on unit 25's commit (%s, unpinned): %d live reads" % (H25, len(old)))
    ctl = [l for l in git("show", "%s:c8-unit28/receipts.sh" % H25).split("\n") + ["cat ../README.md > x", 'R = rd(os.path.join(REPO, "README.md"))'] if re.search(LV, l)]
    ok(len(ctl) == len(old) - 1 + 2, "the planted controls (a live cat line, a join(REPO, README.md) read) are each counted (R.566): %d = %d + 2" % (len(ctl), len(old) - 1))
    r3 = []
    for f in [l for l in git("ls-files", "*.py", "*.sh").splitlines() if not l.startswith(("c8-unit28/", "c9-unit26/"))]:
        for i, l in enumerate(open(os.path.join(REPO, f), encoding="utf-8", errors="replace"), 1):
            if re.search(r"c8-unit28/(README\.md|receipts\.sh|receipts\.md5|harness/chk28\.py|pinned\.txt)", l): r3.append("%s:%d" % (f, i))
    say("(iii) readers of the Course 8 files the pin edits (tracked .py/.sh outside c8-unit28): %s" % " ".join(r3))
    c8r = rd(os.path.join(REPO, "c8-unit28/README.md")).split("\n")
    for rx in (r"^api: the pinned sentence, pinned\.txt md5 ", r"^PATCH /customers -> \d{3} · Allow "):
        k = [l for l in c8r if re.search(rx, l)]; ok(len(k) == 1, "c9-unit02's read %s finds one line in c8-unit28/README.md (md5 %s)" % (rx[:28], md5b(k[0].encode()) if k else "-"))
    tp = [f for f in os.listdir(T9) if f.endswith((".py", ".sh")) and "c8-unit28" in open(os.path.join(T9, f), encoding="utf-8", errors="replace").read()]
    say("  the registry folder's .py/.sh naming c8-unit28: %d" % len(tp))
    def sl(t): L = t.split("\n"); a = next(i for i, l in enumerate(L) if l.startswith("## Course 8 — ")); b = next(i for i in range(a, len(L)) if L[i].startswith("Videos publish")); return L[a:b]
    s0 = sl(git("show", H25 + ":README.md")); s1 = sl(git("show", "31a9744:README.md"))
    say("the slice c8-unit28 reads (## Course 8 - up to Videos publish): unit 25's README %d lines · this README %d lines · 'Course 9' lines inside: %d -> %d" % (len(s0), len(s1), sum("Course 9" in l for l in s0), sum("Course 9" in l for l in s1)))
    ok(live == 0, "0 live reads of the root README in c8-unit28's receipt and checker")
    done()

def readme():
    old = git("show", H25 + ":README.md"); new = git("show", "31a9744:README.md"); O = old.split("\n"); N = new.split("\n")
    say("the root README: unit 25's %d lines (md5 %s) -> %d lines (md5 %s)" % (len(O) - 1, md5b(old.encode()), len(N) - 1, md5b(new.encode())))
    a = next(i for i, l in enumerate(N) if l.startswith("## Course 9 — ")); v = next(i for i, l in enumerate(N) if l.startswith("Videos publish"))
    c8 = next(i for i, l in enumerate(N) if l.startswith("## Course 8 — "))
    ok(c8 < a < v, "the Course 9 section stands after Course 8's and before the Videos publish line")
    ok([l for l in O if l.startswith("Videos publish")] == [N[v]], "the Videos publish line is byte-equal")
    o8 = O[next(i for i, l in enumerate(O) if l.startswith("## Course 8 — ")):next(i for i, l in enumerate(O) if l.startswith("Videos publish"))]
    ok(N[c8:c8 + len(o8) - 1] == o8[:-1] and o8[-1] == "", "Course 8's section is byte-equal (%d lines and its blank)" % (len(o8) - 1))
    ns = git("diff", "--numstat", H25, "31a9744", "--", "README.md").split()
    say("git diff --numstat %s -- README.md: +%s -%s" % (H25, ns[0], ns[1]))
    ch = [i for i in range(3) if O[i] != N[i]] + ([3] if O[3] != N[3] else [])
    say("the top lines edited: %s (line 1 gains *REST APIs Done Right*, line 3 all nine courses, line 4 the c9 folders)" % " ".join(str(i + 1) for i in ch))
    ok(ns[1] == "3" and ch == [0, 2, 3], "three top lines edited, nothing else removed")
    for l in N[a:v]:
        if l.strip(): say("  | " + l)
    done()

WRITES = [("TiffinBoxServer.java", 266, "POST", "/customers", "application/json", "none", "c9-unit02/README.md", r"`400` \(`POST /customers`, no body"),
          ("DashboardPage.java", 91, "POST", "/customers", "form-urlencoded", "none", "c9-unit01/README.md", r"the form POST's `302`"),
          ("CustomerImport.java", 52, "POST", "/customers/import", "multipart/form-data", "none", "c9-unit18/README.md", r"POST /customers/import -> 413"),
          ("CustomerPatches.java", 95, "PATCH", "/api/v1/customers/{name}", "merge-patch+json", "none", "c9-unit20/exercise/README.md", r"\(merge\) -> 200"),
          ("CustomerPatches.java", 111, "PATCH", "/api/v1/customers/{name}", "json-patch+json", "none", "c9-unit20/exercise/README.md", r"\(JSON Patch\) -> 200"),
          ("CustomerPauses.java", 52, "POST", "/api/v1/customers/{name}/pauses", "application/json", "a request label (Idempotency-Key)", "c9-unit25/harness/answers.tsv", r"^POST /api/v1/customers/\{name\}/pauses\t201\trun"),
          ("BillingRuns.java", 103, "POST", "/api/v1/billing-runs", "application/json", "none", "c9-unit17/README.md", r"the POST answers `202`"),
          ("TiffinBoxServer.java", 316, "POST", "/shutdown", "-", "a shared token (X-Shutdown-Token)", "c9-unit02/README.md", r"`403` \(`POST /shutdown`, no token")]
def writes(tree, mappings, access, spec):
    src = os.path.join(tree, "tiffinbox-web/src/main/java/com/tiffinbox/web"); found = []
    for f in sorted(os.listdir(src)):
        if not f.endswith(".java"): continue
        L = rd(os.path.join(src, f)).split("\n"); dev = any(re.match(r"^@Profile\(\"dev\"\)", l) for l in L)
        for i, l in enumerate(L, 1):
            if re.match(r"\s+@(Post|Patch|Put|Delete)Mapping\b", l) or re.search(r"RequestMethod\.(POST|PUT|PATCH|DELETE)", l): found.append((f, i, dev, l.strip()))
    dflt = [x for x in found if not x[2]]; devs = [x for x in found if x[2]]
    say("(1) the source: %d write mappings on the default run, %d more under dev (%s) - no @PutMapping, no @DeleteMapping, no RequestMethod form: %s" % (len(dflt), len(devs), " ".join("%s:%d" % (x[0], x[1]) for x in devs), "yes" if not any(re.search("Put|Delete|RequestMethod", x[3]) for x in found) else "no"))
    m = json.load(open(mappings)); hs = []
    def walk(o):
        if isinstance(o, dict):
            if "predicate" in o and "details" in o and isinstance(o["details"], dict) and "requestMappingConditions" in o["details"]:
                c = o["details"]["requestMappingConditions"]; hm = o["details"].get("handlerMethod") or {}
                for meth in c.get("methods", []):
                    if meth in ("POST", "PUT", "PATCH", "DELETE"):
                        hs.append((meth, " ".join(c.get("patterns", [])), hm.get("className", "").split(".")[-1] + "#" + hm.get("name", "")))
            for v in o.values(): walk(v)
        elif isinstance(o, list):
            for v in o: walk(v)
    walk(m)
    hs = sorted(set(hs))
    say("(2) /actuator/mappings on the default run (the 21150 JVM): %d write handlers" % len(hs))
    for h in hs: say("    %-6s %-36s %s" % h)
    d = json.load(open(spec)); so = sorted((mm.upper(), p, op.get("operationId")) for p, it in d["paths"].items() for mm, op in it.items() if mm in ("post", "put", "patch", "delete"))
    say("(3) the committed spec: %d operations that write - %s" % (len(so), " ".join("%s:%s" % (x[0], x[2]) for x in so)))
    say("the difference, named: 8 handlers, %d operations - the two PATCH handlers are one OpenAPI operation (springdoc keys an operation by path + method: %s), and the form post shares POST /customers with the JSON post, whose one operation is %s" % (len(so), [x[2] for x in so if x[0] == "PATCH"], [x[2] for x in so if x[1] == "/customers"]))
    ok(len(so) == len(hs) - 2 and sum(1 for x in so if x[0] == "PATCH") == 1 and sum(1 for x in so if x[1] == "/customers") == 1, "the spec's count = the handlers' less the two shared keys")
    ok(len(dflt) == len(hs), "the source's default-run mappings = the JVM's write handlers")
    print("the handlers, each by its guard (read off the source) and its capture (a tracked file, cited by line on the day):")
    nc = 0
    for f, ln, meth, path, ct, guard, cf, rx in WRITES:
        L = rd(os.path.join(src, f)).split("\n"); ok(re.search(r"@(Post|Patch)Mapping", L[ln - 1]) is not None, "%s:%d is a write mapping" % (f, ln))
        c = first(os.path.join(REPO, cf), rx)
        if c: nc += 1
        say("%-5s %-34s %-22s guard: %-34s capture: %s" % (meth, path, ct, guard, ("%s:%d" % (cf, c[0])) if c else "NONE"))
        ok(c is not None, "%s %s (%s) has a cited capture" % (meth, path, f))
    say("handlers with a cited capture: %d of %d · the one that asks for a credential: /shutdown's shared token (no token -> 403)" % (nc, len(WRITES)))
    g = rd(os.path.join(src, "IdempotencyKeyFilter.java")); gi = g.split("\n").index(next(l for l in g.split("\n") if "List<Guarded> GUARDED" in l)) + 1
    say("the key filter's GUARDED list: IdempotencyKeyFilter.java:%d - a request header the caller mints, not an identity" % gi)
    bl = first(os.path.join(src, "CustomerBills.java"), r"bill-link")
    say("a GET that grants (C9-23): CustomerBills.java:%d (a signed link: a signature, not a login) - by source, no request sent" % bl[0] if bl else "bill-link: not found")
    lines = [l for l in open(access) if l.strip()]; ng = [l for l in lines if not l.startswith("GET ")]
    say("the 21150 JVM's access log: %d requests, %d not GET (no write is sent by this receipt)" % (len(lines), len(ng)))
    ok(len(lines) > 0 and not ng, "only GETs were sent")
    done()

def spec(committed, served, jar, tree):
    for nm, p in (("the committed spec", committed), ("the served /v3/api-docs", served)):
        d = json.load(open(p)); ss = len((d.get("components") or {}).get("securitySchemes") or {}); se = len(d.get("security") or []) + sum(1 for it in d["paths"].values() for op in it.values() if isinstance(op, dict) and op.get("security"))
        say("%s: securitySchemes %d · security requirements %d" % (nm, ss, se)); ok(ss == 0 and se == 0, "%s declares no security scheme" % nm)
    pl = json.load(open(committed)); pl.setdefault("components", {})["securitySchemes"] = {"bearer": {"type": "http", "scheme": "bearer"}}
    ok(len(pl["components"]["securitySchemes"]) == 1, "the planted control: a copy with one securitySchemes member counts 1 (R.566)")
    names = zipfile.ZipFile(jar).namelist(); sec = [n for n in names if n.startswith("BOOT-INF/lib/") and "spring-security" in n]
    ctl = sum(1 for n in names + ["BOOT-INF/lib/spring-security-core-x.jar"] if n.startswith("BOOT-INF/lib/") and "spring-security" in n)
    say("the jar's BOOT-INF/lib: spring-security jars %d (the control with one planted name: %d)" % (len(sec), ctl)); ok(not sec and ctl == 1, "no spring-security jar, the control counts 1")
    cors = 0
    for r, _, fs in os.walk(os.path.join(tree, "tiffinbox-web/src/main")):
        for f in fs:
            if f.endswith(".java"): cors += len(re.findall(r"@CrossOrigin|\bcors\b|CorsRegistry", rd(os.path.join(r, f)), re.I))
    say("CORS in src/main: %d (@CrossOrigin, cors, CorsRegistry)" % cors)
    for ln in (75, 119):
        pass
    a = first(os.path.join(REPO, "c9-unit09/README.md"), r"securitySchemes\.bearer"); b = first(os.path.join(REPO, "c9-unit09/README.md"), r"the security part says what the anchor has: none yet")
    sys.path.insert(0, T9); import java9_series as j
    say("called back by title, %s: c9-unit09/README.md:%d (a bearer scheme on the harness's copy) and :%d (none yet on the anchor)" % (j.TITLES["09"], a[0] if a else 0, b[0] if b else 0))
    ok(a is not None and b is not None, "unit 09's two lines found")
    done()

def nxt():
    L = rd(RM).split("\n"); i = next(k for k, l in enumerate(L) if l.startswith("### COURSE 10 "))
    t = re.match(r"### COURSE 10 — (.*) \((\d+) units · (\d+) sections\)", L[i]); say("the next course, by title (TRACK-ROADMAP.md :%d): %s · %s units · %s sections" % (i + 1, t.group(1), t.group(2), t.group(3)))
    ok(t.group(1) == "Spring Security — complete", "the title as spelled")
    for rx in (r"^- 01 \*\*The Threat Model First\*\*", r"^- 41 \*\*Testing Security\*\*"):
        k = next(n for n in range(i, len(L)) if re.match(rx, L[n])); say("  :%d %s" % (k + 1, re.search(r"\*\*([^*]+)\*\*", L[k]).group(1)))
    up = os.path.join(T9, "upload_java9.py"); tz = first(up, r"^TEASE\[_LAST\]")
    say("  the tease (upload_java9.py:%d, the copy step's): %s" % (tz[0], re.search(r'"([^"]+)"', tz[1]).group(1)) if tz else "  no tease line")
    done()

LIVE = [("_builders/s828.py", "d3576667a0a7a947045c0244e19265bb"), ("scripts-and-decks/28-whats-next-the-api-other-people-will-use.md", "14e9bb3bce4548c979403592ebf5ac58"),
        ("scripts-and-decks/28-whats-next-the-api-other-people-will-use-slides.html", "00d666c54556cb9673ff0ee45e1fdd6e")]
def safety(dlive):
    for p, w in LIVE:
        h = md5f(os.path.join(C8S, p)); say("%s md5 %s" % (p, h)); ok(h == w, "%s is the start's" % p)
    pr = [f for f in os.listdir(os.path.join(C8S, "scripts-and-decks")) if f.startswith("28-") and "prompter" in f]
    for f in sorted(pr): say("scripts-and-decks/%s md5 %s" % (f, md5f(os.path.join(C8S, "scripts-and-decks", f))))
    rec = os.path.join(C8S, "recordings/28")
    for f in sorted(os.listdir(rec)):
        if f.endswith((".mp4", ".srt")): say("recordings/28/%s md5 %s" % (f, md5f(os.path.join(rec, f))))
    for n in ("readme", "counts", "api"):
        p = os.path.join(dlive, ".r-%s.out" % n); say("D/c8-unit28/.r-%s.out md5 %s" % (n, md5f(p) if os.path.exists(p) else "absent"))
    deck = rd(os.path.join(C8S, LIVE[2][0])).split("\n"); sh = [k + 1 for k, l in enumerate(deck) if "$ cat ../README.md" in l]
    say("the live deck's lines that show $ cat ../README.md: %d (%s)" % (len(sh), " ".join(":%d" % k for k in sh)))
    b = rd(os.path.join(REPO, "c8-unit28/harness/s828.py")); say("c8-unit28/harness/s828.py md5 %s" % md5b(b.encode()))
    bs = rd(os.path.join(C8S, "_builders/s828.py")).split("\n")
    for k, l in enumerate(bs, 1):
        if "receipts.md5 = the evidence commit's" in l or "is not the published capture" in l: say("the live builder's assertion :%d - stops on the republished receipts.md5 by design; not edited, not run" % k)
    done()

def stale():
    for f in ("c8-unit28/README.md", "README.md"):
        for i, l in enumerate((git("show", "31a9744:README.md") if f == "README.md" else rd(os.path.join(REPO, f))).split("\n"), 1):
            if re.search(r"cat \.\./README|read live|live read|pins this read|eight courses|all eight", l, re.I):
                say("%s:%d %s" % (f, i, l.strip()[:120]))
    t = rd(os.path.join(REPO, "c8-unit28/README.md")); ok("Course 9, unit 26 (2026-11-29): the README read of part 6 was pinned to `7698e93`" in t, "c8-unit28/README.md carries the dated paragraph beside the sentence it tells")
    done()

if __name__ == "__main__":
    a = sys.argv[1:]
    try:
        {"advisory": lambda: advisory(a[1], a[2], a[3]), "before": lambda: before(a[1], a[2]), "counts": counts, "promise": promise, "readers": readers,
         "readme": readme, "writes": lambda: writes(a[1], a[2], a[3], a[4]), "spec": lambda: spec(a[1], a[2], a[3], a[4]), "next": nxt,
         "safety": lambda: safety(a[1]), "stale": stale}[a[0]]()
    except (OSError, KeyError, IndexError, ValueError, StopIteration, AttributeError, TypeError) as e:
        print("FAIL %s: %s: %s" % (a[0] if a else "-", type(e).__name__, e)); sys.exit(1)
