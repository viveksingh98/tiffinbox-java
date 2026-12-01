#!/usr/bin/env python3
"""c10-unit09/harness/chk09.py — the course's harness, never TiffinBox's. The checker of unit 09's captures (chk08.py's form).
  chk09.py check NAME FILE      the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk09.py selftest DIR         every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk09.py surefire TREE        per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk09.py tests-of TREE CLASS  one class's tests by name, each ok / RED
  chk09.py rmshape JAR          the remember-me cookie in a curl jar, by SHAPE only (length, fields, name, expiry present, algorithm, 64 hex)
  chk09.py forge JAR OUT        OUT (600) = JAR's remember-me line with ONE hex character of the decoded signature changed, re-encoded
  chk09.py netlog NETLOG.json   Chrome's NetLog: URL requests by host class, TCP connects on / off 127.0.0.1 (c10-unit02's reader)"""
import base64, glob, os, re, sys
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
def rmt(secs, name): return dict(re.findall(r"^     RememberMeTest\.(\w+): (ok|RED)", secs.get(name, ""), re.M))

def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (104, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 104 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (105, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 105 / 0, client 6 / 0", f, s)
    F(rmt(secs, "after") == {"theCookieAloneSignsAshaIn": "ok"}, "after/: RememberMeTest ok", f, s)
    F(red(secs, "P1") == 1 and rmt(secs, "P1") == {"theCookieAloneSignsAshaIn": "RED"} and re.search(r"red class RememberMeTest: 1 of 1", secs.get("P1", "")) is not None,
      f"P1 (no remember-me): 1 red, RememberMeTest (read {red(secs, 'P1')})", f, s)
    F(red(secs, "P2") == 1 and rmt(secs, "P2") == {"theCookieAloneSignsAshaIn": "RED"}, f"P2 (the signature never checked): 1 red, RememberMeTest (read {red(secs, 'P2')})", f, s)
    F(re.search(r"red class RememberMeTest: 1 of 1 · first: .*401.*200|red class RememberMeTest: 1 of 1 · first: .*200.*401", secs.get("P2", "")) is not None, "P2: the forged cookie got 200 where 401 was expected", f, s)
    F(red(secs, "P3") == 0 and rmt(secs, "P3") == {"theCookieAloneSignsAshaIn": "ok"}, f"P3 (the probe's old test on P2): GREEN - it cannot tell (read {red(secs, 'P3')})", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) == 5, "the OpenAPI drift guard green on all five trees", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(all(re.search(rf"^   Tests run: {n}, Failures: 0, Errors: 0", t, re.M) for n in (105, 14, 6)), "verify: 105 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 172 · lines different 0", t) is not None, "BOOT-INF/lib 172 = 172", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit08/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit08/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F("without the README: 3 files +63 / -3" in t and "new tiffinbox-web/src/test/java/com/tiffinbox/web/RememberMeTest.java +53 / -0" in t, "the anchor change: 3 files +63 / -3 (RememberMeTest new)", f, s)
    F(": 0 line(s) disable or ignore CSRF" in t, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F(re.search(r"keygrep self-test: 2 planted literal-key lines caught", t) is not None and "of after: 0 line(s) give remember-me a literal key" in t, "S10.5: 0 literal keys in src/main (keygrep, planted lines caught)", f, s)
    F("the key injected as ${tiffinbox.remember-me-key}: 1" in t and "untracked-not-ignored in ../c10-tiffinbox: 0" in t and "c10-tiffinbox/secrets/tiffinbox/remember-me-key git-ignored: yes" in t,
      "the key: one @Value of tiffinbox.remember-me-key, no key file listed by git, the config-tree path ignored", f, s)
    F("REMEMBER_ME_KEY = generated() (per JVM, SecureRandom): 1 · put in as tiffinbox.remember-me-key: 1" in t, "the tests' key generated per JVM", f, s)
    F("broken = P1's TiffinBoxSecurity.java yes · solution = after/'s yes · refused = after/'s with a literal key yes" in t, "the exercise's files are the trees' files", f, s)
    F("the committed OpenAPI document: md5 before = after: yes" in t, "the OpenAPI document unchanged", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F(".m2-demo, a" not in t or "git-ignored: yes · .harness git-ignored: yes" in t, ".m2-demo and .harness git-ignored", f, s)
CHECKS["tests"] = c_tests

WHO_PW = '{"name":"Asha","authorities":"[FACTOR_PASSWORD,OWNER]","token":"UsernamePasswordAuthenticationToken","rememberMe":false,"fullyAuthenticated":true}'
WHO_RM = '{"name":"Asha","authorities":"[OWNER]","token":"RememberMeAuthenticationToken","rememberMe":true,"fullyAuthenticated":false}'
CLEARED = "Set-Cookie: remember-me=; Expires=<date>; Path=/"
def sec(t, head):
    m = re.search(rf"^== {re.escape(head)}.*\n((?:(?!^== ).*\n?)*)", t, re.M); return m.group(1) if m else ""
def c_flow(t, f, s):
    F("started 1 · the generated-password line 0" in t, "after/ started, no generated password", f, s)
    p = sec(t, "page:"); F("status 200" in p and "_csrf hidden fields 1 · length 96" in p and "form POST /login fields username:text, password:password, remember-me:checkbox, _csrf:hidden" in p
      and "another host named by the page: 0" in p, "the page: four fields (the checkbox among them), the _csrf field 96 chars, no other host", f, s)
    w = sec(t, "wrong:"); F("status 302" in w and "Location: http://127.0.0.1:<port>/login?error" in w and CLEARED in w and "AuthenticationFailureBadCredentialsEvent(UsernamePasswordAuthenticationToken, BadCredentialsException, Asha)" in w,
      "wrong password: 302 /login?error, the remember-me cookie cleared, BadCredentialsException", f, s)
    r = sec(t, "right:"); F("status 302" in r and "Location: http://127.0.0.1:<port>/" in r and "remember-me=" not in r.split("the jar holds")[0] and "the jar holds: JSESSIONID · the session id changed at sign-in: yes" in r
      and "Set-Cookie: JSESSIONID=<session>; Path=/; HttpOnly" in r and "SessionFixationProtectionEvent" in r and WHO_PW in r, "right password, box not ticked: 302 /, a new session id (Path=/; HttpOnly), no remember-me cookie, fully authenticated", f, s)
    m = sec(t, "remember:"); F("Set-Cookie: remember-me=<remember-me>; Expires=<date>; Max-Age=1209600; Path=/; HttpOnly" in m and "the jar holds: JSESSIONID,remember-me · the session id changed at sign-in: yes" in m,
      "the box ticked: remember-me set (Max-Age=1209600; Path=/; HttpOnly - no Secure, no SameSite), a new session id", f, s)
    F("value 120 chars, base64 (standard alphabet: True, padding stripped: True) · decoded: 4 fields = name 'Asha' · expiry present (13 digits, epoch ms) · algorithm 'SHA256' · signature 64 hex characters (<sig>) · in the jar: HttpOnly True · secure FALSE · persistent True" in m,
      "the cookie by shape: 120 chars, 4 fields, Asha, expiry present, SHA256, 64 hex", f, s)
    a = sec(t, "alone:"); F("the jar holds: remember-me\n" in a and WHO_RM + " (status 200)" in a and "the jar now holds: JSESSIONID,remember-me" in a
      and "AuthenticationSuccessEvent(RememberMeAuthenticationToken, Asha) · InteractiveAuthenticationSuccessEvent(RememberMeAuthenticationToken, Asha)" in a and "GET /revenue with only the remember-me cookie: 200" in a,
      "the cookie alone: Asha, [OWNER] only, RememberMeAuthenticationToken, not fully authenticated, a new session, /revenue 200", f, s)
    g = sec(t, "forged:"); F("name, expiry, algorithm as the original True · signature characters different 1 of 64 · value length 120" in g and "GET /revenue (Accept: text/html): status 302 · " + CLEARED in g
      and "Location: http://127.0.0.1:<port>/login · the jar now holds: JSESSIONID" in g and "GET /revenue (curl's own Accept): 401" in g and "the events: none" in g,
      "forged: 1 signature character -> 302 /login (401 to curl), the cookie cleared, no authentication event", f, s)
    l = sec(t, "logout (curl):"); F("form POST /logout fields _csrf:hidden" in l and "after GET /logout, GET /probe/whoami: " + WHO_PW in l and "POST /logout WITHOUT the CSRF token: 403 · then GET /probe/whoami: " + WHO_PW in l,
      "GET /logout = a confirmation page (still signed in); POST without CSRF 403 (still signed in)", f, s)
    F("POST /logout with its CSRF token (curl's own Accept): status 204 · " + CLEARED + " · the jar now holds: JSESSIONID" in l and "LogoutSuccessEvent(UsernamePasswordAuthenticationToken)" in l
      and "the old session cookie alone, GET /revenue (Accept: text/html): 302 -> http://127.0.0.1:<port>/login" in l, "logout: 204 to curl, remember-me cleared, the old session refused", f, s)
    F("a COPY of the remember-me cookie taken before logout, alone, GET /revenue: 200" in l, "a copy of the cookie taken before logout still signs in (200)", f, s)
    F("with Accept: text/html (a new sign-in): status 302 · " + CLEARED + " · Location: http://127.0.0.1:<port>/login?logout" in l, "the same logout with Accept: text/html: 302 /login?logout", f, s)
    F("registerDefaultLogoutSuccessHandler 1 method · it constructs HttpStatusReturningLogoutSuccessHandler: 1 call(s) · called from registerDefaults: 1" in l, "javap: HttpBasicConfigurer registers the 204 handler", f, s)
    b = sec(t, "before/"); F("[before] form POST /login fields username:text, password:password, _csrf:hidden" in b and re.search(r"\[before\] POST /login as Asha, the box ticked: status 302 · Set-Cookie: JSESSIONID=<session>; Path=/; HttpOnly · Location: http://127\.0\.0\.1:<port>/ · the jar holds: JSESSIONID$", b, re.M) is not None,
      "before/: no checkbox; remember-me=on sets no remember-me cookie", f, s)
CHECKS["flow"] = c_flow

def c_restart(t, f, s):
    F(re.search(r"c10u09-pg: PostgreSQL 18\.6 · image present, --pull never, by digest", t) is not None, "PostgreSQL 18.6 by digest, --pull never", f, s)
    F("Set-Cookie: remember-me=<remember-me>; Expires=<date>; Max-Age=1209600; Path=/; HttpOnly" in t and "the cookie alone, GET /probe/whoami: " + WHO_RM + " (status 200)" in t, "start 1: the cookie set, alone it signs Asha in", f, s)
    F("the key file is K1: yes · Asha's stored hash unchanged since start 1 (md5 compared in the shell, never printed): yes" in t and "start 1's cookie alone, GET /probe/whoami: " + WHO_RM + " (status 200)" in t, "start 2, same key, same stored hash: the old cookie still signs in", f, s)
    F("the key file is K1: no · Asha's stored hash unchanged since start 1: yes" in t and "start 1's cookie alone, GET /revenue (curl's own Accept): 401" in t and "start 1's cookie alone, GET /revenue (Accept: text/html): status 302 · " + CLEARED in t,
      "start 3, a new key, the same stored hash: the old cookie refused (401 / 302 /login) and cleared", f, s)
    F(re.search(r"containers c10u09-\* left 0 · volumes (\d+) -> \1 · images (\d+) -> \2", t) is not None, "c10u09-pg removed, volumes and images unchanged", f, s)
CHECKS["restart"] = c_restart

def c_browser(t, f, s):
    F("Chrome: Google Chrome 158." in t and "S10.43's EXCLUDE localhost" in t, "Chrome 158, the sealed flags named", f, s)
    F("[A] the sign-in form's fields: username:text, password:password, remember-me:checkbox, _csrf:hidden" in t and "[A] the hidden _csrf field: present, 96 chars" in t and "[A] another host named by the page (src / href off 127.0.0.1): 0" in t, "[A] the page: four fields, the hidden _csrf 96 chars, no other host", f, s)
    F("POST /login [form fields: username, password, remember-me, _csrf] → GET /dashboard?continue (after 302)" in t, "[A] the browser's own POST with the four fields, 302 to /dashboard", f, s)
    F("[A]   JSESSIONID: HttpOnly true · Secure false · SameSite (none set) · session-only true · path / · value 32 chars" in t and "[A]   remember-me: HttpOnly true · Secure false · SameSite (none set) · session-only false · path / · value 120 chars · expires: present (a persistent cookie)" in t,
      "[A] Chrome's store: both HttpOnly, not Secure, no SameSite; JSESSIONID session-only, remember-me persistent 120 chars", f, s)
    F("[A] the session id changed at sign-in: true" in t and "decoded: 4 fields = name 'Asha' · expiry present (13 digits, epoch ms) · algorithm 'SHA256' · signature 64 hex characters" in t, "[A] a new session id; the cookie's four fields", f, s)
    F("[B] GET /dashboard: GET /dashboard → " in t and "lands on /dashboard · title 'Dashboard · TiffinBox'" in t and "[B] GET /probe/whoami: " + WHO_RM in t and "a session id of its own, not A's: true" in t, "[B] the cookie alone in a new context: the dashboard, RememberMeAuthenticationToken, not fully authenticated", f, s)
    F("[C] the forged value: name, expiry, algorithm as A's true · signature differs in 1 of 64 characters" in t and "[C] GET /dashboard: GET /dashboard → GET /login (after 302)" in t and "(remember-me cleared: true)" in t, "[C] forged signature: sent to /login, cookie cleared from Chrome's store", f, s)
    F("title 'Confirm Log Out?' · its form posts to POST /logout with fields _csrf:hidden" in t and "[A] after GET /logout, still signed in: true" in t, "[A] GET /logout: a confirmation page, still signed in", f, s)
    F("[A] Log Out clicked: POST /logout [form fields: _csrf] → GET /login?logout (after 302)" in t and "[A] Chrome's store after logout: JSESSIONID · the session id is the signed-in one: false" in t and "[A] GET /dashboard after logout: GET /dashboard → GET /login (after 302)" in t,
      "[A] logout in Chrome: 302 /login?logout, remember-me gone, a new session id, the dashboard refused", f, s)
    F("Chrome processes left from this profile: 0" in t, "Chrome stopped", f, s)
    F(re.search(r"TCP connects on 127\.0\.0\.1 ports 9, 21480 · TCP connects off 127\.0\.0\.1: 0$", t, re.M) is not None, "the TCP seal: 0 connects off loopback (R.601)", f, s)
CHECKS["browser"] = c_browser

def c_surfaces(t, f, s):
    sv = re.findall(r"^the seven as Asha on (\w+): md5 ([0-9a-f]{32}) · requests 7 · access lines carrying the \.curlrc's agent 7 · stopped by its POST /shutdown: yes", t, re.M)
    F(len(sv) == 2 and sv[0][1] == sv[1][1] == "466c20ed7e0d5439cb052f32ce09de1b", f"the seven as Asha 466c20ed… on both (read {sv})", f, s)
    F(re.search(r"^the old surface: before ([0-9a-f]{32}) \(13 requests\) · after \1 \(13 requests\) · lines different 0", t, re.M) is not None, "the old surface: 0 moved (13 requests)", f, s)
    F("the pages: lines different 0" in t, "the pages: 0 moved", f, s)
    F(re.search(r"before 21486 ([0-9a-f]{32}) · after start A 21480 \1 · start B 21482 \1 · A and B EQUAL · before and A EQUAL", t) is not None, "the API surface: 0 moved, two ports equal", f, s)
    F(re.search(r"the sign-in page \(anonymous GET /login, the CSRF field masked\): before 200 (\d+) · after 200 (\d+) · lines different 3", t) is not None and "   > <input type='checkbox' name='remember-me'/>" in t
      and len(re.findall(r"^   [<>] ", t, re.M)) == 3 and not re.search(r"^   < ", t, re.M), "the sign-in page moved by exactly 3 added lines: the remember-me checkbox", f, s)
CHECKS["surfaces"] = c_surfaces

def c_exercise(t, f, s):
    F("(13 words)" in t, "the exercise line: 13 words", f, s)
    for sh in ("bash", "zsh -f"):
        b = {v: p.split("\n-- ")[0] for p in t.split(f"-- {sh} exercise/check.sh <after> 21488 <run> ")[1:] for v in [p.split("\n")[0].strip()]}
        F(set(b) == {"exercise", "solution", "refused"}, f"{sh}: three variants", f, s)
        if set(b) != {"exercise", "solution", "refused"}: continue
        F("remember-me cookies set 0" in b["exercise"] and "FAIL: no remember-me cookie" in b["exercise"] and "exit 1" in b["exercise"], f"{sh}: broken FAILs, no cookie", f, s)
        F("remember-me cookies set 1 · that cookie alone GET /revenue -> 200" in b["solution"] and "PASS:" in b["solution"] and "exit 0" in b["solution"], f"{sh}: the solution PASSes, the cookie alone 200", f, s)
        F("literal key 1" in b["refused"] and "FAIL: a literal remember-me key in the source" in b["refused"] and "javac" not in b["refused"] and "exit 1" in b["refused"], f"{sh}: refused by name, nothing started", f, s)
CHECKS["exercise"] = c_exercise

def c_plants(t, f, s):
    F(re.search(r"chk09 plants: \d+ refused · 0 passed", t) is not None, "every chk09 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 7 and "near miss (unit 09's masked shapes, a lower-case md5): passed" in t
      and "mask control: a real cookie value -> <remember-me>, a decoded signature -> <sig>: yes" in t, "the gate's 7 plants refused, the near miss passed, the mask control held", f, s)
CHECKS["plants"] = c_plants
# CHECKS_HERE

HASH = re.compile(r'@[0-9a-f]{4,8}\b')
BCX = re.compile(r'(\$2[aby]\$[0-9]{2}\$)[./A-Za-z0-9]{53}')   # a test JVM's hash in a failure message -> its shape, never the value
PLANTS = [
    ("tests", r"^(   tiffinbox-web: tests )105( · failures 0 · errors 0)$", r"\g<1>104\2"),
    ("tests", r"(of after: )0( line\(s\) give remember-me a literal key)", r"\g<1>1\2"),
    ("tests", r"^(     RememberMeTest\.theCookieAloneSignsAshaIn: )ok$", r"\g<1>RED"),
    ("tests", r"(BOOT-INF/lib: before 172 · after )172", r"\g<1>173"),
    ("flow", r"(GET /revenue with only the remember-me cookie: )200", r"\g<1>401"),
    ("flow", r"(signature characters different 1 of 64 · value length 120 \(the original 120\)\n   GET /revenue \(Accept: text/html\): status )302", r"\g<1>200"),
    ("flow", r"(taken before logout, alone, GET /revenue: )200", r"\g<1>401"),
    ("flow", r"(with its CSRF token \(curl's own Accept\): status )204", r"\g<1>302"),
    ("flow", r"Max-Age=1209600; Path=/; HttpOnly", "Max-Age=1209600; Path=/; Secure; HttpOnly"),
    ("restart", r"(GET /revenue \(curl's own Accept\): )401", r"\g<1>200"),
    ("browser", r"TCP connects off 127\.0\.0\.1: 0", "TCP connects off 127.0.0.1: 1"),
    ("browser", r"\(remember-me cleared: true\)", "(remember-me cleared: false)"),
    ("browser", r"remember-me: HttpOnly true · Secure false", "remember-me: HttpOnly true · Secure true"),
    ("surfaces", r"A and B EQUAL", "A and B DIFFERENT"),
    ("surfaces", r"lines different 3", "lines different 0"),
    ("exercise", r"FAIL: a literal remember-me key", "PASS: a literal remember-me key"),
    ("exercise", r"(remember-me cookies set 1 · that cookie alone GET /revenue -> )200", r"\g<1>401"),
]

def rm_line(jar):
    for line in open(jar):
        f = line.rstrip("\n").split("\t")
        if len(f) >= 7 and f[5] == "remember-me": return f
    return None

def rmshape(jar):
    f = rm_line(jar)
    if not f: print("no remember-me cookie in the jar"); return
    v = f[6]; raw = base64.b64decode(v + "=" * (-len(v) % 4)).decode("utf-8", "replace"); p = raw.split(":")
    print(f"value {len(v)} chars, base64 (standard alphabet: {bool(re.fullmatch(r'[A-Za-z0-9+/]+', v))}, padding stripped: {not v.endswith('=')}) · decoded: "
          f"{len(p)} fields = name '{p[0]}' · expiry {'present (13 digits, epoch ms)' if re.fullmatch(r'[0-9]{13}', p[1]) else 'NOT 13 digits'} · algorithm '{p[2]}' · "
          f"signature {'64 hex characters' if len(p) > 3 and re.fullmatch(r'[0-9a-f]{64}', p[3]) else 'NOT 64 hex'} (<sig>) · in the jar: HttpOnly {f[0].startswith('#HttpOnly_')} · secure {f[3]} · persistent {f[4] != '0'}")

def forge(jar, out):
    f = rm_line(jar); v = f[6]; p = base64.b64decode(v + "=" * (-len(v) % 4)).decode().split(":")
    s = p[3]; p2 = p[:3] + [s[:63] + ("1" if s[63] == "0" else "0")]
    nv = base64.b64encode(":".join(p2).encode()).decode().rstrip("=")
    q = base64.b64decode(nv + "=" * (-len(nv) % 4)).decode().split(":")
    print(f"   forged: name, expiry, algorithm as the original {q[:3] == p[:3]} · signature characters different {sum(a != b for a, b in zip(q[3], p[3]))} of 64 · value length {len(nv)} (the original {len(v)})")
    fd = os.open(out, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600); os.write(fd, ("\t".join(f[:6] + [nv]) + "\n").encode()); os.close(fd)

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
        if not os.path.exists(p): print(f"  chk09 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk09 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk09 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - {n for n, _, _ in PLANTS} - {"plants"})
    if missing: bad += 1; print(f"  chk09: checks without a plant: {missing}")
    print(f"  chk09 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK09_DEV"): print(f"  chk09 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk09 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk09 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "tests-of": tests_of(a[1], a[2])
    elif a[0] == "rmshape": rmshape(a[1])
    elif a[0] == "forge": forge(a[1], a[2])
    elif a[0] == "netlog": netlog(a[1])
    elif a[0] == "fields": fields(a[1])
