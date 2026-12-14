#!/usr/bin/env python3
"""chk18.py UNITDIR - Course 11 unit 18's checker (chk17's form; EV18d after RED #253-#259). Each check reads the shipped captures (.r-*.out,
README.md, the exercise texts, the harness and exercise sources, the shipped anchor file) and is run TWICE: on the real text (must be green)
and on its own PLANT - the same text with one thing changed the way a wrong run or a wrong sentence would change it (must be red). Exit 0
only if every check is green on the real text AND red on its plant. Values are read off the lines (per run, per path, per answer), never a
verdict word or an exit alone. Rows named red-E<nn> answer RED's evidence plant of that number (RED-C11-U18-SCRIPT #259); their plant IS
RED's edit (one instance of its class)."""
import glob, os, re, sys, types
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
KEYS = ("tree", "p0", "sweep", "plants", "limits", "census", "exercise", "stale", "b1", "scan")
REAL = {k: rd(f".r-{k}.out") for k in KEYS}
REAL["readme"] = rd("README.md")
REAL["solution"] = rd("exercise/SOLUTION.txt")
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
def student(T, line): T = dict(T); T["student"] = T["student"] + "\n" + line + "\n"; T["readme"] = T["readme"] + "\n" + line + "\n"; T["prose"] = T["prose"] + "\n" + line + "\n"; return T
CAPS = ("tree", "p0", "sweep", "plants", "limits", "census", "exercise", "stale", "b1")
NEW = "tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java"
OTHER = r"other \{/actuator/health=200, /actuator/health/\*\*=404\}"
SWEEP = (r"U18 SWEEP GET or no-method-condition mapping x pattern pairs 27 · distinct paths 25 · asked anonymously 25 · 401 x23 · " + OTHER
         + r" · allow-list \{/actuator/health=open on purpose: [^,]+, /actuator/health/\*\*=open on purpose: [^}]+\}")
MAPPINGS = (r"U18 SWEEP handler mappings read, GET or no-method-condition pairs each contributed: \{beanNameHandlerMapping=0, controllerEndpointHandlerMapping=0, "
            r"healthEndpointWebMvcHandlerMapping=0, requestMappingHandlerMapping=23, resourceHandlerMapping=0, routerFunctionMapping=0, "
            r"webEndpointServletHandlerMapping=4, welcomePageHandlerMapping=0, welcomePageNotAcceptableHandlerMapping=0\}")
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
            and has(r"^  GetPathSweepTest\.java \(after/\): annotation lines before its class: @TiffinBoxSpringTest · @Configuration / @TestConfiguration / @Component / @Bean lines: 0 · package com\.tiffinbox\.web · the dated Javadoc 'Course 11, unit 18 \(2026-12-14\)' 1$", t)
            and has(r"^harness files under after/ and \.\./c11-tiffinbox \(ev18h/, ev18x/\): 0$", t))
def c_scan_ctx(T):
    return cnt(r"^\[sw-[123]\] U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context 0$", T["sweep"]) == 3 and has(r"^\[plant-ss\] U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context [1-9]", T["plants"])
def c_allow(T):   # the allow-list as shipped = as printed = as the README says (two entries, each with a reason)
    return (has(r"^  the GET-path sweep's allow-list as shipped: entries 2 \(/actuator/health /actuator/health/\*\*\), each with its reason · the Javadoc's 'What the GET-path sweep does not ask' list: 1 · ", T["tree"])
            and cnt(r"^\[sw-[123]\] " + SWEEP + "$", T["sweep"]) == 3 and "The allow-list holds the two Actuator health paths that TiffinBoxSecurity opens on purpose, each with its reason." in T["readme"])
def c_derived(T):   # a typed count where a derived one is claimed: the shipped test asserts no typed number
    return has(r" · typed path literals asserted: 0$", T["tree"]) and not re.search(r"isEqualTo\(2[0-9]\)|hasSize\(2[0-9]\)", T["shipped"]) and "ctx.getBeansOfType(HandlerMapping.class)" in T["shipped"]
def c_accept_shipped(T):   # red-E23: the shipped request's Accept header, in the file and in the tree line
    return ".accept(MediaType.APPLICATION_JSON)" in T["shipped"] and "TEXT_HTML" not in T["shipped"] and has(r" · the request it sends: \.accept\(MediaType\.APPLICATION_JSON\) · ", T["tree"])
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
# ---- the sweep, its mappings, its scope
def c_sweep3(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] " + SWEEP + "$", s) == 3 and has(r"^the three runs' U18 lines \(sorted\) equal: yes · lines \d+$", s)
            and cnt(r"^\[sw-[123]\] maven exit 0 · Downloading from 0", s) == 3 and cnt(r"^\[sw-[123]\] " + MAPPINGS + "$", s) == 3)
