"""c10-unit19/harness/chk19.py — unit 19's capture checks (python3 -I -B; no third-party module).
  chk19.py check NAME FILE   every check of capture NAME over FILE (the masked body); exit 1 on the first red one
  chk19.py selftest DIR      each check run on a PLANTED copy of its capture (DIR/NAME.m) — each plant must turn its check red, and the
                             unplanted capture must be green; prints one line per check
  chk19.py plantself FILE    the plants capture's own check on a planted copy of it
  chk19.py numbers DIR       every number the script may say, derived from the captures (never typed)
Each check can fail AND tells its capture apart: the plant changes exactly the fact the check reads."""
import os, re, sys

M = re.M


def line(t, prefix):
    m = re.search(r"^" + re.escape(prefix) + r".*$", t, M)
    return m.group(0) if m else ""


def has(t, rx):
    return bool(re.search(rx, t, M))


def rep(t, old, new):
    return t.replace(old, new, 1) if old in t else t + "\n#PLANT-NOT-APPLIED"


def hashrows(t, after):
    """the hash rows under the '-- the hashes <after>' heading, up to its '   hashes: N' line"""
    m = re.search(r"^-- the hashes " + re.escape(after) + r".*\n((?:   (?!hashes:).*\n)*)   hashes: ([0-9]+)$", t, M)
    return (m.group(1).splitlines(), int(m.group(2))) if m else ([], -1)


def row(rows, label):
    r = [x for x in rows if x.startswith("   " + label + " · ")]
    return r[0] if len(r) == 1 else ""


WEB0 = r"Tests run: 126, Failures: 0, Errors: 0, Skipped: 0\|Tests run: 6, Failures: 0, Errors: 0, Skipped: 0"
PT = "tag:tiffinbox.example,2026:session-store-not-indexed"
P409 = ('409 · application/problem+json · body JSON {detail: "no session store indexed by principal name on this run", instance: '
        '"/account/sessions/end-all", status: 409, title: "No indexed session store", type: "' + PT + '"}')

