#!/usr/bin/env python3
"""c10-unit12/harness/chk12.py — the course's harness, never TiffinBox's. The checker of unit 12's captures (chk11.py's form).
  chk12.py check NAME FILE      the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk12.py selftest DIR         every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk12.py surefire TREE        per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk12.py tests-of TREE CLASS  one class's tests by name, each ok / RED
  chk12.py firstfail TREE       each failed web test's class.name and its first message line (masked: hashes, ports, session ids)
  chk12.py shape FILE           a one-time code (unit 11's) in a 600 file by SHAPE only (length, UUID shape) - never the value
  chk12.py fields HTML          the forms of a page: method, action, input names and types; hosts other than 127.0.0.1 it names
  chk12.py netlog FILE          Chrome's NetLog: URL requests and TCP connects on / off 127.0.0.1 (unit 09's reader)"""
import glob, os, re, sys
import xml.etree.ElementTree as ET

def F(cond, fact, fails, seen):
    seen.append(("ok  " if cond else "FAIL") + " " + fact)
    if not cond: fails.append(fact)

CHECKS = {}
PLANTS = []
def secs_of(t): return dict(re.findall(r"^-- (\w+) \(mvn[^\n]*\n((?:(?!^-- ).*\n?)*)", t, re.M))
def tot(secs, name, mod):
    m = re.search(rf"^   {mod}: tests (\d+) · failures (\d+) · errors (\d+)", secs.get(name, ""), re.M)
    return tuple(map(int, m.groups())) if m else None
def red(secs, name): return sum(tot(secs, name, "tiffinbox-web")[1:]) if tot(secs, name, "tiffinbox-web") else None
def mfa(secs, name): return dict(re.findall(r"^     MfaTest\.(\w+): (ok|RED)", secs.get(name, ""), re.M))
def failed(secs, name): return re.findall(r"^     (?:failure|error) (\w+\.\w+):", secs.get(name, ""), re.M)
OK9 = {k: "ok" for k in ("aCodeTwoStepsOldIsRefused", "aWrongCodeIsRefused", "basicAndRaviStayOutOfTheActuator", "fiveWrongCodesLockTheCodeStepForThatUser",
       "oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce", "theCodeAndTheCookieKeepTheirPagesButNotTheActuator", "theCodeCheckIsTheRfcs",
       "theCodeFinishesTheSignInOnce", "thePasswordAloneIsSentToTheCodePage")}