def c_scope(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 SCOPE the GET-path sweep's request, accept\(MediaType\.APPLICATION_JSON\) - the Accept header READ from the sent request: \[application/json\] · distinct GET paths 25 · the 23 the allow-list does not name: status tally \{401=23\} · the allow-listed: \{/actuator/health=200, /actuator/health/\*\*=404\}$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 SCOPE the same paths with Accept: text/html \(a browser's request\) - the 23 the allow-list does not name: status tally \{302=23\} · Location \{/login=23\} · the allow-listed: ", s) == 3)
def c_scope_readme(T):   # red-E16: the README says a browser's request is answered 302 to /login, never 200
    r = T["readme"]
    return "answered 302 to `/login`" in r and not re.search(r"browser'?s? request[^.]*answered (200|2\d\d)", r)
def c_templates(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 TEMPLATES distinct GET paths 25 · with a \{variable\} 8 · with a wildcard 1 · with a \{name:regex\} 0 · signed in as user\(Asha\) with OWNER, the paths with a \{variable\} answering 401: 0 · every path still answering 401 signed in so: \[/actuator, /actuator/prometheus\]$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 TEMPLATES /\S*\{[^ ]* as \S+: anonymous -> user\(Asha\) OWNER 401 -> (?!401)\d{3}$", s) == 24)   # red-E31: each of the 8 x 3 lines
def c_green(T):
    rows = re.findall(r"^\[sw-[123]\] ROW (\S+) (GREEN|RED.*)$", T["sweep"], re.M)
    return len(rows) == 3 * 18 and all(r == "GREEN" for _, r in rows)
# ---- plants (lesson 26: one per assert) and the limits (ruling 11)
A2 = "GET paths that answer a stranger with something other than 401"; A3 = "allow-list entries that are not a derived GET path answering something other than 401"; A1 = "GET paths derived from the handler-method mappings"
def plant_red(T, p, a):
    return has(rf"^\[plant-{p}\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.everyDerivedGetPathAnswersAStranger401 RED \(failure\) java\.lang\.AssertionError: \[{re.escape(a)}\]", T["plants"])
def c_plant_s1(T): return plant_red(T, "s1", A2) and has(r"^\[plant-s1\] U18 SWEEP GET .* 401 x22 · other \{[^}]*/revenue=200\}", T["plants"]) and has(r'^\[plant-s1\] ASSERTION .*Expecting empty but was: \{"/revenue"=200\}', T["plants"])
def c_plant_s2(T): return plant_red(T, "s2", A3) and has(r'^\[plant-s2\] ASSERTION .*Expecting empty but was: \["/revenue"\]', T["plants"])
def c_plant_s3(T): return plant_red(T, "s3", A1) and has(r"^\[plant-s3\] U18 SWEEP GET or no-method-condition mapping x pattern pairs 0 · distinct paths 0 ", T["plants"])
def c_plant_s4(T): return plant_red(T, "s4", A2) and has(r"^\[plant-s4\] U18 SWEEP GET .* 401 x0 · ", T["plants"])
def c_plant_s5(T): return has(r"^\[plant-s5\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+ GREEN$", T["plants"]) and has(r"^\[plant-s5\] U18 SWEEP GET .* other \{[^}]*/revenue=200\} · allow-list \{[^}]*/revenue=", T["plants"])
def c_plant_s6(T): return plant_red(T, "s6", A3) and has(r'^\[plant-s6\] ASSERTION .*Expecting empty but was: \["/revenu"\]', T["plants"])
def c_plant_s7(T): return plant_red(T, "s7", A2) and has(r"^\[plant-s7\] ASSERTION .*\"/actuator\"=200", T["plants"]) and has(r'^\[plant-s7\] ASSERTION .*"/actuator/prometheus"=\d{3}', T["plants"])
def c_plant_s8(T): return plant_red(T, "s8", A2) and has(r'^\[plant-s8\] ASSERTION .*Expecting empty but was: \{"/actuator/health/\*\*"=404\}', T["plants"])
def c_plant_sa(T): return plant_red(T, "sa", A2) and has(r"^\[plant-sa\] U18 SWEEP GET .* 401 x0 · ", T["plants"])
def c_plant_sm(T): return has(r"^\[plant-sm\] ROW ev18h\.Ev18hNoFiltersTest\.f2MethodSecurityStaysOn RED ", T["plants"]) and has(r"^\[plant-sm\] U18 FILTERS addFilters = false: .* returned 4 rows$", T["plants"])   # red-E26
def c_limits(T):
    L = T["limits"]
    want = {"l1": r"GET /api/v1/customers/Asha=404", "l2": r"GET /api/v1/orders/1=200", "l3": r"GET /swagger-ui/index\.html=200", "l4": r"GET /ev18-open=200", "l5": r"POST /customers \(with csrf\(\)\)=\d{3}"}
    ok = all(has(rf"^LIMIT {k}: maven exit 0 · Downloading from 0 · the plant: \S.* · a stranger's request, Accept application/json: \{{{v}\}} · the GET-path sweep: GREEN$", L) for k, v in want.items())
    return (ok and has(r"^LIMIT pages Spring Security's filters serve \(\.r-sweep\.out, harness\): \{/login=200, /login/ott=200, /logout=200\} · held by a handler-method mapping: 0$", L)
            and has(r"^LIMIT a browser's Accept \(\.r-sweep\.out, harness\): the 23 the allow-list does not name: status tally \{302=23\}", L)
            and has(r'^LIMIT profiles other than the default: .*src/main classes with @Profile\("dev"\): [1-9]\d* \(', L)
            and "## What the GET-path sweep does not ask" in T["readme"] and "What the GET-path sweep does not ask:" in T["shipped"])
README_PLANTS = {"s1": A2, "s2": A3, "s3": A1, "s4": A2, "s6": A3, "s7": A2, "s8": A2, "sa": A2}
def c_readme_plants(T):   # red-E13: each README row names the assert ITS plant reddens
    r = T["readme"]
    ok = "## Which assert each plant reddens" in r and "| s5 (CONTROL) |" in r and "MISSING" not in r
    for p, a in README_PLANTS.items():
        m = re.search(rf"^\| {p} \| [^|]+ \| `([^`]+)` \|", r, re.M)
        ok = ok and m is not None and m.group(1) == a
    return ok
def c_readme_quotes(T):   # red-E27 E29 E30: every long backticked capture line the README quotes is a capture line, byte for byte
    caps = "\n".join(T[k] for k in CAPS)
    spans = [x for x in re.findall(r"`([^`\n]{40,})`", T["readme"]) if " · " in x]
    return len(spans) >= 20 and all(x in caps for x in spans)
# ---- the harness: three tools, 3/3
def c_wud(T):
    s = T["sweep"]
    return (cnt(r'^\[sw-[123]\] U18 WITHUSERDETAILS @WithUserDetails\("Asha"\): GET /customers 200 · principal Asha · authorities \[OWNER\] · principal class User · the users table holds that name: true · the principal is the users table\'s user: true$', s) == 3
            and cnt(r'^\[sw-[123]\] U18 WITHUSERDETAILS @WithUserDetails\("Ravi"\): GET /customers 403 · principal Ravi · authorities \[CUSTOMER\] · principal class User · the users table holds that name: true · the principal is the users table\'s user: true$', s) == 3
            and cnt(r"^\[sw-[123]\] U18 WITHUSERDETAILS UserDetailsService beans in TiffinBoxApp's context: \[tiffinBoxUsers\] · class com\.tiffinbox\.web\.TiffinBoxSecurity\$TiffinBoxUsers$", s) == 3)
def c_tableproof(T):   # RED #257: a mock user - even with the table's name - is NOT the table's user
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 TABLEPROOF @WithMockUser\(Nobody, OWNER\): GET /customers 200 · principal Nobody · authorities \[OWNER\] · principal class User · the users table holds that name: false · the principal is the users table's user: false$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 TABLEPROOF @WithMockUser\(Asha, OWNER\): GET /customers 200 · principal Asha · authorities \[OWNER\] · principal class User · the users table holds that name: true · the principal is the users table's user: false$", s) == 3
            and "a user from the users table" not in "\n".join(T[k] for k in CAPS) + T["readme"])
def c_custom(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 CUSTOM @WithTiffinBoxUser\(Asha, OWNER\): GET /customers 200 .* the principal is the users table's user: false$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 CUSTOM @WithTiffinBoxUser\(Ravi, CUSTOMER\): GET /customers 403 ", s) == 3
            and cnt(r"^\[sw-[123]\] U18 CUSTOM @WithTiffinBoxUser\(Nobody, OWNER\), a name the users table lacks: GET /customers 200 · principal Nobody · authorities \[OWNER\] · principal class String · the users table holds that name: false · the principal is the users table's user: false$", s) == 3)
def c_filters(T):
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 200$", s) == 3
            and cnt(r"^\[sw-[123]\] U18 FILTERS @AutoConfigureMockMvc \(the default\), a top-level class: anonymous GET /customers 401$", s) == 3)
