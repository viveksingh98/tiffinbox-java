#!/usr/bin/env python3
"""chk15.py UNITDIR — Course 11 unit 15's checker (chk13's form). Each check reads the shipped captures (.r-*.out, README.md, the harness and
exercise sources, exercise/QUESTION.txt) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing
changed the way a wrong run or a wrong sentence would change it (must be red). Exit 0 only if every check is green on the real text AND red on
its plant. Values are read off the lines (the table's CELL and RED lines per plant and method, the fake's printed divergences, the proxy's
printed class per run, the exercise's two runs per answer), never a verdict word alone. A plant replaces EVERY copy of its anchor text."""
import glob, os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
CAPS = ("tree", "table", "proxy", "fake", "w", "c3", "exercise", "stale")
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
COLS = ("clean", "p1-swap", "p2-nosort", "p3-noevict")
STYLE = {"t1MockVerifyAny": "T1 mock, verify(save(any()))", "t1MockCaptor": "T1 mock, ArgumentCaptor", "t1Fake": "T1 fake, read back",
         "t2MockSortedStub": "T2 mock, stub of findAll(Sort.by(name)) only", "t2Fake": "T2 fake, findAll", "t3Mock": "T3 mock, willThrow 23505",
         "t3Fake": "T3 fake, unique name", "t4PlainNewFake": "T4 plain new + fake (no Spring)", "t4ContextFake": "T4 Spring context + fake"}
# the cells as measured (EV15a; BLUE's u15-*.key.txt the same): every cell GREEN but these
REDS = {("p1-swap", "t1MockCaptor"), ("p1-swap", "t1Fake"), ("p2-nosort", "t2MockSortedStub"), ("p3-noevict", "t4ContextFake")}
REDLINE = {("p1-swap", "t1MockCaptor"): "[T1 captor mealsPerDay] | expected: 2 |  but was: 120",
           ("p1-swap", "t1Fake"): "[T1 fake read back] | Expecting actual: |   Optional[Customer[name=Asha, mealsPerDay=120, pricePerMeal=2, mealType=VEG]] | to contain: |   Customer[name=Asha, mealsPerDay=2, pricePerMeal=120, mealType=VEG]",
           ("p2-nosort", "t2MockSortedStub"): '[T2 mock] | Expecting actual: |   [] | to contain exactly (and in same order): |   ["Meera", "Ravi"]',
           ("p3-noevict", "t4ContextFake"): '[T4 context + fake] | Expecting ArrayList: |   [] | to contain: |   ["Asha"]'}
def cells(t):
    out = {}
    for m in re.finditer(r"^  CELL (.+?) +\| clean (\w+) +\| P1 swap (\w+) +\| P2 no Sort (\w+) +\| P3 no evict (\w+) +\| (\w+)$", t, re.M):
        style, meth = m.group(1).strip(), m.group(6)
        for c, v in zip(COLS, m.group(2, 3, 4, 5)): out[(c, meth)] = (v, style)
    return out
def c_tree(T):
    t = T["tree"]
    a, b = g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t), g(r"HEAD:c11-unit14/after ([0-9a-f]{40})", t)
    return a and a == b and "equal: yes" in t and "byte for byte (target/ excluded): yes" in t and "0 of before/ after/ present" in t
def c_s1139(T):
    return (re.search(r"package com\.tiffinbox or below: 0 ·", T["tree"]) is not None and "files added under the scratch copy's src/test/java/com/tiffinbox: 0" in T["tree"]
            and not re.search(r"^package com\.tiffinbox", T["src"], re.M) and len(re.findall(r"^package ev15h;$", T["src"], re.M)) == 3)
def c_plants(T):
    t = T["table"]; n = g(r"(\d+) runs per column", t)
    if not n: return False
    for c, d in (("clean", "0"), ("p1-swap", "2"), ("p2-nosort", "2"), ("p3-noevict", "1")):
        if len(re.findall(rf"^  PLANTED {c} run \d+: CustomerRepository\.java vs the anchor's: {d} lines differ$", t, re.M)) != int(n): return False
    return "PUT BACK after the last run: CustomerRepository.java = the anchor's: yes" in t and "PLANT-FAIL" not in t