CHECKS = {
    "build": [
        ("both builds exit 0 with 0 downloads; after/'s suite web 126 / client 6, 0 failures; SessionsEndAllTest 2 green",
         lambda t: has(t, r"^after/ build .*: exit 0 · Downloading 0 · tests per module: " + WEB0 + r" · BUILD SUCCESS$") and has(t, r"^before/ build .*: exit 0 · Downloading 0 ·")
         and has(t, r"^SessionsEndAllTest in after/'s build: 2 tests, 0 failures, 0 errors · OpenApiSpecTest: 1 test, 0 failures ·"),
         lambda t: rep(t, "Tests run: 126, Failures: 0", "Tests run: 126, Failures: 2")),
        ("before/ = unit 17's after (git), after/ = the working c10-tiffinbox, byte for byte",
         lambda t: has(t, r"^before/ = HEAD:c10-unit17/after \(1a0ee19d[0-9a-f]{32}\) byte for byte: yes$") and has(t, r"^after/ = the working c10-tiffinbox byte for byte: yes$"),
         lambda t: rep(t, "the working c10-tiffinbox byte for byte: yes", "the working c10-tiffinbox byte for byte: no")),
        ("the edit set: 5 files, nothing removed (the profile, the route, the test, the IT, the document)",
         lambda t: has(t, r"^before -> after \(diff -ruN\): 5 files · \+[0-9]+ / -0 lines: ") and all(f in line(t, "before -> after (diff -ruN):") for f in (
             "application-redis-session.yaml", "TiffinBoxSessions.java", "SessionsEndAllTest.java", "SessionsEverywhereIT.java", "openapi/tiffinbox.json")),
         lambda t: rep(t, "): 5 files", "): 7 files")),
        ("the route with its own problem type; repository-type indexed after, none before; application.yaml unchanged",
         lambda t: has(t, r'^the route in after/: @PostMapping\("/account/sessions/end-all"\) 1 · its problem type: ' + re.escape(PT) + r' · its title: "No indexed session store" · before/: 0 file$')
         and has(t, r"^repository-type in application-redis-session\.yaml: before/ none · after/ repository-type: indexed · its exclusion names: 10 \(before/ 10\) · application\.yaml unchanged: yes$"),
         lambda t: rep(t, "after/ repository-type: indexed", "after/ repository-type: default")),
        ("the IT: one test on redis-session, its Redis on 21895, the block 21890-21895",
         lambda t: has(t, r'^the new tests: SessionsEndAllTest @Test 2 · SessionsEverywhereIT @Test 1, @ActiveProfiles\("redis-session"\) 1, its Redis bound on 21895 · the IT block\'s ports in after/: 21890 21891 21892 21893 21894 21895$'),
         lambda t: rep(t, "its Redis bound on 21895", "its Redis bound on 21995")),
        ("the OpenAPI document +1 path (the route, 200 and 409 documented), none gone",
         lambda t: (lambda m: bool(m) and int(m.group(2)) == int(m.group(1)) + 1)(re.search(r"^the OpenAPI document: paths before/ ([0-9]+) → after/ ([0-9]+) · the path that joined: /account/sessions/end-all · its documented answers: 200 409 · paths gone: 0$", t, M)),
         lambda t: rep(t, "its documented answers: 200 409", "its documented answers: 200")),
        ("no probe switch, no draft mark, no reader in after/; BOOT-INF/lib unchanged",
         lambda t: has(t, r"^a probe switch or draft mark in after/ \(ProbeS3, probe\.<switch>, DRAFT\): 0 · the reader in after/ \(Read19\): 0$")
         and has(t, r"^BOOT-INF/lib: before/ ([0-9]+) jars → after/ \1 · joined: 0 · left: 0$"),
         lambda t: rep(t, "DRAFT): 0 ·", "DRAFT): 2 ·")),
    ],
    "default": [
        ("the default run: Ravi signs in 302 /, JSESSIONID, Tomcat's session read at both ends (S10.85, S10.80)",
         lambda t: has(t, r"^sign-in as Ravi: 302 → <host>/ · cookies in the jar: JSESSIONID · ") and "session-class=org.apache.catalina.session.StandardSessionFacade" in line(t, "whoami (the server's end): 200 principal=Ravi")
         and "the client's JSESSIONID md5 = the server's md5 of its session id: yes" in t,
         lambda t: rep(t, "cookies in the jar: JSESSIONID ·", "cookies in the jar: SESSION ·")),
        ("the route without the CSRF token: 403",
         lambda t: has(t, r"^POST /account/sessions/end-all WITHOUT the CSRF token: 403 · "),
         lambda t: re.sub(r"WITHOUT the CSRF token: 403", "WITHOUT the CSRF token: 409", t, count=1)),
        ("the route with the token: 409, TiffinBox's own problem (type, title, status, detail, instance), the session kept",
         lambda t: line(t, "POST /account/sessions/end-all with the token: ") == "POST /account/sessions/end-all with the token: " + P409
         and "   the problem's members: detail instance status title type" in t and line(t, "whoami after the 409").startswith("whoami after the 409 (the same jar): 200 principal=Ravi"),
         lambda t: rep(t, "status: 409, title", "status: 409, titel")),
        ("no Redis failure and no SessionRepositoryFilter in the log (S10.85)",
         lambda t: "log lines naming RedisConnectionFailureException: 0 · SessionRepositoryFilter: 0" in t,
         lambda t: rep(t, "RedisConnectionFailureException: 0 ·", "RedisConnectionFailureException: 4 ·")),
    ],
    "notindexed": [
        ("the profile without indexed: signed in with SESSION, the route answers the same 409",
         lambda t: has(t, r"^NOTINDEXED — .*--spring\.profiles\.active=redis-session .*--spring\.session\.data\.redis\.repository-type=default ")
         and has(t, r"^sign-in as Ravi: 302 → <host>/ · cookies in the jar: SESSION$") and line(t, "POST /account/sessions/end-all with the token: ") == "POST /account/sessions/end-all with the token: " + P409,
         lambda t: rep(t, "with the token: 409 ·", "with the token: 200 ·")),
        ("no principal-name index in Redis",
         lambda t: "index" not in "".join(l for l in t.splitlines() if l.startswith("   ") and "spring:session" in l) and has(t, r"^ +[0-9]+ spring:session:sessions:<session>$"),
         lambda t: t.replace("key families in Redis (ids masked):\n", "key families in Redis (ids masked):\n   1 spring:session:index:org.springframework.session.FindByIndexNameSessionRepository.PRINCIPAL_NAME_INDEX_NAME:Ravi\n", 1)),
    ],
    "endall": [
        ("the shipped profile on both JVMs (S10.81), the same passwords and remember-me key; the container loopback, removed, counts unchanged",
         lambda t: has(t, r"^ENDALL — after/'s jar twice, --spring\.profiles\.active=redis-session --spring\.data\.redis\.url=redis://127\.0\.0\.1:21582 ")
         and has(t, r"^JVM 1 on 21580 and JVM 2 on 21586: the same users' passwords \(yes\) and the same remember-me key \(yes\) · keys in Redis before any sign-in: 0$")
         and (lambda a, b: bool(a) and bool(b) and a.groups() == b.groups())(re.search(r"^volumes before: ([0-9]+) · images: ([0-9]+)$", t, M), re.search(r"^c10u19-redis removed \(rm -fv\) · containers c10u19-\*: 0 · volumes after: ([0-9]+) · images: ([0-9]+)$", t, M))
         and "--pull never) on 127.0.0.1:21582: PONG" in t and "bound on 6379 on this Mac: 0" in t,
         lambda t: rep(t, "the same remember-me key (yes)", "the same remember-me key (no)")),
        ("notify-keyspace-events read before and after the start (S10.84)",
         lambda t: has(t, r"^notify-keyspace-events: before the JVMs '' · after both started '[A-Za-z]+'$"),
         lambda t: re.sub(r"after both started '[A-Za-z]+'", "after both started ''", t, count=1)),
        ("three sign-ins 302 /, three different sessions, remember-me only in ravi2's jar",
         lambda t: len(re.findall(r"^(?:Ravi|Asha) signs in on JVM [12].*: 302 → <host>/ · cookies: ", t, M)) == 3 and "three different sessions: yes · the remember-me cookie in ravi2's jar: present (ravi1's: absent)" in t,
         lambda t: rep(t, "three different sessions: yes", "three different sessions: no")),
        ("Ravi's index: a set of 2 = ravi1 and ravi2, members shown masked; Asha's 1",
         lambda t: has(t, r"^Ravi's principal-name index: key spring:session:\S*index\S*:Ravi · TYPE set · SCARD 2 · its members \(Java-serialized strings, the id read out of each\) = ravi1 and ravi2: yes · Asha's: SCARD 1$")
         and len(re.findall(r'^     [12]\) ".*<session>"$', t, M)) == 2 and not re.search(r"[0-9a-f]{8}-[0-9a-f]{4}-", t),
         lambda t: rep(t, "= ravi1 and ravi2: yes", "= ravi1 and ravi2: no")),
        ("three hashes after the sign-ins, each with its context and expires key",
         lambda t: (lambda r: r[1] == 3 and all(("SPRING_SECURITY_CONTEXT 1 · expires key 1" in row(r[0], l)) for l in ("ravi1", "ravi2", "asha")))(hashrows(t, "after the three sign-ins")),
         lambda t: rep(t, "   hashes: 3", "   hashes: 4")),
        ("cross-JVM: ravi1's and asha's jars at JVM 2 200, no cookie 401 (S10.81)",
         lambda t: has(t, r"^-- cross-JVM \(the shipped shape\): ravi1's jar at JVM 2: 200 principal=Ravi session-md5=<m> · Set-Cookie: none · asha's jar at JVM 2: 200 principal=Asha session-md5=<m> · Set-Cookie: none · control, no cookie at JVM 2: 401 · Set-Cookie: SESSION$"),
         lambda t: rep(t, "control, no cookie at JVM 2: 401", "control, no cookie at JVM 2: 200")),
        ("all three warm right before the act (S10.17)",
         lambda t: len(re.findall(r"(?:ravi1@JVM 1|ravi2@JVM 2|asha@JVM 1) 200 principal=(?:Ravi|Asha) ", line(t, "-- warm, right before the act"))) == 3,
         lambda t: re.sub(r"(ravi2@JVM 2) 200 principal=Ravi", r"\1 401", t, count=1)),
        ("the act: without the token 403 (ravi1 still 200), with it 200 'ended 2' text/plain",
         lambda t: has(t, r"^-- Ravi on JVM 1: POST /account/sessions/end-all WITHOUT the CSRF token: 403 · .* · ravi1 right after: 200 principal=Ravi ")
         and has(t, r"^-- Ravi on JVM 1: POST /account/sessions/end-all with the token: 200 · text/plain[^·]* · body 'ended 2\\n'$"),
         lambda t: rep(t, "body 'ended 2\\n'", "body 'ended 1\\n'")),
        ("Ravi's index emptied by the act, Asha's kept",
         lambda t: "-- Ravi's principal-name index right after the act: SCARD 0 · Asha's: SCARD 1" in t,
         lambda t: rep(t, "right after the act: SCARD 0", "right after the act: SCARD 2")),
        ("every old cookie refused at BOTH JVMs (4 of 4, 401), Asha's 200 at both (S10.83)",
         lambda t: "   pairs refused (401): 4 of 4 · asha's pairs answering 200: 2 of 2" in t
         and all(len(re.findall(r"-> JVM [12]: 401 ", line(t, "   %s's old SESSION" % w))) == 2 for w in ("ravi1", "ravi2")),
         lambda t: rep(t, "pairs refused (401): 4 of 4", "pairs refused (401): 3 of 4")),
        ("the remember-me cookie alone signs Ravi back in on the JVM that minted it and not on the other",
         lambda t: has(t, r"^   ravi2's remember-me cookie alone -> JVM 2 \(the JVM it was minted on\): 200 principal=Ravi session-md5=<m> · Set-Cookie: SESSION · -> JVM 1: 401 "),
         lambda t: re.sub(r"(remember-me cookie alone -> JVM 2 \(the JVM it was minted on\)): 200 principal=Ravi", r"\1: 401", t, count=1)),
        ("a Basic client: 200 at both JVMs, no session, no cookie",
         lambda t: line(t, "   a Basic client") == "   a Basic client (Ravi's password, no cookie) -> JVM 1: 200 principal=Ravi session=none · Set-Cookie: none · -> JVM 2: 200 principal=Ravi session=none · Set-Cookie: none",
         lambda t: rep(t, "-> JVM 2: 200 principal=Ravi session=none", "-> JVM 2: 401")),
    ],
    "surface": [
        ("S10.2: before/ and after/ differ only where the route shows (the document's body and path count, the route's own line)",
         lambda t: (lambda moved: len(moved) >= 2 and all(re.search(r"(signed in GET /v3/api-docs|the OpenAPI document signed in|signed in POST /account/sessions/end-all)", m) for m in moved))(re.findall(r"^   moved: (.*)$", t, M)),
         lambda t: re.sub(r"^(   moved: .*)$", r"\1\n   moved: < anonymous GET /login: 200 · body 1 bytes masked", t, count=1, flags=M)),
        ("the document signed in: one path more after than before",
         lambda t: (lambda b, a: bool(b) and bool(a) and int(a.group(1)) == int(b.group(1)) + 1)(re.search(r"^   moved: < the OpenAPI document signed in: ([0-9]+) paths", t, M), re.search(r"^   moved: > the OpenAPI document signed in: ([0-9]+) paths", t, M)),
         lambda t: re.sub(r"^(   moved: > the OpenAPI document signed in: )([0-9]+)", lambda m: m.group(1) + str(int(m.group(2)) + 1), t, count=1, flags=M)),
        ("the default run's sign-in page and sign-in unmoved; the route's 409 on after/, 404 on before/",
         lambda t: "   anonymous GET /login: 200" in t and "   sign-in as Asha: 302 → <host>/ · cookies: JSESSIONID" in t
         and has(t, r"^   moved: > signed in POST /account/sessions/end-all with the token: 409 · application/problem\+json"),
         lambda t: rep(t, "cookies: JSESSIONID", "cookies: SESSION")),
    ],
    "exercise": [
        ("bash and zsh -f: broken FAIL (409), solution PASS, refused FAIL (ravi2 still 200)",
         lambda t: all(re.search(re.escape(f"-- {sh} exercise/check.sh <after's jar> 21588 <run> {v} 21582") + r"\n(?:(?!-- ).*\n)*?" + re.escape(want) + r".*\n   exit " + code, t)
                       for sh in ("bash", "zsh -f") for v, want, code in (("exercise", "FAIL: the end-all answered 409", "1"),
                                                                         ("solution", "PASS: one POST ended both of Ravi's sessions", "0"),
                                                                         ("refused", "FAIL: ravi2's old cookie still answers 200", "1"))),
         lambda t: t.replace("PASS: one POST ended both of Ravi's sessions", "FAIL: ravi2's old cookie still answers 200", 1)),
        ("the refused act is POST /logout; it answers 204 and ends ravi1 only",
         lambda t: t.count("refused: exercise19.yaml repository-type: default · act: POST /logout") == 2
         and len(re.findall(r"POST /logout: 204 '' · after: ravi1 401 · ravi2 200", t)) == 2,
         lambda t: t.replace("act: POST /logout", "act: POST /account/sessions/end-all")),
        ("the solution's act answered 200 'ended 2' under both shells",
         lambda t: len(re.findall(r"POST /account/sessions/end-all: 200 'ended 2' · after: ravi1 401 · ravi2 401", t)) == 2,
         lambda t: t.replace("200 'ended 2'", "200 'ended 1'")),
    ],
    "numbers": [
        ("every number derived (none missing)",
         lambda t: len(re.findall(r"^- ", t, M)) >= 14 and "None" not in t and "?" not in t,
         lambda t: t.replace("- ", "- None ", 1)),
    ],
    "plants": [
        ("every check's plant turned it red",
         lambda t: len(re.findall(r"^  red   ", t, M)) == sum(len(v) for k, v in CHECKS.items() if k != "plants") and "GREEN" not in t,
         lambda t: t.replace("  red   ", "  GREEN ", 1)),
    ],
}


