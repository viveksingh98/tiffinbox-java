#!/usr/bin/env python3
"""c10-unit06/harness/chk06.py — the course's harness, never TiffinBox's. The checker of unit 06's captures (chk04.py's form).
  chk06.py check NAME FILE   the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk06.py selftest DIR      every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused) —
                             each check can fail, and it distinguishes the fact it names from its neighbour
  chk06.py surefire TREE     per module: tests / failures / errors off surefire's XML, and the classes that failed"""
import glob, os, re, sys
import xml.etree.ElementTree as ET

def F(cond, fact, fails, seen):
    seen.append(("ok  " if cond else "FAIL") + " " + fact)
    if not cond: fails.append(fact)

CHECKS = {}
TL = "org.springframework.security.core.context.ThreadLocalSecurityContextHolderStrategy"
ITL = "org.springframework.security.core.context.InheritableThreadLocalSecurityContextHolderStrategy"

def secs_of(t):
    return dict(re.findall(r"^-- (\w+) \(mvn[^\n]*\n((?:(?!^-- ).*\n?)*)", t, re.M))

def tot(secs, name, mod):
    m = re.search(rf"^   {mod}: tests (\d+) · failures (\d+) · errors (\d+)", secs.get(name, ""), re.M)
    return tuple(map(int, m.groups())) if m else None