def c_same(T): return "the same files as EV15c's runs (EV15a's + the RED-U15 #205 rename and one println): yes" in T["table"]
def c_runs(T):
    m = re.search(r"give the same rows: clean (\w+) · p1-swap (\w+) · p2-nosort (\w+) · p3-noevict (\w+)", T["table"])
    return m is not None and all(x == "yes" for x in m.groups())
def c_cells(T):                # each cell where it was measured, under the right plant AND the right test style (method ↔ style)
    cs = cells(T["table"])
    if len(cs) != 36: return False
    for (c, meth), (v, style) in cs.items():
        if STYLE.get(meth) != style: return False
        if v != ("RED" if (c, meth) in REDS else "GREEN"): return False
    return True
def c_clean(T): return re.search(r"^  COLUMN clean: green 9 · red 0$", T["table"], re.M) is not None and all(v == "GREEN" for (c, _), (v, _) in cells(T["table"]).items() if c == "clean")
def c_sibling(T):              # a green cell under a plant is said only beside a red cell in the same plant row
    cs = cells(T["table"])
    return all(any(cs.get((c, m), ("",))[0] == "RED" for m in STYLE) for c in COLS[1:]) and "NO RED SIBLING" not in T["table"]
def c_redlines(T):             # each red's own line, under its own plant and method (the RED line agrees with the CELL)
    t = T["table"]; got = {}
    for m in re.finditer(r"^  RED ([a-z0-9-]+) · (.+?) · (\w+) :: \S+ :: (.*)$", t, re.M):
        if STYLE.get(m.group(3)) != m.group(2): return False
        got[(m.group(1), m.group(3))] = m.group(4)
    return set(got) == REDS and all(REDLINE[k] in got[k] for k in REDS)
def c_hazard(T):
    t = T["table"]
    return ("CONSOLE Tests run: 9, Failures: 0, Errors: 0, Skipped: 0 -- in ev15h.MockFakeTest$InAContext" in t and
            "CONSOLE Tests run: 0, Failures: 0, Errors: 0, Skipped: 0 -- in ev15h.MockFakeTest\n" in t and
            "holds 9 methods: classname ev15h.MockFakeTest 8 · classname ev15h.MockFakeTest$InAContext 1" in t)
FAKE = ['EV15 FAKE D1 ignores Sort: saved Ravi then Meera; findAll(Sort.by("name")) answered [Ravi, Meera] (the real query orders by name)',
        "EV15 FAKE D2 keeps the unique name: a second save of Ravi threw DataIntegrityViolationException · SQLState 23505",
        "EV15 FAKE D3 refuses count(): java.lang.UnsupportedOperationException: fake: count",
        "EV15 FAKE D3 refuses findById(): java.lang.UnsupportedOperationException: fake: findById",
        "EV15 FAKE D3 refuses deleteAll(): java.lang.UnsupportedOperationException: fake: deleteAll"]
def c_fake(T):
    t = T["fake"]
    return all(("  " + f + "\n") in t for f in FAKE) and re.search(r"^  EV15 FAKE D4 answers 3 method names \(save, findAll, findByName\) of \d+ distinct", t, re.M) is not None and "the test's own result: GREEN" in t
def blocks(t):
    return {m.group(1): m.group(2) for m in re.finditer(r"^\[(clean|p3-noevict) run 1\]\n((?:  .*\n)+)", t, re.M)}
def c_proxy_ctx(T):            # the proxy's class line present in the context run (clean and P3), by the cache advisor, the cache manager printed
    b = blocks(T["proxy"])
    return len(b) == 2 and all(re.search(r"^  EV15 T4 context: bean class com\.tiffinbox\.CustomerRepository\$\$SpringCGLIB\$\$\d+ · AOP proxy true · CGLIB proxy true", x, re.M)
                                 and "the proxy's advisors BeanFactoryCacheOperationSourceAdvisor(CacheInterceptor)" in x
                                 and "cache manager org.springframework.cache.concurrent.ConcurrentMapCacheManager · caches [customers, customer]" in x for x in b.values()) \
        and "the context prints one: 1" in T["proxy"]