def numbers(d):
    r = lambda n: open(os.path.join(d, n + ".m"), encoding="utf-8").read()
    b, df, ni, ea, su, xr = (r(n) for n in ("build", "default", "notindexed", "endall", "surface", "exercise"))
    g = lambda rx, s, i=1: re.search(rx, s, M).group(i)
    out = []
    out.append("- after/'s suite: web %s / client %s, 0 failures (SessionsEndAllTest %s)" % (tuple(re.findall(r"Tests run: ([0-9]+), Failures: 0", line(b, "after/ build"))[:2]) + (g(r"SessionsEndAllTest in after/'s build: ([0-9]+) tests", b),)))
    out.append("- the edit set: %s files, +%s / -%s lines" % tuple(g(r"\(diff -ruN\): ([0-9]+) files · \+([0-9]+) / -([0-9]+)", b, i) for i in (1, 2, 3)))
    out.append("- the OpenAPI document: %s → %s paths (+%d), the new path's answers: %s" % (g(r"paths before/ ([0-9]+) →", b), g(r"→ after/ ([0-9]+) ·", b), int(g(r"→ after/ ([0-9]+) ·", b)) - int(g(r"paths before/ ([0-9]+) →", b)), g(r"its documented answers: ([0-9 ]+) ·", b)))
    out.append("- the IT's Redis port: %s" % g(r"its Redis bound on ([0-9]+)", b))
    out.append("- default run: end-all without the token %s, with it %s (%s)" % (g(r"WITHOUT the CSRF token: ([0-9]{3})", df), g(r"^POST /account/sessions/end-all with the token: ([0-9]{3})", df), g(r'title: "([^"]+)"', df)))
    out.append("- redis-session without indexed: end-all %s" % g(r"with the token: ([0-9]{3})", ni))
    out.append("- notify-keyspace-events: before '%s' → after start '%s'" % (g(r"before the JVMs '([A-Za-z]*)'", ea), g(r"after both started '([A-Za-z]*)'", ea)))
    out.append("- Ravi's index: SCARD %s before the act → %s after (Asha's %s)" % (g(r"principal-name index: key .* SCARD ([0-9]+) · its members", ea), g(r"right after the act: SCARD ([0-9]+)", ea), g(r"right after the act: SCARD [0-9]+ · Asha's: SCARD ([0-9]+)", ea)))
    out.append("- session hashes: %s after the sign-ins, %s right after the act, %s at the end" % (hashrows(ea, "after the three sign-ins")[1], hashrows(ea, "right after the act")[1], hashrows(ea, "at the end")[1]))
    out.append("- the act: without the token %s; with it %s %s" % (g(r"WITHOUT the CSRF token: ([0-9]{3})", ea), g(r"POST /account/sessions/end-all with the token: ([0-9]{3})", ea), g(r"body '(ended [0-9]+)\\n'", ea)))
    out.append("- old cookies refused: %s of 4 pairs (401); Asha's: %s of 2 pairs 200" % (g(r"pairs refused \(401\): ([0-9]+) of 4", ea), g(r"asha's pairs answering 200: ([0-9]+) of 2", ea)))
    rr = hashrows(ea, "right after the act")[0]
    out.append("- right after the act: ravi1's hash '%s' · ravi2's hash '%s'" % (re.sub(r" · HKEYS .*| · md5:.*", "", row(rr, "ravi1")).strip(), re.sub(r" · HKEYS .*| · md5:.*", "", row(rr, "ravi2")).strip()))
    out.append("- remember-me alone: JVM 2 (minted) %s · JVM 1 %s" % (g(r"remember-me cookie alone -> JVM 2 \(the JVM it was minted on\): ([0-9]{3}(?: principal=[A-Za-z]+)?)", ea), g(r"remember-me cookie alone -> JVM 2 .* · -> JVM 1: ([0-9]{3})", ea)))
    out.append("- Basic client: JVM 1 %s · JVM 2 %s" % (g(r"a Basic client .* -> JVM 1: ([0-9]{3} principal=[A-Za-z]+ session=[a-z]+)", ea), g(r"a Basic client .* -> JVM 2: ([0-9]{3} principal=[A-Za-z]+ session=[a-z]+)", ea)))
    out.append("- surface (S10.2): %s lines moved, the document %s → %s paths signed in" % (g(r"lines different: ([0-9]+)", su), g(r"moved: < the OpenAPI document signed in: ([0-9]+) paths", su), g(r"moved: > the OpenAPI document signed in: ([0-9]+) paths", su)))
    out.append("- the exercise line: %s words" % g(r"[(]([0-9]+) words[)]", xr))
    return "\n".join(out)