def c_nested(T):   # red-E10 E11: each run's own line, and the nested test class asserts it (a ROW that can be red)
    s = T["sweep"]
    return (cnt(r"^\[sw-[123]\] U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 401 · the same application context as the enclosing class: true$", s) == 3
            and has(r"^the nested test class's line, 401, in the three runs: 3 of 3$", s) and cnt(r"^\[sw-[123]\] ROW ev18h\.Ev18hFiltersTest\$Inside\.f3TheNestedTestClass GREEN$", s) == 3
            and 'isEqualTo(401);   // RED #259' in T["src"])
def c_methodsec(T): return cnt(r"^\[sw-[123]\] U18 FILTERS addFilters = false: CustomerDirectory\.visibleCustomers\(\) \(its @PostFilter\) with nobody signed in: threw java\.lang\.IllegalArgumentException: Failed to evaluate expression .* · its cause org\.springframework\.expression\.spel\.SpelEvaluationException$", T["sweep"]) == 3
NESTED_RULE = (r"\balways\b", r"\bnever takes\b", r"spring ignores", r"boot ignores", r"\bis ignored\b", r"\bcannot (switch|turn)\b", r"\bevery time\b", r"\binherits?\b")
def c_nested_wording(T):   # red-E04
    st = T["student"].lower().replace("not a rule of spring", "")
    return not any(re.search(x, st) for x in NESTED_RULE)
