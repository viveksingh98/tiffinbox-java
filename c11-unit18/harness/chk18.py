#!/usr/bin/env python3
"""chk18.py UNITDIR - Course 11 unit 18's checker (chk17's form). Each check reads the shipped captures (.r-*.out, README.md, the exercise texts,
the harness and exercise sources) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed
the way a wrong run would change it (must be red). Exit 0 only if every check is green on the real text AND red on its plant. Values are read off
the lines, never a verdict word or an exit alone."""
import glob, os, re, sys, types
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
KEYS = ("tree", "p0", "sweep", "plants", "census", "exercise", "stale", "b1", "scan")
REAL = {k: rd(f".r-{k}.out") for k in KEYS}
REAL["readme"] = rd("README.md")
REAL["prose"] = "\n".join(rd(n) for n in ("README.md", "exercise/QUESTION.txt", "exercise/SOLUTION.txt"))
REAL["student"] = "\n".join(rd(n) for n in ("README.md", "exercise/QUESTION.txt", "exercise/SOLUTION.txt", "exercise/check.sh"))
REAL["src"] = "\n".join(f"=== {os.path.relpath(f, u)}\n" + open(f, encoding="utf-8").read() for f in sorted(
    glob.glob(os.path.join(u, "harness", "ev18h", "*.java")) + glob.glob(os.path.join(u, "exercise", "**", "*.java"), recursive=True)))