# each plant: its red count AS MEASURED on this tree (ev12, 2026-12-02) and the MfaTest tests it turns red (the brief's counts, re-measured)
EXPECT = {
  "fA": (5, {"aWrongCodeIsRefused", "basicAndRaviStayOutOfTheActuator", "theCodeAndTheCookieKeepTheirPagesButNotTheActuator", "theCodeFinishesTheSignInOnce", "thePasswordAloneIsSentToTheCodePage"}),
  "fB": (4, {"aWrongCodeIsRefused", "basicAndRaviStayOutOfTheActuator", "theCodeFinishesTheSignInOnce", "thePasswordAloneIsSentToTheCodePage"}),
  "fC": (1, {"theCodeFinishesTheSignInOnce"}),
  "fD": (2, {"oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce", "theCodeFinishesTheSignInOnce"}),
  "fV": (1, {"theCodeCheckIsTheRfcs"}),
  "pS": (1, {"theCodeFinishesTheSignInOnce"}),
  "fR": (1, {"theCodeFinishesTheSignInOnce"}),
  "fT": (1, {"fiveWrongCodesLockTheCodeStepForThatUser"}),
  "fW": (1, {"aCodeTwoStepsOldIsRefused"}),
  "fX": (1, {"oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce"}),
  "fH": (1, {"thePasswordAloneIsSentToTheCodePage"}),
}
FG_RED = int(os.environ.get("CHK12_FG_RED", "40"))
def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (108, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 108 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (117, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 117 / 0, client 6 / 0", f, s)
    F(mfa(secs, "after") == OK9, "after/: MfaTest 9 ok", f, s)
    for p, (n, reds) in EXPECT.items():
        got = mfa(secs, p); rd = {k for k, v in got.items() if v == "RED"}
        F(red(secs, p) == n and rd == reds and len(got) == 9 and all(x.startswith("MfaTest.") for x in failed(secs, p)),
          f"{p}: {n} red, all in MfaTest: {', '.join(sorted(reds))} (read {red(secs, p)} red, {sorted(rd)})", f, s)
    g = secs.get("fG", ""); ncls = len(re.findall(r"^     red class ", g, re.M))
    F(red(secs, "fG") == FG_RED and ncls == 9 and "red class MfaTest: 5 of 9" in g, f"fG (the global annotation): {FG_RED} red in 9 classes, MfaTest 5 of them (read {red(secs, 'fG')} in {ncls})", f, s)
    F(red(secs, "fGx") is not None and red(secs, "fGx") >= 1, f"fGx (the exercise's global answer) red (read {red(secs, 'fGx')})", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) == 15, "the OpenAPI drift guard green on all fifteen trees", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(all(re.search(rf"^   Tests run: {n}, Failures: 0, Errors: 0", t, re.M) for n in (117, 14, 6)), "verify: 117 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 172 · lines different 0 · BouncyCastle jars \(bcprov / bcpkix / bcpg / bcutil\) in after/: 0", t) is not None, "BOOT-INF/lib 172 = 172, 0 BouncyCastle", f, s)
    F("the shipped jar's classes named Receipt*, U12Ctx or c10u12: 0" in t, "the harness routes are not in the jar", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit11/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit11/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F("3 new, 3 changed, 0 removed · +561 (52 blank) / -4 lines in 6 files" in t and "new scripts/TotpCode.java +70" in t and "new tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxTotp.java +188" in t,
      "the anchor change: 6 files +561 (52 blank) / -4 (TotpCode.java, TiffinBoxTotp, MfaTest new)", f, s)
    F(": 0 line(s) disable or ignore CSRF" in t, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F("of after: 0 line(s) hold a password hash" in t and "of after: 0 line(s) hold a base32 secret or an otpauth URI with a value" in t and "a planted base32 secret and an otpauth URI with a value caught" in t,
      "no hash, no TOTP secret, no otpauth URI committed (greps self-tested)", f, s)
    F("migrations in after/: 8 (last V8) · = before/: yes · pom.xml files = before/: yes" in t, "no migration, no dependency added", f, s)
    F("scripts/TotpCode.java prints an otpauth URI: 0 line(s) name it · prints the secret: 0 line(s)" in t, "the learner's program prints no URI and no secret", f, s)
    F("expected guesses without a limit = 1000000 / 2 = 500000" in t and "MAX_WRONG_CODES 5" in t and "STEPS_BACK 1" in t, "the limit's arithmetic derived from the constants: 500000", f, s)
    F("rounds 200 · threads 8 · the limit test's literal: 1 line(s) · RFC 4226 values 10 · RFC 6238 SHA1 times 6 · RFC 4648 base32 vector 1" in t, "MfaTest: 8 threads × 200 rounds, the literal 5, 10 + 6 RFC vectors", f, s)
    F("broken = fA's TiffinBoxSecurity.java yes · solution = after/'s yes · refused no-entry-point = fB's yes · refused global = fGx's yes" in t, "the exercise's files are the trees' files", f, s)
    F("the committed OpenAPI document: md5 before = after: yes" in t, "the OpenAPI document unchanged", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes · the anchor's secrets/ git-ignored: yes" in t, ".m2-demo, .harness and the anchor's secrets/ git-ignored", f, s)
CHECKS["tests"] = c_tests
PLANTS += [("tests", r"^(   tiffinbox-web: tests )117( · failures 0 · errors 0)$", r"\g<1>116\2"),
           ("tests", r"(^-- fT \(mvn(?:(?!^-- ).*\n)*?     MfaTest\.fiveWrongCodesLockTheCodeStepForThatUser: )RED$", r"\g<1>ok"),
           ("tests", r"(BouncyCastle jars \(bcprov / bcpkix / bcpg / bcutil\) in after/: )0", r"\g<1>1"),
           ("tests", r"(= 1000000 / 2 = )500000", r"\g<1>499999")]
def sec(t, head):
    m = re.search(rf"^== {re.escape(head)}.*\n((?:(?!^== ).*\n?)*)", t, re.M); return m.group(1) if m else ""
CODEPAGE = "Location: http://127.0.0.1:<port>/login/totp?factor.type=totp&factor.reason=missing"
SHAPE6 = "<6 digits> (6 characters, all digits: yes, from scripts/TotpCode.java)"
WHO_PW = '{"name":"Asha","authorities":"[FACTOR_PASSWORD,OWNER]","token":"UsernamePasswordAuthenticationToken","rememberMe":false,"fullyAuthenticated":true} (status 200)'
WHO_2F = '{"name":"Asha","authorities":"[FACTOR_PASSWORD,FACTOR_TOTP,OWNER]","token":"UsernamePasswordAuthenticationToken","rememberMe":false,"fullyAuthenticated":true} (status 200)'
def c_flow(t, f, s):
    e = sec(t, "enrol:"); F("enrolled: secrets/tiffinbox/totp/asha (base32, 32 characters, mode 600) - the secret is never printed" in e and "mode 600 · bytes 32 · trailing newline: no · all of A-Z2-7: yes" in e
      and "enrol again (must refuse): exit 1 · the file unchanged: yes" in e and "started 1 · the generated-password line 0" in e, "enrol: TotpCode.java --new -> 600, 32 bytes, no newline, base32; a second --new exit 1", f, s)
    g = sec(t, "factor:"); F("POST /login -> status 302 · Location: http://127.0.0.1:<port>/\n" in g and WHO_PW in g, "factor: the password sign-in carries FACTOR_PASSWORD (and OWNER)", f, s)
    c = sec(t, "scope:"); F("GET /revenue -> status 200" in c and "GET /actuator/prometheus -> status 302 · " + CODEPAGE in c and "GET /actuator/mappings -> status 302 · " + CODEPAGE in c
      and "GET /actuator/health -> status 200" in c, "scope: /revenue 200, the Actuator 302 to the code page, health open", f, s)
    F("POST /shutdown (a WRONG X-Shutdown-Token, the CSRF field) -> status 302 · " + CODEPAGE in c and "still up: yes" in c, "scope: POST /shutdown 302 to the code page, the token never read", f, s)
    F("Ravi GET /actuator/prometheus -> status 403" in c, "scope: Ravi 403", f, s)
    p = sec(t, "page:"); F("-> status 200 · form POST /login/totp fields code:text, _csrf:hidden · another host named by the page: 0" in p and "anonymous GET /login/totp -> 401" in p, "page: code + _csrf, 0 hosts; anonymous 401", f, s)
    a = sec(t, "authenticator:"); F(SHAPE6 in a and "otpauth://<totp-uri>" in a and "POST /login/totp (code, no _csrf) -> status 403" in a, "authenticator: a code by shape; without _csrf 403", f, s)
    w = sec(t, "wrong:"); F("-> status 302 · Location: http://127.0.0.1:<port>/login/totp?error" in w and "the page says: <p>That code was not accepted.</p>" in w, "wrong: /login/totp?error", f, s)
    i = sec(t, "in:"); F("POST /login/totp (the code) -> status 302 · Location: http://127.0.0.1:<port>/actuator/prometheus?continue" in i and "session id before: present · after: present · changed: yes" in i
      and WHO_2F in i and "GET /actuator/prometheus -> status 200 · '# TYPE' lines present: yes" in i and "POST /logout with the CSRF token issued BEFORE the step -> status 403" in i,
      "in: 302 to the saved request, the session id changed, FACTOR_TOTP added, the Actuator 200, the old CSRF token 403", f, s)
    o = sec(t, "once:"); F("POST /login/totp (the used code) -> status 302 · Location: http://127.0.0.1:<port>/login/totp?error" in o and "passed 1 · refused (/login/totp?error) 7 · of 8" in o and "rounds 200" in o,
      "once: the used code refused in a fresh session; eight at once -> exactly one", f, s)
    b = sec(t, "basic:"); F("GET /actuator/prometheus -> status 302 · " + CODEPAGE + " · Set-Cookie JSESSIONID 1" in b and "GET /revenue -> status 200" in b, "basic: Basic -> the code page (a session made), /revenue 200", f, s)
    r = sec(t, "others:"); F("[one-time code] GET /revenue -> status 200" in r and re.search(r"\[one-time code\] GET /actuator/prometheus \(a program\) -> status 401 · WWW-Authenticate: Basic", r) is not None
      and "[one-time code] GET /actuator/prometheus (Accept: text/html) -> status 302 · Location: http://127.0.0.1:<port>/login?factor.type=password&factor.type=totp&factor.reason=missing&factor.reason=missing" in r
      and '"authorities":"[FACTOR_OTT,OWNER]","token":"OneTimeTokenAuthentication"' in r, "others: the one-time code ([FACTOR_OTT,OWNER]) -> /revenue 200, the Actuator 401 (program) / 302 /login naming BOTH missing factors (browser)", f, s)
    F(re.search(r"\[remember-me\] GET /revenue -> status 200 · GET /probe/whoami: \{[^}]*\"rememberMe\":true", r) is not None and re.search(r"\[remember-me\] GET /actuator/prometheus \(a program\) -> status 401 · WWW-Authenticate: Basic", r) is not None
      and "[remember-me] GET /actuator/prometheus (Accept: text/html) -> status 302 · Location: http://127.0.0.1:<port>/login\n" in r and "a new jar holding ONLY the remember-me cookie: remember-me\n" in r
      and '"authorities":"[OWNER]","token":"RememberMeAuthenticationToken","rememberMe":true' in r, "others: the remember-me cookie alone ([OWNER], no factor) -> /revenue 200, the Actuator 401 / 302 /login", f, s)
    l = sec(t, "limit:"); F(all(f"wrong {n} -> status 302 · Location: http://127.0.0.1:<port>/login/totp?error" in l for n in (1, 2, 3, 4)) and "wrong 5 -> status 302 · Location: http://127.0.0.1:<port>/login?locked" in l,
      "limit: four ?error, the fifth /login?locked", f, s)
    F("the same session after the fifth (Accept: text/html) GET /actuator/prometheus -> status 302 · Location: http://127.0.0.1:<port>/login\n" in l and "the right code -> status 302 · Location: http://127.0.0.1:<port>/login?locked" in l
      and "GET /revenue -> status 200" in l and "GET /actuator/prometheus -> status 302 · " + CODEPAGE in l, "limit: the session ended; a new session's right code locked; /revenue 200", f, s)
    F("expected guesses without a limit = 1000000 / 2 = 500000" in l and "stopped by SIGTERM (exit 143)" in l, "limit: 500000 derived from the constants", f, s)
    x = sec(t, "restart:"); F("the code -> status 302 · Location: http://127.0.0.1:<port>/\n" in x or "the code -> status 302 · Location: http://127.0.0.1:<port>/ " in x + " ", "restart: a new JVM forgets the lock - her code accepted", f, s)
    F(re.search(r"(?i)(code|totp)[\"'=: ]+[0-9]{6}(?![0-9])", t) is None and re.search(r"(?<![A-Za-z0-9])[A-Z2-7]{32}(?![A-Za-z0-9])", t) is None and "otpauth://" in t and re.search(r"otpauth://(?!<)", t) is None,
      "no code, no secret, no URI value in the capture", f, s)
CHECKS["flow"] = c_flow
PLANTS += [("flow", r"(after: present · )changed: yes", r"\g<1>changed: no"), ("flow", r"passed 1 · refused \(/login/totp\?error\) 7", "passed 2 · refused (/login/totp?error) 6"),
           ("flow", r"(wrong 5 -> status 302 · Location: http://127\.0\.0\.1:<port>/)login\?locked", r"\1login/totp?error"),
           ("flow", r"(POST /logout with the CSRF token issued BEFORE the step -> status )403", r"\g<1>204"),
           ("flow", r"<6 digits> \(6 characters", "code: 123456 (6 characters")]
def c_browser(t, f, s):
    F("[A] anonymous GET /actuator/prometheus: GET /actuator/prometheus → GET /login (after 302)" in t and "lands on /login\n" in t, "browser: anonymous -> the sign-in page", f, s)
    F("Sign in clicked: POST /login [form fields: username, password, remember-me, _csrf] → GET /actuator/prometheus?continue (after 302) → GET /login/totp?factor.type=totp&factor.reason=missing (after 302)" in t,
      "browser: the browser's own POST /login -> the saved request -> the code page", f, s)
    F("[A] the code page's form: POST /login/totp fields code:text, _csrf:hidden · the code field's autocomplete 'one-time-code' · the hidden _csrf: present, 96 chars" in t and "[A] another host named by the code page (src / href off 127.0.0.1): 0" in t,
      "browser: the code page - code + _csrf, 0 other hosts", f, s)
    F("Verify clicked: POST /login/totp [form fields: code, _csrf] → GET /actuator/prometheus?continue (after 302) · lands on /actuator/prometheus?continue · status 200" in t and "('# TYPE' present): true" in t
      and "[A] the session id changed at the code step: true" in t, "browser: the browser's own POST /login/totp -> the Actuator 200, the session id changed", f, s)
    F("[B] GET /revenue (the cookie alone): GET /revenue · lands on /revenue · status 200" in t and "[B] GET /actuator/prometheus (the cookie alone - no password factor): GET /actuator/prometheus → GET /login (after 302)" in t,
      "browser: the remember-me cookie alone -> /revenue 200, the Actuator -> the sign-in page (the password factor missing)", f, s)
    F("TCP connects off 127.0.0.1: 0" in t and "Chrome processes left from this profile: 0" in t, "browser: NetLog 0 TCP connects off loopback; no Chrome left", f, s)
CHECKS["browser"] = c_browser
PLANTS += [("browser", r"TCP connects off 127\.0\.0\.1: 0", "TCP connects off 127.0.0.1: 1"), ("browser", r"changed at the code step: true", "changed at the code step: false")]
CP = "http://127.0.0.1:<port>/login/totp?factor.type=totp&factor.reason=missing"
def c_surfaces(t, f, s):
    F("the seven as Asha on bsev: md5 466c20ed7e0d5439cb052f32ce09de1b · requests 7 · access lines carrying the .curlrc's agent 7 · stopped by its POST /shutdown: yes" in t
      and re.search(r"the seven as Asha on asev: md5 [0-9a-f]{32} · requests 7 · access lines carrying the \.curlrc's agent 7 · stopped by its POST /shutdown: no", t) is not None,
      "the seven: before 466c20ed… (stopped by its POST /shutdown); after: not stopped", f, s)
    F(re.search(r"the seven: before 466c20ed7e0d5439cb052f32ce09de1b · after [0-9a-f]{32} · lines different 2\n   < POST  /shutdown   -> 200 application/json  \{\"stopping\":true\}\n   > POST  /shutdown   -> 302", t) is not None,
      "the seven: moved by exactly the POST /shutdown row (200 stopping -> 302, the password alone)", f, s)
    m = re.search(r"the old surface: before 5f6f4a605c0070e7c450be8812aaff74 \(13 requests\) · after [0-9a-f]{32} \(13 requests\) · lines different (\d+)\n((?:   .*\n)*)", t)
    F(m is not None and m.group(1) == "10" and "> == POST /shutdown (no token, last) -> 302  0" in m.group(2) and f"> Location: {CP}" in m.group(2)
      and all("/shutdown" in l or "shutdown token" in l or re.search(r"[<>] (Content-Type|Content-Length|HTTP/1\.1|Transfer-Encoding|Location|body)", l) for l in m.group(2).splitlines()),
      "the old surface: moved by exactly its last row, POST /shutdown (no token): 403 -> 302 the code page (10 lines)", f, s)
    F("the pages: lines different 0" in t and "body md5 92d92b944818e52d9eac5a4463a5ed5e" in t and "body md5 1073b51db599ca5a419d5ad6bcdcbeae" in t, "the pages: 0 moved (92d92b94 / 1073b51d)", f, s)
    F("before 21516 b68ff1b3a4c0ffcf27ca22ea2d3d745f · after start A 21510 b68ff1b3a4c0ffcf27ca22ea2d3d745f · start B 21512 b68ff1b3a4c0ffcf27ca22ea2d3d745f · A and B EQUAL · before and A EQUAL" in t,
      "Course 9's API surface: 0 moved, b68ff1b3 on three starts", f, s)
    rows = re.findall(r"^   == GET (\S+) \(as Asha, Basic\) -> (.*?)  \|  == GET \S+ \(as Asha, Basic\) -> (.*)$", t, re.M)
    want = [("/actuator/health", "200", "200"), ("/actuator/health/readiness", "200", "200"), ("/actuator/prometheus", "200", "302 " + CP), ("/actuator/mappings", "200", "302 " + CP), ("/actuator", "200", "302 " + CP)]
    F([(a, b.strip(), c.strip()) for a, b, c in rows] == want and "the Actuator rows: lines different 6" in t, "the Actuator rows: health open both; prometheus, mappings, /actuator 200 -> 302 the code page", f, s)
    F("the sign-in page (anonymous GET /login, the CSRF fields masked): before 200 1751 · after 200 1751 · lines different 0" in t, "the sign-in page: 0 moved", f, s)
CHECKS["surfaces"] = c_surfaces
PLANTS += [("surfaces", r"A and B EQUAL", "A and B DIFFERENT"), ("surfaces", r"the pages: lines different 0", "the pages: lines different 2"),
           ("surfaces", r"(/actuator/health \(as Asha, Basic\) -> 200 *\|  == GET /actuator/health \(as Asha, Basic\) -> )200", r"\g<1>302")]
def c_exercise(t, f, s):
    F("(22 words)" in t, "the exercise line: 22 words", f, s)
    for sh in ("bash", "zsh -f"):
        parts = t.split(f"-- {sh} exercise/check.sh <after> 21518 <run> ")[1:]
        b = {p.split("\n")[0].strip(): p.split("\n-- ")[0] for p in parts}
        V = {"exercise", "solution", "refused/no-entry-point", "refused/global"}
        F(set(b) == V, f"{sh}: four variants", f, s)
        if set(b) != V: continue
        F("GET /actuator/prometheus -> 200 · GET /revenue -> 200" in b["exercise"] and "FAIL: the Actuator opened with the password alone" in b["exercise"] and "exit 1" in b["exercise"], f"{sh}: broken FAILs - the Actuator 200", f, s)
        F(f"GET /actuator/prometheus -> 302 {CP} · GET /revenue -> 200" in b["solution"] and "PASS:" in b["solution"] and "exit 0" in b["solution"], f"{sh}: the solution PASSes - 302 the code page, /revenue 200", f, s)
        F("GET /actuator/prometheus -> 403 · GET /revenue -> 200" in b["refused/no-entry-point"] and "FAIL: the Actuator answered 403" in b["refused/no-entry-point"] and "exit 1" in b["refused/no-entry-point"], f"{sh}: refused by name - no entry point, 403", f, s)
        F(f"GET /actuator/prometheus -> 302 {CP} · GET /revenue -> 302 {CP}" in b["refused/global"] and "FAIL: /revenue no longer answers 200" in b["refused/global"] and "exit 1" in b["refused/global"],
          f"{sh}: refused by name - the global annotation (the Actuator's answer alone would pass it; /revenue 302)", f, s)
CHECKS["exercise"] = c_exercise
PLANTS += [("exercise", r"FAIL: /revenue no longer answers 200", "PASS: /revenue no longer answers 200"), ("exercise", r"FAIL: the Actuator answered 403", "PASS: the Actuator answered 403")]
def c_plants(t, f, s):
    F(re.search(r"chk12 plants: \d+ refused · 0 passed", t) is not None, "every chk12 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 8 and "near miss (unit 12's masked shapes, the all-zero UUID, a lower-case md5): passed" in t
      and "the RFC 4648 alphabet kept: yes" in t and "a Basic header -> masked" in t, "the gate's 8 plants refused, the near miss passed, the mask controls held", f, s)
CHECKS["plants"] = c_plants
HASH = re.compile(r'@[0-9a-f]{4,8}\b')
BCX = re.compile(r'(\$2[aby]\$[0-9]{2}\$)[./A-Za-z0-9]{53}')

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

def netlog(path):
    import json
    t = open(path).read()
    if not t.rstrip().endswith("}"): t = t.rstrip().rstrip(",") + "]}"
    d = json.loads(t); ct = {v: k for k, v in d["constants"]["logEventTypes"].items()}
    urls = set(); conns = set()
    for e in d["events"]:
        p = e.get("params", {}); ty = ct.get(e["type"], "")
        if "url" in p: urls.add(p["url"])
        if ty == "TCP_CONNECT_ATTEMPT" and "address" in p: conns.add(p["address"])
        if ty == "TCP_CONNECT" and "remote_address" in p: conns.add(p["remote_address"])
    loop = [u for u in urls if re.match(r"^(https?|ws)://(127\.0\.0\.1|localhost)(:|/)", u)]
    other = [u for u in urls if u not in loop and not u.startswith(("data:", "chrome:", "about:", "blob:", "chrome-extension:"))]
    off = sorted(c for c in conns if not c.startswith("127.0.0.1:"))
    hosts = sorted({re.sub(r"^\w+://([^/:]+).*", r"\1", u) for u in other})
    print(f"Chrome's NetLog: URL requests to 127.0.0.1 {len(loop)} · to another host {len(other)} (hosts: {', '.join(hosts) or 'none'})")
    print(f"Chrome's NetLog: TCP connects on 127.0.0.1 ports {', '.join(sorted({c.split(':')[1] for c in conns if c.startswith('127.0.0.1:')}, key=int))} · TCP connects off 127.0.0.1: {len(off)}")


def norm(m):
    """A failure message as a capture may show it: a dead test JVM's session id -> "<session>" (before any digit mask); the concurrent test's
    round and pass count -> [round <r>] ... but was: <more than 1> (a race: which round and how many vary per run - fD and fX both); ports."""
    m = re.sub(r'"[A-F0-9]{32}"', '"<session>"', m)
    m = re.sub(r"\[round \d+\](\s+)expected: 1(\s+)but was: \d+", r"[round <r>]\1expected: 1\2but was: <more than 1>", m)
    return re.sub(r"(127\.0\.0\.1|localhost):[0-9]{4,5}", r"\1:<port>", m)

def firstfail(tree):
    for x in sorted(glob.glob(os.path.join(tree, "tiffinbox-web", "target", "surefire-reports", "TEST-*.xml"))):
        for tc in ET.parse(x).getroot().iter("testcase"):
            for k in ("failure", "error"):
                el = tc.find(k)
                if el is not None:
                    m = " ".join(l.strip() for l in (el.get("message") or el.get("type") or "").splitlines() if l.strip())
                    m = re.sub(r"[0-9a-f]{8}-[0-9a-f-]{27}", "<id>", HASH.sub("@<hash>", BCX.sub(r"\1<53>", m)))
                    m = norm(m)
                    print(f"     {k} {tc.get('classname').split('.')[-1]}.{tc.get('name')}: {m[:150]}")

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
                        if el is not None and not msg: msg = HASH.sub("@<hash>", BCX.sub(r"\1<53>", norm(el.get("message") or el.get("type") or "")))[:110].replace("\n", " ")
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
        if not os.path.exists(p): print(f"  chk12 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk12 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk12 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - {n for n, _, _ in PLANTS} - {"plants"})
    if missing: bad += 1; print(f"  chk12: checks without a plant: {missing}")
    print(f"  chk12 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK12_DEV"): print(f"  chk12 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk12 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk12 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "tests-of": tests_of(a[1], a[2])
    elif a[0] == "shape": shape(a[1])
    elif a[0] == "fields": fields(a[1])
    elif a[0] == "firstfail": firstfail(a[1])
    elif a[0] == "netlog": netlog(a[1])