# ---- exercise
EXV = {"shipped": r"BROKEN AS SHIPPED: the test never starts \(error java\.lang\.IllegalStateException: Unable to create SecurityContext using @org\.spri",
       "solution": r"SOLVED$", "also-value-attribute": r"SOLVED$", "also-bean-name": r"SOLVED$",
       "near-miss-mock-user": r"NOT SOLVED: red \(failure org\.opentest4j\.AssertionFailedError: expected: 200  but was: 403\)",
       "near-miss-roles-by-hand": r"NOT SOLVED: green, but the users table does not hold that name - nothing came from the table",
       "near-miss-custom-annotation": r"NOT SOLVED: green, but the users table does not hold that name - nothing came from the table",
       "near-miss-mock-user-plus-unused": r"NOT SOLVED: green, but the principal is not the users table's user - nothing came from the table",
       "near-miss-weakened-expectation": r"NOT SOLVED: the test never starts \(error java\.lang\.IllegalStateException"}
def c_exercise(T):
    x = T["exercise"]
    return all(has(rf"^{re.escape(k)} \[result\] .* -> {v}", x) for k, v in EXV.items()) and has(r"^the three runs' verdict lines equal: yes · lines 9$", x)
def c_exboth(T):   # each verdict true to both its lines: the result row AND the answer's own line
    x = T["exercise"]
    ok = has(r"^solution \[result\] GREEN · \[its line\] GET /customers 200 · signed in as Asha \[OWNER\] · the users table holds that name: true · the principal is the users table's user: true -> SOLVED$", x)
    ok = ok and has(r"^also-value-attribute \[result\] GREEN · \[its line\] GET /customers 200 · signed in as Asha \[OWNER\] · the users table holds that name: true · the principal is the users table's user: true -> SOLVED$", x)
    ok = ok and has(r"^near-miss-mock-user-plus-unused \[result\] GREEN · \[its line\] GET /customers 200 · signed in as Asha \[OWNER\] · the users table holds that name: true · the principal is the users table's user: false -> NOT SOLVED", x)
    ok = ok and has(r"^near-miss-mock-user \[result\] RED · \[its line\] GET /customers 403 · signed in as asha \[ROLE_USER\] · ", x)
    ok = ok and has(r"^shipped \[result\] RED · \[its line\] no line: the test never started -> ", x)
    return ok
QUESTION = "This test signs in as asha, spelled in lower case, and it never starts. Fix the test."
SOLUTION = "Sign in as Asha with a capital A, the name exactly as the users table holds it."
def c_question(T):
    x = T["exercise"]
    return (all(not DUR.words(s) for s in (QUESTION, SOLUTION)) and len(QUESTION.split()) <= 20
            and has(rf"^EXERCISE — exercise/check\.sh: \"{re.escape(QUESTION)}\" \({len(QUESTION.split())} words by wc -w\)$", x)
            and has(rf"^the solution, in one sentence: \"{re.escape(SOLUTION)}\" \({len(SOLUTION.split())} words\)$", x))
def c_solution_list(T):   # red-E17: no near miss is called accepted
    return not re.search(r"near-miss-[a-z-]+ (is|are) (also )?accepted", T["solution"] + T["readme"]) and "Also accepted (both lines read): also-value-attribute" in T["solution"]
# ---- census, stale
def c_census_ann(T):
    c = T["census"]
    return (has(r"^@WithUserDetails: after/ files 0 lines 0 · the plant \(harness/ev18h \+ exercise/\) files [1-9]", c) and has(r"^addFilters: after/ files 0 lines 0 · the plant .* files [1-9]", c)
            and has(r"^@WithSecurityContext: after/ files 0 lines 0 · the plant .* files [1-9]", c)
            and has(r"^@WithMockUser: after/ files 3 lines 8 · ", c))   # red-E19
def c_stale(T):
    s = T["stale"]
    return (has(r"41-testing-security\.md:45 md5 2707cbf2f83d · ", s) and has(r"41-testing-security\.md:131 md5 381c5c2df29c · ", s)
            and has(r"29-request-level-authorization\.md:58 md5 a8068aca7cb4 · ", s) and has(r"^'the sweep': files [1-9]", s) and has(r"^'the GET-path sweep': files \d+$", s))