def c_proxy_plain(T):          # ... and ABSENT from the plain-new run
    b = blocks(T["proxy"])
    return len(b) == 2 and all("  EV15 T4 plain new: bean class com.tiffinbox.CustomerRepository · AOP proxy false\n" in x and not re.search(r"plain new: .*SpringCGLIB", x) for x in b.values()) \
        and "plain new prints no proxy class: 0" in T["proxy"]
def c_proxy_src(T):            # the annotations read from the source by line, the harness context's own @EnableCaching read from its file
    t = T["proxy"]
    return (re.search(r"\|\d+:@CacheEvict\(cacheNames = \"customers\", allEntries = true\)\|", t) is not None and re.search(r"\|\d+:@Cacheable\(cacheNames = \"customers\", sync = true\)", t) is not None
            and re.search(r"MockFakeTest\.java\): .*\d+:@EnableCaching", t) is not None and "NOT used by the harness context" in t)
def c_warn(T):
    t = T["w"]; per = re.findall(r"(?:clean|p1-swap|p2-nosort|p3-noevict)-\d+ (\d+)", g(r"^  per run \(grep -c\): (.*)$", t) or "")
    return (len(per) >= 4 and all(x == "1" for x in per) and "  Mockito is currently self-attaching to enable the inline-mock-maker." in t
            and "javaagent lines in the POMs: 0 · -javaagent in argLine: NOT MEASURED" in t and "tiffinbox-web/pom.xml:21: <argLine>" in t)
C3LINE = 'build-and-test/scripts-and-decks/15-mockito-sharp-edges.md:228:> "A mock can only tell you the code does what you think. A fake can tell you it works."'
def c_c3(T): return ("  " + C3LINE + "\n") in T["c3"]
def c_c3cells(T):
    t = T["c3"]
    return (re.search(r"^P1 swap: mock verify\(save\(any\(\)\)\) GREEN · fake read back RED · mock ArgumentCaptor RED -> AGREES", t, re.M) is not None
            and re.search(r"^P2 no Sort: fake GREEN · mock sorted stub RED -> NEEDS A SCOPED SENTENCE: .*A fake that does not keep a rule cannot catch its breach\.", t, re.M) is not None
            and re.search(r"^P3 no @CacheEvict: plain new \+ fake GREEN · Spring context \+ fake RED -> NEEDS A SCOPED SENTENCE", t, re.M) is not None)
def exl(t, name):
    m = re.search(rf"^{re.escape(name)} \(package ev15x\.\w+\) · \[clean\] (green|red|none)(?: \([^\n]*?\))? · \[p1-swap\] (green|red|none)(?: \(.*\))? -> (SOLVED|NOT SOLVED)", t, re.M)
    return m.groups() if m else None
def c_ex(T):
    t = T["exercise"]; q = T["question"]
    if g(r'^EXERCISE — exercise/check\.sh: ".*" \((\d+) words', t) != "10" or g(r'^the solution, in one sentence: ".*" \((\d+) words', t) != "14": return False
    s, so = exl(t, "shipped"), exl(t, "solution")
    if s != ("green", "green", "NOT SOLVED") or so != ("green", "red", "SOLVED") or "[p1-swap] red ([mealsPerDay] | expected: 2 |  but was: 120)" not in t: return False
    for kind, clean, swap, name in re.findall(r"^(ALSO ACCEPTED|NEAR MISS) \[clean (green|red) · swap (green|red)\] ([a-z0-9-]+) - ", q, re.M):
        x = exl(t, name)
        if not x or x[0] != clean or x[1] != swap or (x[2] == "SOLVED") != (kind == "ALSO ACCEPTED"): return False
    return len(re.findall(r"^(?:ALSO ACCEPTED|NEAR MISS) \[", q, re.M)) == 5