REAL["shipped"] = rd("after/tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java")
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
_s = open(os.path.join(B, "dur11.py")).read(); _s = _s[:_s.index('if __name__ == "__main__":')] if 'if __name__ == "__main__":' in _s else _s
DUR = types.ModuleType("dur11"); DUR.__dict__["__file__"] = os.path.join(B, "dur11.py"); exec(_s, DUR.__dict__)
def has(rx, t): return re.search(rx, t, re.M) is not None
def cnt(rx, t): return len(re.findall(rx, t, re.M))
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found in {k}: {a[:80]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def subrx(T, k, rx, b):
    assert re.search(rx, T[k], re.M), f"plant anchor not found in {k}: {rx[:80]}"
    T = dict(T); T[k] = re.sub(rx, b, T[k], count=1, flags=re.M); return T
def add(T, k, line): T = dict(T); T[k] = T[k] + "\n" + line + "\n"; return T
CAPS = ("tree", "p0", "sweep", "plants", "census", "exercise", "stale", "b1")
NEW = "tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java"
SWEEP = r"U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x21 · other \{\} · allow-list \{\}"
# ---- the change
def c_tree(T):
    t = T["tree"]
    return (has(r"^after/ = \.\./c11-tiffinbox byte for byte \(target/ excluded\): yes$", t) and has(r"^  the same bytes as harness/edit/u18-edit-set\.diff: yes$", t)
            and has(r"^  files: 1 · non-blank added lines \(\^\+\[\^\+\]\): \d+ · every added line \(git numstat's count\): \d+ · removed lines \(\^-\[\^-\]\): 0 · new files: 1$", t)
            and has(r"applied clean · the result = after/ byte for byte: yes · applied a second time: refused$", t) and has(r"^a unit 09 folder named by this unit's files: 0$", t))
def c_main(T): return has(r"^  main code files in the diff \(src/main or a pom\.xml\): 0 · the new files: " + re.escape(NEW) + "$", T["tree"])
def c_untouched(T):
    m = re.search(r"^  untouched .*$", T["tree"], re.M)
    if not m: return False
    pairs = re.findall(r" ([A-Za-z]+) ([0-9a-f]{12}) = ([0-9a-f]{12})", m.group(0))
    return len(pairs) == 7 and all(a == b for _, a, b in pairs)
def c_s1139(T):
    t = T["tree"]
    return (has(r"^S11\.39 harness / exercise sources declaring package com\.tiffinbox or below: 0 · configuration or component annotation lines in them: 0$", t)
            and has(r"^  GetPathSweepTest\.java \(after/\): annotation lines before its class: @TiffinBoxSpringTest · @Configuration / @TestConfiguration / @Component / @Bean lines: 0 · package com\.tiffinbox\.web · the dated Javadoc 'Course 11, unit 18 \(2026-12-14\)' 2$", t)
            and has(r"^harness files under after/ and \.\./c11-tiffinbox \(ev18h/, ev18x/\): 0$", t))
def c_scan_ctx(T):
    return cnt(r"^\[sw-[123]\] U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context 0$", T["sweep"]) == 3 and has(r"^\[plant-ss\] U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context [1-9]", T["plants"])
def c_allow_empty(T):   # the README says the allow-list ships empty: the shipped line and every run's sweep line must agree
    return (has(r"^  the GET-path sweep's allow-list as shipped: static final Map<String, String> ALLOWED = Map\.of\(\); · ", T["tree"])
            and cnt(r"^\[sw-[123]\] " + SWEEP + "$", T["sweep"]) == 3 and "The allow-list ships empty" in T["readme"])
def c_derived(T):   # a typed count where a derived one is claimed: the shipped test asserts no typed number
    return has(r" · typed path literals asserted: 0$", T["tree"]) and "Map.of();" in T["shipped"] and "isEqualTo(21)" not in T["shipped"] and "hasSize(21)" not in T["shipped"]
def c_nowait(T): return has(r"^WAITS in this unit's shipped anchor file \(after/, every line\): await calls 0 · atMost calls 0 · Thread\.sleep calls 0 · ConditionTimeoutException 0 - ", T["tree"]) and has(r"^WAITS the same count with a sleep put in .*Thread\.sleep calls 1 · .*lines changed 1$", T["tree"])
# ---- P0 / census / J1
def c_p0(T):
    p = T["p0"]
    return (has(r"^p0-before: default-test 54 classes · 196 tests · 0 failures · 0 errors", p) and has(r"^p0-after: default-test 55 classes · 197 tests · 0 failures · 0 errors", p)
            and has(r"^p0-before: BUILD SUCCESS$", p) and has(r"^p0-after: BUILD SUCCESS$", p))
def c_census(T):
    p = T["p0"]
    return (has(r"^p0-before: census .*'context cache: 16 contexts loaded", p) and has(r"^p0-after: census .*'context cache: 16 contexts loaded", p)
            and has(r"^CENSUS contexts before 16 -> after 16 \(\+0\): the GET-path sweep on the shared key$", p) and "CENSUS contexts before 16 -> after 16 (+0)" in T["readme"])
def c_events0(T):
    ls = re.findall(r"^EVENTS p0-(before|after) .*: lines (\d+) · image pull events (\d+)$", T["p0"], re.M)
    return len(ls) == 2 and all(a == "0" and b == "0" for _, a, b in ls)
def c_jar(T):
    j = re.findall(r"jar md5 ([0-9a-f]{32})", T["p0"])
    return len(j) == 6 and len(set(j)) == 1
# ---- the sweep and its scope
def c_sweep3(T):
    s = T["sweep"]
    return cnt(r"^\[sw-[123]\] " + SWEEP + "$", s) == 3 and has(r"^the three runs' U18 lines \(sorted\) equal: yes · lines \d+$", s) and cnt(r"^\[sw-[123]\] maven exit 0 · Downloading from 0", s) == 3
def c_scope(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 SCOPE the GET-path sweep's request, accept\(MediaType\.APPLICATION_JSON\) - the Accept header READ from the sent request: \[application/json\] · distinct GET paths 21 · status tally \{401=21\}$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 SCOPE the same paths with Accept: text/html \(a browser's request\) - distinct GET paths 21 · status tally \{302=21\} · Location \{/login=21\}$", s) == 3)
def c_templates(T): return cnt(r"^\[sw-[123]\] U18 TEMPLATES distinct GET paths 21 · with a \{variable\} 8 · with \* or a \{name:regex\} 0 · signed in as user\(Asha\) with OWNER, paths answering 401: 0$", T["sweep"]) == 3
def c_green(T):
    rows = re.findall(r"^\[sw-[123]\] ROW (\S+) (GREEN|RED.*)$", T["sweep"], re.M)
    return len(rows) >= 3 * 14 and all(r == "GREEN" for _, r in rows)
# ---- plants (lesson 26: one per assert)
def plant_red(T, p, assert_text):
    return has(rf"^\[plant-{p}\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.everyGetPathAnswersAStranger401 RED \(failure\) java\.lang\.AssertionError: \[{re.escape(assert_text)}\]", T["plants"])
A2 = "GET paths that answer a stranger with something other than 401"; A3 = "allow-list entries that are not a derived GET path answering something other than 401"; A1 = "GET paths derived from the handler mappings"
def c_plant_s1(T): return plant_red(T, "s1", A2) and has(r"^\[plant-s1\] U18 SWEEP GET .* 401 x20 · other \{/revenue=200\} · allow-list \{\}$", T["plants"]) and has(r'^\[plant-s1\] ASSERTION .*Expecting empty but was: \{"/revenue"=200\}', T["plants"])
def c_plant_s2(T): return plant_red(T, "s2", A3)
def c_plant_s3(T): return plant_red(T, "s3", A1) and has(r"^\[plant-s3\] U18 SWEEP GET or no-method-condition mapping x pattern pairs 0 · distinct paths 0 ", T["plants"])
def c_plant_s4(T): return plant_red(T, "s4", A2) and has(r"^\[plant-s4\] U18 SWEEP GET .* 401 x0 · ", T["plants"])
def c_plant_s5(T): return has(r"^\[plant-s5\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.everyGetPathAnswersAStranger401 GREEN$", T["plants"]) and has(r"^\[plant-s5\] U18 SWEEP GET .* other \{/revenue=200\} · allow-list \{/revenue=", T["plants"])
def c_plant_s6(T): return plant_red(T, "s6", A3)
def c_plant_sa(T): return plant_red(T, "sa", A2) and has(r"^\[plant-sa\] U18 SWEEP GET .* 401 x0 · ", T["plants"])
def c_plant_sm(T): return has(r"^\[plant-sm\] ROW ev18h\.Ev18hNoFiltersTest\.f2MethodSecurityStaysOn RED ", T["plants"]) and has(r"^\[plant-sm\] U18 FILTERS addFilters = false: .* returned \d+ rows$", T["plants"])
def c_readme_plants(T):
    r = T["readme"]
    return "## Which assert each plant reddens" in r and all(f"| {p} |" in r for p in ("s1", "s2", "s3", "s4", "s6", "sa")) and "| s5 (CONTROL) |" in r and "MISSING" not in r
# ---- the harness: three tools, 3/3
def c_wud(T):
    s = T["sweep"]
    return (cnt(r'^\[sw-[123]\] U18 WITHUSERDETAILS @WithUserDetails\("Asha"\): GET /customers 200 · principal Asha · authorities \[OWNER\] · a user from the users table true$', s) == 3
            and cnt(r'^\[sw-[123]\] U18 WITHUSERDETAILS @WithUserDetails\("Ravi"\): GET /customers 403 · principal Ravi · authorities \[CUSTOMER\] · a user from the users table true$', s) == 3
            and cnt(r"^\[sw-[123]\] U18 WITHUSERDETAILS UserDetailsService beans in TiffinBoxApp's context: \[tiffinBoxUsers\] · class com\.tiffinbox\.web\.TiffinBoxSecurity\$TiffinBoxUsers$", s) == 3)
def c_custom(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 CUSTOM @WithTiffinBoxUser\(Asha, OWNER\): GET /customers 200 ", s) == 3 and cnt(r"^\[sw-[123]\] U18 CUSTOM @WithTiffinBoxUser\(Ravi, CUSTOMER\): GET /customers 403 ", s) == 3
            and cnt(r"^\[sw-[123]\] U18 CUSTOM @WithTiffinBoxUser\(Nobody, OWNER\), a name the users table lacks: GET /customers 200 · principal Nobody · authorities \[OWNER\] · a user from the users table false$", s) == 3)
def c_filters(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 200$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 FILTERS @AutoConfigureMockMvc \(the default\), a top-level class: anonymous GET /customers 401$", s) == 3)
def c_nested(T): return has(r"^the nested test class's line, 401, in the three runs: 3 of 3$", T["sweep"])
def c_methodsec(T): return cnt(r"^\[sw-[123]\] U18 FILTERS addFilters = false: CustomerDirectory\.visibleCustomers\(\) \(its @PostFilter\) with nobody signed in: threw java\.lang\.IllegalArgumentException: Failed to evaluate expression ", T["sweep"]) == 3
NESTED_RULE = (r"\balways\b", r"\bnever takes\b", r"spring ignores", r"boot ignores", r"\bis ignored\b", r"rule of (spring|boot)\b(?! )")
def c_nested_wording(T):
    st = T["student"].lower().replace("not a rule of spring", "")
    return not any(re.search(x, st) for x in NESTED_RULE)
# ---- exercise
EXV = {"shipped": r"BROKEN AS SHIPPED: the test never starts \(error java\.lang\.IllegalStateException: Unable to create SecurityContext using @org\.spri",
       "solution": r"SOLVED",
       "near-miss-mock-user": r"NOT SOLVED: red \(failure org\.opentest4j\.AssertionFailedError: expected: 200  but was: 403\)",
       "near-miss-roles-by-hand": r"NOT SOLVED: green, but the users table does not hold that name - nothing came from the table",
       "near-miss-custom-annotation": r"NOT SOLVED: green, but the users table does not hold that name - nothing came from the table",
       "near-miss-weakened-expectation": r"NOT SOLVED: the test never starts \(error java\.lang\.IllegalStateException"}
def c_exercise(T):
    x = T["exercise"]
    return all(has(rf"^{re.escape(k)} \[result\] .* -> {v}", x) for k, v in EXV.items()) and has(r"^the three runs' verdict lines equal: yes · lines 6$", x)
def c_exboth(T):   # each verdict true to both its lines: the result row AND the answer's own line
    x = T["exercise"]
    ok = has(r"^solution \[result\] GREEN · \[its line\] GET /customers 200 · signed in as Asha \[OWNER\] · the users table holds that name: true -> SOLVED$", x)
    ok = ok and has(r"^near-miss-mock-user \[result\] RED · \[its line\] GET /customers 403 · signed in as asha \[ROLE_USER\] · the users table holds that name: false -> ", x)
    ok = ok and has(r"^shipped \[result\] RED · \[its line\] no line: the test never started -> ", x)
    return ok
def c_question(T):
    q = re.search(r"^QUESTION: (.*)$", rd("exercise/QUESTION.txt") if T is REAL else T.get("question", rd("exercise/QUESTION.txt")), re.M)
    if not q: return False
    s = q.group(1); return len(s.split()) <= 20 and "Fix the test." in s and not DUR.words(s) and has(rf"^EXERCISE — exercise/check\.sh: \"{re.escape(s)}\" \({len(s.split())} words by wc -w\)$", T["exercise"])
# ---- census, stale, names, wording, duration, b1, offline, masks, scan
def c_census_ann(T):
    c = T["census"]
    return (has(r"^@WithUserDetails: after/ files 0 lines 0 · the plant \(harness/ev18h \+ exercise/\) files [1-9]", c) and has(r"^addFilters: after/ files 0 lines 0 · the plant .* files [1-9]", c)
            and has(r"^@WithSecurityContext: after/ files 0 lines 0 · the plant .* files [1-9]", c))
def c_stale(T):
    s = T["stale"]
    return (has(r"41-testing-security\.md:45 md5 2707cbf2f83d · ", s) and has(r"41-testing-security\.md:131 md5 381c5c2df29c · ", s)
            and has(r"29-request-level-authorization\.md:58 md5 a8068aca7cb4 · ", s) and has(r"^'the sweep': files [1-9]", s) and has(r"^'the GET-path sweep': files 0$", s))
REFUSED = (r"\bthe sweep\b(?![a-z-])", r"\bevery route\b", r"\ball endpoints\b", r"\bevery endpoint\b", r"\bevery request\b")
def c_names(T):
    st = T["student"].lower().replace("the get-path sweep", "")
    return not any(re.search(x, st) for x in REFUSED)
def c_unscoped(T):   # ruling 3: no unscoped "a stranger gets 401" in student prose
    return not has(r"(?i)a stranger (gets|is answered|receives) (401|four oh one)", T["student"]) and "as an API client" in T["readme"]
NOTMEAS = (r"jwt\(\) .*(answered|green|measured: )", r"opaqueToken\(\) .*(answered|green)")
def c_notmeasured(T):
    r = T["readme"]
    return "## Not measured" in r and "`jwt()` against a real token" in r and not any(re.search(x, r) for x in NOTMEAS)
WORDING = ("flaky", "faster", "security off", "turns security off", "always passes")
def c_wording(T): return not any(re.search(r"\b" + re.escape(w) + r"\b", T["student"].lower()) for w in WORDING)
def c_duration(T):
    hits = [w for l in T["prose"].splitlines() for w in DUR.words(l)]
    return not hits and has(r"comment lines with a duration word 0 ·", T["tree"])
def c_b1(T):
    b = T["b1"]
    return has(r"^B1FULL tally: green 30 / red 0 of 30 · classes 22$", b) and has(r"^runs green with the GET-path sweep's line and 1 context: 30$", b) and has(r"^record harness/b1full-record\.txt md5 [0-9a-f]{32} · runs listed 30$", b)
def c_offline(T):
    allt = "\n".join(T[k] for k in CAPS)
    return not has(r"Downloading from [1-9]", allt) and cnt(r"Downloading from 0", allt) >= 10
def c_shape(T): return not any("SHAPE-FAIL" in T[k] for k in CAPS)
def c_scan(T):
    s = T["scan"]
    return has(r"^files scanned: \d+ · CLEAN ", s) and has(r"^  secrets18 exit 0$", s) and cnt(r"^plant(?:[1-9]|10) -> exit 1 ", s) == 10 and has(r"^plant0 -> exit 0 ", s)
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "applied a second time: refused", "applied a second time: applied")),
    ("no-main-no-pom", c_main, lambda T: subrx(T, "tree", r"^(  main code files in the diff \(src/main or a pom\.xml\)): 0", r"\1: 1")),
    ("seven-files-untouched", c_untouched, lambda T: subrx(T, "tree", r"( TiffinBoxSecurity [0-9a-f]{12} = )[0-9a-f]{12}", r"\g<1>000000000000")),
    ("s11.39-not-reachable", c_s1139, lambda T: subrx(T, "tree", r"declaring package com\.tiffinbox or below: 0", "declaring package com.tiffinbox or below: 1")),
    ("s11.39-scan-check", c_scan_ctx, lambda T: subrx(T, "sweep", r"^(\[sw-2\] U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context )0$", r"\g<1>1")),
    ("allow-list-empty-as-said", c_allow_empty, lambda T: sub(T, "tree", "ALLOWED = Map.of(); · ", "ALLOWED = Map.of(\"/revenue\", \"x\"); · ")),
    ("derived-not-typed", c_derived, lambda T: subrx(T, "tree", r" · typed path literals asserted: 0$", " · typed path literals asserted: 1")),
    ("no-shipped-wait", c_nowait, lambda T: subrx(T, "tree", r"^(WAITS in this unit's shipped anchor file \(after/, every line\): await calls 0 · atMost calls 0 · Thread\.sleep calls )0", r"\g<1>1")),
    ("p0-counts", c_p0, lambda T: sub(T, "p0", "p0-after: default-test 55 classes · 197 tests · 0 failures", "p0-after: default-test 55 classes · 197 tests · 1 failures")),
    ("census-16-to-16", c_census, lambda T: sub(T, "p0", "CENSUS contexts before 16 -> after 16 (+0)", "CENSUS contexts before 16 -> after 17 (+1)")),
    ("testcontainers-events-0", c_events0, lambda T: subrx(T, "p0", r"^(EVENTS p0-after .*: lines )0", r"\g<1>2")),
    ("jar-md5-6-equal", c_jar, lambda T: subrx(T, "p0", r"^(J1 after build 3: .*jar md5 )[0-9a-f]{32}$", r"\g<1>" + "0" * 32)),
    ("sweep-23-21-21-401x21-3of3", c_sweep3, lambda T: subrx(T, "sweep", r"^(\[sw-3\] U18 SWEEP GET .* 401 x)21 · other \{\}", r"\g<1>20 · other {/revenue=200}")),
    ("sweep-empty-set-stays-green-refused", c_sweep3, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 SWEEP GET or no-method-condition mapping x pattern pairs )23 · distinct paths 21 · asked anonymously 21 · 401 x21", r"\g<1>0 · distinct paths 0 · asked anonymously 0 · 401 x0")),
    ("tally-equal-between-runs", c_sweep3, lambda T: sub(T, "sweep", "the three runs' U18 lines (sorted) equal: yes", "the three runs' U18 lines (sorted) equal: no")),
    ("scope-api-client-and-browser", c_scope, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 SCOPE the same paths with Accept: text/html .*status tally )\{302=21\}", r"\g<1>{401=21}")),
    ("templates-reach-a-handler", c_templates, lambda T: subrx(T, "sweep", r"^(\[sw-2\] U18 TEMPLATES distinct GET paths 21 .*paths answering 401: )0$", r"\g<1>3")),
    ("harness-runs-green", c_green, lambda T: subrx(T, "sweep", r"^(\[sw-2\] ROW ev18h\.Ev18hFiltersTest\S*) GREEN$", r"\1 RED (failure) x")),
    ("plant-s1-permitted-path", c_plant_s1, lambda T: subrx(T, "plants", r"^(\[plant-s1\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s2-stale-allow-entry", c_plant_s2, lambda T: subrx(T, "plants", r"^(\[plant-s2\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s3-empty-set", c_plant_s3, lambda T: subrx(T, "plants", r"^(\[plant-s3\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s4-wrong-code", c_plant_s4, lambda T: subrx(T, "plants", r"^(\[plant-s4\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s5-control-green", c_plant_s5, lambda T: subrx(T, "plants", r"^(\[plant-s5\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) GREEN$", r"\1 RED (failure) java.lang.AssertionError: x")),
    ("plant-s6-entry-no-mapping-has", c_plant_s6, lambda T: subrx(T, "plants", r"^(\[plant-s6\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-sa-browser-accept", c_plant_sa, lambda T: subrx(T, "plants", r"^(\[plant-sa\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-sm-method-security", c_plant_sm, lambda T: subrx(T, "plants", r"^(\[plant-sm\] ROW ev18h\.Ev18hNoFiltersTest\.f2MethodSecurityStaysOn) RED .*$", r"\1 GREEN")),
    ("readme-which-assert", c_readme_plants, lambda T: sub(T, "readme", "| s3 |", "| s3x |")),
    ("withuserdetails-3of3", c_wud, lambda T: sub(T, "sweep", '[sw-3] U18 WITHUSERDETAILS @WithUserDetails("Ravi"): GET /customers 403', '[sw-3] U18 WITHUSERDETAILS @WithUserDetails("Ravi"): GET /customers 200')),
    ("custom-annotation-3of3", c_custom, lambda T: sub(T, "sweep", "[sw-1] U18 CUSTOM @WithTiffinBoxUser(Nobody, OWNER), a name the users table lacks: GET /customers 200", "[sw-1] U18 CUSTOM @WithTiffinBoxUser(Nobody, OWNER), a name the users table lacks: GET /customers 401")),
    ("addfilters-top-level-3of3", c_filters, lambda T: sub(T, "sweep", "[sw-2] U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 200", "[sw-2] U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 401")),
    ("nested-3of3", c_nested, lambda T: sub(T, "sweep", "in the three runs: 3 of 3", "in the three runs: 2 of 3")),
    ("method-security-on-3of3", c_methodsec, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 FILTERS addFilters = false: CustomerDirectory\.visibleCustomers\(\) \(its @PostFilter\) with nobody signed in: ).*$", r"\1returned 4 rows")),
    ("nested-not-a-rule", c_nested_wording, lambda T: dict(T, student=T["student"] + "\nSpring ignores the flag on a nested class.\n")),
    ("exercise-verdicts", c_exercise, lambda T: subrx(T, "exercise", r"^(near-miss-roles-by-hand \[result\] .* -> ).*$", r"\1SOLVED")),
    ("exercise-both-lines-read", c_exboth, lambda T: subrx(T, "exercise", r"^(solution \[result\] GREEN · \[its line\] GET /customers 200 · signed in as Asha \[OWNER\] · the users table holds that name: )true", r"\1false")),
    ("exercise-sentence", c_question, lambda T: sub(T, "exercise", "words by wc -w)", "words by wc -w) ")),
    ("annotation-census", c_census_ann, lambda T: subrx(T, "census", r"^(@WithUserDetails: after/ files )0 lines 0", r"\g<1>1 lines 1")),
    ("stale-readers", c_stale, lambda T: sub(T, "stale", "41-testing-security.md:131 md5 381c5c2df29c", "41-testing-security.md:131 md5 000000000000", 9)),
    ("refused-names", c_names, lambda T: dict(T, student=T["student"] + "\nThe sweep asks every route.\n")),
    ("no-unscoped-401", c_unscoped, lambda T: dict(T, student=T["student"] + "\nA stranger gets 401.\n")),
    ("not-measured-not-shown", c_notmeasured, lambda T: add(T, "readme", "jwt() against the issuer's token: measured: 200")),
    ("refused-wording", c_wording, lambda T: dict(T, student=T["student"] + "\nThis turns security off.\n")),
    ("no-duration-word", c_duration, lambda T: dict(T, prose=T["prose"] + "\nthe sweep took 2 seconds\n")),
    ("b1-full-scope", c_b1, lambda T: sub(T, "b1", "B1FULL tally: green 30 / red 0 of 30", "B1FULL tally: green 29 / red 1 of 30")),
    ("offline", c_offline, lambda T: subrx(T, "p0", r"Downloading from 0", "Downloading from 3")),
    ("masks-held", c_shape, lambda T: add(T, "plants", "SHAPE-FAIL line 4: a value left unmasked")),
    ("scan-secrets", c_scan, lambda T: subrx(T, "scan", r"^files scanned: (\d+) · CLEAN .*$", r"files scanned: \1 · HITS")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: real = fn(REAL)
    except Exception as e: real = False; print(f"  ({name}: {type(e).__name__} {e})")
    try: pl = fn(plant(REAL))
    except AssertionError as e: pl = None; print(f"  ({name}: {e})")
    except Exception: pl = False
    ok = real is True and pl is False
    bad += not ok
    print(f"{'PASS' if ok else 'FAIL'} {name}: real {'green' if real else 'RED'} · plant {'red' if pl is False else ('NOT PLANTED' if pl is None else 'GREEN (cannot fail)')}")
print(f"chk18: {len(CHECKS) - bad}/{len(CHECKS)} checks green on the real text and red on their own plant")
sys.exit(1 if bad else 0)