# ---- the student's prose (README, QUESTION, SOLUTION, check.sh): what may not be said
REFUSED = (r"\bthe sweep\b(?![a-z-])", r"\bevery route\b", r"\ball endpoints\b", r"\bevery endpoint\b", r"\bevery request\b")
def c_names(T):
    st = T["student"].lower().replace("the get-path sweep", "")
    return not any(re.search(x, st) for x in REFUSED)
COVERAGE = (r"no get path[^.]*\bis open", r"every handler mapping", r"\bany permit ?all\b", r"actuator'?s?[^.]*\b(too|included)\b", r"among the twenty",
            r"\bevery profile\b", r"annotated or functional", r"\b(post|put|patch|delete)\b[^.]*\b(are|is) asked\b", r"\bevery get path\b(?![^.]*(handler-method|derives|mapping))",
            r"a (get )?route added tomorrow")
def c_coverage(T):   # red-E01 E02 E03 E08 E15 (#253 / #254's over-claims)
    st = T["student"].lower()
    return not any(re.search(x, st) for x in COVERAGE)
def c_getonly(T): return "It is GET only: POST, PUT, PATCH and DELETE routes are not asked." in T["readme"]   # red-E20
def c_unscoped(T):   # ruling 3 + red-E05: no unscoped "a stranger / strangers get 401"
    return not has(r"(?i)\bstrangers? (gets?|are answered|receives?|is answered)\b[^.]*(401|four oh one)", T["student"]) and "as an API client" in T["readme"]
TOOLS = (r"jwt\(\)", r"opaquetoken\(\)", r"csrf'?s? invalid-token", r"mockitobean jwtdecoder")
RESULT = r"(passed|failed|answered|refused|accepted|green|\bred\b|measured here|\b[2-5]0\d\b)"
def c_notmeasured(T):   # red-E06 E07: one rule per NOT MEASURED tool, any result word, outside the Not measured section
    r = T["readme"]; body = r.split("## Not measured")[0].lower()
    return "## Not measured" in r and "`jwt()` against a real token" in r and not any(re.search(t + r"[^.\n]*" + RESULT, body) for t in TOOLS)
WIDER = (r"\bstays? protected\b", r"\beach secured method\b", r"jar'?s? md5[^.]*\bproves?\b", r"custom annotation reads the users table", r"\bsecurity off\b")
def c_wider(T):   # red-E09 E18 E21
    st = T["student"].lower()
    return not any(re.search(x, st) for x in WIDER)