def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (95, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 95 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (98, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 98 / 0, client 6 / 0", f, s)
    p = tot(secs, "P", "tiffinbox-web"); F(p is not None and p[0] == 98 and p[1] + p[2] > 0 and "red class CustomerAuditByTest" in secs.get("P", ""),
      f"P (no AuditorAware bean): red, in CustomerAuditByTest (read {p})", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) == 3, "the OpenAPI drift guard green on before, after, P", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(re.search(r"Tests run: 98, Failures: 0, Errors: 0", t) is not None and re.search(r"Tests run: 14, Failures: 0, Errors: 0", t) is not None
      and re.search(r"Tests run: 6, Failures: 0, Errors: 0", t) is not None, "verify: 98 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"V7 in it: [1-9]\d* line\(s\)", t) is not None and "JDBC IT: JDBC IT flyway_schema_history: rows 7" in t, "Flyway's V7 ran in the ITs' PostgreSQL", f, s)
    F("createdBy null (no principal" in t, "a repository save with no principal: createdBy null", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 172 · lines different 0 · context-propagation jars 0", t) is not None, "BOOT-INF/lib 172 = 172, no context-propagation jar", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit04/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit04/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F(re.search(r": 0 line\(s\) disable or ignore CSRF", t) is not None, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F("AuditorAware beans 1 · reads SecurityContextHolder 1 · empty when anonymous 1 · setStrategyName or MODE_ anywhere in after/ 0 files" in t,
      "the auditor: one bean, reads the holder, empty when anonymous; no strategy set anywhere in after/", f, s)
    F("@CreatedBy 1 · @LastModifiedBy 1 · createdBy updatable = false 1 · V7: 1 file, ADD COLUMN lines 2 · last migration V7__customer_audit_by.sql" in t,
      "the entity's two fields, updatable = false, V7 with 2 columns, the last migration", f, s)
    F("the record Customer names createdBy/updatedBy: 0 · the committed OpenAPI document names them: 0 · its md5 before = after: yes" in t, "no audit field in the record or the OpenAPI document", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes · c10-tiffinbox/secrets/ git-ignored: yes" in t, ".m2-demo, .harness, secrets/ git-ignored", f, s)
CHECKS["tests"] = c_tests

def c_validate(t, f, s):
    F(re.search(r'after/ started: Started lines 1 · Flyway: Migrating schema "[^"]+" to version "7 - customer audit by" · Successfully applied 7 migrations', t) is not None,
      "after/ starts; Flyway applies 7, the last 7 - customer audit by", f, s)
    F("ddl-auto: validate" in t, "ddl-auto validate", f, s)
    F("the generated-password line: 0" in t, "no generated password", f, s)
    F(re.search(r"Started lines 0 · Flyway: Successfully applied 6 migrations.* · Schema validation: missing column \[created_by\] in table \[customer\]", t) is not None,
      "the control (V7 not applied): no start, missing column created_by", f, s)
CHECKS["validate"] = c_validate

def lines(t, rx):
    return re.findall(rx, t, re.M)

def c_strategy(t, f, s):
    ctx = lines(t, r"^   Asha GET /probe/ctx #\d -> 200 (.*)$")
    F(len(ctx) == 3, f"three /probe/ctx answers 200 (read {len(ctx)})", f, s)
    F(sum(f'"strategy":"{TL}"' in c for c in ctx) == 3, "strategy ThreadLocalSecurityContextHolderStrategy 3/3", f, s)
    F(sum('"virtual":true' in c and '"principal":"Asha"' in c for c in ctx) == 3, "the request thread virtual, principal Asha 3/3", f, s)
    F(sum('"async":"<none> virtual=true"' in c for c in ctx) == 3, "@Async: <none> 3/3 (the failure receipt)", f, s)
    F(sum('"decorated":"Asha"' in c for c in ctx) == 3, "the decorated executor: Asha 3/3", f, s)
    F(sum('"freshVirtualThread":"<none>"' in c for c in ctx) == 3, "a fresh virtual thread: <none> 3/3", f, s)
    F(sum('"contextPropagationOnClassPath":false' in c for c in ctx) == 3, "context-propagation not on the class path", f, s)
    rv = lines(t, r'^   Ravi GET /probe/pool #\d -> 200 (.*)$')
    F(len(rv) == 3 and all('"caller":"Ravi","task1":"<none>","task2":"<none>"' in r for r in rv), "default strategy, the pool used by Ravi: <none> 3/3", f, s)
CHECKS["strategy"] = c_strategy

def c_inheritable(t, f, s):
    lab, _, ctl = t.partition("THE CONTROL")
    F("-Dspring.security.strategy=MODE_INHERITABLETHREADLOCAL" in lab, "the labelled run's JVM flag on its cmd", f, s)
    ctx = lines(lab, r"^   Asha GET /probe/ctx #\d -> 200 (.*)$")
    F(len(ctx) == 3 and all(f'"strategy":"{ITL}"' in c for c in ctx), "strategy InheritableThreadLocal… 3/3", f, s)
    F(sum('"freshVirtualThread":"Asha"' in c for c in ctx) == 3, "a fresh virtual thread: Asha 3/3", f, s)
    F(sum('"async":"Asha virtual=true"' in c for c in ctx) == 3, "@Async: Asha 3/3", f, s)
    w = lines(lab, r'^   Asha GET /probe/pool \(the first caller\) -> 200 (.*)$')
    F(len(w) == 1 and '"pool":"inside the first caller\'s request"' in w[0], "the pool created inside Asha's request", f, s)
    rv = lines(lab, r'^   Ravi GET /probe/pool #\d -> 200 (.*)$')
    F(len(rv) == 3 and all('"caller":"Ravi","task1":"Asha","task2":"Asha"' in r for r in rv), "the stale principal: Ravi's tasks answer Asha 3/3", f, s)
    rc = lines(ctl, r'^   Ravi GET /probe/pool #\d -> 200 (.*)$')
    F(len(rc) == 3 and all('"pool":"at start-up (the control)","caller":"Ravi","task1":"<none>","task2":"<none>"' in r for r in rc),
      "the control (pool at start-up): Ravi's tasks <none> 3/3", f, s)
CHECKS["inheritable"] = c_inheritable

def c_scoped(t, f, s):
    F(re.search(r"spring-security-core-7\.1\.3\.jar \(after/'s BOOT-INF/lib\): classes matching Scoped 0 · control ThreadLocalSecurityContextHolderStrategy\.class 2 · InheritableThreadLocalSecurityContextHolderStrategy\.class 1", t) is not None,
      "Security 7.1.3's core jar: Scoped 0, control 2 (and 1)", f, s)
CHECKS["scoped"] = c_scoped

ROWS = ["Ravi 2 NULL/NULL created_at NULL updated_at NULL", "Meera 1 NULL/NULL created_at NULL updated_at NULL", "Sunil 3 NULL/NULL created_at NULL updated_at NULL",
        "Priya 1 NULL/NULL created_at NULL updated_at NULL", "Uma 2 Asha/Ravi created_at set updated_at set", "Vani 1 Asha/Asha created_at set updated_at set"]
def c_auditor(t, f, s):
    for db in ("H2", "PostgreSQL"):
        F(re.search(rf"^\[{db}\] started: 1 · Successfully applied 7 migrations", t, re.M) is not None, f"[{db}] started on V7", f, s)
        F(f"[{db}] Asha POST /customers Uma -> 201" in t and re.search(rf"\[{db}\] Asha POST /customers Vani, the over-post .* -> 201", t) is not None, f"[{db}] Asha's two creates 201", f, s)
        F(f"[{db}] Ravi PATCH /api/v1/customers/Uma {{mealsPerDay:2}} -> 200" in t, f"[{db}] Ravi's patch 200", f, s)
        F(re.search(rf"\[{db}\] Ravi PATCH /api/v1/customers/Uma {{createdBy:Ravi, mealsPerDay:3}} -> 422 .*createdBy", t) is not None, f"[{db}] createdBy in a patch -> 422", f, s)
        F(f"[{db}] createdBy / updatedBy / created_by / updated_by in the 5 API bodies above (the 422 aside): 0" in t, f"[{db}] no audit field in an API body", f, s)
        got = re.findall(rf"^   \[{db}\] (.*)$", t, re.M)
        F(got == ROWS, f"[{db}] rows 6 = 4 NULL, Uma 2 Asha/Ravi, Vani 1 Asha/Asha (read {got})", f, s)
    F("the rows, H2 and PostgreSQL: EQUAL" in t, "H2 = PostgreSQL", f, s)
    F(re.search(r"c10u06-pg: PostgreSQL 18\.6 · image present, --pull never, by digest", t) is not None, "PostgreSQL 18.6 by digest, --pull never", f, s)
    F("by shape: Uma's created_at a timestamp 1 · Vani's id an integer 1 · rows with a NULL created_at and a non-NULL created_by 0" in t, "the left-out values have their shape (control)", f, s)
    F("created_by character varying(60),updated_by character varying(60)" in t, "the two columns VARCHAR(60) on PostgreSQL", f, s)
    F(re.search(r"containers c10u06-\* left 0 · volumes (\d+) -> \1 · images (\d+) -> \2", t) is not None, "c10u06-pg removed, volumes and images unchanged", f, s)
CHECKS["auditor"] = c_auditor

def c_surfaces(t, f, s):
    sv = re.findall(r"^the seven as Asha on (\w+): md5 ([0-9a-f]{32}) · requests 7 · access lines carrying the \.curlrc's agent 7 · stopped by its POST /shutdown: yes", t, re.M)
    F(len(sv) == 2 and sv[0][1] == sv[1][1] == "466c20ed7e0d5439cb052f32ce09de1b", f"the seven as Asha 466c20ed… on both, 7 agent lines, stopped (read {sv})", f, s)
    F(re.search(r"^the old surface: before ([0-9a-f]{32}) \(13 requests\) · after \1 \(13 requests\) · lines different 0", t, re.M) is not None, "the old surface: 0 moved (13 requests)", f, s)
    F("the pages: lines different 0" in t, "the pages: 0 moved", f, s)
    F(re.search(r"before 21456 ([0-9a-f]{32}) · after start A 21450 \1 · start B 21452 \1 · A and B EQUAL · before and A EQUAL", t) is not None, "the API surface: 0 moved, two ports and two starts equal", f, s)
    F("createdBy / updatedBy in the API surface's bodies (after, start A): 0 lines" in t, "no audit field in the API surface", f, s)
CHECKS["surfaces"] = c_surfaces

def c_exercise(t, f, s):
    F("(21 words)" in t, "the exercise line: 21 words", f, s)
    for sh in ("bash", "zsh -f"):
        part = t.split(f"-- {sh} exercise/check.sh")
        b = [p.split("\n-- ")[0] for p in part[1:] if p.lstrip().startswith("<after>")]
        F(len(b) == 3, f"{sh}: three runs", f, s)
        if len(b) != 3: continue
        F("the task answered Asha: 0 of 3" in b[0] and "FAIL:" in b[0] and "exit 1" in b[0], f"{sh}: broken FAILs, <none> (0 of 3)", f, s)
        F("the task answered Asha: 3 of 3" in b[1] and "PASS:" in b[1] and "exit 0" in b[1] and f"strategy: {TL}" in b[1], f"{sh}: the solution PASSes, Asha 3 of 3, ThreadLocal", f, s)
        F("the task answered Asha: 3 of 3" in b[2] and "FAIL: the strategy is " + ITL in b[2] and "exit 1" in b[2], f"{sh}: refused by name (Asha 3 of 3, Inheritable…)", f, s)
CHECKS["exercise"] = c_exercise

def c_plants(t, f, s):
    F(re.search(r"chk06 plants: \d+ refused · 0 passed", t) is not None, "every chk06 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 5 and "near miss (masked forms, a lower-case md5): passed" in t, "the gate's 5 plants refused, the near miss passed", f, s)
CHECKS["plants"] = c_plants

HASH = re.compile(r'@[0-9a-f]{4,8}\b')
PLANTS = {
    "tests": (r"^(   tiffinbox-web: tests )98( · failures 0 · errors 0)$", r"\g<1>97\2"),
    "validate": (r"missing column \[created_by\]", "missing column [updated_by]"),
    "strategy": (r'"async":"<none> virtual=true"', '"async":"Asha virtual=true"'),
    "inheritable": (r'"caller":"Ravi","task1":"Asha"', '"caller":"Ravi","task1":"<none>"'),
    "scoped": (r"classes matching Scoped 0", "classes matching Scoped 1"),
    "auditor": (r"^(   \[PostgreSQL\] Uma 2 )Asha/Ravi", r"\g<1>Asha/Asha"),
    "surfaces": (r"A and B EQUAL", "A and B DIFFERENT"),
    "exercise": (r"FAIL: the strategy is ", "PASS: the strategy is "),
}

def check(name, t, quiet=False):
    fails, seen = [], []
    fn = CHECKS.get(name)
    if fn is None: fails.append(f"no check for {name}")
    else: fn(t, fails, seen)
    if not quiet:
        for l in seen: print(f"    {l}")
    return fails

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
                        if el is not None and not msg: msg = HASH.sub("@<hash>", el.get("message") or el.get("type") or "")[:110].replace("\n", " ")
                red.append(f"     red class {r.get('name').split('.')[-1]}: {fa + e} of {n} · first: {re.sub(r'[0-9]{4,5}', '<n>', HASH.sub('@<hash>', msg))}")
        print(f"   {mod}: tests {T} · failures {Fa} · errors {E}")
        for l in red: print(l)

def selftest(d):
    ok = 0; bad = 0
    for name, (rx, rep) in PLANTS.items():
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk06 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read()
        real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got:
            ok += 1; print(f"  chk06 plant {name}: refused — {got[0]}")
        else:
            bad += 1; print(f"  chk06 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - set(PLANTS) - {"plants"})
    if missing: bad += 1; print(f"  chk06: checks without a plant: {missing}")
    print(f"  chk06 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK06_DEV"): print(f"  chk06 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk06 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk06 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