def c_exboth(T):               # every answer line reads BOTH runs
    lines = re.findall(r"^(?:shipped|solution|also-[a-z-]+|near-miss-[a-z-]+) \(package ev15x\..*$", T["exercise"], re.M)
    return len(lines) == 7 and all("[clean] " in l and "[p1-swap] " in l for l in lines)
BADV = re.compile(r"catches nothing|catch nothing|for ever|forever", re.I)
def c_verdicts(T): return not any(BADV.search(T[k]) for k in ("question", "readme", "exercise"))
def c_masks(T):
    return not any(re.search(r"@[0-9a-f]{4,8}\b", T[k]) or re.search(r"(127\.0\.0\.1|localhost):\d", T[k]) or "SHAPE-FAIL" in T[k] for k in CAPS + ("readme",))
DUR = re.compile(r"Time elapsed|\b\d+(\.\d+)?\s?(ms|s|sec|secs|seconds?|minutes?|min)\b|\btook\b", re.I)
def c_nodur(T): return not any(DUR.search(T[k]) for k in CAPS + ("readme",))
def c_offline(T):
    ds = re.findall(r"-\d+ \d+/(\d+) ·", T["table"])
    return len(ds) >= 4 and all(d == "0" for d in ds)
def c_scan(T):
    s = T["scan"]
    return re.search(r"^files scanned: \d+ · CLEAN", s, re.M) is not None and "secrets15u exit 0" in s and \
        len(re.findall(r"^plant\d+ -> exit 1 ", s, re.M)) == 10 and re.search(r"^plant0 -> exit 0 ", s, re.M) is not None
def c_stale(T):
    s = T["stale"]
    return ('   228:> "A mock can only tell you the code does what you think. A fake can tell you it works."' in s and
            '   388:> "A fake catches what a mock cannot.' in s and re.search(r'^   140:"In the next lesson, Mocks vs Fakes in Service Tests\.$', s, re.M) is not None)
BADR = ["a fake always", "fakes catch everything", "the mock is wrong", "Course 3 was wrong", "-javaagent fixes", "with -javaagent the warning"]
# RED-U15 #205: Mockito's "strict stubs" (Course 3 :298/:388) is another mechanism; the T2 mock is a stub of the sorted call only. The words
# may stand only inside a quoted Course 3 line (line:> "…", as .r-stale.out lists them and README quotes :388). WHY/ORDER read off the lines.
QUOTED = re.compile(r'\d+:> "[^`\n]*')
OLDNAME = re.compile(r"strict[ -]?stub", re.I)
def c_name(T):
    texts = [T[k] for k in CAPS + ("readme", "src", "question")]
    if any(OLDNAME.search(QUOTED.sub("", t)) for t in texts): return False
    if "  CELL T2 mock, stub of findAll(Sort.by(name)) only " not in T["table"]: return False
    if not re.search(r"^  WHY p2-nosort · t2MockSortedStub is red, as the test printed it \(P2 run 1\): EV15 T2 mock: findAll\(\) with no Sort is not stubbed; it answers \[\] \(Mockito's default answer\)$", T["table"], re.M): return False
    if not re.search(r'^  ORDER the T2 fake test cannot fail on order: it adds the names in name order \(grep -n in MockFakeTest\.java, t2Fake: \d+:repo\.add\(new Customer\("Meera"[^|]*\|\d+:repo\.add\(new Customer\("Ravi"[^)]*\)\);\) and the fake keeps insertion order \(grep -n in FakeCustomers\.java: \d+:rows\.add\(e\);\|\d+:case "findAll" -> List\.copyOf\(rows\);\)$', T["fake"], re.M): return False
    return "The T2 fake test cannot fail on order" in T["readme"] and "Why the P2 mock cell is red" in T["readme"]