WORDING = ("flaky", "faster", "quick", "turns security off", "always passes")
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
SH = "shipped"
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "applied a second time: refused", "applied a second time: applied")),
    ("no-main-no-pom", c_main, lambda T: subrx(T, "tree", r"^(  main code files in the diff \(src/main or a pom\.xml\)): 0", r"\1: 1")),
    ("seven-files-untouched", c_untouched, lambda T: subrx(T, "tree", r"( TiffinBoxSecurity [0-9a-f]{12} = )[0-9a-f]{12}", r"\g<1>000000000000")),
    ("s11.39-not-reachable", c_s1139, lambda T: subrx(T, "tree", r"declaring package com\.tiffinbox or below: 0", "declaring package com.tiffinbox or below: 1")),
    ("s11.39-scan-check", c_scan_ctx, lambda T: subrx(T, "sweep", r"^(\[sw-2\] U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context )0$", r"\g<1>1")),
    ("allow-list-as-said", c_allow, lambda T: sub(T, "tree", "entries 2 (/actuator/health /actuator/health/**)", "entries 3 (/actuator/health /actuator/health/** /revenue)")),
    ("red-E22-allow-list-in-the-file", c_allow, lambda T: sub(T, "readme", "The allow-list holds the two Actuator health paths", "The allow-list ships empty; it holds no")),
    ("derived-not-typed", c_derived, lambda T: subrx(T, "tree", r" · typed path literals asserted: 0$", " · typed path literals asserted: 1")),
    ("red-E23-shipped-accept", c_accept_shipped, lambda T: sub(T, SH, ".accept(MediaType.APPLICATION_JSON)", ".accept(MediaType.TEXT_HTML)")),
    ("no-shipped-wait", c_nowait, lambda T: subrx(T, "tree", r"^(WAITS in this unit's shipped anchor file \(after/, every line\): await calls 0 · atMost calls 0 · Thread\.sleep calls )0", r"\g<1>1")),
    ("p0-counts", c_p0, lambda T: sub(T, "p0", "p0-after: default-test 55 classes · 197 tests · 0 failures", "p0-after: default-test 55 classes · 197 tests · 1 failures")),
    ("census-16-to-16", c_census, lambda T: sub(T, "p0", "CENSUS contexts before 16 -> after 16 (+0)", "CENSUS contexts before 16 -> after 17 (+1)")),
    ("testcontainers-events-0", c_events0, lambda T: subrx(T, "p0", r"^(EVENTS p0-after .*: lines )0", r"\g<1>2")),
    ("jar-md5-6-equal", c_jar, lambda T: subrx(T, "p0", r"^(J1 after build 3: .*jar md5 )[0-9a-f]{32}$", r"\g<1>" + "0" * 32)),
    ("sweep-27-25-401x23-3of3", c_sweep3, lambda T: subrx(T, "sweep", r"^(\[sw-3\] U18 SWEEP GET .* 401 x)23 · other \{", r"\g<1>22 · other {/revenue=200, ")),
    ("sweep-empty-set-refused", c_sweep3, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 SWEEP GET or no-method-condition mapping x pattern pairs )27 · distinct paths 25 · asked anonymously 25 · 401 x23", r"\g<1>0 · distinct paths 0 · asked anonymously 0 · 401 x0")),
    ("the-nine-mappings-read", c_sweep3, lambda T: sub(T, "sweep", "[sw-2] U18 SWEEP handler mappings read, GET or no-method-condition pairs each contributed: {beanNameHandlerMapping=0, controllerEndpointHandlerMapping=0, healthEndpointWebMvcHandlerMapping=0, requestMappingHandlerMapping=23, resourceHandlerMapping=0, routerFunctionMapping=0, webEndpointServletHandlerMapping=4", "[sw-2] U18 SWEEP handler mappings read, GET or no-method-condition pairs each contributed: {beanNameHandlerMapping=0, controllerEndpointHandlerMapping=0, healthEndpointWebMvcHandlerMapping=0, requestMappingHandlerMapping=23, resourceHandlerMapping=0, routerFunctionMapping=0, webEndpointServletHandlerMapping=0")),
    ("tally-equal-between-runs", c_sweep3, lambda T: sub(T, "sweep", "the three runs' U18 lines (sorted) equal: yes", "the three runs' U18 lines (sorted) equal: no")),
    ("scope-api-client-and-browser", c_scope, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 SCOPE the same paths with Accept: text/html .*status tally )\{302=23\}", r"\g<1>{401=23}")),
    ("red-E25-browser-location", c_scope, lambda T: sub(T, "sweep", "[sw-1] U18 SCOPE the same paths with Accept: text/html (a browser's request) - the 23 the allow-list does not name: status tally {302=23} · Location {/login=23}", "[sw-1] U18 SCOPE the same paths with Accept: text/html (a browser's request) - the 23 the allow-list does not name: status tally {302=23} · Location {/=23}")),
    ("red-E16-browser-200-in-readme", c_scope_readme, lambda T: student(T, "A browser's request for the same paths is answered 200.")),
    ("templates-reach-a-handler", c_templates, lambda T: subrx(T, "sweep", r"^(\[sw-2\] U18 TEMPLATES distinct GET paths 25 .*the paths with a \{variable\} answering 401: )0", r"\g<1>3")),
    ("red-E31-one-template-line", c_templates, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 TEMPLATES /customers/\{name\} as /customers/x: anonymous -> user\(Asha\) OWNER 401 -> )\d{3}$", r"\g<1>401")),
    ("harness-runs-green", c_green, lambda T: subrx(T, "sweep", r"^(\[sw-2\] ROW ev18h\.Ev18hFiltersTest\S*) GREEN$", r"\1 RED (failure) x")),
    ("plant-s1-permitted-path", c_plant_s1, lambda T: subrx(T, "plants", r"^(\[plant-s1\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s2-stale-allow-entry", c_plant_s2, lambda T: subrx(T, "plants", r"^(\[plant-s2\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s3-empty-set", c_plant_s3, lambda T: subrx(T, "plants", r"^(\[plant-s3\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s4-wrong-code", c_plant_s4, lambda T: subrx(T, "plants", r"^(\[plant-s4\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s5-control-green", c_plant_s5, lambda T: subrx(T, "plants", r"^(\[plant-s5\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) GREEN$", r"\1 RED (failure) java.lang.AssertionError: x")),
    ("plant-s6-entry-no-mapping-has", c_plant_s6, lambda T: subrx(T, "plants", r"^(\[plant-s6\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s7-actuator-opened", c_plant_s7, lambda T: subrx(T, "plants", r"^(\[plant-s7\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-s8-open-path-off-the-list", c_plant_s8, lambda T: subrx(T, "plants", r"^(\[plant-s8\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-sa-browser-accept", c_plant_sa, lambda T: subrx(T, "plants", r"^(\[plant-sa\] ROW com\.tiffinbox\.web\.GetPathSweepTest\.\S+) RED .*$", r"\1 GREEN")),
    ("plant-sm-method-security", c_plant_sm, lambda T: subrx(T, "plants", r"^(\[plant-sm\] ROW ev18h\.Ev18hNoFiltersTest\.f2MethodSecurityStaysOn) RED .*$", r"\1 GREEN")),
    ("red-E26-sm-rows", c_plant_sm, lambda T: sub(T, "plants", "with nobody signed in: returned 4 rows", "with nobody signed in: returned 0 rows")),
    ("limits-measured", c_limits, lambda T: subrx(T, "limits", r"^(LIMIT l2: .*)the GET-path sweep: GREEN$", r"\1the GET-path sweep: RED")),
    ("limits-filter-pages", c_limits, lambda T: sub(T, "limits", "{/login=200, /login/ott=200, /logout=200} · held by a handler-method mapping: 0", "{/login=401, /login/ott=200, /logout=200} · held by a handler-method mapping: 0")),
    ("limits-listed", c_limits, lambda T: sub(T, "readme", "## What the GET-path sweep does not ask", "## Coverage")),
    ("readme-which-assert", c_readme_plants, lambda T: sub(T, "readme", "| s3 |", "| s3x |")),
    ("red-E13-readme-row-assert", c_readme_plants, lambda T: subrx(T, "readme", r"^(\| s6 \| [^|]+ \| `)allow-list entries that are not a derived GET path answering something other than 401(` \|)", r"\1GET paths that answer a stranger with something other than 401\2")),
    ("red-E29-readme-quote", c_readme_quotes, lambda T: sub(T, "readme", "401 x23 · other {/actuator/health=200", "401 x22 · other {/actuator/health=200")),
    ("red-E30-readme-ravi", c_readme_quotes, lambda T: sub(T, "readme", '@WithUserDetails("Ravi"): GET /customers 403', '@WithUserDetails("Ravi"): GET /customers 200')),
    ("red-E27-readme-solution-line", c_readme_quotes, lambda T: sub(T, "readme", "signed in as Asha [OWNER] · the users table holds that name: true · the principal is the users table's user: true -> SOLVED", "signed in as Asha [OWNER] · the users table holds that name: false · the principal is the users table's user: true -> SOLVED")),
    ("withuserdetails-3of3", c_wud, lambda T: sub(T, "sweep", '[sw-3] U18 WITHUSERDETAILS @WithUserDetails("Ravi"): GET /customers 403', '[sw-3] U18 WITHUSERDETAILS @WithUserDetails("Ravi"): GET /customers 200')),
    ("red-E24-asha-authorities", c_wud, lambda T: sub(T, "sweep", '[sw-3] U18 WITHUSERDETAILS @WithUserDetails("Asha"): GET /customers 200 · principal Asha · authorities [OWNER]', '[sw-3] U18 WITHUSERDETAILS @WithUserDetails("Asha"): GET /customers 200 · principal Asha · authorities [CUSTOMER]')),
    ("table-proof-mock-user", c_tableproof, lambda T: sub(T, "sweep", "[sw-1] U18 TABLEPROOF @WithMockUser(Nobody, OWNER): GET /customers 200 · principal Nobody · authorities [OWNER] · principal class User · the users table holds that name: false · the principal is the users table's user: false", "[sw-1] U18 TABLEPROOF @WithMockUser(Nobody, OWNER): GET /customers 200 · principal Nobody · authorities [OWNER] · principal class User · the users table holds that name: false · the principal is the users table's user: true")),
    ("table-proof-old-label-gone", c_tableproof, lambda T: student(T, "a user from the users table true")),
    ("custom-annotation-3of3", c_custom, lambda T: sub(T, "sweep", "[sw-1] U18 CUSTOM @WithTiffinBoxUser(Nobody, OWNER), a name the users table lacks: GET /customers 200", "[sw-1] U18 CUSTOM @WithTiffinBoxUser(Nobody, OWNER), a name the users table lacks: GET /customers 401")),
    ("addfilters-top-level-3of3", c_filters, lambda T: sub(T, "sweep", "[sw-2] U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 200", "[sw-2] U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 401")),
    ("nested-3of3", c_nested, lambda T: sub(T, "sweep", "in the three runs: 3 of 3", "in the three runs: 2 of 3")),
    ("red-E10-nested-run-2", c_nested, lambda T: sub(T, "sweep", "[sw-2] U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 401", "[sw-2] U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 200")),
    ("red-E11-nested-context", c_nested, lambda T: sub(T, "sweep", "[sw-2] U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 401 · the same application context as the enclosing class: true", "[sw-2] U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 401 · the same application context as the enclosing class: false")),
    ("nested-asserts-itself", c_nested, lambda T: sub(T, "src", "isEqualTo(401);   // RED #259", "isNotNull();   // RED #259")),
    ("method-security-on-3of3", c_methodsec, lambda T: subrx(T, "sweep", r"^(\[sw-1\] U18 FILTERS addFilters = false: CustomerDirectory\.visibleCustomers\(\) \(its @PostFilter\) with nobody signed in: ).*$", r"\1returned 4 rows")),
    ("red-E04-nested-not-a-rule", c_nested_wording, lambda T: student(T, "A nested class cannot switch the filters off.")),
    ("exercise-verdicts", c_exercise, lambda T: subrx(T, "exercise", r"^(near-miss-roles-by-hand \[result\] .* -> ).*$", r"\1SOLVED")),
    ("exercise-red-264-plus-unused", c_exercise, lambda T: subrx(T, "exercise", r"^(near-miss-mock-user-plus-unused \[result\] .* -> ).*$", r"\1SOLVED")),
    ("exercise-both-lines-read", c_exboth, lambda T: subrx(T, "exercise", r"^(solution \[result\] GREEN · \[its line\] GET /customers 200 · signed in as Asha \[OWNER\] · the users table holds that name: true · the principal is the users table's user: )true", r"\1false")),
    ("exercise-red-264-value-attribute", c_exboth, lambda T: subrx(T, "exercise", r"^(also-value-attribute \[result\] GREEN .* -> )SOLVED$", r"\1NOT SOLVED: green, but not signed in with @WithUserDetails from the users table")),
    ("exercise-sentences", c_question, lambda T: sub(T, "exercise", "spelled in lower case, and it never starts", "and it never starts")),
    ("red-E17-near-miss-accepted", c_solution_list, lambda T: dict(T, solution=T["solution"] + "\nnear-miss-custom-annotation is accepted too.\n")),
    ("annotation-census", c_census_ann, lambda T: subrx(T, "census", r"^(@WithUserDetails: after/ files )0 lines 0", r"\g<1>1 lines 1")),
    ("red-E19-mockuser-census", c_census_ann, lambda T: sub(T, "census", "@WithMockUser: after/ files 3 lines 8", "@WithMockUser: after/ files 0 lines 0")),
    ("stale-readers", c_stale, lambda T: sub(T, "stale", "41-testing-security.md:131 md5 381c5c2df29c", "41-testing-security.md:131 md5 000000000000", 9)),
    ("refused-names", c_names, lambda T: student(T, "The sweep asks every route.")),
    ("red-E01-no-open-path-claim", c_coverage, lambda T: student(T, "No GET path of TiffinBox's is open to a stranger.")),
    ("red-E02-every-handler-mapping", c_coverage, lambda T: student(T, "The GET-path sweep reads every handler mapping, Actuator's included.")),
    ("red-E03-any-permitall", c_coverage, lambda T: student(T, "Any permitAll too many in TiffinBoxSecurity turns the GET-path sweep red.")),
    ("red-E08-post-asked", c_coverage, lambda T: student(T, "POST routes are asked too.")),
    ("red-E15-among-the-twenty", c_coverage, lambda T: student(T, "Boot's error page and Actuator's health page are among the twenty-one.")),
    ("red-254-route-added-tomorrow", c_coverage, lambda T: student(T, "A GET route added tomorrow is asked the day it is added.")),
    ("red-E20-get-only-sentence", c_getonly, lambda T: sub(T, "readme", "It is GET only: POST, PUT, PATCH and DELETE routes are not asked.", "")),
    ("red-E05-no-unscoped-401", c_unscoped, lambda T: student(T, "Strangers get 401 on all 21 paths.")),
    ("red-E06-opaque-token", c_notmeasured, lambda T: dict(T, readme=T["readme"].replace("## Not measured", "`opaqueToken()` passed with 200.\n\n## Not measured"))),
    ("red-E07-csrf", c_notmeasured, lambda T: dict(T, readme=T["readme"].replace("## Not measured", "CSRF's invalid-token case is refused with 403 (measured here).\n\n## Not measured"))),
    ("red-E09-stays-protected", c_wider, lambda T: student(T, "So with the filters off, each secured method stays protected.")),
    ("red-E18-custom-reads-table", c_wider, lambda T: student(T, "the custom annotation reads the users table, as `@WithUserDetails` does.")),
    ("red-E21-jar-proves", c_wider, lambda T: student(T, "The jar's md5 being the same proves the tests are safe.")),
    ("refused-wording", c_wording, lambda T: student(T, "The GET-path sweep is quick.")),
    ("no-duration-word", c_duration, lambda T: dict(T, prose=T["prose"] + "\nthe sweep took 2 seconds\n")),
    ("b1-full-scope", c_b1, lambda T: sub(T, "b1", "B1FULL tally: green 30 / red 0 of 30", "B1FULL tally: green 29 / red 1 of 30")),
    ("red-E28-b1-classes", c_b1, lambda T: sub(T, "b1", "B1FULL tally: green 30 / red 0 of 30 · classes 22", "B1FULL tally: green 30 / red 0 of 30 · classes 2")),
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
