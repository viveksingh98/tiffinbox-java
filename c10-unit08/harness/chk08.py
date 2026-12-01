#!/usr/bin/env python3
"""c10-unit08/harness/chk08.py — the course's harness, never TiffinBox's. The checker of unit 08's captures (chk06.py's form).
  chk08.py check NAME FILE      the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk08.py selftest DIR         every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk08.py surefire TREE        per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk08.py tests-of TREE CLASS  one class's tests by name, each ok / RED (which test distinguishes what)"""
import glob, os, re, sys
import xml.etree.ElementTree as ET

def F(cond, fact, fails, seen):
    seen.append(("ok  " if cond else "FAIL") + " " + fact)
    if not cond: fails.append(fact)

CHECKS = {}
def secs_of(t): return dict(re.findall(r"^-- (\w+) \(mvn[^\n]*\n((?:(?!^-- ).*\n?)*)", t, re.M))
def tot(secs, name, mod):
    m = re.search(rf"^   {mod}: tests (\d+) · failures (\d+) · errors (\d+)", secs.get(name, ""), re.M)
    return tuple(map(int, m.groups())) if m else None
def red(secs, name): return sum(tot(secs, name, "tiffinbox-web")[1:]) if tot(secs, name, "tiffinbox-web") else None
UT = ["ashaSignsInFromTheTable", "theNameIsComparedAsStored", "aRowWithNoHashCannotSignIn", "ravisRowNamesTheSeededCustomer",
      "anOutdatedHashIsReStoredAtSignIn", "everySeededCustomerHasARowAndOnlyRaviALogin"]
def ut(secs, name): return dict(re.findall(r"^     UsersTableTest\.(\w+): (ok|RED)", secs.get(name, ""), re.M))