def c_readme(T):
    r = T["readme"]
    return (len(r) > 800 and not any(b.lower() in r.lower() for b in BADR) and "A fake that does not keep a rule cannot catch its breach." in r
            and "NOT MEASURED" in r and all(re.search(rf"`\.r-{k}\.out` `[0-9a-f]{{32}}`", r) for k in CAPS))
CHECKS = [
    ("tree = the anchor (unit 14's after)", c_tree, lambda T: sub(T, "tree", "equal: yes", "equal: no"), "the tree ids differ"),
    ("S11.39 no harness class under com.tiffinbox", c_s1139, lambda T: dict(T, src=T["src"] + "\n=== planted\npackage com.tiffinbox.web;\n@Configuration\nclass FakeRepoConfig {}\n"), "a harness @Configuration class in com.tiffinbox.web"),
    ("plants applied, put back", c_plants, lambda T: sub(T, "table", "= the anchor's: yes", "= the anchor's: no"), "the file not put back"),
    ("the same harness files", c_same, lambda T: sub(T, "table", "println): yes", "println): no"), "a harness file changed after EV15c"),
    ("runs agree per column", c_runs, lambda T: sub(T, "table", "p2-nosort yes ·", "p2-nosort no ·"), "P2's runs differ"),
    ("cells: plant + test style", c_cells, lambda T: rsub(T, "table", r"^(  CELL T1 fake, read back +\| clean GREEN \| P1 swap )RED ", r"\1GREEN "), "P1's fake red credited GREEN"),
    ("cells: plant + test style", c_cells, lambda T: sub(T, "table", "| t2Fake\n", "| t2MockSortedStub\n"), "a cell credited to the wrong test style"),
    ("clean column 9/9", c_clean, lambda T: rsub(T, "table", r"^(  CELL T3 mock, willThrow 23505 +\| clean )GREEN", r"\1RED  "), "a red cell in the clean column"),
    ("green cell has a red sibling", c_sibling, lambda T: rsub(T, "table", r"^(  CELL T2 mock, stub of findAll\(Sort\.by\(name\)\) only +\| clean GREEN \| P1 swap GREEN \| P2 no Sort )RED ", r"\1GREEN"), "P2's row with no red cell"),
    ("red lines per plant + method", c_redlines, lambda T: sub(T, "table", "  RED p2-nosort · T2 mock", "  RED p1-swap · T2 mock"), "P2's red credited to P1"),
    ("red lines per plant + method", c_redlines, lambda T: sub(T, "table", "expected: 2 |  but was: 120", "expected: 2 |  but was: 12"), "a red line one character off"),
    ("Surefire's attribution hazard", c_hazard, lambda T: sub(T, "table", "classname ev15h.MockFakeTest 8 ·", "classname ev15h.MockFakeTest 9 ·"), "the XML attribution changed"),
    ("the fake's divergence list", c_fake, lambda T: rsub(T, "fake", r"^  EV15 FAKE D3 refuses deleteAll\(\)[^\n]*\n", ""), "a divergence missing"),
    ("the fake's divergence list", c_fake, lambda T: sub(T, "fake", "answered [Ravi, Meera]", "answered [Meera, Ravi]"), "the Sort divergence changed"),
    ("proxy class in the context", c_proxy_ctx, lambda T: rsub(T, "proxy", r"^  EV15 T4 context: bean class [^\n]*\n", ""), "the proxy class line absent from the context run"),
    ("no proxy in plain new", c_proxy_plain, lambda T: sub(T, "proxy", "plain new: bean class com.tiffinbox.CustomerRepository · AOP proxy false", "plain new: bean class com.tiffinbox.CustomerRepository$$SpringCGLIB$$0 · AOP proxy false"), "the proxy class PRESENT in the plain-new run"),
    ("proxy: annotations read from the source", c_proxy_src, lambda T: rsub(T, "proxy", r"\|\d+:@CacheEvict\(cacheNames = \"customers\", allEntries = true\)", ""), "the @CacheEvict source line not read"),
    ("W: the warning + the POMs", c_warn, lambda T: sub(T, "w", "javaagent lines in the POMs: 0", "javaagent lines in the POMs: 1"), "an agent in the POMs"),
    ("W: the warning + the POMs", c_warn, lambda T: rsub(T, "w", r"(per run \(grep -c\): clean-1 )1", r"\g<1>2"), "the warning twice in a run"),
    ("C3: Course 3's line byte-exact", c_c3, lambda T: sub(T, "c3", "A fake can tell you it works.\"", "A fake can tell you that it works.\""), "a word added to the LIVE line"),
    ("C3: each cell against the line", c_c3cells, lambda T: rsub(T, "c3", r"^(P2 no Sort: fake GREEN · mock sorted stub RED -> )NEEDS A SCOPED SENTENCE", r"\1AGREES"), "P2 said to agree unscoped"),
    ("X1: each answer's two runs vs QUESTION.txt", c_ex, lambda T: sub(T, "question", "NEAR MISS [clean green · swap green] near-miss-any-entity-class", "NEAR MISS [clean green · swap red] near-miss-any-entity-class"), "a verdict untrue to its swap line"),
    ("X1: each answer's two runs vs QUESTION.txt", c_ex, lambda T: rsub(T, "exercise", r"^(near-miss-captor-name-only .*) -> NOT SOLVED.*$", r"\1 -> SOLVED"), "a near miss read as SOLVED"),
    ("X1: both runs read", c_exboth, lambda T: rsub(T, "exercise", r"^(shipped \(package ev15x\.broken\) · \[clean\] green) · \[p1-swap\] green", r"\1"), "one exit read alone"),
    ("verdict phrases (RED-U14 #194)", c_verdicts, lambda T: dict(T, question=T["question"] + "\nThe shipped check catches nothing.\n"), "'catches nothing'"),
    ("verdict phrases (RED-U14 #194)", c_verdicts, lambda T: dict(T, readme=T["readme"] + "\nIt stays green for ever.\n"), "'for ever'"),
    ("masks: identity hash, port", c_masks, lambda T: dict(T, exercise=T["exercise"] + "com.tiffinbox.CustomerEntity@1f68e4e8\n"), "an unmasked identity hash"),
    ("masks: identity hash, port", c_masks, lambda T: dict(T, proxy=T["proxy"] + "localhost:50123/\n"), "an unmasked port"),
    ("no duration", c_nodur, lambda T: dict(T, table=T["table"] + "Tests run: 9, Time elapsed: 0.5 s\n"), "a duration word"),
    ("offline", c_offline, lambda T: rsub(T, "table", r"(clean-1 \d+/)0", r"\g<1>3"), "a download"),
    ("scan + secrets", c_scan, lambda T: sub(T, "scan", "secrets15u exit 0", "secrets15u exit 1"), "secrets exit 1"),
    ("stale hunt", c_stale, lambda T: rsub(T, "stale", r"^   388:[^\n]*\n", ""), "Course 3's :388 not listed"),
    ("RED-U15 #205/#206: the sorted stub named truly, why red, order", c_name, lambda T: sub(T, "table", "stub of findAll(Sort.by(name)) only", "strict stub of findAll(Sort.by(name))"), "the RED-U15 #205 name back in the table"),
    ("RED-U15 #205/#206: the sorted stub named truly, why red, order", c_name, lambda T: sub(T, "readme", "mock sorted stub RED", "mock strict stub RED"), "the RED-U15 #205 name back in the README"),
    ("RED-U15 #205/#206: the sorted stub named truly, why red, order", c_name, lambda T: rsub(T, "fake", r"^  ORDER [^\n]*\n", ""), "the order line missing"),
    ("README", c_readme, lambda T: dict(T, readme=T["readme"].replace("A fake that does not keep a rule cannot catch its breach.", "A fake catches what a mock cannot.")), "P2's scoped sentence replaced by an unscoped one"),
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
print(f"chk15: {ok}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(0 if ok == len(CHECKS) else 1)