def main():
    cmd = sys.argv[1]
    if cmd == "check":
        n, f = sys.argv[2], sys.argv[3]; t = open(f, encoding="utf-8").read()
        bad = [d for d, fn, _ in CHECKS[n] if not fn(t)]
        for d in bad:
            print(f"  ✗ {n}: {d}")
        print(f"  chk19 {n}: {len(CHECKS[n]) - len(bad)} / {len(CHECKS[n])} checks green")
        sys.exit(1 if bad else 0)
    if cmd == "selftest":
        d = sys.argv[2]; bad = 0
        for n, cs in CHECKS.items():
            if n == "plants":
                continue
            t = open(os.path.join(d, n + ".m"), encoding="utf-8").read()
            for desc, fn, plant in cs:
                p = plant(t)
                red = fn(t) and p != t and not fn(p)
                bad += not red
                print(f"  {'red  ' if red else 'GREEN'} {n} · {desc}")
        tot = sum(len(v) for k, v in CHECKS.items() if k != "plants")
        print(f"  plants that turned their check red: {tot - bad} / {tot}")
        sys.exit(1 if bad else 0)
    if cmd == "plantself":
        t = open(sys.argv[2], encoding="utf-8").read(); desc, fn, plant = CHECKS["plants"][0]
        ok = fn(t) and not fn(plant(t))
        print(f"  plants check on its own planted copy: {'red' if ok else 'GREEN'}"); sys.exit(0 if ok else 1)
    if cmd == "numbers":
        print(numbers(sys.argv[2])); sys.exit(0)
    sys.exit("check NAME FILE | selftest DIR | plantself FILE | numbers DIR")


if __name__ == "__main__":
    main()
