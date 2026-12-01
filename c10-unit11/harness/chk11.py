#!/usr/bin/env python3
"""c10-unit11/harness/chk11.py — the course's harness, never TiffinBox's. The checker of unit 11's captures (chk09.py's form).
  chk11.py check NAME FILE      the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk11.py selftest DIR         every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk11.py surefire TREE        per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk11.py tests-of TREE CLASS  one class's tests by name, each ok / RED
  chk11.py shape FILE           a one-time code in a 600 file by SHAPE only (length, UUID shape) - never the value
  chk11.py fields HTML          the forms of a page: method, action, input names and types; hosts other than 127.0.0.1 it names"""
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
def ott(secs, name): return dict(re.findall(r"^     OneTimeCodeTest\.(\w+): (ok|RED)", secs.get(name, ""), re.M))
def warn(secs, name):
    m = re.search(r"the WARN line .* in the build log: (\d+) time", secs.get(name, "")); return int(m.group(1)) if m else None
OK3 = {"aDisabledUsersCodeIsRefused": "ok", "aNameFromTheRequestNeverBecomesAFileOrADelivery": "ok", "ravisCodeSignsHimInOnce": "ok"}
BEAN_RED = int(os.environ.get("CHK11_BEAN_RED", "35"))   # the @Bean plant's red count AS MEASURED on this tree (README, `bean`)

