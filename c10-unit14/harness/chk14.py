#!/usr/bin/env python3
"""c10-unit14/harness/chk14.py — the course's harness, never TiffinBox's. The checker of unit 14's captures (chk13.py's form).
  chk14.py check NAME FILE      the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk14.py selftest DIR         every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk14.py surefire TREE        per module: tests / failures / errors off surefire's XML, and the classes that failed
  chk14.py tests-of TREE CLASS  one class's tests by name, each ok / RED
  chk14.py firstfail TREE       each failed web test's class.name and its first message line (masked: hashes, ports, session ids)
  chk14.py seal DIR PORT        the container's sockets, sampled from /proc/net/tcp, tcp6, udp and udp6 inside it (DIR/s-*.txt) and the
                                plant (DIR/plant.txt): per protocol, sockets by kind - listening / unconnected, inbound to PORT,
                                loopback, OUTBOUND (any other remote address) - and the outbound endpoints seen (S10.60)
  chk14.py checkbox BODY        the sign-in page's remember-me checkboxes, whatever their quotes, after its plants held on BODY (EV14-FIX)"""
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
def cls(secs, name, c): return dict(re.findall(rf"^     {c}\.(\w+): (ok|RED)", secs.get(name, ""), re.M))
def failed(secs, name): return sorted(re.findall(r"^     (?:failure|error) (\w+\.\w+):", secs.get(name, ""), re.M))
DL = ["aWrongPasswordIsRefusedByTheDirectory", "raviIsACustomerInTheDirectory", "theDirectoryChecksAshasPasswordAndHerGroupIsOwner", "theTablesPasswordNoLongerSignsAshaIn"]
def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (119, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 119 / 0, client 6 / 0", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (124, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 124 / 0, client 6 / 0", f, s)
    F(cls(secs, "after", "DirectoryLoginTest") == {k: "ok" for k in DL} and cls(secs, "after", "NoDirectoryByDefaultTest") == {"theDefaultRunHasNoDirectory": "ok"},
      "after/: DirectoryLoginTest 4 ok, NoDirectoryByDefaultTest 1 ok", f, s)
    F(red(secs, "pcompare") == 4 and failed(secs, "pcompare") == sorted("DirectoryLoginTest." + k for k in DL)
      and len(re.findall(r"failure DirectoryLoginTest\.\w+: Status expected:<\d+ \w+> but was:<500 INTERNAL_SERVER_ERROR>", secs.get("pcompare", ""))) == 4,
      f"pcompare: 4 red - every DirectoryLoginTest test 500 (comparison on the clear store) (read {red(secs, 'pcompare')})", f, s)
    F(red(secs, "pstarter") == 1 and failed(secs, "pstarter") == ["NoDirectoryByDefaultTest.theDefaultRunHasNoDirectory"] and '["ldapContextSource"]' in secs.get("pstarter", ""),
      f"pstarter: 1 red - NoDirectoryByDefaultTest finds ldapContextSource in the default run (read {red(secs, 'pstarter')})", f, s)
    F(red(secs, "pnowiring") == 2 and failed(secs, "pnowiring") == ["DirectoryLoginTest.theDirectoryChecksAshasPasswordAndHerGroupIsOwner", "DirectoryLoginTest.theTablesPasswordNoLongerSignsAshaIn"]
      and "theTablesPasswordNoLongerSignsAshaIn: Status expected:<401 UNAUTHORIZED> but was:<200 OK>" in t,
      f"pnowiring: 2 red - the table answered (the table's password 200, the directory's 401) (read {red(secs, 'pnowiring')})", f, s)
    F(len(re.findall(r"OpenApiSpecTest \(the committed document's drift guard\): Tests run: 1, Failures: 0, Errors: 0", t)) == 5, "the OpenAPI drift guard green on all five trees", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(all(re.search(rf"^   Tests run: {n}, Failures: 0, Errors: 0", t, re.M) for n in (124, 14, 6)), "verify: 124 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F("volumes 315 -> 315 · images 10 -> 10" in t, "verify: volumes 315 -> 315, images 10 -> 10", f, s)
    F("BOOT-INF/lib: before 175 · after 177 · lines different 2 · unboundid in after/: 0 · BouncyCastle jars in after/: 0" in t, "BOOT-INF/lib 175 -> 177, no unboundid (test scope), 0 BouncyCastle", f, s)
    joined = re.findall(r"^   joined: (\S+)", t, re.M); left = re.findall(r"^   left: (\S+)", t, re.M)
    F(sorted(joined) == ["spring-ldap-core-4.1.3.jar", "spring-security-ldap-7.1.3.jar"] and not left, f"the jars that joined: spring-ldap-core 4.1.3, spring-security-ldap 7.1.3; none left (read {joined} / {left})", f, s)
    F("pstarter's BOOT-INF/lib (Boot's LDAP starter added): 178 · beyond after/'s: spring-boot-ldap-4.1.3.jar\n" in t, "pstarter's lib: 178, + spring-boot-ldap-4.1.3 (Boot's LDAP auto-configuration)", f, s)
    F("the shipped jar's classes named U14Ctx, Hash14, C10u14Ldap, ReceiptOutbox or c10u14: 0" in t, "the harness classes are not in the jar", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit13/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit13/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F("3 new, 2 changed, 0 removed · +146 (19 blank) / -1 lines in 5 files" in t and "changed tiffinbox-web/pom.xml +12 (0 blank) / -0" in t
      and "changed tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java +4 (0 blank) / -1" in t and "new tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxDirectory.java +34" in t
      and "new tiffinbox-web/src/test/java/com/tiffinbox/web/DirectoryLoginTest.java +75" in t and "new tiffinbox-web/src/test/java/com/tiffinbox/web/NoDirectoryByDefaultTest.java +21" in t,
      "the anchor change: 5 files +146 (19 blank) / -1 (BLUE's count, placed by hand)", f, s)
    F(": 0 line(s) disable or ignore CSRF" in t, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F("of after: 0 line(s) hold a password hash" in t and "of c10-unit14 (the checkers that carry planted shapes left out: harness/tree14.py, harness/gate14.py, harness/chk14.py): 0 line(s) hold a password hash" in t and "LDIF files in after/ and in this unit: 0" in t,
      "no hash, {noop} value or LDIF userPassword value committed in after/ or this unit; no LDIF file (grep self-tested)", f, s)
    F("S10.38: a run's LDIF under secrets/ git-ignored: yes · the same name outside secrets/: not ignored" in t, "S10.38: an LDIF under secrets/ is ignored, outside it is not", f, s)
    F("migrations in after/: 8 (last V8) · = before/: yes · the parent and core POMs = before/: yes" in t
      and "the web POM's added dependencies: spring-security-ldap,unboundid-ldapsdk · a <version> line added: 0 · <scope>test</scope> added: 1 · Boot's LDAP starter in after/'s POMs: 0" in t,
      "no migration; spring-security-ldap + unboundid (test), versions from Boot, no starter", f, s)
    F('TiffinBoxDirectory: @Profile("ldap") 1 · bind factory 1 · comparison factory 0 · user DN pattern setUserDnPatterns("uid={0},ou=people") · groups DefaultLdapAuthoritiesPopulator(directory, "ou=groups") setGroupSearchFilter("(member={0})")' in t
      and "TiffinBoxSecurity: the wiring line 1 · an AuthenticationProvider @Bean in src/main: 0" in t, "the directory: profile ldap, BIND, uid={0},ou=people, groups ou=groups; wired by http.authenticationManager", f, s)
    F("DirectoryLoginTest: tests 4 · Asha's directory password differs from her table's: 1 · NoDirectoryByDefaultTest: tests 1" in t, "the distinguishing tests: 4 + 1, Asha's directory password differs", f, s)
    F("broken = pcompare's TiffinBoxDirectory.java yes · solution = after/'s yes · refused noop-ldif = pcompare's yes (its store: noop)" in t, "the exercise's files are the trees' files", f, s)
    F("the committed OpenAPI document: md5 before = after: yes" in t, "the OpenAPI document unchanged", f, s)
    F("its POM's organization: Ping Identity Corporation · licences offered 4: Apache License, Version 2 | GNU General Public License version 2 (GPLv2) | GNU Lesser General Public License version 2.1 (LGPLv2.1) | UnboundID LDAP SDK Free Use License" in t,
      "unboundid: publisher Ping Identity Corporation, four licences offered (Apache 2 among them) - read off its POM", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes · the anchor's secrets/ git-ignored: yes" in t, ".m2-demo, .harness and the anchor's secrets/ git-ignored", f, s)
CHECKS["tests"] = c_tests
PLANTS += [("tests", r"^(   tiffinbox-web: tests )124( · failures 0 · errors 0)$", r"\g<1>123\2"),
           ("tests", r"(after 177 · lines different 2 · unboundid in after/: )0", r"\g<1>1"),
           ("tests", r"^   joined: spring-ldap-core-4\.1\.3\.jar$", "   joined: unboundid-ldapsdk-7.0.6.jar"),
           ("tests", r"(DirectoryLoginTest\.theTablesPasswordNoLongerSignsAshaIn: )ok", r"\g<1>RED")]

def sec(t, head):
    m = re.search(rf"^== {re.escape(head)}.*\n((?:(?!^== ).*\n?)*)", t, re.M); return m.group(1) if m else ""
def who(name, auth, token, principal, rm="false", fa="true"):
    return '{"name":"%s","authorities":"%s","token":"%s","principal":"%s","rememberMe":%s,"fullyAuthenticated":%s}' % (name, auth, token, principal, rm, fa)
WA = who("Asha", "[FACTOR_PASSWORD,OWNER]", "UsernamePasswordAuthenticationToken", "LdapUserDetailsImpl")
WR = who("Ravi", "[CUSTOMER,FACTOR_PASSWORD]", "UsernamePasswordAuthenticationToken", "LdapUserDetailsImpl")
def fivelines(t, mode):
    return re.findall(rf"^   \[{re.escape(mode)}\] (Asha|Ravi)(?: \(the directory's password\)|, a wrong password,) [^\n]*? -> (\d+) ", t, re.M)
def c_directory(t, f, s):
    F(t.count("LDAP listening on 1389 · entries 7 · base dc=tiffinbox,dc=local · groups 2 · people 2") == 2, "server: entries 7, groups 2, people 2 (both stores)", f, s)
    F("eclipse-temurin@sha256:fcd7fd7b387f…" in t and t.count("published: 1389/tcp -> 127.0.0.1:21535") == 2 and t.count("127.0.0.1 only: yes") == 2, "server: the image by digest, published on 127.0.0.1 only", f, s)
    F("the LDIF (clear): entries 7 · people 2 (Asha, Ravi) · groups 2 (cn=owner: Asha, cn=customer: Ravi) · userPassword stored as the password as is (no {id} prefix) · mode 600 · under secrets/: yes" in t
      and "the LDIF (bcrypt): entries 7" in t and "userPassword stored as {bcrypt}$2a$10$<53> · mode 600" in t, "server: the LDIF 600 under secrets/, clear and {bcrypt}", f, s)
    b = sec(t, "bind:")
    F("The following 2 profiles are active: \"ldap\", \"receipt\"" in b and "the generated-password line 0" in b, "bind: the ldap profile, no generated password", f, s)
    F(fivelines(b, "bind") == [("Asha", "200"), ("Asha", "200"), ("Ravi", "403"), ("Ravi", "200"), ("Asha", "401")] and WA in b and WR in b,
      "bind: Asha 200 [FACTOR_PASSWORD,OWNER] LdapUserDetailsImpl, /revenue 200; Ravi /revenue 403, whoami [CUSTOMER,FACTOR_PASSWORD]; wrong 401", f, s)
    F(re.search(r"Asha with her TABLE password \(the config tree's\), GET /revenue -> 401 ", b) is not None, "bind: Asha's TABLE password -> 401 (the directory answered)", f, s)
    F("[directory] 2x BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=success" in b and "[directory] 2x BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=invalid credentials" in b
      and "[directory] 2x BIND dn=uid=Ravi,ou=people,dc=tiffinbox,dc=local result=success" in b
      and "2x SEARCH base=ou=groups,dc=tiffinbox,dc=local filter=(member=uid=Asha,ou=people,dc=tiffinbox,dc=local)" in b, "bind: the directory's log - Asha 2 binds ok + 2 refused (wrong, the table's), Ravi 2 ok; a group search per success", f, s)
    a = sec(t, "actuator (RED #168)")
    F("POST /login (form, the directory's password) -> status 302 · Location: http://127.0.0.1:<port>/" in a and WA in a, "actuator: the form sign-in with the directory's password -> 302 /, LdapUserDetailsImpl [FACTOR_PASSWORD,OWNER]", f, s)
    F("the exact Location: http://127.0.0.1:<port>/login/totp?factor.type=totp&factor.reason=missing" in a, "actuator (RED #168): the LDAP session is sent to the CODE page (FACTOR_TOTP missing)", f, s)
    F(re.search(r"POST /login/totp -> status 302 · Location: http://127\.0\.0\.1:<port>/actuator/prometheus\?continue", a) is not None
      and "GET /actuator/prometheus -> status 200 · '# TYPE' present: true" in a and who("Asha", "[FACTOR_PASSWORD,FACTOR_TOTP,OWNER]", "UsernamePasswordAuthenticationToken", "LdapUserDetailsImpl") in a,
      "actuator: unit 12's code -> the Actuator 200, [FACTOR_PASSWORD,FACTOR_TOTP,OWNER], still the directory's principal", f, s)
    o = sec(t, "offered:")
    F("anonymous GET /login -> 200 2290 · a remember-me checkbox: 1 · the one-time-code form (/ott/generate): 1 · the passkey button: 1" in o,
      "offered: the sign-in page under the profile still shows the remember-me checkbox, the one-time-code form and the passkey button", f, s)
    F("the remember-me field ticked) -> status 302 · Location: http://127.0.0.1:<port>/ · cookies set: JSESSIONID [; Path=/; HttpOnly ] remember-me [; Expires=<date>; Max-Age=<n>; Path=/; HttpOnly ]" in o,
      "offered: remember-me=on -> a remember-me cookie IS set", f, s)
    F("a NEW client with only that remember-me cookie: GET /probe/whoami:  (status 401)" in o and "Remember-me cookie accepted: 2 · No AuthenticationProvider found for RememberMeAuthenticationToken: 2 · cookie cancelled: 2" in o,
      "offered: the cookie alone -> 401: the cookie is accepted, but the directory's AuthenticationManager has no provider for a remember-me token", f, s)
    F("POST /ott/generate (username Asha) -> status 302 · Location: http://127.0.0.1:<port>/login/ott" in o
      and "GET /receipt/outbox/Asha -> 200 · the code: 36 characters, UUID shape: yes" in o
      and "a NEW client: POST /login/ott with that code -> status 302 · Location: http://127.0.0.1:<port>/login?error · GET /probe/whoami:  (status 401)" in o
      and "OneTimeTokenAuthenticationFilter: Failed to process authentication request org.springframework.security.authentication.ProviderNotFoundException: No AuthenticationProvider found for org.springframework.security.authentication.ott.OneTimeTokenAuthenticationToken" in o,
      "offered: the one-time code is generated and delivered, but its submit reaches no provider (ProviderNotFoundException) -> /login?error, 401", f, s)
    F("the directory-signed-in Asha's POST /webauthn/register/options -> status 200" in o, "offered: the passkey registration options answer 200 to the directory-signed-in Asha", f, s)
    c = sec(t, "compare: pcompare")
    F(fivelines(c, "compare-clear") == [("Asha", "500"), ("Asha", "500"), ("Ravi", "500"), ("Ravi", "500"), ("Asha", "500")], "compare (clear store): 500 x5", f, s)
    F("java.lang.IllegalArgumentException: Given that there is no default password encoder configured, each password must have a password encoding prefix" in c, "compare: the IllegalArgumentException's line", f, s)
    F("BIND dn=" not in c and "3x SEARCH base=uid=Asha,ou=people,dc=tiffinbox,dc=local filter=(objectClass=*) attributes=" in c,
      "compare: no BIND at all - TiffinBox read Asha's entry (every attribute, userPassword with it) and checked it itself", f, s)
    cb = sec(t, "compare on the {bcrypt} store")
    F(fivelines(cb, "compare-bcrypt") == [("Asha", "200"), ("Asha", "200"), ("Ravi", "403"), ("Ravi", "200"), ("Asha", "401")] and WA in cb and WR in cb and "BIND dn=" not in cb
      and "1x COMPARE dn=uid=Asha,ou=people,dc=tiffinbox,dc=local attribute=userPassword" in cb, "compare ({bcrypt} store): 200 / 200 / 403 / 200 / 401, no BIND; the wrong password falls through to one LDAP COMPARE", f, s)
    x = sec(t, "crossed:")
    F(fivelines(x, "crossed") == [("Asha", "401")] * 2 + [("Ravi", "401")] * 2 + [("Asha", "401")] and "this test server compares the bytes it holds" in t, "crossed: bind on {bcrypt} -> 401 x5, labelled", f, s)
    F("result=success" not in x
      and "3x BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=invalid credentials" in x and "2x BIND dn=uid=Ravi,ou=people,dc=tiffinbox,dc=local result=invalid credentials" in x,
      "crossed: the directory refused all 5 binds (invalid credentials)", f, s)
    F(t.count("at least 10 taken: yes") == 2 and t.count("OUTBOUND endpoints seen in the samples: 0") == 2 and t.count("socket rows by kind, summed over the samples: tcp inbound:1389 present, tcp listening/unconnected present\n") == 2 and "PLANT (one TCP + one UDP connection from inside the container to host.docker.internal:21534): COUNTED tcp 1 · udp 1 (<host-gateway>:21534)" in t,
      "seal: 0 outbound in both containers' samples (TCP and UDP); the planted TCP and UDP connections counted", f, s)
    F(t.count("containers named c10u14-* left 0") == 2 and re.search(r"volumes 315 -> 315 · images 10 -> 10", t) is not None, "rm -fv: 0 containers left, volumes 315 -> 315, images 10", f, s)
    F(re.search(r"MiB|GiB|KiB", t) is None, "no memory figure in a capture line (per-run, README range)", f, s)
CHECKS["directory"] = c_directory
PLANTS += [("directory", r"(\[compare-clear\] Asha \(the directory's password\) GET /probe/whoami -> )500", r"\g<1>200"),
           ("directory", r"the exact Location: http://127\.0\.0\.1:<port>/login/totp", "the exact Location: http://127.0.0.1:<port>/login"),
           ("directory", r"COUNTED tcp 1", "COUNTED tcp 0"),
           ("directory", r"(\[crossed\] Asha \(the directory's password\) GET /revenue -> )401", r"\g<1>200")]
def c_default(t, f, s):
    d = sec(t, "default: after/'s jar")
    F("No active profile set" in d and re.search(r'GET /probe/directory -> 200 [^\n]*"contextSources":"\[\]","bootLdapAutoConfigurationOnClassPath":false,"springSecurityLdapOnClassPath":true,"unboundidOnClassPath":false', d) is not None,
      "default: no profile, 0 context sources; Boot's LDAP auto-configuration not on the class path; spring-security-ldap is; unboundid is not", f, s)
    F(re.search(r"\[default\] Asha \(the table's password\) GET /revenue -> 200", d) is not None, "default: the table still signs Asha in (200)", f, s)
    p = sec(t, "default with Boot's LDAP starter")
    F(re.search(r'GET /probe/directory -> 200 [^\n]*"contextSources":"\[ldapContextSource:LdapContextSource\]","bootLdapAutoConfigurationOnClassPath":true', p) is not None,
      "pstarter: Boot's starter builds ldapContextSource (LdapContextSource) in the default run", f, s)
    F(re.search(r"\[pstarter\] Asha \(the table's password\) GET /revenue -> 200", p) is not None, "pstarter: the start does not need a directory; the table still answers", f, s)
CHECKS["default"] = c_default
PLANTS += [("default", r'"contextSources":"\[\]"', '"contextSources":"[ldapContextSource:LdapContextSource]"'), ("default", r"\[ldapContextSource:LdapContextSource\]\",\"bootLdap", '[]","bootLdap')]
def c_surfaces(t, f, s):
    F(re.search(r"the seven: before ([0-9a-f]{32}) · after \1 · lines different 0", t) is not None and "the seven: before b9cdee100ab14504bef69cd64de9d0fe" in t, "the seven: 0 moved (b9cdee10)", f, s)
    F(re.search(r"the old surface: before ([0-9a-f]{32}) \(13 requests\) · after \1 \(13 requests\) · lines different 0", t) is not None, "the old surface: 0 moved", f, s)
    F("the pages: lines different 0" in t and "body md5 92d92b944818e52d9eac5a4463a5ed5e" in t and "body md5 1073b51db599ca5a419d5ad6bcdcbeae" in t, "the pages: 0 moved (92d92b94 / 1073b51d)", f, s)
    F("before 21536 b68ff1b3a4c0ffcf27ca22ea2d3d745f · after start A 21530 b68ff1b3a4c0ffcf27ca22ea2d3d745f · start B 21532 b68ff1b3a4c0ffcf27ca22ea2d3d745f · A and B EQUAL · before and A EQUAL" in t,
      "Course 9's API surface: 0 moved, b68ff1b3 on three starts", f, s)
    F("the Actuator rows: lines different 0" in t, "the Actuator rows: 0 moved", f, s)
    F(re.search(r"the sign-in page \(anonymous GET /login, the CSRF fields masked\): before 200 (\d+) · after 200 \1 · lines different 0", t) is not None, "the sign-in page: 0 moved", f, s)
CHECKS["surfaces"] = c_surfaces
PLANTS += [("surfaces", r"A and B EQUAL", "A and B DIFFERENT"), ("surfaces", r"the Actuator rows: lines different 0", "the Actuator rows: lines different 2")]
def c_exercise(t, f, s):
    F("(11 words)" in t, "the exercise line: 11 words", f, s)
    for sh in ("bash", "zsh -f"):
        parts = t.split(f"-- {sh} exercise/check.sh <after> 21538 <run> ")[1:]
        b = {p.split("\n")[0].strip(): p.split("\n-- ")[0] for p in parts}
        V = {"exercise", "solution", "refused/noop-ldif"}
        F(set(b) == V, f"{sh}: three variants", f, s)
        if set(b) != V: continue
        F("Asha (the directory's password) GET /revenue -> 500" in b["exercise"] and "FAIL: comparison on a clear store" in b["exercise"] and "exit 1" in b["exercise"], f"{sh}: broken FAILs - 500", f, s)
        F("Asha (the directory's password) GET /revenue -> 200" in b["solution"] and re.search(r"BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=success: [1-9]", b["solution"]) and "PASS:" in b["solution"] and "exit 0" in b["solution"],
          f"{sh}: the solution PASSes - 200 and the directory checked the password (a successful BIND as Asha)", f, s)
        F("Asha (the directory's password) GET /revenue -> 200" in b["refused/noop-ldif"] and "BIND dn=uid=Asha,ou=people,dc=tiffinbox,dc=local result=success: 0" in b["refused/noop-ldif"]
          and "FAIL: {noop} in the LDIF" in b["refused/noop-ldif"] and "exit 1" in b["refused/noop-ldif"], f"{sh}: refused by name - {{noop}} in the LDIF: 200, but no BIND as Asha (TiffinBox read the password)", f, s)
CHECKS["exercise"] = c_exercise
PLANTS += [("exercise", r"FAIL: \{noop\} in the LDIF", "PASS: {noop} in the LDIF"), ("exercise", r"\(11 words\)", "(26 words)")]
def c_plants(t, f, s):
    F(re.search(r"chk14 plants: \d+ refused · 0 passed", t) is not None, "every chk14 plant refused", f, s)
    F(t.count("PASSED - the gate cannot refuse it") == 0 and t.count("refused (") >= 11 and "near miss (unit 14's masked shapes, the all-zero UUID, a lower-case md5, the test's Java label): passed" in t
      and "the RFC 4648 alphabet kept: yes" in t and "a Basic header -> masked" in t and "an LDIF userPassword with a clear value: refused" in t, "the gate's 11 plants refused (5 LDAP-shaped), the near miss passed, the mask controls held", f, s)
CHECKS["plants"] = c_plants

HASH = re.compile(r'@[0-9a-f]{4,8}\b')
BCX = re.compile(r'(\$2[aby]\$[0-9]{2}\$)[./A-Za-z0-9]{53}')

def ip4(h): return ".".join(str(int(h[i:i + 2], 16)) for i in (6, 4, 2, 0))
def ip6(h):
    words = [h[i:i + 8] for i in range(0, 32, 8)]; b = "".join(w[6:8] + w[4:6] + w[2:4] + w[0:2] for w in words)
    if b.startswith("00000000000000000000ffff"): return ip4(b[30:32] + b[28:30] + b[26:28] + b[24:26])
    return ":".join(b[i:i + 4] for i in range(0, 32, 4))
def sockets(text):
    """(proto, local ip, local port, remote ip, remote port, state) per row of /proc/net/{tcp,tcp6,udp,udp6} concatenated."""
    out = []; proto = None
    for line in text.splitlines():
        if line.strip().startswith("sl"): proto = None; continue
        m = re.match(r"\s*\d+: ([0-9A-F]+):([0-9A-F]{4}) ([0-9A-F]+):([0-9A-F]{4}) ([0-9A-F]{2})", line)
        if not m: continue
        la, lp, ra, rp, st = m.groups(); v6 = len(la) == 32
        out.append((v6, (ip6 if v6 else ip4)(la), int(lp, 16), (ip6 if v6 else ip4)(ra), int(rp, 16), st))
    return out
def kinds(text, port):
    """Each row classified; the protocol is read from the block it sits in (tcp, tcp6, udp, udp6 in that order of cat)."""
    res = []; blocks = re.split(r"(?m)^\s*sl\s.*$", text)[1:]
    names = ["tcp", "tcp6", "udp", "udp6"]
    for i, blk in enumerate(blocks):
        proto = names[i] if i < 4 else "?"
        for v6, li, lp, ri, rp, st in sockets("  sl\n" + blk):
            loop = ri.startswith("127.") or ri == "0000:0000:0000:0000:0000:0000:0000:0001"
            zero = rp == 0 and set(ri.replace(".", "").replace(":", "")) <= {"0"}
            k = "listening/unconnected" if zero else ("inbound:%d" % port if lp == port else ("loopback" if loop else "OUTBOUND"))
            res.append((proto.rstrip("6"), k, f"{ri}:{rp}"))
    return res
def seal(d, port):
    port = int(port); ss = sorted(glob.glob(os.path.join(d, "s-*.txt")), key=lambda p: int(re.search(r"s-(\d+)", p).group(1)))
    by = {}; outs = set(); n = 0
    for p in ss:
        t = open(p).read()
        if "sl" not in t: continue
        n += 1
        for proto, k, ep in kinds(t, port):
            by[(proto, k)] = by.get((proto, k), 0) + 1
            if k == "OUTBOUND": outs.add(f"{proto} {ep}")
    print(f"samples of /proc/net/tcp, tcp6, udp, udp6 inside the container, every ~0.3 s from its start to its removal: at least 10 taken: {'yes' if n >= 10 else 'NO'} "
          f"(the count is a per-run figure - written to standard error, never to a capture) · protocols read: tcp, udp")
    print(f"samples {n}", file=sys.stderr)
    print("socket rows by kind, summed over the samples: " + (", ".join(f"{p} {k} {'present' if v else 0}" for (p, k), v in sorted(by.items())) or "none"))
    print(f"OUTBOUND endpoints seen in the samples: {len(outs)}" + (f" ({', '.join(sorted(outs))})" if outs else ""))
    pl = os.path.join(d, "plant.txt")
    if os.path.exists(pl):
        k = kinds(open(pl).read(), port); tcp = sum(1 for p, kk, e in k if kk == "OUTBOUND" and p == "tcp"); udp = sum(1 for p, kk, e in k if kk == "OUTBOUND" and p == "udp")
        eps = sorted({re.sub(r"^(\d+\.\d+\.\d+\.\d+):", r"<host-gateway>:", e) for p, kk, e in k if kk == "OUTBOUND"})
        print(f"PLANT (one TCP + one UDP connection from inside the container to host.docker.internal:21534): {'COUNTED' if tcp and udp else 'NOT COUNTED'} tcp {tcp} · udp {udp} ({', '.join(eps)})")

# EV14-FIX (RED #189): the sign-in page's remember-me checkbox, counted whatever its quotes. Spring Security 7.1.3's generated page
# renders it <input type='checkbox' name='remember-me'/> (single quotes; the page's other fields are double-quoted), so a grep for
# name="remember-me" read 0 on a page that shows the box. An element counts when it is an <input> whose type is checkbox AND whose
# name is remember-me, each value in double quotes, single quotes or none. Every count runs its plants on the real body first; a plant
# that does not hold replaces the number with PLANT FAILED, so the capture line (and chk14's check of it) can fail.
CB_MEASURED = 1   # EV14-FIX step 1, 2026-12-03: the anchor's anonymous GET /login, the ldap profile and the default run, 2290 bytes each
TAG = re.compile(r"<input\b[^>]*>", re.I)
ATTR = re.compile(r"""([A-Za-z_:][-A-Za-z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`/]+))""")
def attrs(tag): return {m.group(1).lower(): next(g for g in m.groups()[1:] if g is not None) for m in ATTR.finditer(tag)}
def is_cb(tag): a = attrs(tag); return a.get("type", "").lower() == "checkbox" and a.get("name") == "remember-me"
def checkbox_count(body): return sum(1 for m in TAG.finditer(body) if is_cb(m.group(0)))
def checkbox_plants(body):
    """(plant, read, wanted) per plant on the real body: the box removed reads 0, the box double-quoted reads 1, its type or its name
    changed reads 0 (the count anchors on both), the real body reads what step 1 measured."""
    cbs = [m.group(0) for m in TAG.finditer(body) if is_cb(m.group(0))]
    gone = TAG.sub(lambda m: "" if is_cb(m.group(0)) else m.group(0), body)
    dq = gone + '<input type="checkbox" name="remember-me"/>'
    if cbs: dq = body.replace(cbs[0], re.sub(r"'([^']*)'", r'"\1"', cbs[0]), 1)
    def swap(k, v):
        if not cbs: return gone
        return body.replace(cbs[0], ATTR.sub(lambda m: f"{m.group(1)}='{v}'" if m.group(1).lower() == k else m.group(0), cbs[0]), 1)
    return [("the checkbox removed", checkbox_count(gone), 0), ("the checkbox double-quoted", checkbox_count(dq), 1),
            ("its type text", checkbox_count(swap("type", "text")), 0), ("its name remember-me-not", checkbox_count(swap("name", "remember-me-not")), 0),
            ("the real body", checkbox_count(body), CB_MEASURED)]
def checkbox(path):
    body = open(path, encoding="utf-8", errors="replace").read()
    bad = [f"{p} reads {r}, wanted {w}" for p, r, w in checkbox_plants(body) if r != w]
    print(f"PLANT FAILED ({'; '.join(bad)})" if bad else checkbox_count(body))

def norm(m):
    m = re.sub(r'"[A-F0-9]{32}"', '"<session>"', m)
    return re.sub(r"(127\.0\.0\.1|localhost):[0-9]{4,5}", r"\1:<port>", m)

def firstfail(tree):
    for x in sorted(glob.glob(os.path.join(tree, "tiffinbox-web", "target", "surefire-reports", "TEST-*.xml"))):
        for tc in ET.parse(x).getroot().iter("testcase"):
            for k in ("failure", "error"):
                el = tc.find(k)
                if el is not None:
                    m = " ".join(l.strip() for l in (el.get("message") or el.get("type") or "").splitlines() if l.strip())
                    m = norm(re.sub(r"[0-9a-f]{8}-[0-9a-f-]{27}", "<id>", HASH.sub("@<hash>", BCX.sub(r"\1<53>", m))))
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
            if fa + e: redl.append(f"     red class {r.get('name').split('.')[-1]}: {fa + e} of {n}")
        print(f"   {mod}: tests {T} · failures {Fa} · errors {E}")
        for l in redl: print(l)

def tests_of(tree, c):
    xs = glob.glob(os.path.join(tree, "tiffinbox-web", "target", "surefire-reports", f"TEST-*.{c}.xml"))
    if not xs: print(f"     {c}: no report"); return
    for name, bad in sorted((tc.get("name"), tc.find("failure") is not None or tc.find("error") is not None) for tc in ET.parse(xs[0]).getroot().iter("testcase")):
        print(f"     {c}.{name}: {'RED' if bad else 'ok'}")

def selftest(d):
    ok = bad = 0
    for name, rx, rep in PLANTS:
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk14 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk14 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk14 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - {n for n, _, _ in PLANTS} - {"plants"})
    if missing: bad += 1; print(f"  chk14: checks without a plant: {missing}")
    print(f"  chk14 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK14_DEV"): print(f"  chk14 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk14 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk14 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
    elif a[0] == "tests-of": tests_of(a[1], a[2])
    elif a[0] == "firstfail": firstfail(a[1])
    elif a[0] == "seal": seal(a[1], a[2])
    elif a[0] == "checkbox": checkbox(a[1])
