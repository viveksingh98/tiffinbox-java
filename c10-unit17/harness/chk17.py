"""c10-unit17/harness/chk17.py — unit 17's capture checks (python3 -I -B; no third-party module).
  chk17.py check NAME FILE   every check of capture NAME over FILE (the masked body); exit 1 on the first red one
  chk17.py selftest DIR      each check run on a PLANTED copy of its capture (DIR/NAME.m) — each plant must turn its check red, and the
                             unplanted capture must be green; prints one line per check
  chk17.py plantself FILE    the plants capture's own check on a planted copy of it
  chk17.py numbers DIR       every number the script may say, derived from the captures (never typed)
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


WEB0 = r"Tests run: 124, Failures: 0, Errors: 0, Skipped: 0\|Tests run: 6, Failures: 0, Errors: 0, Skipped: 0"
SSW = r"org\.springframework\.session\.web\.http\.SessionRepositoryFilter\$SessionRepositoryRequestWrapper\$HttpSessionWrapper"

CHECKS = {
    "build": [
        ("both builds exit 0 with 0 downloads; after/'s suite web 124 / client 6, 0 failures",
         lambda t: has(t, r"^after/ build .*: exit 0 · Downloading 0 · tests per module: " + WEB0 + r" · BUILD SUCCESS$") and has(t, r"^before/ build .*: exit 0 · Downloading 0 ·"),
         lambda t: rep(t, "Tests run: 124, Failures: 0", "Tests run: 124, Failures: 3")),
        ("before/ = unit 14's after (git), after/ = the working c10-tiffinbox, byte for byte",
         lambda t: has(t, r"^before/ = HEAD:c10-unit14/after \(66b9e4a0[0-9a-f]{32}\) byte for byte: yes$") and has(t, r"^after/ = the working c10-tiffinbox byte for byte: yes$"),
         lambda t: rep(t, "the working c10-tiffinbox byte for byte: yes", "the working c10-tiffinbox byte for byte: no")),
        ("the edit set: 3 files (the POM, application.yaml, the new profile file), nothing removed",
         lambda t: has(t, r"^before -> after \(diff -ruN\): 3 files · \+[0-9]+ / -0 lines: tiffinbox-web/pom\.xml tiffinbox-web/src/main/resources/application-redis-session\.yaml tiffinbox-web/src/main/resources/application\.yaml$"),
         lambda t: rep(t, "): 3 files", "): 4 files")),
        ("the exclusion list: 10 names before, 11 after, the eleventh = SessionDataRedisAutoConfiguration; the profile's 10 = the first ten",
         lambda t: has(t, r"^application\.yaml's exclusion list: before/ 10 names · after/ 11 names, the new one: org\.springframework\.boot\.session\.data\.redis\.autoconfigure\.SessionDataRedisAutoConfiguration$")
         and has(t, r"^application-redis-session\.yaml: 10 names, SessionDataRedisAutoConfiguration among them 0; the ten = the default run's first ten: yes · management\.health\.redis\.enabled: enabled: true$"),
         lambda t: rep(t, "after/ 11 names", "after/ 10 names")),
        ("dev untouched; no probe switch and no reader in after/",
         lambda t: "application-dev.yaml unchanged (the dev profile is not edited): yes" in t and has(t, r"^a probe switch in after/ \(ProbeS3 or probe\.<switch>\): 0 · the reader in after/ \(Read17\): 0$"),
         lambda t: rep(t, "(the dev profile is not edited): yes", "(the dev profile is not edited): no")),
        ("BOOT-INF/lib: Spring Session's two jars joined, nothing left",
         lambda t: (lambda l: "spring-session-core-4.1.2.jar" in l and "spring-session-data-redis-4.1.2.jar" in l and l.endswith(" · left: 0"))(line(t, "BOOT-INF/lib:")),
         lambda t: rep(t, "spring-session-data-redis-4.1.2.jar", "spring-data-redis-x.jar")),
    ],
    "plant": [
        ("the plant (no exclusion): red tests counted from the reports, the cause named; after/'s suite green (control)",
         lambda t: (lambda m: bool(m) and int(m.group(1)) > 0 and m.group(2) == "124")(re.search(r"^red tests \(from the surefire reports\): ([0-9]+) of ([0-9]+) ·", t, M))
         and (lambda m: bool(m) and m.group(1) != "0")(re.search(r"^the cause named in the plant's reports: RedisConnectionFailureException in ([0-9]+) of [0-9]+ test classes' reports$", t, M)) and has(t, r"^control .*: " + WEB0 + r"$"),
         lambda t: re.sub(r"^red tests \(from the surefire reports\): [0-9]+ of", "red tests (from the surefire reports): 0 of", t, count=1, flags=M)),
        ("the plant tree has 10 names, no SessionDataRedisAutoConfiguration",
         lambda t: "the plant tree's exclusion list: 10 names, SessionDataRedisAutoConfiguration 0" in t,
         lambda t: rep(t, "10 names, SessionDataRedisAutoConfiguration 0", "11 names, SessionDataRedisAutoConfiguration 1")),
    ],
    "nostore": [
        ("the starter without the exclusion, no Redis: the start completes, the sign-in answers 500",
         lambda t: "the start: Started line present 1 · readiness 200" in t and has(t, r"^sign-in as Asha: 500 → +· cookies in the jar: *$"),
         lambda t: rep(t, "sign-in as Asha: 500 → ", "sign-in as Asha: 302 → <host>/ ")),
        ("health still answers 200 UP",
         lambda t: has(t, r'^health: 200 "status":"UP"$'),
         lambda t: rep(t, 'health: 200 "status":"UP"', 'health: 503 "status":"DOWN"')),
        ("the log names RedisConnectionFailureException; no listener on 6379 or 21562",
         lambda t: has(t, r"^log lines naming RedisConnectionFailureException: [1-9][0-9]* ·") and "listeners on 6379 on this Mac: 0 · on 21562: 0" in t,
         lambda t: re.sub(r"naming RedisConnectionFailureException: [0-9]+", "naming RedisConnectionFailureException: 0", t, count=1)),
    ],
    "exclude": [
        ("the default run with the exclusion: 302 /, JSESSIONID, no SameSite on it",
         lambda t: has(t, r"^sign-in as Asha: 302 → <host>/ · cookies in the jar: JSESSIONID · the sign-in's Set-Cookie: Set-Cookie: JSESSIONID=<value>; Path=/; HttpOnly$"),
         lambda t: rep(t, "cookies in the jar: JSESSIONID ·", "cookies in the jar: SESSION ·")),
        ("the server's session is Tomcat's, 1800 s, and the client's cookie is its id (S10.80)",
         lambda t: "session-class=org.apache.catalina.session.StandardSessionFacade maxInactiveInterval=1800" in line(t, "whoami (the server's end): 200 principal=Asha")
         and "the client's JSESSIONID md5 = the server's md5 of its session id: yes" in t,
         lambda t: rep(t, "StandardSessionFacade maxInactiveInterval=1800", "StandardSessionFacade maxInactiveInterval=60")),
        ("no Redis failure and no SessionRepositoryFilter in the log (S10.85)",
         lambda t: "log lines naming RedisConnectionFailureException: 0 · SessionRepositoryFilter: 0" in t and has(t, r'^health: 200 "status":"UP"$'),
         lambda t: rep(t, "RedisConnectionFailureException: 0 ·", "RedisConnectionFailureException: 3 ·")),
    ],
    "twojvms": [
        ("the shipped profile on both JVMs' command line (S10.81)",
         lambda t: has(t, r"^TWOJVMS — after/'s jar twice, --spring\.profiles\.active=redis-session --spring\.data\.redis\.url=redis://127\.0\.0\.1:21562 "),
         lambda t: rep(t, "--spring.profiles.active=redis-session", "--spring.data.redis.host=127.0.0.1")),
        ("signed in on JVM 1, the same jar at JVM 2: principal=Asha at both, Spring Session's wrapper, the same session md5",
         lambda t: has(t, r"^JVM 1 whoami \(the jar\): 200 principal=Asha session-md5=<m> session-class=" + SSW + r" maxInactiveInterval=1800$")
         and has(t, r"^JVM 2 whoami \(the same jar\): 200 principal=Asha session-md5=<m> session-class=" + SSW + r" maxInactiveInterval=1800$")
         and "the same session md5 at both JVMs: yes" in t,
         lambda t: rep(t, "the same session md5 at both JVMs: yes", "the same session md5 at both JVMs: no")),
        ("the no-cookie control at JVM 2: 302 /login",
         lambda t: "control: JVM 2, the same request with NO cookie: 302 → <host>/login" == line(t, "control: JVM 2"),
         lambda t: rep(t, "with NO cookie: 302 → <host>/login", "with NO cookie: 200 → ")),
        ("the SESSION cookie: 48 characters, base64 of a 36-character id = the server's id = the Redis key's (S10.80)",
         lambda t: has(t, r"^the SESSION cookie: value 48 characters; base64 → a 36-character string shaped hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh · its md5 = JVM 1's session md5: yes$")
         and "the Redis key named by the cookie's decoded id exists: yes · session hashes in Redis: 1" in t,
         lambda t: rep(t, "decoded id exists: yes", "decoded id exists: no")),
        ("logout on JVM 2 ends it on JVM 1: the old cookie answers 302 /login",
         lambda t: has(t, r"^logout on JVM 2 \(the same jar\): POST /logout 302 → <host>/login\?logout · the signed-in session's key in Redis: gone$") and line(t, "JVM 1 with the old SESSION value") == "JVM 1 with the old SESSION value (Cookie header): 302 → <host>/login",
         lambda t: rep(t, "JVM 1 with the old SESSION value (Cookie header): 302 → <host>/login", "JVM 1 with the old SESSION value (Cookie header): 200")),
        ("the container: loopback, --pull never, removed; volumes and images unchanged",
         lambda t: (lambda a, b: bool(a) and bool(b) and a.group(1) == b.group(1) and a.group(2) == b.group(2) == "10")(
             re.search(r"^volumes before: ([0-9]+) · images: ([0-9]+)$", t, M), re.search(r"^c10u17-redis removed \(rm -fv\) · containers c10u17-\*: 0 · volumes after: ([0-9]+) · images: ([0-9]+)$", t, M))
         and "--pull never) on 127.0.0.1:21562: PONG" in t and "bound on 6379 on this Mac: 0" in t,
         lambda t: rep(t, "containers c10u17-*: 0", "containers c10u17-*: 1")),
    ],
    "bytes": [
        ("the session in Redis: a hash, TTL 1800, its fields named",
         lambda t: (lambda l: "TYPE hash · TTL (PTTL rounded up) 1800 s" in l and "sessionAttr:SPRING_SECURITY_CONTEXT" in l and "maxInactiveInterval" in l)(line(t, "the session's hash:")),
         lambda t: rep(t, "TYPE hash ·", "TYPE string ·")),
        ("the security context: Java serialization, class names read, and NO password hash inside (with its control)",
         lambda t: has(t, r"^sessionAttr:SPRING_SECURITY_CONTEXT: HSTRLEN [0-9]+ bytes · first bytes aced0005 ")
         and has(t, r"^  password shapes inside: '\{bcrypt\}' 0 · '\$2a\$' 0 · '\$2b\$' 0 · the run's password for asha 0 · the name Asha [1-9]")
         and has(t, r"^  the control .*: '\{bcrypt\}' 1 · the password 1$") and "UsernamePasswordAuthenticationToken" in line(t, "  class names inside"),
         lambda t: rep(t, "'{bcrypt}' 0 · '$2a$' 0", "'{bcrypt}' 1 · '$2a$' 1")),
        ("keys by family with ids masked; notify-keyspace-events read before and after (S10.84)",
         lambda t: has(t, r"^ +[0-9]+ spring:session:sessions:<session>$") and not re.search(r"[0-9a-f]{8}-[0-9a-f]{4}-", t)
         and has(t, r"^notify-keyspace-events: before the JVMs '[a-zA-Z]*' · after both started '[a-zA-Z]*'$"),
         lambda t: rep(t, "spring:session:sessions:<session>", "spring:session:sessions:" + "-".join(("3f2b8c1e", "9a4d", "4e2b", "8f6a", "1c2d3e4f5a6b")))),
        ("maxInactiveInterval stored Java-serialized, an Integer of 1800",
         lambda t: has(t, r"^maxInactiveInterval as stored: [0-9]+ bytes, first bytes aced0005 \(Java serialization\), a java\.lang\.Integer: 1, its value 1800$"),
         lambda t: rep(t, "its value 1800", "its value 60")),
    ],
    "browser": [
        ("sealed headless Chrome: signed in on JVM 1's page, JVM 2 answers principal=Asha in the same browser, the same session",
         lambda t: has(t, r"^Chrome: Google Chrome [0-9.]+ \(headless;") and has(t, r"^\[A\] JVM 1 /read17/whoami: .* · principal=Asha session-md5=<m> ")
         and has(t, r"^\[A\] JVM 2 /read17/whoami \(the same browser, nothing copied by hand\): .* · principal=Asha session-md5=<m> ")
         and "[A] the same session at both JVMs: true · Chrome sent the one SESSION cookie to both ports: true" in t,
         lambda t: rep(t, "[A] the same session at both JVMs: true", "[A] the same session at both JVMs: false")),
        ("Chrome's store: one SESSION cookie, HttpOnly, SameSite Lax, 48 characters",
         lambda t: (lambda l: "SESSION: domain 127.0.0.1 · HttpOnly true · Secure false · SameSite Lax · session-only true · path / · value 48 chars" in l)(line(t, "[A] Chrome's store after sign-in:")),
         lambda t: rep(t, "SameSite Lax · session-only", "SameSite (none set) · session-only")),
        ("the control: a new browser context at JVM 2 lands on the sign-in page",
         lambda t: line(t, "[B] control").endswith("· lands on JVM 2 /login"),
         lambda t: re.sub(r"^(\[B\] control.*)· lands on JVM 2 /login$", r"\1· lands on JVM 2 /read17/whoami", t, count=1, flags=M)),
        ("Log Out on JVM 2's page ends it on JVM 1; Chrome left nothing running",
         lambda t: line(t, "[A] Log Out clicked on JVM 2's page:").endswith("· lands on JVM 2 /login?logout") and line(t, "[A] JVM 1 /read17/whoami after that:").endswith("· lands on JVM 1 /login")
         and "Chrome processes left from this profile: 0 · 21567 listening: 0" in t,
         lambda t: re.sub(r"^(\[A\] JVM 1 /read17/whoami after that:.*)· lands on JVM 1 /login$", r"\1· lands on JVM 1 /read17/whoami", t, count=1, flags=M)),
    ],
    "cookie": [
        ("no keys: JSESSIONID without SameSite (default), SESSION with SameSite=Lax (redis-session)",
         lambda t: line(t, "default · no cookie keys:").endswith("Set-Cookie: JSESSIONID=<value>; Path=/; HttpOnly")
         and line(t, "redis-session · no cookie keys:").endswith("Set-Cookie: SESSION=<value>; Path=/; HttpOnly; SameSite=Lax"),
         lambda t: rep(t, "Set-Cookie: SESSION=<value>; Path=/; HttpOnly; SameSite=Lax", "Set-Cookie: SESSION=<value>; Path=/; HttpOnly")),
        ("one key each: same-site=strict and secure=true reach BOTH writers",
         lambda t: all(re.search(r"Set-Cookie: %s=<value>;.*Secure" % n, l) and re.search(r"SameSite=Strict", l, re.I)
                       for n, l in (("JSESSIONID", line(t, "default · --server.servlet.session.cookie.same-site=strict")), ("SESSION", line(t, "redis-session · --server.servlet.session.cookie.same-site=strict")))),
         lambda t: re.sub(r"^(redis-session · --server\.servlet.*?)SameSite=Strict", r"\1SameSite=Lax", t, count=1, flags=M)),
        ("the SESSION value 48 characters; JSESSIONID 32 hex",
         lambda t: "   the SESSION value: 48 characters" in t and "   the JSESSIONID value: 32 characters, shaped " + "H" * 32 in t,
         lambda t: rep(t, "the SESSION value: 48 characters", "the SESSION value: 32 characters")),
        ("every sign-in in the capture answered 302 /",
         lambda t: len(re.findall(r": sign-in 302 → <host>/ ·", t)) == 4,
         lambda t: rep(t, ": sign-in 302 → <host>/ ·", ": sign-in 500 → ·")),
    ],
    "timeout": [
        ("timeout=90s: Tomcat reads 60, Spring Session reads 90",
         lambda t: has(t, r"^default · --server\.servlet\.session\.timeout=90s: sign-in 302 → <host>/ · whoami: 200 session-class=org\.apache\.catalina\.session\.StandardSessionFacade maxInactiveInterval=60$")
         and has(t, r"^redis-session · --server\.servlet\.session\.timeout=90s: sign-in 302 → <host>/ · whoami: 200 session-class=" + SSW + r" maxInactiveInterval=90$"),
         lambda t: rep(t, "StandardSessionFacade maxInactiveInterval=60", "StandardSessionFacade maxInactiveInterval=90")),
        ("Redis holds the session for 90 s, the stored interval 90",
         lambda t: has(t, r"^   Redis: the session's TTL \(PTTL rounded up\) 90 s · its stored maxInactiveInterval 90 · session hashes 1$"),
         lambda t: rep(t, "TTL (PTTL rounded up) 90 s", "TTL (PTTL rounded up) 1800 s")),
    ],
    "surface": [
        ("S10.2: before/ and after/ answer the same surface, anonymous and signed in (0 lines different)",
         lambda t: has(t, r"^before/: [0-9a-f]{12} \([0-9]+ lines\) · after/: [0-9a-f]{12} · lines different: 0$") and "moved:" not in t
         and (lambda a, b: a == b)(*re.findall(r"^before/: ([0-9a-f]{12}) .* after/: ([0-9a-f]{12})", t, M)[0]),
         lambda t: re.sub(r"lines different: 0$", "lines different: 2\n   moved: < anonymous GET /actuator/sessions: 401", t, count=1, flags=M)),
        ("the surface: the sign-in page 200 anonymous, signed in 302 / with JSESSIONID, no Spring Session endpoint",
         lambda t: "   anonymous GET /login: 200" in t and "   sign-in as Asha: 302 → <host>/ · cookies: JSESSIONID" in t and "sessions" not in t,
         lambda t: rep(t, "cookies: JSESSIONID", "cookies: SESSION")),
    ],
    "exercise": [
        ("bash and zsh -f: broken FAIL (500), solution PASS, refused FAIL (500)",
         lambda t: all(re.search(re.escape(f"-- {sh} exercise/check.sh <after's jar> 21568 <run> {v}") + r"\n(?:(?!-- ).*\n)*?" + re.escape(want) + r".*\n   exit " + code, t)
                       for sh in ("bash", "zsh -f") for v, want, code in (("exercise", "FAIL: the sign-in answered 500", "1"),
                                                                         ("solution", "PASS: the default run signs in with Tomcat's JSESSIONID", "0"),
                                                                         ("refused", "FAIL: the sign-in answered 500", "1"))),
         lambda t: t.replace("PASS: the default run signs in with Tomcat's JSESSIONID", "FAIL: the sign-in answered 500", 1)),
        ("the refused variant names store-type and lacks the eleventh name; health 200 while the sign-in fails",
         lambda t: t.count("refused: exercise17.yaml: 10 exclusion names, SessionDataRedisAutoConfiguration 0, store-type keys 1") == 2
         and len(re.findall(r"sign-in: 500 +· cookies: none · health 200 · RedisConnectionFailureException lines: [1-9]", t)) == 4,
         lambda t: t.replace("store-type keys 1", "store-type keys 0")),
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
    b, pl, ns, ex, tj, by, br, ck, to, su, xr = (r(n) for n in ("build", "plant", "nostore", "exclude", "twojvms", "bytes", "browser", "cookie", "timeout", "surface", "exercise"))
    g = lambda rx, s, i=1: re.search(rx, s, M).group(i)
    out = []
    out.append("- after/'s suite: web %s / client %s, 0 failures" % tuple(re.findall(r"Tests run: ([0-9]+), Failures: 0", line(b, "after/ build"))[:2]))
    out.append("- the edit set: %s files, +%s / -%s lines" % (g(r"\(diff -ruN\): ([0-9]+) files · \+([0-9]+) / -([0-9]+)", b), g(r"\(diff -ruN\): ([0-9]+) files · \+([0-9]+) / -([0-9]+)", b, 2), g(r"\(diff -ruN\): ([0-9]+) files · \+([0-9]+) / -([0-9]+)", b, 3)))
    out.append("- exclusion names: %s before, %s after" % (g(r"before/ ([0-9]+) names · after/", b), g(r"after/ ([0-9]+) names, the new one", b)))
    out.append("- BOOT-INF/lib: %s → %s jars (joined: %s)" % (g(r"BOOT-INF/lib: before/ ([0-9]+) jars", b), g(r"jars → after/ ([0-9]+)", b), g(r"· joined: (.*) · left", b)))
    out.append("- the plant (the starter, no exclusion): %s of %s web tests red · by class: %s" % (g(r"reports\): ([0-9]+) of", pl), g(r"reports\): [0-9]+ of ([0-9]+)", pl), g(r"by class: (.*)$", pl)))
    out.append("- no store: sign-in %s, health %s, RedisConnectionFailureException log lines %s" % (g(r"^sign-in as Asha: ([0-9]{3})", ns), g(r'^health: ([0-9]{3} "status":"[A-Z]+")', ns), g(r"RedisConnectionFailureException: ([0-9]+)", ns)))
    out.append("- excluded (the default run): sign-in %s, cookie %s, session %s, maxInactiveInterval %s" % (g(r"^sign-in as Asha: ([0-9]{3} → \S+)", ex), g(r"cookies in the jar: ([A-Z]+)", ex), g(r"session-class=\S+\.([A-Za-z]+) ", ex), g(r"maxInactiveInterval=([0-9]+)", ex)))
    out.append("- two JVMs: JVM 1 %s · JVM 2 %s · same session: %s · no cookie at JVM 2: %s" % (g(r"^JVM 1 whoami \(the jar\): ([0-9]{3} principal=[A-Za-z]+)", tj), g(r"^JVM 2 whoami \(the same jar\): ([0-9]{3} principal=[A-Za-z]+)", tj), g(r"same session md5 at both JVMs: ([a-z]+)", tj), g(r"with NO cookie: (.*)$", tj)))
    out.append("- Chrome (sealed, headless): JVM 2 in the same browser answers %s · same session %s" % (g(r"^\[A\] JVM 2 /read17/whoami .* · (principal=[A-Za-z]+)", br), g(r"same session at both JVMs: ([a-z]+)", br)))
    out.append("- the SESSION cookie: %s characters, base64 of a %s-character id" % (g(r"value ([0-9]+) characters; base64", tj), g(r"base64 → a ([0-9]+)-character", tj)))
    out.append("- logout on JVM 2 → the old cookie at JVM 1: %s" % g(r"^JVM 1 with the old SESSION value \(Cookie header\): (.*)$", tj))
    out.append("- Redis: TYPE %s, TTL %s s, %s fields, SPRING_SECURITY_CONTEXT %s bytes" % (g(r"TYPE ([a-z]+) ·", by), g(r"rounded up\) ([0-9]+) s", by), len(g(r"HKEYS \(sorted\): (.*)$", by).split()), g(r"HSTRLEN ([0-9]+) bytes", by)))
    out.append("- password hashes in the security context: {bcrypt} %s, $2a$ %s, the run's password %s" % (g(r"'\{bcrypt\}' ([0-9]+) · '\$2a", by), g(r"'\$2a\$' ([0-9]+)", by), g(r"password for asha ([0-9]+)", by)))
    out.append("- cookie attributes, no keys: JSESSIONID '%s' · SESSION '%s'" % (g(r"^default · no cookie keys: .*Set-Cookie: JSESSIONID=<value>; (.*)$", ck), g(r"^redis-session · no cookie keys: .*Set-Cookie: SESSION=<value>; (.*)$", ck)))
    out.append("- timeout=90s: Tomcat maxInactiveInterval %s · Spring Session %s · Redis TTL %s" % (g(r"^default · .*maxInactiveInterval=([0-9]+)$", to), g(r"^redis-session · .*maxInactiveInterval=([0-9]+)$", to), g(r"TTL \(PTTL rounded up\) ([0-9]+) s", to)))
    out.append("- the default run's surface, before/ vs after/: %s lines different" % g(r"lines different: ([0-9]+)", su))
    out.append("- the exercise line: %s words" % g(r"[(]([0-9]+) words[)]", xr))
    return "\n".join(out)


def main():
    cmd = sys.argv[1]
    if cmd == "check":
        n, f = sys.argv[2], sys.argv[3]; t = open(f, encoding="utf-8").read()
        bad = [d for d, fn, _ in CHECKS[n] if not fn(t)]
        for d in bad:
            print(f"  ✗ {n}: {d}")
        print(f"  chk17 {n}: {len(CHECKS[n]) - len(bad)} / {len(CHECKS[n])} checks green")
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
