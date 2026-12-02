#!/usr/bin/env python3
"""c10-unit13/harness/chk13.py — the course's harness, never TiffinBox's. The checker of unit 13's captures (chk12.py's form).
  chk13.py check NAME FILE      the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk13.py selftest DIR         every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk13.py surefire TREE        per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk13.py tests-of TREE CLASS  one class's tests by name, each ok / RED
  chk13.py firstfail TREE       each failed web test's class.name and its first message line (masked: hashes, ports, session ids)
  chk13.py options FILE         WebAuthn options JSON by SHAPE: rp, user name, lengths of the user id and the challenge, algorithms,
                                selections, counts - never a value
  chk13.py netlog FILE          Chrome's NetLog: URL requests and TCP connects on / off loopback (127.0.0.1 and [::1])"""
import glob, json, os, re, sys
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
def pk(secs, name): return dict(re.findall(r"^     PasskeyOptionsTest\.(\w+): (ok|RED)", secs.get(name, ""), re.M))
def failed(secs, name): return re.findall(r"^     (?:failure|error) (\w+\.\w+):", secs.get(name, ""), re.M)
OK2 = {"anonymousGetsNoOptions": "ok", "ashasRegistrationOptionsNameTheRelyingPartyLocalhost": "ok"}
IPRED = {"anonymousGetsNoOptions": "ok", "ashasRegistrationOptionsNameTheRelyingPartyLocalhost": "RED"}
def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (117, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 117 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (119, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 119 / 0, client 6 / 0", f, s)
    F(pk(secs, "after") == OK2, "after/: PasskeyOptionsTest 2 ok", f, s)
    for p in ("pIP", "pW"):
        F(red(secs, p) == 1 and pk(secs, p) == IPRED and failed(secs, p) == ["PasskeyOptionsTest.ashasRegistrationOptionsNameTheRelyingPartyLocalhost"],
          f"{p}: 1 red - PasskeyOptionsTest reads the rp id off the options (read {red(secs, p)} red, {failed(secs, p)})", f, s)
    F(re.search(r"failure PasskeyOptionsTest\.ashasRegistrationOptionsNameTheRelyingPartyLocalhost: .*\"challenge\":\"<b64url>\"", t) is not None and re.search(r'"challenge":"(?!<)', t) is None,
      "the plant's failure message shown with its challenge masked", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) == 4, "the OpenAPI drift guard green on all four trees", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(all(re.search(rf"^   Tests run: {n}, Failures: 0, Errors: 0", t, re.M) for n in (119, 14, 6)), "verify: 119 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 175 · lines different 3 · BouncyCastle jars in after/: 0", t) is not None, "BOOT-INF/lib 172 -> 175, 0 BouncyCastle", f, s)
    joined = re.findall(r"^   joined: (\S+)", t, re.M); left = re.findall(r"^   left: (\S+)", t, re.M)
    F(sorted(joined) == ["jackson-dataformat-cbor-3.1.8.jar", "spring-security-webauthn-7.1.3.jar", "webauthn4j-core-0.31.10.RELEASE.jar"] and not left,
      f"the jars that joined: spring-security-webauthn 7.1.3, webauthn4j-core 0.31.10.RELEASE, jackson-dataformat-cbor 3.1.8; none left (read {joined} / {left})", f, s)
    jb = re.search(r"^   Jackson jars before: (.*)$", t, re.M); ja = re.search(r"^   Jackson jars after:  (.*)$", t, re.M)
    F(jb is not None and ja is not None and set(ja.group(1).split()) - set(jb.group(1).split()) == {"jackson-dataformat-cbor-3.1.8.jar"}
      and "manages jackson-bom.version = 3.1.8" in t and "manages jackson-2-bom.version = 2.21.8" in t
      and all(re.search(r"-(3\.1\.8|2\.21\.8|2\.21)\.jar$", j) for j in ja.group(1).split()),
      "Jackson stays the pin's: every Jackson jar after is 3.1.8 (jackson-bom) or 2.21.x (jackson-2-bom); the one new is cbor 3.1.8", f, s)
    F("the shipped jar's classes named U13Ctx or c10u13: 0" in t, "the harness route is not in the jar", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit12/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit12/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F("1 new, 2 changed, 0 removed · +44 (6 blank) / -2 lines in 3 files" in t and "new tiffinbox-web/src/test/java/com/tiffinbox/web/PasskeyOptionsTest.java +33" in t
      and "changed tiffinbox-web/pom.xml +6 (0 blank) / -0" in t and "changed tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java +5 (0 blank) / -2" in t,
      "the anchor change: 3 files +44 (6 blank) / -2 (BLUE's count, placed by hand)", f, s)
    F(": 0 line(s) disable or ignore CSRF" in t, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F("of after: 0 line(s) hold a password hash" in t, "no hash committed (grep self-tested)", f, s)
    F("migrations in after/: 8 (last V8) · = before/: yes · the parent and core POMs = before/: yes" in t and "the web POM's added dependency: spring-security-webauthn · a <version> line added: 0" in t,
      "no migration; one dependency, version from Boot", f, s)
    F('the relying party in after/: rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin)' in t and "a credential repository bean or JDBC store in src/main: 0" in t,
      "the relying party a name, the store Spring Security's in-memory default", f, s)
    F("user_credentials (14 columns" in t and "user_entities (3 columns: id, name, display_name)" in t, "store: the JDBC DDL ships in spring-security-web (user_credentials 14 columns, user_entities 3)", f, s)
    F("PasskeyOptionsTest: tests 2 · reads the rp id off the options: 1 line(s)" in t, "PasskeyOptionsTest: 2 tests, the rp id read off the options", f, s)
    F("broken = pIP's TiffinBoxSecurity.java yes · solution = after/'s yes · refused ip-allowed-origin = pW's yes · pIP = BLUE's plant line: 1" in t, "the exercise's files are the trees' files", f, s)
    F("the committed OpenAPI document: md5 before = after: yes" in t, "the OpenAPI document unchanged", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes · the anchor's secrets/ git-ignored: yes" in t, ".m2-demo, .harness and the anchor's secrets/ git-ignored", f, s)
CHECKS["tests"] = c_tests
PLANTS += [("tests", r"^(   tiffinbox-web: tests )119( · failures 0 · errors 0)$", r"\g<1>118\2"),
           ("tests", r"(after 175 · lines different )3", r"\g<1>4"),
           ("tests", r"^   joined: jackson-dataformat-cbor-3\.1\.8\.jar$", "   joined: jackson-databind-3.2.0.jar"),
           ("tests", r"(PasskeyOptionsTest\.ashasRegistrationOptionsNameTheRelyingPartyLocalhost: )RED", r"\g<1>ok")]
def sec(t, head):
    m = re.search(rf"^== {re.escape(head)}.*\n((?:(?!^== ).*\n?)*)", t, re.M); return m.group(1) if m else ""
WHO_PW = '{"name":"Asha","authorities":"[FACTOR_PASSWORD,OWNER]","token":"UsernamePasswordAuthenticationToken","rememberMe":false,"fullyAuthenticated":true}'
WHO_PK = '{"name":"Asha","authorities":"[FACTOR_WEBAUTHN,OWNER]","token":"WebAuthnAuthentication","rememberMe":false,"fullyAuthenticated":true}'
WHO_2F = '{"name":"Asha","authorities":"[FACTOR_PASSWORD,FACTOR_TOTP,OWNER]","token":"UsernamePasswordAuthenticationToken","rememberMe":false,"fullyAuthenticated":true}'
B64 = re.compile(r'(?<![A-Za-z0-9_-])(?=[A-Za-z0-9_-]*[A-Z])(?=[A-Za-z0-9_-]*[a-z])(?=[A-Za-z0-9_-]*[0-9])[A-Za-z0-9_-]{40,}')
def c_options(t, f, s):
    F("started 1 · the generated-password line 0" in t, "options: one start, no generated password", f, s)
    F("named for WebAuthn / passkeys: WebAuthnAuthenticationFilter,PublicKeyCredentialCreationOptionsFilter,PublicKeyCredentialRequestOptionsFilter,WebAuthnRegistrationFilter,DefaultWebAuthnRegistrationPageGeneratingFilter" in t,
      "the chain: five WebAuthn filters (authentication, creation options, request options, registration, the register page)", f, s)
    o = sec(t, "options:")
    F(WHO_PW in o and "POST /webauthn/register/options -> status 200" in o and 'rp: {"id": "localhost", "name": "TiffinBox"}' in o, "options: Asha's options name the relying party localhost / TiffinBox", f, s)
    F("user: name Asha · displayName Asha · id <43 base64url characters>" in o and "challenge: <43 base64url characters>" in o, "options: the user handle and the challenge by length only (43)", f, s)
    F('authenticatorSelection: {"residentKey": "required", "userVerification": "preferred"}' in o and "attestation: none" in o and "excludeCredentials: 0" in o and "pubKeyCredParams: public-key -8, public-key -7, public-key -257" in o,
      "options: resident key required, attestation none, algorithms -8 / -7 / -257", f, s)
    F("anonymous POST /webauthn/register/options (its own CSRF token) -> status 400" in o and re.search(r"anonymous POST /webauthn/authenticate/options \(its own CSRF token\) -> status 200 · challenge: <43 base64url characters> timeout: 300000 rpId: localhost", o) is not None,
      "options: anonymous registration options refused (400); anyone gets sign-in options (rpId localhost)", f, s)
    F("anonymous GET /login/webauthn.js -> 200 text/javascript;charset=UTF-8 10036 · md5 = spring-security-web-7.1.3.jar's spring-security-webauthn.js: yes" in o, "options: the page script is Spring Security's own file, served by a filter", f, s)
    m = sec(t, "mappings:")
    F("POST /login/totp -> status 302" in m and "GET /actuator/mappings -> 200 · dispatcher-servlet rows naming webauthn: 0 · rows naming /login: 0" in m, "mappings: no dispatcher row for /webauthn/** or /login/webauthn (filters)", f, s)
    F(B64.search(t) is None and '"challenge":"' not in t, "no base64url value in the capture", f, s)
CHECKS["options"] = c_options
PLANTS += [("options", r'"id": "localhost"', '"id": "127.0.0.1"'), ("options", r"challenge: <43 base64url characters>", "challenge: dGhpcyBpcyBhIGNoYWxsZW5nZSB2YWx1ZSBvZiA0MyBjaGFyczEy")]
def c_browser(t, f, s):
    F("[login page] /login · Please sign in · forms /login, /ott/generate · buttons Sign in, Send Token, passkey-signin · scripts /login/webauthn.js" in t, "browser: the sign-in page gains the passkey button and its script", f, s)
    F("label typed, Register clicked: lands on /webauthn/register?success · the page says: Success! · passkey rows in the page's table 1" in t and "the row: label tiffinbox-test-device · signature count 1" in t,
      "register: Spring Security's default page registers one passkey, its signature count 1", f, s)
    F("[register] the authenticator holds 1 credential(s) · id <credential> (44 base64 characters) · resident true · rpId localhost · user handle <user-handle> (44 base64 characters) · signCount 1" in t,
      "register: the test device holds 1 credential - resident, rpId localhost, signCount 1, id 44 characters (masked)", f, s)
    F("'Sign in with a passkey' clicked, NO password typed: POST /webauthn/authenticate/options → POST /login/webauthn [a body] → GET /probe/whoami?continue" in t and "password field empty: true" in t,
      "signin: no password typed - options, the signed assertion, then the saved request", f, s)
    F("[signin] /probe/whoami: " + WHO_PK in t, "signin: WebAuthnAuthentication with FACTOR_WEBAUTHN (and OWNER)", f, s)
    F("signCount 2" in sec_br(t, "[signin] the authenticator holds") and "the register page's Signature Count): 2" in t, "signin: the counter went from one to two (the device AND the server's record)", f, s)
    F("[signin] GET /revenue: GET /revenue · lands on /revenue · status 200" in t, "signin: /revenue 200 to the passkey session", f, s)
    F("[actuator] the exact Location: http://localhost:<port>/login?factor.type=password&factor.type=totp&factor.reason=missing&factor.reason=missing" in t and "('# TYPE' present): false" in t,
      "actuator (RED #168): a passkey session is sent to the sign-in page with the password AND totp factors named missing", f, s)
    F("on that page the password typed, Sign in clicked: POST /login [form fields: username, password, _csrf] → GET /actuator/prometheus?continue (after 302) → GET /login/totp?factor.type=totp&factor.reason=missing (after 302)" in t
      and "the code typed, Verify clicked: POST /login/totp [form fields: code, _csrf] → GET /actuator/prometheus?continue (after 302) · lands on /actuator/prometheus?continue · status 200 · '# TYPE' present: true" in t
      and "[actuator] /probe/whoami: " + WHO_2F in t, "actuator: in = the password, then unit 12's code -> 200; FACTOR_WEBAUTHN no longer in the authentication", f, s)
    F(re.search(r"\[seal\] requests the page made in this walk \(CDP, favicon included\): \d+ · hosts: localhost:<port>\n", t) is not None, "seal: every request of the walk to localhost", f, s)
    F(t.count("TCP connects off loopback: 0") == 2 and t.count("Chrome processes left from this profile: 0") == 2, "seal: NetLog 0 TCP connects off loopback (walk and ip); no Chrome left", f, s)
    F("[store] after a RESTART (a new JVM, the same origin): the authenticator still holds 1 credential(s)" in t and "→ POST /login/webauthn [a body] → GET /login?error" in t and "[store] /probe/whoami lands on /login" in t,
      "store: in memory - after a restart the device still has its passkey, the server refuses it (/login?error)", f, s)
    F("[127.0.0.1] Register clicked: lands on /webauthn/register · the page says: Registration failed. Call to navigator.credentials.create failed: This is an invalid domain. · passkey rows in the page's table 0" in t
      and "[127.0.0.1] the authenticator holds 0 credential(s)" in t, "ip: rpId 127.0.0.1 -> 'This is an invalid domain', 0 credentials", f, s)
    F("the walk exit 0" in t and "restarted for the store beat: bw stopped by SIGTERM (exit 143)" in t, "the walk ran to its end", f, s)
    F(B64.search(t) is None, "no base64url value in the capture", f, s)
def sec_br(t, head):
    m = re.search(re.escape(head) + r".*", t); return m.group(0) if m else ""
CHECKS["browser"] = c_browser
PLANTS += [("browser", r"TCP connects off loopback: 0", "TCP connects off loopback: 1"), ("browser", r"the register page's Signature Count\): 2", "the register page's Signature Count): 1"),
           ("browser", r"\[signin\] /probe/whoami: \{\"name\":\"Asha\",\"authorities\":\"\[FACTOR_WEBAUTHN,OWNER\]\"", '[signin] /probe/whoami: {"name":"Asha","authorities":"[FACTOR_PASSWORD,OWNER]"'),
           ("browser", r"This is an invalid domain\.", "Success!")]
CP = "http://127.0.0.1:<port>/login/totp?factor.type=totp&factor.reason=missing"
def c_surfaces(t, f, s):
    F(re.search(r"the seven: before ([0-9a-f]{32}) · after \1 · lines different 0", t) is not None and "the seven: before b9cdee100ab14504bef69cd64de9d0fe" in t, "the seven: 0 moved (b9cdee10, unit 12's)", f, s)
    F(re.search(r"the old surface: before ([0-9a-f]{32}) \(13 requests\) · after \1 \(13 requests\) · lines different 0", t) is not None, "the old surface: 0 moved", f, s)
    F("the pages: lines different 0" in t and "body md5 92d92b944818e52d9eac5a4463a5ed5e" in t and "body md5 1073b51db599ca5a419d5ad6bcdcbeae" in t, "the pages: 0 moved (92d92b94 / 1073b51d)", f, s)
    F("before 21526 b68ff1b3a4c0ffcf27ca22ea2d3d745f · after start A 21520 b68ff1b3a4c0ffcf27ca22ea2d3d745f · start B 21522 b68ff1b3a4c0ffcf27ca22ea2d3d745f · A and B EQUAL · before and A EQUAL" in t,
      "Course 9's API surface: 0 moved, b68ff1b3 on three starts", f, s)
    F("the Actuator rows: lines different 0" in t and t.count("302 " + CP) == 6, "the Actuator rows: 0 moved (prometheus, mappings, /actuator 302 the code page both)", f, s)
    F("the sign-in page (anonymous GET /login, the CSRF fields masked): before 200 1751 · after 200 2290 · lines added 23 · removed 1 · changed in place 1" in t
      and '> <button id="passkey-signin" type="submit" class="primary">' in t and '> 	<script type="text/javascript" src="/login/webauthn.js">' in t and 'autocomplete="password webauthn"' in t and '"X-CSRF-TOKEN" : "<csrf>' in t,
      "the sign-in page: moved by exactly 23 added lines (one is the masked token's tail) + the password field's autocomplete (the passkey button, its script, the CSRF header masked)", f, s)
CHECKS["surfaces"] = c_surfaces
PLANTS += [("surfaces", r"A and B EQUAL", "A and B DIFFERENT"), ("surfaces", r"lines added 23", "lines added 22")]
def c_exercise(t, f, s):
    F("(13 words)" in t, "the exercise line: 13 words", f, s)
    for sh in ("bash", "zsh -f"):
        parts = t.split(f"-- {sh} exercise/check.sh <after> 21528 <run> ")[1:]
        b = {p.split("\n")[0].strip(): p.split("\n-- ")[0] for p in parts}
        V = {"exercise", "solution", "refused/ip-allowed-origin"}
        F(set(b) == V, f"{sh}: three variants", f, s)
        if set(b) != V: continue
        F("This is an invalid domain" in b["exercise"] and "FAIL: the relying party is an IP address" in b["exercise"] and "exit 1" in b["exercise"] and "holds 0 credential(s)" in b["exercise"], f"{sh}: broken FAILs - 'invalid domain', 0 credentials", f, s)
        F("[localhost] the authenticator holds 1 credential(s)" in b["solution"] and "rpId localhost" in b["solution"] and "PASS:" in b["solution"] and "exit 0" in b["solution"], f"{sh}: the solution PASSes - 1 credential, rpId localhost", f, s)
        F("This is an invalid domain" in b["refused/ip-allowed-origin"] and "FAIL: the relying party is still an IP address - allowing its origin on the server changes nothing" in b["refused/ip-allowed-origin"]
          and "exit 1" in b["refused/ip-allowed-origin"] and "[localhost] the authenticator holds 1" not in b["refused/ip-allowed-origin"], f"{sh}: refused by name - the IP rpId with allowedOrigins for it, still 'invalid domain'", f, s)
CHECKS["exercise"] = c_exercise
PLANTS += [("exercise", r"FAIL: the relying party is still an IP address", "PASS: the relying party is still an IP address"), ("exercise", r"\(13 words\)", "(26 words)")]
def c_plants(t, f, s):
    F(re.search(r"chk13 plants: \d+ refused · 0 passed", t) is not None, "every chk13 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 13 and "near miss (unit 13's masked shapes, the all-zero UUID, a lower-case md5): passed" in t
      and "the RFC 4648 alphabet kept: yes" in t and "a Basic header -> masked" in t and "a BARE WebAuthn credential id (43 base64url): refused" in t, "the gate's 13 plants refused (5 WebAuthn), the near miss passed, the mask controls held", f, s)
CHECKS["plants"] = c_plants

HASH = re.compile(r'@[0-9a-f]{4,8}\b')
BCX = re.compile(r'(\$2[aby]\$[0-9]{2}\$)[./A-Za-z0-9]{53}')

def options(path):
    try: d = json.load(open(path))
    except Exception: print("not JSON"); return
    b = lambda v: f"<{len(v)} base64url characters>" if isinstance(v, str) else "absent"
    if "rp" in d: print(f"rp: {json.dumps(d['rp'], sort_keys=True)}")
    if "user" in d: u = d["user"]; print(f"user: name {u.get('name')} · displayName {u.get('displayName')} · id {b(u.get('id'))}")
    print(f"challenge: {b(d.get('challenge'))}")
    if "pubKeyCredParams" in d: print("pubKeyCredParams: " + ", ".join(f"{p.get('type')} {p.get('alg')}" for p in d["pubKeyCredParams"]))
    for k in ("timeout", "rpId", "attestation", "userVerification"):
        if k in d: print(f"{k}: {d[k]}")
    for k in ("excludeCredentials", "allowCredentials"):
        if k in d: print(f"{k}: {len(d[k])}")
    if "authenticatorSelection" in d: print(f"authenticatorSelection: {json.dumps(d['authenticatorSelection'], sort_keys=True)}")
    if "extensions" in d: print(f"extensions: {json.dumps(d['extensions'], sort_keys=True)}")
    print("members: " + ", ".join(sorted(d)))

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
    loop = [u for u in urls if re.match(r"^(https?|ws)://(127\.0\.0\.1|localhost|\[::1\])(:|/)", u)]
    other = [u for u in urls if u not in loop and not u.startswith(("data:", "chrome:", "about:", "blob:", "chrome-extension:"))]
    off = sorted(c for c in conns if not c.startswith(("127.0.0.1:", "[::1]:")))
    v6 = sorted(c for c in conns if c.startswith("[::1]:"))
    hosts = sorted({re.sub(r"^\w+://([^/:]+).*", r"\1", u) for u in other})
    print(f"Chrome's NetLog: URL requests to loopback (127.0.0.1 / localhost) {len(loop)} · to another host {len(other)} (hosts: {', '.join(hosts) or 'none'})")
    print(f"Chrome's NetLog: TCP connects on 127.0.0.1 ports {', '.join(sorted({c.split(':')[1] for c in conns if c.startswith('127.0.0.1:')}, key=int))} · on [::1]: {'tried' if v6 else 'none'} · TCP connects off loopback: {len(off)}")


def norm(m):
    """A failure message as a capture may show it: a dead test JVM's session id -> "<session>" (before any digit mask); the concurrent test's
    round and pass count -> [round <r>] ... but was: <more than 1> (a race: which round and how many vary per run - fD and fX both); ports."""
    m = re.sub(r'"[A-F0-9]{32}"', '"<session>"', m)
    m = re.sub(r"\[round \d+\](\s+)expected: 1(\s+)but was: \d+", r"[round <r>]\1expected: 1\2but was: <more than 1>", m)
    m = re.sub(r'("(?:challenge|id)"\s*:\s*")[A-Za-z0-9_-]{8,}(")', r"\1<b64url>\2", m)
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
        if not os.path.exists(p): print(f"  chk13 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk13 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk13 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - {n for n, _, _ in PLANTS} - {"plants"})
    if missing: bad += 1; print(f"  chk13: checks without a plant: {missing}")
    print(f"  chk13 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK13_DEV"): print(f"  chk13 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk13 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk13 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "tests-of": tests_of(a[1], a[2])
    elif a[0] == "options": options(a[1])
    elif a[0] == "firstfail": firstfail(a[1])
    elif a[0] == "netlog": netlog(a[1])