def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (105, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 105 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (108, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 108 / 0, client 6 / 0", f, s)
    F(ott(secs, "after") == OK3, "after/: OneTimeCodeTest 3 ok", f, s)
    F(red(secs, "P1") == 1 and ott(secs, "P1") == dict(OK3, aDisabledUsersCodeIsRefused="RED"), f"P1 (no status check): 1 red, aDisabledUsersCodeIsRefused (read {red(secs, 'P1')})", f, s)
    F(red(secs, "P2") == BEAN_RED and ott(secs, "P2") == OK3 and (warn(secs, "P2") or 0) >= 1 and warn(secs, "after") == 0,
      f"P2 (the provider as a @Bean): {BEAN_RED} red, OneTimeCodeTest still 3 ok (Gita refused), the WARN line present (after/: absent) (read {red(secs, 'P2')} red, WARN {warn(secs, 'P2')})", f, s)
    F(red(secs, "P3") is not None and red(secs, "P3") >= 1 and ott(secs, "P3").get("aNameFromTheRequestNeverBecomesAFileOrADelivery") == "RED"
      and re.search(r"P3 left files named from the request: blue-traversal-plant\* [1-9]", t) is not None, f"P3 (the probe's file handler): red, the traversal test RED, files written (read {red(secs, 'P3')})", f, s)
    F(red(secs, "P4") == 1 and ott(secs, "P4") == dict(OK3, aDisabledUsersCodeIsRefused="RED"), f"P4 (Spring Security's own provider): 1 red, aDisabledUsersCodeIsRefused (read {red(secs, 'P4')})", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) == 6, "the OpenAPI drift guard green on all six trees", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(all(re.search(rf"^   Tests run: {n}, Failures: 0, Errors: 0", t, re.M) for n in (108, 14, 6)), "verify: 108 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 172 · lines different 0", t) is not None, "BOOT-INF/lib 172 = 172", f, s)
    F("the shipped jar's classes named Receipt*, U11Ctx or c10u11: 0" in t, "the receipt-only route is not in the jar", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit09/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit09/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F("without the README: 3 files +177 / -2" in t and "new tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxCodes.java +74 / -0" in t
      and "new tiffinbox-web/src/test/java/com/tiffinbox/web/OneTimeCodeTest.java +94 / -0" in t, "the anchor change: 3 files +177 / -2 (TiffinBoxCodes, OneTimeCodeTest new)", f, s)
    F(": 0 line(s) disable or ignore CSRF" in t, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F("of after: 0 @Bean method(s) return an AuthenticationProvider" in t and "of P2: 1 @Bean method(s) return an AuthenticationProvider" in t and "2 planted @Bean provider methods caught" in t,
      "S10.39: 0 provider beans in after/'s src/main, 1 in P2 (planted lines caught)", f, s)
    F("inside oneTimeTokenLogin(...) 1 line · TiffinBoxCodes.java: status.check(user) 1 line · new AccountStatusUserDetailsChecker() 1" in t, "the provider through the DSL, its status check present", f, s)
    F("of after: 0 line(s) hold a password hash" in t and re.search(r"control: hashgrep over \d+ files of c10-unit07: [1-9]", t) is not None, "no hash committed (hashgrep 0; control c10-unit07 caught)", f, s)
    F("migrations in after/: 8 (last V8) · = before/: yes · rows named Gita in any migration: 0" in t, "no migration added (V8 last); no Gita row committed", f, s)
    F(re.search(r"UUID-shaped strings in after/'s sources: \d+ line\(s\) \(each the all-zero id: (none|00000000-0000-0000-0000-000000000000)\)", t) is not None, "no code committed: the only UUID in the sources is the all-zero id", f, s)
    F("broken = P1's TiffinBoxCodes.java yes + after/'s TiffinBoxSecurity.java yes · solution = after/'s two files yes · refused = P2's two files yes" in t, "the exercise's files are the trees' files", f, s)
    F("the committed OpenAPI document: md5 before = after: yes" in t, "the OpenAPI document unchanged", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes" in t, ".m2-demo and .harness git-ignored", f, s)
CHECKS["tests"] = c_tests

def sec(t, head):
    m = re.search(rf"^== {re.escape(head)}.*\n((?:(?!^== ).*\n?)*)", t, re.M); return m.group(1) if m else ""
SHAPE = "36 characters, UUID shape: True"
def c_route(t, f, s):
    a1 = sec(t, "absent (a1)"); F("anonymous GET /receipt/outbox/Ravi -> 401 · as Asha (Basic) -> 404" in a1 and "GET /actuator/mappings as Asha -> 200 · rows naming /receipt: 0 · control, rows naming /revenue: 1" in a1,
      "(a) the jar alone: 401 anonymous, 404 for the OWNER, no /receipt row in /actuator/mappings (control: /revenue's row read)", f, s)
    a2 = sec(t, "absent (a2)"); F("as Asha GET /receipt/outbox/Ravi -> 404 · GET /actuator/mappings as Asha -> 200 · rows naming /receipt: 0 · control, rows naming /revenue: 1" in a2,
      "(a) the harness on the class path without the profile: 404, no /receipt row", f, s)
    b = sec(t, "owner only (b)"); F("rows naming /receipt: 2" in b and "Ravi (Basic, a CUSTOMER) GET /receipt/outbox/Ravi -> 403 · bytes he got 15 · the outbox still holds 1" in b,
      "(b) under the profile: the two routes mapped; Ravi 403 (the code stays in the outbox)", f, s)
    F("anonymous GET /receipt/outbox/Ravi -> 401" in b and f"Asha (Basic, the OWNER) GET /receipt/outbox/Ravi -> 200 · into a 600 file (mode 600) · the code: {SHAPE} · the outbox now holds 0" in b,
      "(c) the OWNER reads it into a 600 file; the capture shows its SHAPE only", f, s)
    F('"name":"Ravi","authorities":"[CUSTOMER,FACTOR_OTT]","token":"OneTimeTokenAuthentication"' in b and "Location: http://127.0.0.1:<port>/ " in b + " ", "(c) the code travels by the file and signs Ravi in", f, s)
    p = sec(t, "PLANT"); F(f"Ravi (Basic, a CUSTOMER) GET /receipt/outbox/Ravi -> 200 · what he got: {SHAPE} - THE PLANT IS RED" in p, "(b) the plant: the RULE line removed -> Ravi reads a code", f, s)
    F(re.search(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", t) is None, "no UUID value in the capture", f, s)
CHECKS["route"] = c_route

WHO_RAVI = '{"name":"Ravi","authorities":"[CUSTOMER,FACTOR_OTT]","token":"OneTimeTokenAuthentication","rememberMe":false,"fullyAuthenticated":true}'
WHO_GITA = '{"name":"Gita","authorities":"[CUSTOMER,FACTOR_OTT]","token":"OneTimeTokenAuthentication","rememberMe":false,"fullyAuthenticated":true}'
def c_flow(t, f, s):
    st = sec(t, "store:"); F("Asha:TRUE:OWNER:hash,Gita:FALSE:CUSTOMER:no-hash,Meera:TRUE:CUSTOMER:no-hash,Priya:TRUE:CUSTOMER:no-hash,Ravi:TRUE:CUSTOMER:hash,Sunil:TRUE:CUSTOMER:no-hash" in st and "(Update count: 1, <ms> ms)" in st and "started 1 · the generated-password line 0" in st and "stopped by SIGTERM (exit 143)" in st,
      "Gita added through H2's shell: enabled FALSE, no hash; after/ started under the profile", f, s)
    F("Gita (Basic, her own generated password) GET /probe/whoami -> 401 · the events: AuthenticationFailureDisabledEvent(UsernamePasswordAuthenticationToken, DisabledException, Gita)" in st,
      "Gita is disabled: Basic 401, DisabledException", f, s)
    c = sec(t, "contract:"); F("implements org.springframework.security.authentication.AuthenticationProvider" in c and "public org.springframework.security.core.Authentication authenticate(org.springframework.security.core.Authentication)" in c
      and "public boolean supports(java.lang.Class<?>)" in c, "contract: the provider implements AuthenticationProvider - authenticate, supports", f, s)
    F(re.search(r"isAssignableFrom: 2 reference\(s\) · authenticate\(\.\.\.\) calls consume 1 · loadUserByUsername 1 · AccountStatusUserDetailsChecker\.check 1", c) is not None,
      "contract: supports asks OneTimeTokenAuthenticationToken; authenticate consumes, loads, checks status", f, s)
    o = sec(t, "outbox:"); F("POST /ott/generate username=Ravi -> 302 http://127.0.0.1:<port>/login/ott · the outbox 0 -> 1 · Asha takes it back out: 200 (" + SHAPE + ") · the outbox 0" in o,
      "outbox: a known name -> 302 /login/ott, one code delivered", f, s)
    F(len(re.findall(r"-> 302 http://127\.0\.0\.1:<port>/login/ott · the same Location as Ravi's: yes · the outbox holds 0", o)) == 4, "outbox: 4 unknown / traversal names -> the same 302, nothing delivered", f, s)
    F("written during the beat: under the run folder (.harness/run) 0 · under c10-unit11/ 0 · files named blue-traversal-plant* anywhere under c10-unit11/: 0" in o, "outbox: 0 files written (run folder and the unit folder counted before / after)", f, s)
    F("control: one file written under the run folder IS counted: 1" in o, "outbox: the control file IS counted (+1)", f, s)
    g = sec(t, "signin:"); F("Asha takes Ravi's code: 200 · the code: " + SHAPE in g and "form POST /login/ott fields token:text, _csrf:hidden" in g
      and "POST /login/ott (the code from its 600 file) -> status 302" in g and "Location: http://127.0.0.1:<port>/\n" in g and WHO_RAVI + " (status 200)" in g,
      "signin: the submit page (token, _csrf); 302 /; OneTimeTokenAuthentication, [CUSTOMER,FACTOR_OTT]", f, s)
    F("the events: AuthenticationSuccessEvent(OneTimeTokenAuthentication, Ravi) · SessionFixationProtectionEvent(OneTimeTokenAuthentication, Ravi) · InteractiveAuthenticationSuccessEvent(OneTimeTokenAuthentication, Ravi)" in g, "signin: the success event names OneTimeTokenAuthentication", f, s)
    n = sec(t, "once:"); F("Location: http://127.0.0.1:<port>/login?error" in n and "(status 401)" in n and "the events: AuthenticationFailureProviderNotFoundEvent(OneTimeTokenAuthenticationToken, ProviderNotFoundException, )" in n, "once: the same code -> /login?error, not signed in", f, s)
    u = sec(t, "status:"); F("POST /ott/generate username=Gita -> 302 http://127.0.0.1:<port>/login/ott · the outbox holds 1" in u and "Asha takes Gita's code: 200 · the code: " + SHAPE in u
      and "Location: http://127.0.0.1:<port>/login?error" in u and "(status 401)" in u and "the events: AuthenticationFailureDisabledEvent(OneTimeTokenAuthenticationToken, DisabledException, )" in u, "status: TiffinBox's provider refuses Gita (/login?error, DisabledException)", f, s)
    F("Asha:TRUE:hash,Gita:FALSE:hash,Ravi:TRUE:hash" in u, "status: Gita has a stored hash (her first, from her file) - refused by status, not by password", f, s)
    p = sec(t, "spring:"); F("Gita (Basic, her password) GET /probe/whoami -> 401" in p and "Asha takes Gita's code: 200 · the code: " + SHAPE in p and "POST /login/ott (Gita's code) -> status 302" in p
      and "Location: http://127.0.0.1:<port>/\n" in p and WHO_GITA + " (status 200)" in p, "spring: the pin's provider signs the disabled Gita in (302 /, OneTimeTokenAuthentication) while Basic refuses her", f, s)
    F("methods named setUserDetailsChecker 0 · references to UserDetailsChecker 0" in p and "fields static final java.lang.String AUTHORITY, org.springframework.security.authentication.ott.OneTimeTokenService oneTimeTokenService, org.springframework.security.core.userdetails.UserDetailsService userDetailsService ·" in p,
      "spring: javap - the 7.1.3 provider holds a token service and a user store, no status checker, no setter", f, s)
    F("its text: 'Spring Security 7.1.3' 1 · 'account status' 0 · 'UserDetailsChecker' 0 · 'For the latest stable version, please use Spring Security 7.2.0' 1 · 'oneTimeTokenLogin()' 3" in p and "md5 5b0787c6b69605d7a0ebd02b52e13c46" in p,
      "spring: the filed 7.1.3 doc names no account-status check (and points to 7.2.0)", f, s)
    F(re.search(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", t) is None, "no UUID value in the capture", f, s)
CHECKS["flow"] = c_flow

LOGIN_MOVED = int(os.environ.get("CHK11_LOGIN_MOVED", "22"))
def c_surfaces(t, f, s):
    sv = re.findall(r"^the seven as Asha on (\w+): md5 ([0-9a-f]{32}) · requests 7 · access lines carrying the \.curlrc's agent 7 · stopped by its POST /shutdown: yes", t, re.M)
    F(len(sv) == 2 and sv[0][1] == sv[1][1] == "466c20ed7e0d5439cb052f32ce09de1b", f"the seven as Asha 466c20ed… on both (read {sv})", f, s)
    F(re.search(r"^the old surface: before ([0-9a-f]{32}) \(13 requests\) · after \1 \(13 requests\) · lines different 0", t, re.M) is not None, "the old surface: 0 moved (13 requests)", f, s)
    F("the pages: lines different 0" in t, "the pages: 0 moved", f, s)
    F(re.search(r"before 21506 ([0-9a-f]{32}) · after start A 21500 \1 · start B 21502 \1 · A and B EQUAL · before and A EQUAL", t) is not None, "the API surface: 0 moved, two ports equal", f, s)
    m = re.search(r"the sign-in page \(anonymous GET /login, the CSRF fields masked\): before 200 (\d+) · after 200 (\d+) · lines different (\d+) \(added (\d+), removed (\d+)\)", t)
    F(m is not None and int(m.group(3)) == LOGIN_MOVED and m.group(5) == "0" and "   >       <form id=\"ott-form\" class=\"login-form\" method=\"post\" action=\"/ott/generate\">" in t, f"the sign-in page moved by exactly {LOGIN_MOVED} added lines (the one-time-token form), 0 removed (read {m.groups() if m else None})", f, s)
    F("[after] form POST /ott/generate fields username:text, _csrf:hidden" in t and "/ott/generate" not in t.split("the sign-in page's forms: after")[0].split("the sign-in page's forms: before")[-1],
      "the sign-in page gains Spring Security's one-time-token form (POST /ott/generate: username, _csrf); before/ has none", f, s)
CHECKS["surfaces"] = c_surfaces

def c_exercise(t, f, s):
    F("(14 words)" in t, "the exercise line: 14 words", f, s)
    for sh in ("bash", "zsh -f"):
        b = {v: p.split("\n-- ")[0] for p in t.split(f"-- {sh} exercise/check.sh <after> 21508 <run> ")[1:] for v in [p.split("\n")[0].strip()]}
        F(set(b) == {"exercise", "solution", "refused"}, f"{sh}: three variants", f, s)
        if set(b) != {"exercise", "solution", "refused"}: continue
        F("Asha's password sign-in (the form) -> 302 http://127.0.0.1:<port>/ ·" in b["exercise"] and "Gita's code submitted -> 302 http://127.0.0.1:<port>/ ·" in b["exercise"]
          and "FAIL: the disabled user Gita signed in" in b["exercise"] and "exit 1" in b["exercise"], f"{sh}: broken FAILs - Gita signed in", f, s)
        F("Asha's password sign-in (the form) -> 302 http://127.0.0.1:<port>/ ·" in b["solution"] and "Gita's code submitted -> 302 http://127.0.0.1:<port>/login?error" in b["solution"]
          and "PASS:" in b["solution"] and "exit 0" in b["solution"], f"{sh}: the solution PASSes - Gita refused, Asha signs in", f, s)
        F("Asha's password sign-in (the form) -> 302 http://127.0.0.1:<port>/login?error" in b["refused"] and "FAIL: password sign-in no longer works" in b["refused"] and "exit 1" in b["refused"],
          f"{sh}: refused by name - password sign-in broken by the @Bean", f, s)
CHECKS["exercise"] = c_exercise

def c_plants(t, f, s):
    F(re.search(r"chk11 plants: \d+ refused · 0 passed", t) is not None, "every chk11 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 8 and "near miss (unit 11's masked shapes, the all-zero UUID, a lower-case md5): passed" in t
      and "mask control: a real code -> <code>, the all-zero UUID kept: yes" in t, "the gate's 8 plants refused, the near miss passed, the mask control held", f, s)
CHECKS["plants"] = c_plants

HASH = re.compile(r'@[0-9a-f]{4,8}\b')
BCX = re.compile(r'(\$2[aby]\$[0-9]{2}\$)[./A-Za-z0-9]{53}')
PLANTS = [
    ("tests", r"^(   tiffinbox-web: tests )108( · failures 0 · errors 0)$", r"\g<1>107\2"),
    ("tests", r"^(     OneTimeCodeTest\.aDisabledUsersCodeIsRefused: )RED$", r"\g<1>ok"),
    ("tests", r"(of after: )0( @Bean method)", r"\g<1>1\2"),
    ("tests", r"(BOOT-INF/lib: before 172 · after )172", r"\g<1>173"),
    ("route", r"(Ravi \(Basic, a CUSTOMER\) GET /receipt/outbox/Ravi -> )403", r"\g<1>200"),
    ("route", r"(rows naming /receipt: )0", r"\g<1>2"),
    ("route", r"(THE PLANT IS RED|what he got: 36 characters)", "what he got: 0 characters"),
    ("flow", r"(Gita's code\) -> status 302 · (?:[^\n]* · )?Location: http://127\.0\.0\.1:<port>/)login\?error", r"\1"),
    ("flow", r"the same Location as Ravi's: yes · the outbox holds 0", "the same Location as Ravi's: yes · the outbox holds 1"),
    ("flow", r"(under c10-unit11/ )0", r"\g<1>1"),
    ("flow", r"methods named setUserDetailsChecker 0", "methods named setUserDetailsChecker 1"),
    ("surfaces", r"A and B EQUAL", "A and B DIFFERENT"),
    ("surfaces", r"lines different 22 \(added 22", "lines different 21 (added 21"),
    ("exercise", r"FAIL: the disabled user Gita signed in", "PASS: the disabled user Gita signed in"),
    ("exercise", r"FAIL: password sign-in no longer works", "PASS: password sign-in no longer works"),
]

def shape(path):
    c = open(path).read()
    print(f"{len(c)} characters, UUID shape: {bool(re.fullmatch(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', c))}")

def fields(path):
    t = open(path, encoding="utf-8", errors="replace").read()
    at = lambda s, k: (re.search(r"\b" + k + r"""=["']([^"']*)["']""", s) or [None, None])[1]
    for fm in re.finditer(r"<form\b([^>]*)>(.*?)</form>", t, re.S):
        ins = [(at(i, "name") or "?") + ":" + (at(i, "type") or "text") for i in re.findall(r"<input\b[^>]*>", fm.group(2))]
        print("form", (at(fm.group(1), "method") or "GET").upper(), at(fm.group(1), "action") or "?", "fields", ", ".join(ins))
    print("another host named by the page:", len([u for u in re.findall(r"""(?:src|href)=["'](https?://[^"']+)""", t) if not u.startswith(("http://127.0.0.1", "http://localhost"))]))

def docread(path):
    import html
    t = open(path, encoding="utf-8", errors="replace").read()
    t = re.sub(r"<script.*?</script>|<style.*?</style>", " ", t, flags=re.S); t = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", t)))
    n = lambda s: len(re.findall(re.escape(s), t, re.I))
    print(f"'Spring Security 7.1.3' {n('Spring Security 7.1.3')} · 'account status' {n('account status')} · 'UserDetailsChecker' {n('UserDetailsChecker')} · "
          f"'For the latest stable version, please use Spring Security 7.2.0' {n('For the latest stable version, please use Spring Security 7.2.0')} · 'oneTimeTokenLogin()' {n('oneTimeTokenLogin()')}")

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
        if not os.path.exists(p): print(f"  chk11 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk11 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk11 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - {n for n, _, _ in PLANTS} - {"plants"})
    if missing: bad += 1; print(f"  chk11: checks without a plant: {missing}")
    print(f"  chk11 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK11_DEV"): print(f"  chk11 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk11 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk11 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "tests-of": tests_of(a[1], a[2])
    elif a[0] == "shape": shape(a[1])
    elif a[0] == "fields": fields(a[1])
    elif a[0] == "docread": docread(a[1])