def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (98, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 98 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (104, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 104 / 0, client 6 / 0", f, s)
    F(ut(secs, "after") == {k: "ok" for k in UT}, "after/: UsersTableTest's six tests ok", f, s)
    def reds(name): return sorted(k for k, v in ut(secs, name).items() if v == "RED")
    F(red(secs, "P1") == 4 and reds("P1") == ["anOutdatedHashIsReStoredAtSignIn", "ashaSignsInFromTheTable", "everySeededCustomerHasARowAndOnlyRaviALogin", "theNameIsComparedAsStored"],
      f"P1 (the in-memory store back): 4 red, all in UsersTableTest, the case test among them (read {red(secs, 'P1')}, {reds('P1')})", f, s)
    F(red(secs, "P2") == 2 and reds("P2") == ["anOutdatedHashIsReStoredAtSignIn", "ashaSignsInFromTheTable"],
      f"P2 (no password service): 2 red, the re-store test and the shape test it leaves at cost 4 (read {red(secs, 'P2')}, {reds('P2')})", f, s)
    F(red(secs, "P3") == 16 and reds("P3") == ["everySeededCustomerHasARowAndOnlyRaviALogin", "ravisRowNamesTheSeededCustomer"],
      f"P3 (the runner removed): 16 red, UsersTableTest's two Ravi/row tests among them (read {red(secs, 'P3')}, {reds('P3')})", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) >= 4, "the OpenAPI drift guard green on before, after, P1, P2", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(all(re.search(rf"^   Tests run: {n}, Failures: 0, Errors: 0", t, re.M) for n in (104, 14, 6)), "verify: 104 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"V8 in it: [1-9]\d* line\(s\)", t) is not None and "JDBC IT: JDBC IT flyway_schema_history: rows 8" in t, "Flyway's V8 ran in the ITs' PostgreSQL", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 172 · lines different 0", t) is not None, "BOOT-INF/lib 172 = 172", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit06/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit06/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F(": 0 line(s) disable or ignore CSRF" in t, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F(re.search(r"^hashgrep self-test: 2 planted lines caught", t, re.M) is not None and re.search(r"of c10-tiffinbox: 0 line\(s\) hold a stored-password value", t) is not None,
      "S10.5: the anchor holds 0 stored-password values (hashgrep, its planted lines caught)", f, s)
    F(re.search(r"the positive control on a real tree: .*of c10-unit07: [1-9]\d* line\(s\)", t) is not None, "the positive control: unit 07's demo hash lines found", f, s)
    F("password_hash in an INSERT column list 0 · last migration V8__app_user.sql" in t, "V8 inserts no password_hash; the last migration V8", f, s)
    F(re.search(r"InMemoryUserDetailsManager in src/main: before 1 file\(s\) · after 0 · the table's service implements UserDetailsService and UserDetailsPasswordService: 1 · a @Bean returning an AuthenticationProvider in src/main: 0", t) is not None,
      "the in-memory manager gone; one service, both interfaces; no provider bean", f, s)
    F("import line before = after: yes · the runner reads tiffinbox.users.<lower-case name>: 1 · TestUsers.java before = after: yes · SignedIn.java before = after: yes" in t,
      "the config tree and TestUsers unchanged; the runner reads them", f, s)
    F(re.search(r"lines that BUILD or START from it \(mvn / java -jar / cp of it\): 0 ", t) is not None, "no earlier receipt builds or starts from ../c10-tiffinbox", f, s)
    F("broken = P3's TiffinBoxSecurity.java yes · solution = after/'s yes · refused/ = the broken file yes" in t, "the exercise's files are the trees' files", f, s)
    F("the committed OpenAPI document: md5 before = after: yes" in t, "the OpenAPI document unchanged", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes · c10-tiffinbox/secrets/ git-ignored: yes" in t, ".m2-demo, .harness, secrets/ git-ignored", f, s)
CHECKS["tests"] = c_tests

def rows(t, db): return re.findall(rf"^   \[{db}\] row: (.*)$", t, re.M)
START_ROWS = ["Asha OWNER enabled=true customer=- {bcrypt}$2a$10$<53> (68)", "Meera CUSTOMER enabled=true customer=Meera NULL",
              "Priya CUSTOMER enabled=true customer=Priya NULL", "Ravi CUSTOMER enabled=true customer=Ravi {bcrypt}$2a$10$<53> (68)",
              "Sunil CUSTOMER enabled=true customer=Sunil NULL"]
END_ROWS = [START_ROWS[0], START_ROWS[1], START_ROWS[2], "Ravi CUSTOMER enabled=false customer=Ravi {bcrypt}$2a$10$<53> (68)", START_ROWS[4]]
def c_db(db):
    def c(t, f, s):
        F(re.search(rf"^\[{db}\] started: 1 · Successfully applied 8 migrations to schema \"[^\"]+\", now at version v8 · the generated-password line 0 · the statement inspector flag on the cmd: 1", t, re.M) is not None, f"[{db}] started: 8 migrations, v8, no generated password, the inspector flag labelled", f, s)
        h = re.findall(rf"^   \[{db}\] history: (.*)$", t, re.M); F(len(h) == 8 and h[-1] == "8 app user true", f"[{db}] Flyway's history 8 rows, the last '8 app user true' (read {len(h)})", f, s)
        cl = re.findall(rf"^   \[{db}\] column: (.*)$", t, re.M); F([x.split()[0] for x in cl] == ["username", "password_hash", "enabled", "authority", "customer_id"]
          and cl[0].startswith("username character varying(60) NO") and cl[1].endswith("YES"), f"[{db}] app_user's five columns, username VARCHAR(60) NOT NULL, password_hash nullable (read {cl})", f, s)
        r = rows(t, db); F(r[:5] == START_ROWS, f"[{db}] after the start: Asha + Ravi {{bcrypt}}$2a$10$<53> (68), Meera / Sunil / Priya NULL, each customer linked", f, s)
        F(f"[{db}] Asha GET /revenue -> 200 · GET /api/v1/customers/Ravi -> 200" in t and f"[{db}] Ravi GET /revenue -> 403 · GET /api/v1/customers/Ravi -> 200" in t
          and all(f"[{db}] {w} GET /revenue -> 401 · GET /api/v1/customers/Ravi -> 401" in t for w in ("Meera", "Sunil", "Priya")), f"[{db}] Asha 200, Ravi 403 on /revenue (200 signed in), Meera / Sunil / Priya 401", f, s)
        F(re.search(rf"\[{db}\] the events of those ten requests.*AuthenticationFailureBadCredentialsEvent\(BadCredentialsException\)", t) is not None and
          re.search(rf"\[{db}\] the events of those ten requests[^\n]*UsernameNotFound", t) is None, f"[{db}] a row with no hash reads as bad credentials (UsernameNotFoundException hidden)", f, s)
        F(re.search(rf"\[{db}\] the name's case: asha \(Asha's own password\) GET /revenue -> 401 · ASHA -> 401 · the events: AuthenticationFailureBadCredentialsEvent\(BadCredentialsException\) x2 · AuthenticationSuccessEvent\(Asha\)$", t, re.M) is not None and f"[{db}] rows named 'asha' 0 · named 'Asha' 1" in t, f"[{db}] asha 401, ASHA 401 (bad credentials); rows 'asha' 0, 'Asha' 1", f, s)
        F(re.search(rf"\[{db}\] Asha GET /probe/stmts \(3 sign-ins since the reset: two GETs and this one\) -> 200 \{{\"appUserStatements\":3,\"appUserSelects\":3,", t) is not None, f"[{db}] 3 sign-ins -> 3 app_user statements, all selects (1 per sign-in, uncached)", f, s)
        F(f"[{db}] the auditor: Asha POST /customers Uma -> 201" in t and re.search(rf"\[{db}\] Ravi PATCH /api/v1/customers/Uma \{{mealsPerDay:2\}} -> 200 · the row \(created_by/updated_by\): Uma 2 Asha/Ravi", t) is not None, f"[{db}] the auditor: Uma 2 Asha/Ravi", f, s)
        F(f"[{db}] the re-store: Asha's row given a cost-4 hash of her own password (the harness) -> 200 Asha {{bcrypt}}$2a$04$<53> (68)" in t, f"[{db}] the outdated hash stored: cost 04", f, s)
        F(len(r) >= 7 and r[5] == "Asha OWNER enabled=true customer=- {bcrypt}$2a$04$<53> (68)" and r[6] == START_ROWS[0] and f"[{db}] Asha GET /revenue (ONE sign-in) -> 200" in t,
          f"[{db}] cost 04 before her sign-in, cost 10 after ONE sign-in", f, s)
        F(re.search(rf"\[{db}\] enabled false: 200 Ravi enabled=false rows 1", t) is not None and re.search(rf"\[{db}\] Ravi GET /api/v1/customers/Ravi -> 401 · the events: AuthenticationSuccessEvent\(Asha\) · AuthenticationFailureDisabledEvent\(DisabledException\) · AuthenticationSuccessEvent\(Asha\)$", t, re.M) is not None,
          f"[{db}] enabled false -> 401, DisabledException", f, s)
        F(r[-5:] == END_ROWS, f"[{db}] the rows at the end (Ravi disabled, Asha cost 10)", f, s)
        if db == "PostgreSQL":
            F(re.search(r"c10u08-pg: PostgreSQL 18\.6 · image present, --pull never, by digest", t) is not None, "PostgreSQL 18.6 by digest, --pull never", f, s)
            F(re.search(r"Schema \"public\" is up to date\. No migration necessary\. · migrations applied by this start 0", t) is not None, "the second start: Flyway up to date, 0 applied", f, s)
            F("Asha with the second start's file GET /revenue -> 401 · Asha's stored hash unchanged by the start and the attempt (compared by md5 in the shell, never printed): yes" in t,
              "the second start: the new file is not read (401), the hash unchanged", f, s)
            F(re.search(r"users\.ddl \(spring-security-core-7\.1\.3\.jar, \d+ lines\) on PostgreSQL 18\.6: ERROR:  type \"varchar_ignorecase\" does not exist", t) is not None, "users.ddl on PostgreSQL: varchar_ignorecase does not exist", f, s)
            F(re.search(r"containers c10u08-\* left 0 · volumes (\d+) -> \1 · images (\d+) -> \2", t) is not None, "c10u08-pg removed, volumes and images unchanged", f, s)
            F("the beats, H2 and PostgreSQL (every [db] line but the start lines, the columns and the history lines): EQUAL" in t, "H2 = PostgreSQL, beat for beat", f, s)
            F("the columns, H2 and PostgreSQL: EQUAL · the history: EQUAL" in t, "the columns and the history equal on both", f, s)
    return c
CHECKS["h2"] = c_db("H2"); CHECKS["pg"] = c_db("PostgreSQL")

def c_surfaces(t, f, s):
    sv = re.findall(r"^the seven as Asha on (\w+): md5 ([0-9a-f]{32}) · requests 7 · access lines carrying the \.curlrc's agent 7 · stopped by its POST /shutdown: yes", t, re.M)
    F(len(sv) == 2 and sv[0][1] == sv[1][1] == "466c20ed7e0d5439cb052f32ce09de1b", f"the seven as Asha 466c20ed… on both, 7 agent lines, stopped (read {sv})", f, s)
    F(re.search(r"^the old surface: before ([0-9a-f]{32}) \(13 requests\) · after \1 \(13 requests\) · lines different 0", t, re.M) is not None, "the old surface: 0 moved (13 requests)", f, s)
    F("the pages: lines different 0" in t, "the pages: 0 moved", f, s)
    F(re.search(r"before 21476 ([0-9a-f]{32}) · after start A 21470 \1 · start B 21472 \1 · A and B EQUAL · before and A EQUAL", t) is not None, "the API surface: 0 moved, two ports and two starts equal", f, s)
CHECKS["surfaces"] = c_surfaces

def c_exercise(t, f, s):
    F("(16 words)" in t, "the exercise line: 16 words", f, s)
    for sh in ("bash", "zsh -f"):
        b = {v: p.split("\n-- ")[0] for p in t.split(f"-- {sh} exercise/check.sh <after> 21478 <run> ")[1:] for v in [p.split("\n")[0].strip()]}
        F(set(b) == {"exercise", "solution", "refused"}, f"{sh}: three variants", f, s)
        if set(b) != {"exercise", "solution", "refused"}: continue
        F("stored-password lines 0" in b["exercise"] and "Asha GET /revenue -> 401" in b["exercise"] and "FAIL: Asha GET /revenue -> 401" in b["exercise"] and "exit 1" in b["exercise"], f"{sh}: broken FAILs, Asha 401", f, s)
        F("stored-password lines 0" in b["solution"] and "Asha GET /revenue -> 200 · Ravi GET /revenue -> 403" in b["solution"] and "PASS:" in b["solution"] and "exit 0" in b["solution"], f"{sh}: the solution PASSes, Asha 200, Ravi 403", f, s)
        F("stored-password lines 1" in b["refused"] and "FAIL: a stored password in the migration folder (1 line(s) in V8__app_user.sql)" in b["refused"] and "javac" not in b["refused"] and "exit 1" in b["refused"],
          f"{sh}: refused by name (a hash in V8), nothing started", f, s)
CHECKS["exercise"] = c_exercise

def c_plants(t, f, s):
    F(re.search(r"chk08 plants: \d+ refused · 0 passed", t) is not None, "every chk08 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 5 and "near miss (unit 08's row shapes, a lower-case md5): passed" in t
      and "mask control: a run-shaped hash masked to its shape (<53>): yes" in t, "the gate's 5 plants refused, the near miss passed, the mask control held", f, s)
CHECKS["plants"] = c_plants

HASH = re.compile(r'@[0-9a-f]{4,8}\b')
BCX = re.compile(r'(\$2[aby]\$[0-9]{2}\$)[./A-Za-z0-9]{53}')   # a test JVM's hash in a failure message -> its shape, never the value
PLANTS = [
    ("tests", r"^(   tiffinbox-web: tests )104( · failures 0 · errors 0)$", r"\g<1>103\2"),
    ("tests", r"(of c10-tiffinbox: )0( line\(s\) hold a stored-password value)", r"\g<1>1\2"),
    ("tests", r"^(     UsersTableTest\.theNameIsComparedAsStored: )RED$", r"\g<1>ok"),
    ("tests", r"^(   tiffinbox-web: tests 104 · failures )16( · errors 0)$", r"\g<1>33\2"),
    ("tests", r"(JDBC IT flyway_schema_history: rows )8", r"\g<1>7"),
    ("h2", r"^(   \[H2\] row: Asha OWNER enabled=true customer=- \{bcrypt\}\$2a\$)04", r"\g<1>10"),
    ("h2", r"(\[H2\] rows named 'asha' )0", r"\g<1>1"),
    ("h2", r'("appUserStatements":)3', r"\g<1>6"),
    ("h2", r"(\[H2\] Meera GET /revenue -> )401", r"\g<1>200"),
    ("pg", r"(Ravi GET /revenue -> )403", r"\g<1>200"),
    ("pg", r"(Asha with the second start's file GET /revenue -> )401", r"\g<1>200"),
    ("pg", r"(beat for beat|lines\)): EQUAL", r"\1: DIFFERENT"),
    ("pg", r"AuthenticationFailureDisabledEvent", "AuthenticationFailureBadCredentialsEvent"),
    ("surfaces", r"A and B EQUAL", "A and B DIFFERENT"),
    ("surfaces", r"(the old surface: before [0-9a-f]{32} \(13 requests\) · after )[0-9a-f]", r"\g<1>x"),
    ("exercise", r"FAIL: a stored password in the migration folder", "PASS: a stored password in the migration folder"),
    ("exercise", r"(Asha GET /revenue -> )200( · Ravi)", r"\g<1>401\2"),
]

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
        T = Fa = E = 0; redl = []
        for x in sorted(xs):
            r = ET.parse(x).getroot(); n, fa, e = int(r.get("tests")), int(r.get("failures")), int(r.get("errors")); T += n; Fa += fa; E += e
            if fa + e:
                msg = ""
                for tc in r.iter("testcase"):
                    for k in ("failure", "error"):
                        el = tc.find(k)
                        if el is not None and not msg: msg = HASH.sub("@<hash>", BCX.sub(r"\1<53>", el.get("message") or el.get("type") or ""))[:110].replace("\n", " ")
                redl.append(f"     red class {r.get('name').split('.')[-1]}: {fa + e} of {n} · first: {re.sub(r'[0-9]{4,5}', '<n>', HASH.sub('@<hash>', msg))}")
        print(f"   {mod}: tests {T} · failures {Fa} · errors {E}")
        for l in redl: print(l)

def tests_of(tree, cls):
    xs = glob.glob(os.path.join(tree, "tiffinbox-web", "target", "surefire-reports", f"TEST-*.{cls}.xml"))
    if not xs: print(f"     {cls}: no report"); return
    for name, bad in sorted((tc.get("name"), tc.find("failure") is not None or tc.find("error") is not None) for tc in ET.parse(xs[0]).getroot().iter("testcase")):
        print(f"     {cls}.{name}: {'RED' if bad else 'ok'}")

def selftest(d):
    ok = bad = 0
    for name, rx, rep in PLANTS:
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk08 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk08 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk08 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - {n for n, _, _ in PLANTS} - {"plants"})
    if missing: bad += 1; print(f"  chk08: checks without a plant: {missing}")
    print(f"  chk08 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK08_DEV"): print(f"  chk08 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk08 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk08 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "tests-of": tests_of(a[1], a[2])
